#!/usr/bin/env python3
"""Ultimate ROM boot animation from the logo art (1080x2340).
part0 (once, ~2.3 s): black -> light rings out from the R and reveals the art, with a slight zoom.
part1 (loop): a light sweep runs across ULTIMATE / R, then the art breathes.
Usage: python3 make_bootanim.py logo.jpg outdir   -> outdir/bootanimation.zip + preview.mp4"""
import sys, os, math, zipfile, subprocess, shutil
import numpy as np
from PIL import Image, ImageFilter

src, out = sys.argv[1], sys.argv[2]
W, H, FPS = 1080, 2340, 30
CX, CY = 560, 1270                       # centre of the R
base = Image.open(src).convert("RGB").resize((W, H))
B = np.asarray(base).astype(np.float32)
glow = np.asarray(base.filter(ImageFilter.GaussianBlur(18))).astype(np.float32)
bigglow = np.asarray(base.filter(ImageFilter.GaussianBlur(45))).astype(np.float32)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
dist = np.hypot(xx - CX, yy - CY)
ease = lambda t: 1 - (1 - t) ** 3

def zoom(arr, z):
    if abs(z - 1) < 1e-3: return arr
    im = Image.fromarray(arr.clip(0, 255).astype(np.uint8))
    w, h = int(W * z), int(H * z)
    im = im.resize((w, h), Image.LANCZOS)
    l, t = (w - W) // 2 + int((CX - W / 2) * (z - 1)), (h - H) // 2 + int((CY - H / 2) * (z - 1))
    return np.asarray(im.crop((l, t, l + W, t + H))).astype(np.float32)

frames0, frames1 = [], []
N0 = 90
maxr = math.hypot(max(CX, W - CX), max(CY, H - CY)) + 200
for i in range(N0):
    t = i / (N0 - 1)
    r = ease(min(1, t / 0.75)) * maxr
    mask = np.clip((r - dist) / 220.0, 0, 1)[..., None]          # soft-edged reveal
    ring = np.exp(-((dist - r) / 40.0) ** 2)[..., None] * (1 - t) * 1.6  # bright ring at the edge
    img = B * mask + glow * ring * 0.9
    img *= 0.35 + 0.65 * ease(min(1, t / 0.4))
    frames0.append(zoom(img, 1.10 - 0.10 * ease(t)))

N1 = 90
for i in range(N1):
    t = i / N1
    # diagonal light sweep over the first 60% of the loop
    s = t / 0.55
    band = 0
    if s <= 1:
        pos = -800 + s * (W + H * 0.5 + 1600)
        band = np.exp(-((xx + yy * 0.5 - pos) / 160.0) ** 2)
    lum = B.mean(axis=2, keepdims=True) / 255.0
    sweep = (band[..., None] if s <= 1 else 0) * (0.35 + lum) * 230          # bright, wide light sweep
    pulse = 0.5 - 0.5 * math.cos(2 * math.pi * t)                           # 0 -> 1 -> 0 each loop
    halo = np.exp(-(dist / 650.0) ** 2)[..., None]                          # glow centred on the R
    breathe = 1 + 0.10 * pulse
    frames1.append(B * breathe + sweep + bigglow * halo * 0.9 * pulse + glow * 0.25 * pulse)

tmp = os.path.join(out, "frames"); shutil.rmtree(tmp, ignore_errors=True)
for part, fr in (("part0", frames0), ("part1", frames1)):
    os.makedirs(os.path.join(tmp, part))
    for n, f in enumerate(fr):
        Image.fromarray(f.clip(0, 255).astype(np.uint8)).save(os.path.join(tmp, part, f"{n:05d}.jpg"), quality=88)
open(os.path.join(tmp, "desc.txt"), "w").write(f"{W} {H} {FPS}\nc 1 0 part0\nc 0 0 part1\n")
z = os.path.join(out, "bootanimation.zip")
if os.path.exists(z): os.remove(z)
with zipfile.ZipFile(z, "w", zipfile.ZIP_STORED) as zf:              # must be stored, not compressed
    zf.write(os.path.join(tmp, "desc.txt"), "desc.txt")
    for part in ("part0", "part1"):
        for f in sorted(os.listdir(os.path.join(tmp, part))):
            zf.write(os.path.join(tmp, part, f), f"{part}/{f}")
# preview: intro once + loop twice, scaled down
lst = os.path.join(out, "list.txt")
with open(lst, "w") as fh:
    for f in sorted(os.listdir(os.path.join(tmp, "part0"))): fh.write(f"file '{tmp}/part0/{f}'\n")
    for _ in range(2):
        for f in sorted(os.listdir(os.path.join(tmp, "part1"))): fh.write(f"file '{tmp}/part1/{f}'\n")
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-r", str(FPS), "-f", "concat", "-safe", "0", "-i", lst,
                "-vf", "scale=540:1170", "-c:v", "libx264", "-preset", "veryfast", "-crf", "23", "-pix_fmt", "yuv420p",
                os.path.join(out, "preview.mp4")], check=True)
print("zip", os.path.getsize(z) // 1024, "KB;", len(frames0), "+", len(frames1), "frames")
