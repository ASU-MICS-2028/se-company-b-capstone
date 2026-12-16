#!/usr/bin/env bash
# Local preview of dev + every open (non-draft) PR into dev, merged on a
# throwaway branch `local/preview` in its own worktree, then run.
#
#   scripts/preview-all.sh                 # merge, start API, build + install app
#   SKIP="186 179" scripts/preview-all.sh  # leave these PR numbers out
#   API=0 APP=0 scripts/preview-all.sh     # just merge
#   STOP=1 scripts/preview-all.sh          # halt at the first conflict, merge left open
#
#   PUBLISH=1 scripts/preview-all.sh       # also push the merged result to origin/preview/all
#   SHARED=1 scripts/preview-all.sh        # run origin/preview/all as published: no merging,
#                                          # no conflicts to fix on your machine
#   RESET_DB=1 scripts/preview-all.sh      # wipe the database and seed it again
#   SEED=1 scripts/preview-all.sh          # re-apply seed data to the kept database
#                                          # (resets demo listings to their seed values)
#
# Admin console: http://localhost:5173 (WEB=0 to skip). The database is kept
# between runs; it is created and seeded only when missing or with RESET_DB=1.
# Test accounts: put PREVIEW_ADMIN_EMAIL / PREVIEW_ADMIN_PASSWORD and
# PREVIEW_DRIVER_EMAIL / PREVIEW_DRIVER_PASSWORD in backend/.env; each run creates
# any that are missing. A mechanic account comes from the admin console: Add a
# mechanic shows a one-time sign-in code to type into the mechanic app (M0).
# Leave the toolkit and SMTP settings out of backend/.env so nothing is texted
# or emailed.
#
# Conflicts: resolve a PR once by hand (instructions printed at the end);
# git rerere remembers the fix and replays it on every later run. A change
# needed outside the conflicting lines goes in .git/preview-fixups/<PR>.patch.
# Keep backend/.env and backend/models/ inside the preview worktree: untracked
# files survive the reset, so put them there once.
set -euo pipefail

REPO=$(git rev-parse --show-toplevel)
WT=${PREVIEW_DIR:-$(cd "$REPO/.." && pwd)/capstone-preview}
SKIP=" ${SKIP-} "
# PR:folder — after that PR merges, take its whole folder (competing rewrites of the same screens).
OWN=${OWN-234:web}   # 234 restyles the admin web (227 + 209 screens); its web/ wins
API_URL=${API_URL:-http://localhost:8000}

git -C "$REPO" fetch --prune -q origin
git -C "$REPO" config rerere.enabled true
git -C "$REPO" config rerere.autoupdate true

# SHARED=1 runs the merged preview someone else published (PUBLISH=1) instead of merging here.
BASE=origin/dev; [ "${SHARED:-0}" = 1 ] && BASE=origin/preview/all
if [ -d "$WT" ]; then
  git -C "$WT" merge --abort 2>/dev/null || true
  git -C "$WT" reset -q --hard
  git -C "$WT" checkout -q -B local/preview "$BASE"
else
  git -C "$REPO" worktree add -q -B local/preview "$WT" "$BASE"
fi
cd "$WT"

if [ "${SHARED:-0}" != 1 ]; then
# Fix-ups that rerere can't replay (edits outside a conflict): .git/preview-fixups/<PR>.patch
FIXUPS=$(git -C "$REPO" rev-parse --path-format=absolute --git-common-dir)/preview-fixups

after_merge() {
  [ -n "$own" ] && git restore --source="origin/$ref" --staged --worktree -- "$own"
  [ -f "$FIXUPS/$num.patch" ] && git apply --index "$FIXUPS/$num.patch"
  git diff --cached --quiet || git commit -q --amend --no-edit
}

merged=() failed=()
while read -r num ref; do
  [[ "$SKIP" == *" $num "* ]] && continue
  own=; for p in $OWN; do [ "${p%%:*}" = "$num" ] && own=${p#*:}; done
  if git merge -q --no-ff --no-edit -m "preview: #$num $ref" "origin/$ref" >/dev/null 2>&1; then
    merged+=("#$num"); after_merge; continue
  fi
  for f in $(git diff --name-only --diff-filter=U); do
    case $f in
      ${own:-/}/*) git checkout -q --theirs -- "$f" ;;
      # Not part of the running preview, or rebuilt below: either side will do.
      docs/*|*/tests/*|mobile/test/*|*.test.tsx|*.env.example|mobile/lib/l10n/gen/*)
        git checkout -q --theirs -- "$f" ;;
      # Strings: keep every key from both sides.
      *.arb)
        python3 -c 'import json,sys; o=json.loads(sys.argv[1]); o.update({k:v for k,v in json.loads(sys.argv[2]).items() if k not in o}); print(json.dumps(o,indent=2,ensure_ascii=False))' \
          "$(git show ":2:$f")" "$(git show ":3:$f")" > "$f" ;;
      *) continue ;;
    esac
    git add -- "$f"
  done
  if [ -z "$(git diff --name-only --diff-filter=U)" ]; then
    git commit -q --no-edit && merged+=("#$num") && after_merge
  elif [ "${STOP:-0}" = 1 ]; then
    echo "STOP at #$num $ref; unresolved:"; git diff --name-only --diff-filter=U; exit 1
  else
    git merge --abort; failed+=("#$num $ref")
  fi
done < <(gh pr list --base dev --state open --limit 100 --json number,headRefName,isDraft \
           --jq '.[] | select(.isDraft | not) | "\(.number) \(.headRefName)"' | sort -n)

(cd mobile && flutter pub get >/dev/null && flutter gen-l10n >/dev/null)
git checkout -q -- mobile/pubspec.lock 2>/dev/null || true
git add mobile/lib/l10n/gen && git commit -q -m "preview: regenerate l10n" >/dev/null || true

echo "merged: ${merged[*]:-none}"
for f in ${failed[@]+"${failed[@]}"}; do
  echo "CONFLICT ${f%% *}: cd $WT && git merge origin/${f#* } ; fix, git commit, re-run"
done
if [ "${PUBLISH:-0}" = 1 ]; then
  git push -q -f origin local/preview:preview/all && echo "published: origin/preview/all (others run SHARED=1)"
fi
else
  echo "shared: running origin/preview/all ($(git log -1 --format='%h, %cr'))"
fi

if [ "${API:-1}" = 1 ]; then
  cd "$WT/backend"
  [ -x .venv/bin/python3.12 ] || { rm -rf .venv; python3.12 -m venv .venv; }   # 3.12 like CI
  .venv/bin/pip install -q -r requirements.txt
  lsof -ti tcp:8000 | xargs kill 2>/dev/null || true
  if [ "${RESET_DB:-0}" = 1 ] || [ ! -f autocare.db ]; then
    rm -f autocare.db
    .venv/bin/python -m app.seed
  else
    # Kept database: add new tables and nullable columns only. Renamed or
    # NOT NULL columns from a PR still need RESET_DB=1.
    .venv/bin/python -c 'import app.models; from app.core.db import create_all; create_all()'
    if [ "${SEED:-0}" = 1 ]; then .venv/bin/python -m app.seed; fi
    echo "db: kept (RESET_DB=1 for a fresh one)"
  fi
  # Test accounts from backend/.env, created when missing: PREVIEW_ADMIN_* and
  # PREVIEW_DRIVER_* (EMAIL and PASSWORD). No code is sent, so nothing is texted.
  for role in admin driver; do
    var=$(echo "$role" | tr a-z A-Z)
    email=$(sed -n "s/^PREVIEW_${var}_EMAIL=//p" .env 2>/dev/null)
    [ -n "$email" ] || continue
    # Output stays hidden: a validation error would echo the password.
    if out=$(sed -n "s/^PREVIEW_${var}_PASSWORD=//p" .env |
      .venv/bin/python -W ignore -m app.modules.auth.cli --name "Preview $role" --email "$email" --role "$role" 2>&1); then
      echo "account: $role $email created"
    elif grep -qiE "already|exists" <<<"$out"; then echo "account: $role $email ready"
    else echo "account: $role $email NOT created (check PREVIEW_${var}_PASSWORD, 8+ characters)"; fi
  done
  nohup .venv/bin/python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 > preview-api.log 2>&1 &
  echo "api: $API_URL (log: $WT/backend/preview-api.log)"
fi

if [ "${WEB:-1}" = 1 ]; then
  cd "$WT/web"
  npm ci --silent
  lsof -ti tcp:5173 | xargs kill 2>/dev/null || true
  nohup npm run dev > preview-web.log 2>&1 &   # proxies /api to :8000
  echo "admin: http://localhost:5173 (log: $WT/web/preview-web.log)"
fi

if [ "${APP:-1}" = 1 ] && adb get-state >/dev/null 2>&1; then
  # Driver app, plus the mechanic app once its own project (mechanic/, #241) is in.
  for app in mobile:com.nkenten.autocare_mobile mechanic:com.nkenten.autocare_mechanic; do
    dir=${app%%:*} pkg=${app#*:}
    [ -d "$WT/$dir" ] || continue
    (cd "$WT/$dir" && flutter build apk --debug --dart-define=API_BASE_URL="$API_URL")
    git -C "$WT" checkout -q -- "$dir/pubspec.lock" 2>/dev/null || true
    for d in $(adb devices | awk 'NR>1 && $2=="device" {print $1}'); do   # phones and emulators
      adb -s "$d" install -r -d "$WT/$dir/build/app/outputs/flutter-apk/app-debug.apk" >/dev/null   # -d: allow lower versionCode
      adb -s "$d" reverse tcp:8000 tcp:8000 >/dev/null
      adb -s "$d" shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
      echo "app: $dir installed and launched on $d"
    done
  done
fi
