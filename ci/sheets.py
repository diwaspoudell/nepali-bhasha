"""Contact sheets of one play-through, printed as base64. ci/sheets.py <folder>"""
import base64, glob, os, sys
from PIL import Image, ImageDraw
for d in [sys.argv[1].rstrip("/") + "/"]:
    n = d.split("/")[-2]; fs = sorted(glob.glob(d + "*.jpg"))[:40]
    for part in range(0, len(fs), 10):
        a = [Image.open(f).convert("RGB") for f in fs[part:part + 10]]; w = 330; h = int(w * a[0].height / a[0].width); s = Image.new("RGB", (5 * (w + 6), (len(a) + 4) // 5 * (h + 20)), "#555"); p = ImageDraw.Draw(s)
        for i, im in enumerate(a): x, y = i % 5 * (w + 6), i // 5 * (h + 20); s.paste(im.resize((w, h), Image.LANCZOS), (x, y + 14)); p.text((x + 4, y + 1), os.path.basename(fs[part + i]), fill="white")
        f = f"pictures/{n}-{part // 10}.jpg"; s.save(f, quality=72); print("SHEET-BEGIN", f"{n}-{part // 10}")
        b = base64.b64encode(open(f, "rb").read()).decode(); print("\n".join("B64 " + b[i:i + 180] for i in range(0, len(b), 180))); print("SHEET-END")
