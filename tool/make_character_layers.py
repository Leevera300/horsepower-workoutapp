"""Splits a character figure into the layers the app draws.

    python3 tool/make_character_layers.py <figure.png> <male|female>
    python3 tool/make_character_layers.py --icons

A figure is a 512x768 pixel-art PNG in the default outfit. Out come `base.png`
(plain clothes, bare hands) and one layer per wearable item, named by item id.
`--icons` recolours the item icons the same way, from the slot's icon.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ASSETS = Path(__file__).resolve().parent.parent / "assets/images"

# Ramps from the darkest to the lightest pixel of a garment.
RAMPS = {
    "plain": ["#2d3038", "#5a5f6b", "#8b919e", "#a9afbb"],
    "shirt_neon": ["#2a0a5e", "#7a22d8", "#2fd9f0", "#c8fcff"],
    "shorts_plain": ["#3a3e48", "#555a66", "#6f7583", "#8b919e"],
    "shorts_violet": ["#4a12a8", "#8330f0", "#b88aff", "#f2e8ff"],
    "shoes_gold": ["#6b4300", "#b97a06", "#ffc531", "#fff0b0"],
    "shoes_neon": ["#7a0a58", "#ff2d9b", "#35e4f5", "#d6fdff"],
    "gloves_power": ["#6d0c1c", "#c81e38", "#ffc531", "#fff0b0"],
    "belt_elite": ["#4a2a06", "#94580f", "#ffc531", "#fff0b0"],
    "skin": ["#c97b4a", "#e79a66", "#f7b27e", "#ffc798"],
    "frame_gold": ["#5a3a00", "#c98a10", "#ffcf4a", "#fff4c8"],
}


def rgb(h):
    return np.array([int(h[i : i + 2], 16) for i in (1, 3, 5)], float)


def lum(a):
    return a[..., :3].astype(float) @ [0.299, 0.587, 0.114]


def ramp(a, mask, name, low=None, high=None):
    """The masked pixels of [a] on the ramp [name], by brightness."""
    out = np.zeros_like(a)
    if not mask.any():
        return out
    l = lum(a)
    lo = np.percentile(l[mask], 3) if low is None else low
    hi = np.percentile(l[mask], 98) if high is None else high
    t = np.clip((l - lo) / max(hi - lo, 1), 0, 1) * 3
    stops = np.array([rgb(h) for h in RAMPS[name]])
    i = np.minimum(t.astype(int), 2)
    f = (t - i)[..., None]
    colour = stops[i] * (1 - f) + stops[i + 1] * f
    out[mask, :3] = colour[mask].astype(np.uint8)
    out[mask, 3] = a[mask, 3]
    return out


def garments(a):
    """One mask per slot, without the black outline."""
    h, w = a.shape[:2]
    y, x = np.mgrid[:h, :w]
    p = a[..., :3].astype(int)
    solid = a[..., 3] > 100
    outline = lum(a) < 22
    skin = (p[..., 0] - p[..., 2] > 45) & (p[..., 0] > 120)
    cloth = solid & ~outline & ~skin
    hands = (y > 428) & (y < 508) & ((x < 182) | (x > 330))
    waist = 460
    return {
        "gloves": cloth & hands,
        "shirt": cloth & ~hands & (y > 276) & (y < waist) & ~((x > 246) & (x < 272) & (y > 308) & (y < 448)),
        "shorts": cloth & ~hands & (y >= waist) & (y < 560),
        "shoes": cloth & (y > 622),
    }


def belt(a, shorts):
    """A lifting belt over the waistband."""
    out = np.zeros_like(a)
    ys, xs = np.nonzero(shorts)
    top = ys.min()
    left, right = xs[ys < top + 20].min(), xs[ys < top + 20].max()
    s = 5
    dark, mid, gold, light = (rgb(c) for c in RAMPS["belt_elite"])

    def box(x0, y0, x1, y1, c):
        out[y0:y1, x0:x1, :3] = c
        out[y0:y1, x0:x1, 3] = 255

    box(left - s, top - s, right + s, top + 5 * s, (0, 0, 0))
    box(left, top, right, top + 4 * s, mid)
    box(left, top + 3 * s, right, top + 4 * s, dark)
    cx = (left + right) // 2
    box(cx - 5 * s, top - s, cx + 5 * s, top + 5 * s, (0, 0, 0))
    box(cx - 4 * s, top, cx + 4 * s, top + 4 * s, gold)
    box(cx - 4 * s, top, cx + 4 * s, top + s, light)
    box(cx - 2 * s, top + s, cx + 2 * s, top + 3 * s, dark)
    return out


def figure(path, name):
    a = np.array(Image.open(path).convert("RGBA"))
    assert a.shape == (768, 512, 4), a.shape
    out = ASSETS / "character" / name
    out.mkdir(parents=True, exist_ok=True)
    g = garments(a)

    def original(slot):
        layer = np.zeros_like(a)
        layer[g[slot]] = a[g[slot]]
        return layer

    base = a.copy()
    for slot, r in {"shirt": "plain", "shorts": "shorts_plain", "shoes": "plain", "gloves": "skin"}.items():
        plain = ramp(a, g[slot], r)
        base[g[slot]] = plain[g[slot]]
    layers = {
        "base": base,
        "shirt_iron": original("shirt"),
        "shirt_neon": ramp(a, g["shirt"], "shirt_neon"),
        "shorts_black": original("shorts"),
        "shorts_violet": ramp(a, g["shorts"], "shorts_violet"),
        "shoes_gold": ramp(a, g["shoes"], "shoes_gold"),
        "shoes_neon": ramp(a, g["shoes"], "shoes_neon"),
        "gloves_power": ramp(a, g["gloves"], "gloves_power"),
        "belt_elite": belt(a, g["shorts"]),
    }
    for key, layer in layers.items():
        Image.fromarray(layer).save(out / f"{key}.png")


def icons():
    items = ASSETS / "items"

    def load(slot):
        return np.array(Image.open(items / f"{slot}.png").convert("RGBA"))

    def save(key, a):
        Image.fromarray(a).save(items / f"{key}.png")

    for key in ("shirt_iron", "shorts_black", "badge_founder", "frame_neon"):
        save(key, load(key.split("_")[0]))
    for key in ("shirt_neon", "shorts_violet", "shoes_gold", "shoes_neon", "gloves_power", "belt_elite", "frame_gold"):
        a = load(key.split("_")[0])
        mask = (a[..., 3] > 20) & (lum(a) >= 22)
        out = a.copy()
        out[mask] = ramp(a, mask, key)[mask]
        save(key, out)
    # The same tints that the stage lays over the gym.
    for key, top, bottom in (("bg_arena", "#ff2d6f", "#4a00b0"), ("bg_sunset", "#ff8a2d", "#b0004a")):
        a = load("background")
        t = np.linspace(0, 1, a.shape[0])[:, None, None]
        tint = rgb(top) * (1 - t) + rgb(bottom) * t
        alpha = 0.7 * (1 - t) + 0.4 * t
        a[..., :3] = (a[..., :3] * (1 - alpha) + tint * alpha).astype(np.uint8)
        save(key, a)


if __name__ == "__main__":
    icons() if sys.argv[1] == "--icons" else figure(sys.argv[1], sys.argv[2])
