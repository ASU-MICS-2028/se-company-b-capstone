"""python -m app.emails upload    put the email images into toolkit storage
python -m app.emails preview   write each email to ./email-previews/ to open in a browser"""

import sys
from datetime import UTC, datetime
from pathlib import Path

from app import emails

SAMPLES = {
    "verify": {"code": "482193"},
    "reset": {"code": "907315"},
    "password_changed": {"when": datetime(2026, 12, 15, 14, 30, tzinfo=UTC)},
    "welcome": {"name": "Ama Mensah"},
}

if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "upload":
        for name in emails.upload():
            print("uploaded", name)
    elif cmd == "preview":
        out = Path("email-previews")
        out.mkdir(exist_ok=True)
        for kind, ctx in SAMPLES.items():
            _, text, html = emails.render(kind, **ctx)
            for cid, (file, _) in emails.IMAGES.items():
                html = html.replace(f"cid:{cid}", f"../app/emails/assets/{file}")
            (out / f"{kind}.html").write_text(html)
            (out / f"{kind}.txt").write_text(text)
            print("wrote", out / f"{kind}.html")
    else:
        sys.exit(__doc__)
