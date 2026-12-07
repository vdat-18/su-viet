"""Chroma-key magenta sprites to transparent PNG, and convert other art to WebP for small web builds.
Originals are moved to tools/.cache/orig so they can be reprocessed. Usage: python process_art.py"""
from pathlib import Path
import shutil
import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets" / "art"
ORIG = ROOT / "tools" / ".cache" / "orig"
ORIG.mkdir(parents=True, exist_ok=True)


def keyed(img: Image.Image) -> Image.Image:
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    # distance from magenta; magenta is high R, low G, high B
    dist = np.sqrt((a[..., 0] - 255) ** 2 + (a[..., 1] - 0) ** 2 + (a[..., 2] - 255) ** 2)
    alpha = np.clip((dist - 70) / 90.0, 0, 1)
    # despill: pull magenta fringe toward neighbours
    out = a.copy()
    fringe = (alpha > 0) & (alpha < 1)
    out[fringe, 0] = np.minimum(out[fringe, 0], out[fringe, 1] + 60)
    out[fringe, 2] = np.minimum(out[fringe, 2], out[fringe, 1] + 60)
    rgba = np.dstack([out, alpha * 255]).astype(np.uint8)
    im = Image.fromarray(rgba, "RGBA")
    bbox = im.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox()
    if bbox:
        im = im.crop(bbox)
    return im


def main():
    for p in sorted(ART.glob("*.png")):
        name = p.stem
        src = ORIG / p.name
        if not src.exists():
            shutil.copy2(p, src)
        img = Image.open(src)
        if name.startswith("spr_"):
            im = keyed(img)
            im.thumbnail((384, 384), Image.LANCZOS)
            im.save(p, optimize=True)
            print("sprite", name, im.size)
        else:
            im = img.convert("RGB")
            im.thumbnail((1280, 1280), Image.LANCZOS)
            im.save(ART / (name + ".webp"), quality=84, method=6)
            p.unlink()
            print("webp", name, im.size)


if __name__ == "__main__":
    main()
