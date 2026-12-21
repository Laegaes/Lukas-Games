#!/usr/bin/env python3
"""Erzeugt die Figuren für Wirtshaus-Rauferei (erfundene Charaktere).

Bilder vom freien Dienst pollinations.ai (Modell "sana"), freigestellt (rembg), im Comic-Look
nachbearbeitet. Ergebnis: assets/hero_<id>.webp (ganze Figur) und assets/head_<id>.webp (runder Kopf).

  python3 tools/gen_art.py --cache /pfad/zum/cache [--ids wirtin,moench] [--seeds 21,22]
"""
import argparse
import io
import time
import urllib.parse
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
LOOK = (", 2D hand drawn cartoon video game art, thick uneven black ink outlines, flat cel shaded colors with simple hard shadows, "
        "limited muted color palette, simple chunky shapes, slightly crude charming indie game style, no gradients, no photorealism, "
        "no 3d render, no text")
CHAR_STYLE = ("full body cartoon character facing the viewer, {subject}, standing, single figure, chunky cartoon proportions with a big head, "
              "bright saturated colors, clearly lit, plain flat white background" + LOOK)
HEROES = {
    "wirtin": dict(seed=21, subject="a big strong middle aged tavern landlady with red cheeks, red hair in a bun, white blouse, red bodice dress and apron, holding a huge wooden rolling pin, fierce grin"),
    "moench": dict(seed=21, subject="a round jolly bald monk brewer with a brown tonsure, big belly, brown monk robe with rope belt, rosy nose, holding up a foaming beer mug"),
    "gaukler": dict(seed=21, subject="a skinny nimble jester juggler in a green and yellow diamond pattern costume with a pointy jester hat with bells, mischievous grin, acrobatic pose"),
    "rattenfaenger": dict(seed=21, subject="a lanky sneaky rat catcher with a long nose, scruffy teal coat with patches, a flat cap, a pet rat on his shoulder, holding a wooden mouse trap"),
    "kanonier": dict(seed=21, subject="a stocky old cannoneer with a huge grey walrus moustache, an eye patch, orange soldier coat with brass buttons, a tricorn hat, holding a blunderbuss gun"),
}

def comic(img, strength=1.0):
    """Comic-Look: Flächen glätten, Farben auf wenige Stufen reduzieren, schwarze Tuschelinien darüber.
    strength < 1 (Kulissen): nur flächiger, ohne Linien."""
    import cv2
    import numpy as np
    bgr = cv2.cvtColor(np.array(img.convert("RGB")), cv2.COLOR_RGB2BGR)
    flat = bgr.copy()
    for _ in range(3 if strength >= 1 else 2):
        flat = cv2.bilateralFilter(flat, 9, 60, 9)
    if strength >= 1:
        flat = cv2.pyrMeanShiftFiltering(flat, 10, 24)
    hsv = cv2.cvtColor(flat, cv2.COLOR_BGR2HSV).astype(np.float32)
    hsv[..., 2] = 255.0 * np.power(hsv[..., 2] / 255.0, 0.72 if strength >= 1 else 0.8)  # dunkle Bilder aufhellen
    step = 255.0 / (7 if strength >= 1 else 14)
    hsv[..., 2] = np.clip((np.floor(hsv[..., 2] / step) + 0.5) * step, 0, 255)
    hsv[..., 1] = np.clip(hsv[..., 1] * 1.25, 0, 255)
    out = cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2BGR)
    if strength >= 1:
        gray = cv2.cvtColor(cv2.medianBlur(bgr, 5), cv2.COLOR_BGR2GRAY)
        edges = cv2.adaptiveThreshold(gray, 255, cv2.ADAPTIVE_THRESH_MEAN_C, cv2.THRESH_BINARY, 9, 7)
        edges = cv2.medianBlur(cv2.erode(edges, np.ones((2, 2), np.uint8)), 3)
        out = cv2.bitwise_and(out, out, mask=edges)
    return Image.fromarray(cv2.cvtColor(out, cv2.COLOR_BGR2RGB))


def fetch(prompt, width, height, seed, cache, key):
    raw = cache / f"{key}_{seed}.jpg"
    if raw.exists() and raw.stat().st_size > 5000:
        return raw
    url = "https://image.pollinations.ai/prompt/" + urllib.parse.quote(prompt) + "?" + urllib.parse.urlencode(
        dict(width=width, height=height, seed=seed, nologo="true", model="sana"))
    time.sleep(47)
    for attempt in range(6):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "game-art-pipeline"})
            with urllib.request.urlopen(req, timeout=120) as r:
                data = r.read()
            Image.open(io.BytesIO(data)).verify()
            raw.write_bytes(data)
            return raw
        except Exception as e:  # Dienst drosselt oder hakt: warten und erneut versuchen
            print(f"  {key}: Versuch {attempt + 1} fehlgeschlagen ({e})", flush=True)
            time.sleep(50)  # freies Kontingent: 1 Bild pro 45 s
    return None


def cut_out(raw, out, height, flip, session):
    from rembg import remove
    src = Image.open(raw).convert("RGB")
    # Logo-Ecke des Dienstes mit der Hintergrundfarbe daneben übermalen, damit sie nicht an der Figur hängen bleibt
    w0, h0 = src.size
    src.paste(src.getpixel((int(w0 * 0.55), int(h0 * 0.975))), (int(w0 * 0.6), int(h0 * 0.95), w0, h0))
    cut = remove(src, session=session)
    alpha = cut.getchannel("A").point(lambda v: 255 if v > 110 else 0).filter(ImageFilter.GaussianBlur(0.8))
    rgb = comic(cut)
    box = alpha.point(lambda v: 255 if v > 24 else 0).getbbox()
    if box:
        rgb, alpha = rgb.crop(box), alpha.crop(box)
    if flip:
        rgb, alpha = rgb.transpose(Image.FLIP_LEFT_RIGHT), alpha.transpose(Image.FLIP_LEFT_RIGHT)
    w = round(rgb.width * height / rgb.height)
    rgb, alpha = rgb.resize((w, height), Image.LANCZOS), alpha.resize((w, height), Image.LANCZOS)
    pad = 8  # Platz für die Tuschekontur
    canvas = Image.new("RGBA", (w + 2 * pad, height + 2 * pad), (0, 0, 0, 0))
    mask = Image.new("L", canvas.size, 0)
    mask.paste(alpha, (pad, pad))
    ink = mask.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(0.6))
    canvas.paste(Image.new("RGBA", canvas.size, (18, 10, 6, 255)), (0, 0), ink)
    canvas.alpha_composite(Image.merge("RGBA", (*rgb.split(), alpha)), (pad, pad))
    canvas.save(out, "WEBP", quality=90, method=6)




def make_head(full, out):
    im = Image.open(full).convert("RGBA")
    a = np.array(im.getchannel("A")) > 40
    top = int(np.argmax(a.any(1)))
    band = a[top + 10: top + int(im.height * 0.12)]
    cols = np.where(band.any(0))[0]
    cx = int((cols.min() + cols.max()) // 2)
    s = int(im.height * 0.27)
    c = im.crop((cx - s // 2, top - 6, cx + s // 2, top - 6 + s)).resize((160, 160), Image.LANCZOS)
    m = Image.new("L", (160, 160), 0)
    ImageDraw.Draw(m).ellipse((0, 0, 159, 159), fill=255)
    outimg = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    outimg.paste(c, (0, 0), Image.composite(c.getchannel("A"), Image.new("L", (160, 160), 0), m))
    outimg.save(out, "WEBP", quality=88)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", required=True)
    ap.add_argument("--ids", default=",".join(HEROES))
    ap.add_argument("--seeds", default="")
    args = ap.parse_args()
    cache = Path(args.cache)
    cache.mkdir(parents=True, exist_ok=True)
    ASSETS.mkdir(exist_ok=True)
    from rembg import new_session
    session = new_session()
    for hid in args.ids.split(","):
        h = HEROES[hid]
        seeds = [int(x) for x in args.seeds.split(",")] if args.seeds else [h["seed"]]
        for seed in seeds:
            raw = fetch(CHAR_STYLE.format(subject=h["subject"]), 768, 1024, seed, cache, hid)
            if not raw:
                print(hid, "fehlgeschlagen")
                continue
            suffix = "" if len(seeds) == 1 else f"_{seed}"
            full = ASSETS / f"hero_{hid}{suffix}.webp"
            cut_out(raw, full, 576, False, session)
            make_head(full, ASSETS / f"head_{hid}{suffix}.webp")
            print(hid, seed, "ok", flush=True)


if __name__ == "__main__":
    main()
