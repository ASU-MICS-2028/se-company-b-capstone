"""Branded AutoCare emails: sign-up and reset codes, a welcome, and a password-changed notice.

Every email is HTML with a plain-text twin. The header and logo live in the shared toolkit's
storage (`brand/email/…`, uploaded with `python -m app.emails upload`) and travel inside the
email as inline images, so they show in every mail app without a public link. If storage is
down, the copies bundled in `assets/` are used instead.
"""

import time
from html import escape
from pathlib import Path
from string import Template

from app.core import mailer, toolkit

ASSETS = Path(__file__).parent / "assets"
PREFIX = "brand/email/"
IMAGES = {"header": ("header.jpg", "jpeg"), "mark": ("mark.png", "png")}
CACHE_SECONDS = 3600
_cache: dict[str, tuple[float, bytes]] = {}

# Colours from the app's tokens (mobile/lib/core/theme/app_tokens.dart).
INK, MUTED, CARD, STAGE, ACCENT = (
    "#121A1C",
    "#4E5B5E",
    "#E9EFED",
    "#F2F5F4",
    "#1E5F66",
)
SANS = "'DM Sans', 'Helvetica Neue', Helvetica, Arial, sans-serif"
SERIF = "Marcellus, Georgia, 'Times New Roman', serif"


def asset(file: str) -> bytes:
    """An email image from toolkit storage, cached for an hour; the bundled copy otherwise."""
    hit = _cache.get(file)
    if hit and time.monotonic() - hit[0] < CACHE_SECONDS:
        return hit[1]
    try:
        data = toolkit.get_file(PREFIX + file)
    except toolkit.StorageUnavailable:
        data = (ASSETS / file).read_bytes()
    _cache[file] = (time.monotonic(), data)
    return data


def upload() -> list[str]:
    """Put the bundled images into toolkit storage (run once per environment)."""
    types = {"jpg": "image/jpeg", "png": "image/png"}
    done = []
    for path in sorted(ASSETS.iterdir()):
        toolkit.put_file(PREFIX + path.name, path.read_bytes(), types[path.suffix[1:]])
        done.append(PREFIX + path.name)
    return done


def _code_block(code: str) -> str:
    return (
        f'<tr><td style="padding:8px 40px 4px">'
        f'<div style="background:{CARD};border-radius:14px;padding:22px 12px;text-align:center;'
        f"font-family:{SANS};font-size:38px;font-weight:700;letter-spacing:12px;color:{ACCENT};"
        f'padding-left:24px">{escape(code)}</div></td></tr>'
    )


def _steps(items: list[tuple[str, str]]) -> str:
    rows = "".join(
        f'<tr><td valign="top" style="padding:0 14px 16px 0;width:28px">'
        f'<div style="width:28px;height:28px;border-radius:14px;background:{CARD};color:{ACCENT};'
        f'font:700 14px/28px {SANS};text-align:center">{i}</div></td>'
        f'<td style="padding:0 0 16px;font:15px/22px {SANS};color:{MUTED}">'
        f'<strong style="color:{INK}">{escape(title)}</strong><br>{escape(body)}</td></tr>'
        for i, (title, body) in enumerate(items, 1)
    )
    return (
        f'<tr><td style="padding:8px 40px 0"><table role="presentation" cellpadding="0" '
        f'cellspacing="0" border="0">{rows}</table></td></tr>'
    )


WELCOME_STEPS = [
    ("Add your car", "Pick the model and enter the mileage. A photo is optional."),
    ("Log a service", "Oil change, brakes, tyres: we work out what's due next, and why."),
    ("Find a checked mechanic", "Search near you and see who Nkenten has assessed."),
]


def _content(kind: str, ctx: dict) -> dict:
    """Subject, preview line, heading, paragraphs, an optional code or steps, a note, and why
    they got it. Plain strings; the layout escapes them."""
    code = ctx.get("code", "")
    if kind == "verify":
        return {
            "subject": "Your AutoCare sign-up code",
            "preview": f"{code} is your code. It expires in 10 minutes.",
            "heading": "Confirm it's you",
            "intro": ["Enter this code in the AutoCare app to finish signing up."],
            "code": code,
            "after": "It expires in 10 minutes.",
            "note": "Never share this code. Nkenten will never ask you for it.",
            "why": "You're getting this because someone signed up for AutoCare with this "
            "email address. If it wasn't you, ignore this email and no account will be confirmed.",
        }
    if kind == "reset":
        return {
            "subject": "Your AutoCare password reset code",
            "preview": f"{code} is your reset code. It expires in 10 minutes.",
            "heading": "Reset your password",
            "intro": ["Enter this code in the AutoCare app, then choose a new password."],
            "code": code,
            "after": "It expires in 10 minutes.",
            "note": "Didn't ask for this? Ignore this email. Your password stays the same.",
            "why": "You're getting this because a password reset was requested for the "
            "AutoCare account that uses this email address.",
        }
    if kind == "password_changed":
        when = ctx["when"]
        return {
            "subject": "Your AutoCare password was changed",
            "preview": "Other phones signed in to your account have been signed out.",
            "heading": "Your password was changed",
            "intro": [
                f"The password for your AutoCare account was changed on {when:%d %b %Y} at "
                f"{when:%H:%M} GMT.",
                "Every other phone signed in to your account has been signed out.",
            ],
            "note": 'Wasn\'t you? Open AutoCare, tap "Forgot your password?" on the log-in '
            "screen to choose a new one, and tell Nkenten support.",
            "why": "You're getting this because the password changed on the AutoCare account "
            "that uses this email address. We always send this notice.",
        }
    if kind == "welcome":
        first = (ctx.get("name") or "").split(" ")[0]
        return {
            "subject": "Welcome to AutoCare",
            "preview": "Your account is confirmed. Here's how to get started.",
            "heading": f"You're in, {first}" if first else "You're in",
            "intro": ["Your account is confirmed. Three things to do first:"],
            "steps": WELCOME_STEPS,
            "note": "Reminders are a guide based on the maker's schedule and how you drive. "
            "Your mechanic knows your car best.",
            "why": "You're getting this because you created an AutoCare account with this "
            "email address.",
        }
    raise ValueError(kind)


LAYOUT = Template((Path(__file__).parent / "layout.html").read_text())


def render(kind: str, **ctx) -> tuple[str, str, str]:
    """(subject, plain text, html) for one email."""
    c = _content(kind, ctx)
    p = f'<tr><td style="padding:12px 40px 0;font:16px/25px {SANS};color:{INK}">'
    intro = "".join(f"{p}{escape(line)}</td></tr>" for line in c["intro"])
    block = (
        _code_block(c["code"]) if c.get("code") else _steps(c["steps"]) if c.get("steps") else ""
    )
    after = (
        f'<tr><td style="padding:8px 40px 0;font:14px/21px {SANS};color:{MUTED};text-align:center">'
        f"{escape(c['after'])}</td></tr>"
        if c.get("after")
        else ""
    )
    html = LAYOUT.substitute(
        subject=escape(c["subject"]),
        preview=escape(c["preview"]),
        heading=escape(c["heading"]),
        intro=intro,
        block=block,
        after=after,
        note=escape(c["note"]),
        why=escape(c["why"]),
        stage=STAGE,
        ink=INK,
        muted=MUTED,
        sans=SANS,
        serif=SERIF,
    )
    lines = [c["heading"], "", *c["intro"], ""]
    if c.get("code"):
        lines += [f"    {c['code']}", "", c["after"], ""]
    for i, (title, body) in enumerate(c.get("steps", []), 1):
        lines += [f"{i}. {title}: {body}"]
    if c.get("steps"):
        lines.append("")
    lines += [c["note"], "", "--", "Nkenten AutoCare, Accra, Ghana", c["why"]]
    return c["subject"], "\n".join(lines), html


def send(to: str, kind: str, **ctx) -> bool:
    """Best effort, like every email here: False if not sent, never raises."""
    if not mailer.enabled():
        return False
    subject, text, html = render(kind, **ctx)
    images = {cid: (asset(file), subtype) for cid, (file, subtype) in IMAGES.items()}
    return mailer.send(to, subject, text, html=html, images=images)
