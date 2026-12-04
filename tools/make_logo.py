"""Draws the add-on's logo (media/logo.png): three gold loot sparkles on a dark rounded square, 400x400."""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else "media/logo.png"
SIZE, SS = 400, 4  # final size, and how much bigger it's drawn before scaling down (smooth edges)
W = SIZE * SS


def star(cx, cy, r, sharp=3.6, steps=40):
    """A four-pointed sparkle: sharp points at r, sides curving in toward the middle (more with `sharp`)."""
    pts = []
    for i in range(4 * steps):
        a = 2 * math.pi * i / (4 * steps)
        c, s = math.cos(a), math.sin(a)
        pts.append((cx + r * math.copysign(abs(c) ** sharp, c), cy + r * math.copysign(abs(s) ** sharp, s)))
    return pts


def layer(draw_fn):
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(im))
    return im


# (centre x, centre y, radius) as fractions of the logo
SPARKLES = [(0.44, 0.54, 0.34), (0.76, 0.26, 0.15), (0.24, 0.22, 0.09)]

# The dark square, lighter in the middle
mask = Image.new("L", (W, W), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, W - 1], radius=int(W * 0.18), fill=255)
back = Image.new("RGBA", (W, W), (16, 18, 34, 255))
glow_mid = layer(lambda d: d.ellipse([W * 0.08, W * 0.14, W * 0.84, W * 0.94], fill=(70, 52, 120, 255)))
back = Image.alpha_composite(back, glow_mid.filter(ImageFilter.GaussianBlur(W * 0.16)))

# Each sparkle: a wide soft glow, the gold star, and a pale core
for fx, fy, fr in SPARKLES:
    cx, cy, r = fx * W, fy * W, fr * W
    glow = layer(lambda d: d.polygon(star(cx, cy, r * 1.1, 2.2), fill=(255, 190, 60, 230)))
    back = Image.alpha_composite(back, glow.filter(ImageFilter.GaussianBlur(r * 0.2)))
    back = Image.alpha_composite(back, layer(lambda d: d.polygon(star(cx, cy, r, 2.6), fill=(255, 208, 74, 255))))
    core = layer(lambda d: d.polygon(star(cx, cy, r * 0.7, 3.2), fill=(255, 250, 222, 255)))
    back = Image.alpha_composite(back, core)

back.putalpha(ImageChops.multiply(back.getchannel("A"), mask))
os.makedirs(os.path.dirname(OUT) or ".", exist_ok=True)
back.resize((SIZE, SIZE), Image.LANCZOS).save(OUT)
print("wrote", OUT)
