"""Splits a character figure into the layers the app draws.

    python3 tool/make_character_layers.py <figure.png> <male|female> [swimwear]
    python3 tool/make_character_layers.py --icons

A figure is a 512x768 pixel-art PNG in the default outfit. Out come `base.png`
(the body in black swimwear, a key of SWIMWEAR), one layer per wearable item,
named by item id, and `under_<slot>.png`: the outline and plain parts that a
garment needs under it to hide the body.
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
    "gloves_power": ["#5a0a18", "#c81e38", "#ff4d63", "#ffc7cd"],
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


# The body under the clothes, on the art's own grid of large pixels:
# row: (first, last) column of the left half; the right half mirrors it.
CELL, LEFT, TOP = 5.69, 4.5, 3.2
TORSO = {
    53: 38, 54: 34, 55: 32, 56: 34, 57: 34, 58: 34, 59: 34, 60: 34, 61: 34, 62: 34,
    63: 34, 64: 34, 65: 34, 66: 34, 67: 35, 68: 35, 69: 35, 70: 35, 71: 35, 72: 35,
    73: 35, 74: 35, 75: 35, 76: 34, 77: 34, 78: 34, 79: 34, 80: 34, 81: 34, 82: 34,
    83: 34, 84: 34,
}  # fmt: skip
ARM = {
    55: (31, 33), 56: (30, 33), 57: (29, 33), 58: (28, 33), 59: (28, 32), 60: (28, 32),
    61: (27, 32), 62: (27, 31), 63: (26, 31), 64: (26, 31), 65: (26, 30), 66: (25, 30),
}  # fmt: skip
THIGH = {
    85: (33, 42), 86: (33, 42), 87: (33, 42), 88: (32, 41), 89: (32, 41), 90: (32, 41),
    91: (32, 40), 92: (32, 40), 93: (32, 39),
}  # fmt: skip
HAND = {
    75: (23, 27), 76: (23, 26), 77: (23, 26), 78: (23, 26), 79: (22, 26), 80: (21, 27),
    81: (21, 28), 82: (21, 28), 83: (21, 28), 84: (21, 28), 85: (21, 28), 86: (23, 27),
}  # fmt: skip
FINGERS = [(83, 26), (84, 25), (84, 26), (85, 23), (85, 24), (85, 27)]
FOOT = {
    106: (30, 34), 107: (30, 34), 108: (30, 34), 109: (30, 33), 110: (30, 33), 111: (29, 34),
    112: (28, 34), 113: (28, 35), 114: (27, 35), 115: (26, 35), 116: (25, 35), 117: (24, 35),
    118: (23, 35), 119: (23, 35), 120: (23, 34),
}  # fmt: skip
TOES = [(119, 25), (120, 25), (119, 27), (120, 27), (119, 29), (120, 29)]
SKIN, SHADE = "#ffc798", "#f69a62"
SUIT, SUIT_DARK, SUIT_LIGHT, TRIM = "#262932", "#171920", "#3b404d", "#6f7583"

# sleeve: last row of the sleeve. strap: outermost column of the shoulder strap.
# leg: last row of the leg. waist: two pieces instead of one.
SWIMWEAR = {
    "suit": {"sleeve": 0, "strap": 35, "leg": 90, "waist": False},
    "rashguard": {"sleeve": 62, "strap": 0, "leg": 91, "waist": True},
    "tank": {"sleeve": 0, "strap": 37, "leg": 87, "waist": True},
}


def body(a, swimwear):
    """The figure [a] with everything but the head and bare skin drawn anew."""
    look = SWIMWEAR[swimwear]
    ys = (TOP + (np.arange(135) + 0.5) * CELL).astype(int).clip(max=767)
    xs = (LEFT + (np.arange(89) + 0.5) * CELL).astype(int)
    old = a[np.ix_(ys, xs)]
    grid = np.zeros_like(old)

    def put(r, c, h):
        grid[r, c] = (*rgb(h), 255)

    def suit(r, c, side):
        # [c] counts from the left edge, whichever half it is.
        if r >= 85:
            on = r <= look["leg"]
        elif side == "arm":
            on = r <= look["sleeve"]
        elif look["sleeve"]:
            on = r >= 54
        else:
            neck = {53: 0, 54: 40, 55: 41, 56: 42}.get(r, 99)
            armhole = look["strap"] if r < 61 else look["strap"] - 1 if r < 63 else 0
            on = armhole <= c <= neck
        if not on:
            return None
        if side == "arm":
            return TRIM if r == look["sleeve"] else SUIT_LIGHT if c <= 29 else SUIT
        if look["waist"] and r in (78, 79):
            return SUIT_DARK if r == 78 else SUIT_LIGHT
        if r == look["leg"]:
            return TRIM
        edge = TORSO[r] if r in TORSO else THIGH[r][0]
        if swimwear == "suit" and c == edge + 2 and r > 62:
            return TRIM
        if swimwear == "tank" and r > 79 and c == edge + 1:
            return TRIM
        if c <= edge + 1 or (r >= 85 and c >= 41):
            return SUIT_DARK
        return SUIT

    def part(rows, mirror, side):
        for r, span in rows.items():
            first, last = span if isinstance(span, tuple) else (span, mirror // 2)
            for c in range(first, last + 1):
                shade = c == last if side != "torso" else c == first
                h = suit(r, c, side) or (SHADE if shade else SKIN)
                put(r, c, h)
                put(r, mirror - c, h)

    # Neck and forearms stay; the auto outline closes what the clothes hid.
    skin = (old[..., 0].astype(int) - old[..., 2] > 45) & (old[..., 0] > 120)
    keep = np.zeros(skin.shape, bool)
    keep[:48] = old[:48, :, 3] > 100
    keep[48, :30] = old[48, :30, 3] > 100
    keep[48:54, 41:48] = skin[48:54, 41:48]
    keep[66:76] = skin[66:76]
    keep[93:106] = old[93:106, :, 3] > 100
    grid[keep] = old[keep]
    part(TORSO, 88, "torso")
    part(ARM, 86, "arm")
    part(THIGH, 87, "leg")
    for rows, mirror, marks in ((HAND, 86, FINGERS), (FOOT, 86, TOES)):
        for r, (first, last) in rows.items():
            for c in range(first, last + 1):
                h = SHADE if c == last or (r, c) in marks or r in (76, 86, 106) else SKIN
                put(r, c, h)
                put(r, mirror - c, h)
    # Between arm and chest.
    for r in range(60, 67):
        put(r, 33, "#000000")
        put(r, 54, "#000000")
    solid = (grid[..., 3] > 0) & (lum(grid) > 22)
    near = np.zeros_like(solid)
    near[1:] |= solid[:-1]
    near[:-1] |= solid[1:]
    near[:, 1:] |= solid[:, :-1]
    near[:, :-1] |= solid[:, 1:]
    near &= grid[..., 3] == 0
    near[:48] = False
    grid[near] = (0, 0, 0, 255)

    y, x = np.mgrid[:768, :512]
    big = grid[((y - TOP) / CELL).astype(int).clip(0, 134), ((x - LEFT) / CELL).astype(int).clip(0, 88)]
    # Head and lower legs keep their own pixels.
    own = (y < 274) | ((y >= TOP + 94 * CELL) & (y < 604))
    big[own] = a[own]
    return big


def under(old, base):
    """What the clothes in [old] hide of [base], per slot."""
    y, x = np.mgrid[:768, :512]
    hands = (y > 424) & (y < 512) & ((x < 182) | (x > 330))
    hands &= ~((y > 497) & (x > 168) & (x < 342))  # the legs of the shorts
    areas = {
        "shirt": (y >= 276) & (y < 460) & ~hands,
        "shorts": (y >= 453) & (y < 540) & ~hands,
        "shoes": y >= 604,
        "gloves": hands,
    }
    for slot, area in areas.items():
        bare = area & (base[..., 3] > 0) & (lum(base) > 22) & (old[..., 3] == 0)
        assert bare.sum() < 10, f"{slot} leaves {bare.sum()} pixels of the body bare"
    return {f"under_{s}": np.where(m[..., None], old, 0).astype(np.uint8) for s, m in areas.items()}


def figure(path, name, swimwear="tank"):
    a = np.array(Image.open(path).convert("RGBA"))
    assert a.shape == (768, 512, 4), a.shape
    out = ASSETS / "character" / name
    out.mkdir(parents=True, exist_ok=True)
    g = garments(a)

    def original(slot):
        layer = np.zeros_like(a)
        layer[g[slot]] = a[g[slot]]
        return layer

    dressed = a.copy()
    for slot, r in {"shirt": "plain", "shorts": "shorts_plain", "shoes": "plain", "gloves": "skin"}.items():
        plain = ramp(a, g[slot], r)
        dressed[g[slot]] = plain[g[slot]]
    base = body(a, swimwear)
    layers = {
        "base": base,
        **under(dressed, base),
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
    icons() if sys.argv[1] == "--icons" else figure(*sys.argv[1:])
