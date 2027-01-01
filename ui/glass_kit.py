# -*- coding: utf-8 -*-
"""
Liquid Glass UI kit for Prompt Vault (Broken-armor).
Tokens follow docs/开发文档.md §7.1 exactly.
Renders at 2x supersampling, uses real backdrop blur crops and per-side specular rims.
"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance

S = 2
W, H = 900, 1950
DW, DH = W * S, H * S

FONT_DIR = r"C:\Windows\Fonts"
FONTS = {
    "reg": FONT_DIR + r"\msyh.ttc",
    "bold": FONT_DIR + r"\msyhbd.ttc",
    "mono": FONT_DIR + r"\consola.ttf",
    "monob": FONT_DIR + r"\consolab.ttf",
    "latin": FONT_DIR + r"\segoeui.ttf",
    "latinb": FONT_DIR + r"\segoeuib.ttf",
    "kr": FONT_DIR + r"\malgunbd.ttf",
    "ar": FONT_DIR + r"\tahomabd.ttf",
}
_fcache = {}


def font(kind, size):
    key = (kind, int(round(size * S)))
    if key not in _fcache:
        _fcache[key] = ImageFont.truetype(FONTS[kind], key[1])
    return _fcache[key]


def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rgba(c, a=255):
    if c is None:
        return None
    if isinstance(c, str):
        c = hex2rgb(c)
    if len(c) == 4:
        return (int(c[0]), int(c[1]), int(c[2]), int(c[3]))
    if isinstance(a, float) and a <= 1.0:
        a = int(round(a * 255))
    return (int(c[0]), int(c[1]), int(c[2]), int(a))


def mix(c1, c2, t):
    a, b = hex2rgb(c1) if isinstance(c1, str) else c1[:3], hex2rgb(c2) if isinstance(c2, str) else c2[:3]
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


# §7.1 tokens (verbatim hex values) + tuned glass fill alphas
DARK = {
    "isDark": True,
    "bg": "#08090C", "bgSoft": "#0F1116",
    "ink": "#F3F4F8", "inkSoft": "#C8CCD6", "dim": "#8D919B", "dim2": "#636773",
    "line": "#32363F",
    "mint": "#3DDC84", "mintDeep": "#1A7E50", "mintHi": "#98FFC0",
    "violet": "#8070FF", "amber": "#FFB254", "azure": "#589EFF",
    "rose": "#FF6E86", "teal": "#40CEC8",
    "tint": 16 / 255, "tintDock": 38 / 255,
    "borderA": 56 / 255, "shadowA": 0.46,
    "spec": 42 / 255, "specDock": 62 / 255,
    "cardSolid": "#13161E",
}

LIGHT = {
    "isDark": False,
    "bg": "#F2F4F8", "bgSoft": "#FCFDFF",
    "ink": "#111318", "inkSoft": "#30343C", "dim": "#6C717C", "dim2": "#969BA6",
    "line": "#D6DAE3",
    "mint": "#10A860", "mintDeep": "#0A7842", "mintHi": "#067844",
    "violet": "#604EE2", "amber": "#CE8014", "azure": "#2476E2",
    "rose": "#D63E58", "teal": "#149C98",
    "tint": 182 / 255, "tintDock": 214 / 255,
    "borderA": 232 / 255, "shadowA": 0.13,
    "spec": 150 / 255, "specDock": 160 / 255,
    "cardSolid": "#FFFFFF",
}


def make_backdrop(theme, seed=7):
    """Aurora mesh backdrop with flowing ribbons; glows make real glass refraction visible."""
    t = theme
    gw, gh = 450, 975
    yy, xx = np.mgrid[0:gh, 0:gw].astype(np.float32)
    u, v = xx / gw, yy / gh
    base_top = np.array(hex2rgb("#0B0E18" if t["isDark"] else "#EEF2F8"), dtype=np.float32)
    base_bot = np.array(hex2rgb("#090A11" if t["isDark"] else "#F4F5FA"), dtype=np.float32)
    img = base_top[None, None, :] * (1 - v[..., None]) + base_bot[None, None, :] * v[..., None]

    if t["isDark"]:
        blobs = [
            (0.86, 0.11, 0.36, 0.24, (24, 196, 118), 0.62),   # mint top-right
            (0.12, 0.25, 0.34, 0.22, (112, 82, 255), 0.58),   # violet upper-left
            (0.45, 0.46, 0.46, 0.20, (34, 128, 255), 0.34),   # azure mid band
            (0.90, 0.74, 0.36, 0.25, (18, 186, 164), 0.48),   # teal lower-right
            (0.06, 0.86, 0.34, 0.20, (255, 132, 82), 0.26),   # warm amber bottom-left
            (0.52, 0.95, 0.40, 0.18, (96, 72, 230), 0.36),    # violet bottom center
        ]
        strength = 1.0
    else:
        blobs = [
            (0.88, 0.10, 0.38, 0.25, (148, 242, 196), 0.95),
            (0.10, 0.24, 0.36, 0.24, (198, 188, 255), 0.95),
            (0.48, 0.48, 0.46, 0.22, (168, 218, 255), 0.75),
            (0.92, 0.76, 0.36, 0.26, (164, 244, 216), 0.85),
            (0.06, 0.88, 0.36, 0.22, (255, 214, 176), 0.70),
            (0.50, 0.96, 0.42, 0.18, (210, 200, 255), 0.75),
        ]
        strength = 1.0

    for cx, cy, rx, ry, col, amp in blobs:
        g = np.exp(-(((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2) * 1.35) * amp * strength
        col_arr = np.array(col, dtype=np.float32)[None, None, :]
        if t["isDark"]:
            img = img + (col_arr - img * 0.35) * g[..., None] * 0.85
        else:
            img = img * (1 - g[..., None] * 0.42) + col_arr * (g[..., None] * 0.42)

    # Flowing diagonal aurora ribbons (soft light curves)
    ribbon1 = np.exp(-((v - (0.20 + 0.16 * np.sin(u * 3.1 + 0.4))) ** 2) / (2 * 0.035 ** 2))
    ribbon2 = np.exp(-((v - (0.66 - 0.12 * np.sin(u * 2.6 + 1.1))) ** 2) / (2 * 0.045 ** 2))
    rcol1 = np.array((64, 232, 158) if t["isDark"] else (170, 248, 210), dtype=np.float32)[None, None, :]
    rcol2 = np.array((120, 104, 255) if t["isDark"] else (206, 196, 255), dtype=np.float32)[None, None, :]
    img = img + (rcol1 - img) * ribbon1[..., None] * (0.20 if t["isDark"] else 0.28)
    img = img + (rcol2 - img) * ribbon2[..., None] * (0.16 if t["isDark"] else 0.25)

    img = np.clip(img, 0, 255).astype(np.uint8)
    bg = Image.fromarray(img, "RGB").resize((DW, DH), Image.Resampling.BICUBIC)

    # Subtle film grain to prevent banding (2x2 logical px grain)
    rng = np.random.default_rng(seed)
    noise = rng.normal(0, 1.6 if t["isDark"] else 1.1, (H, W, 1)).repeat(3, axis=2)
    arr = np.asarray(bg.resize((W, H), Image.Resampling.BILINEAR), dtype=np.float32) + noise
    bg_small = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").resize((DW, DH), Image.Resampling.NEAREST)
    return bg_small.convert("RGBA")


def rrect_mask(w, h, r):
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle((0, 0, w - 1, h - 1), radius=int(round(r)), fill=255)
    return m



def _octocat_points():
    segs = [
        ((8, 0.6), (3.85, 0.6), (0.6, 3.85), (0.6, 8.0)),
        ((0.6, 8.0), (0.6, 11.1), (2.36, 13.74), (4.85, 14.54)),
        ((4.85, 14.54), (5.2, 14.6), (5.35, 14.38), (5.35, 14.18)),
        ((5.35, 14.18), (5.35, 13.98), (5.34, 13.36), (5.34, 12.82)),
        ((5.34, 12.82), (3.38, 13.18), (2.84, 12.3), (2.68, 11.86)),
        ((2.68, 11.86), (2.58, 11.6), (2.22, 10.9), (1.88, 10.72)),
        ((1.88, 10.72), (1.62, 10.58), (1.26, 10.2), (1.86, 10.19)),
        ((1.86, 10.19), (2.42, 10.18), (2.86, 10.73), (3.0, 10.95)),
        ((3.0, 10.95), (3.68, 12.1), (4.76, 11.82), (5.2, 11.64)),
        ((5.2, 11.64), (5.27, 11.12), (5.48, 10.76), (5.72, 10.56)),
        ((5.72, 10.56), (3.94, 10.36), (2.16, 9.68), (2.16, 6.7)),
        ((2.16, 6.7), (2.16, 5.88), (2.46, 5.17), (2.95, 4.62)),
        ((2.95, 4.62), (2.87, 4.42), (2.6, 3.63), (3.02, 2.68)),
        ((3.02, 2.68), (3.02, 2.68), (3.64, 2.49), (5.1, 3.38)),
        ((5.1, 3.38), (5.7, 3.21), (6.34, 3.12), (7.0, 3.12)),
        ((7.0, 3.12), (7.66, 3.12), (8.3, 3.21), (8.9, 3.38)),
        ((8.9, 3.38), (10.36, 2.48), (10.98, 2.68), (10.98, 2.68)),
        ((10.98, 2.68), (11.4, 3.63), (11.13, 4.42), (11.05, 4.62)),
        ((11.05, 4.62), (11.54, 5.17), (11.84, 5.88), (11.84, 6.7)),
        ((11.84, 6.7), (11.84, 9.68), (10.05, 10.36), (8.28, 10.56)),
        ((8.28, 10.56), (8.58, 10.81), (8.82, 11.3), (8.82, 12.0)),
        ((8.82, 12.0), (8.82, 12.98), (8.81, 13.8), (8.81, 14.05)),
        ((8.81, 14.05), (8.81, 14.25), (8.96, 14.47), (9.31, 14.4)),
        ((9.31, 14.4), (11.81, 13.59), (13.4, 11.07), (13.4, 8.0)),
        ((13.4, 8.0), (13.4, 3.85), (12.15, 0.6), (8, 0.6)),
    ]
    # fix first segment control points to circle approx
    segs[0] = ((8.0, 0.6), (3.75, 0.6), (0.6, 3.75), (0.6, 8.0))
    segs[-1] = ((13.4, 8.0), (13.4, 3.75), (12.25, 0.6), (8.0, 0.6))
    out = []
    for p0, p1, p2, p3 in segs:
        for i in range(8):
            t = i / 8.0
            x = (1-t)**3*p0[0] + 3*(1-t)**2*t*p1[0] + 3*(1-t)*t*t*p2[0] + t**3*p3[0]
            y = (1-t)**3*p0[1] + 3*(1-t)**2*t*p1[1] + 3*(1-t)*t*t*p2[1] + t**3*p3[1]
            out.append((x, y))
    return out

class Canvas:
    def __init__(self, bg):
        self.img = bg.copy()
        self.t = DARK

    def set_theme(self, t):
        self.t = t

    def _comp(self, x0, y0, patch):
        self.img.alpha_composite(patch, (int(round(x0)), int(round(y0))))

    def rrect(self, box, r, fill=None, outline=None, width=1):
        x0, y0, x1, y1 = [int(round(v * S)) for v in box]
        if x1 <= x0 or y1 <= y0:
            return
        r = max(0, min(int(round(r * S)), (x1 - x0) // 2, (y1 - y0) // 2))
        w, h = x1 - x0, y1 - y0
        patch = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(patch)
        f = rgba(fill) if fill else None
        o = rgba(outline) if outline else None
        d.rounded_rectangle((0, 0, w - 1, h - 1), radius=r, fill=f, outline=o, width=max(1, int(round(width * S))))
        self._comp(x0, y0, patch)

    def rect(self, box, fill):
        x0, y0, x1, y1 = [int(round(v * S)) for v in box]
        if x1 <= x0 or y1 <= y0:
            return
        patch = Image.new("RGBA", (x1 - x0, y1 - y0), rgba(fill))
        self._comp(x0, y0, patch)

    def ellipse(self, box, fill=None, outline=None, width=1):
        x0, y0, x1, y1 = [int(round(v * S)) for v in box]
        if x1 <= x0 or y1 <= y0:
            return
        patch = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
        d = ImageDraw.Draw(patch)
        d.ellipse((0, 0, x1 - x0 - 1, y1 - y0 - 1), fill=rgba(fill) if fill else None,
                  outline=rgba(outline) if outline else None, width=max(1, int(round(width * S))))
        self._comp(x0, y0, patch)

    def circle(self, cx, cy, r, fill=None, outline=None, width=1):
        self.ellipse((cx - r, cy - r, cx + r, cy + r), fill, outline, width)

    def line(self, pts, color, width=2):
        p = [(float(x) * S, float(y) * S) for x, y in pts]
        xs = [q[0] for q in p]; ys = [q[1] for q in p]
        pad = int(width * S * 2) + 8
        x0, y0 = int(min(xs)) - pad, int(min(ys)) - pad
        x1, y1 = int(max(xs)) + pad, int(max(ys)) + pad
        patch = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
        d = ImageDraw.Draw(patch)
        lp = [(x - x0, y - y0) for x, y in p]
        wpx = max(1, int(round(width * S)))
        col = rgba(color)
        d.line(lp, fill=col, width=wpx, joint="curve")
        r = wpx / 2.0
        for px, py in lp:
            d.ellipse((px - r, py - r, px + r, py + r), fill=col)
        self._comp(x0, y0, patch)

    def poly(self, pts, fill):
        p = [(float(x) * S, float(y) * S) for x, y in pts]
        xs = [q[0] for q in p]; ys = [q[1] for q in p]
        pad = 4
        x0, y0 = int(min(xs)) - pad, int(min(ys)) - pad
        x1, y1 = int(max(xs)) + pad, int(max(ys)) + pad
        patch = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
        d = ImageDraw.Draw(patch)
        d.polygon([(x - x0, y - y0) for x, y in p], fill=rgba(fill))
        self._comp(x0, y0, patch)

    def arc(self, cx, cy, r, a0, a1, color, width=2):
        pad = int(width * S * 2) + 8
        R = r * S
        x0, y0 = int(cx * S - R) - pad, int(cy * S - R) - pad
        sz = int(2 * R) + 2 * pad
        patch = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
        d = ImageDraw.Draw(patch)
        c = sz / 2.0
        wpx = max(1, int(round(width * S)))
        d.arc((c - R, c - R, c + R, c + R), a0, a1, fill=rgba(color), width=wpx)
        # round caps
        for ang in (a0, a1):
            rad = math.radians(ang)
            px = c + R * math.cos(rad); py = c + R * math.sin(rad)
            rr = wpx / 2.0
            d.ellipse((px - rr, py - rr, px + rr, py + rr), fill=rgba(color))
        self._comp(x0, y0, patch)

    def shadow_clean(self, box, r, alpha, blur=22, dy=12):
        x0, y0, x1, y1 = box
        pad = int(blur * 2.5 + abs(dy) + 12)
        bx0 = int(round(x0 * S)); by0 = int(round(y0 * S))
        bw = int(round((x1 - x0) * S)); bh = int(round((y1 - y0) * S))
        pad_px = pad * S
        pw, ph = bw + 2 * pad_px, bh + 2 * pad_px
        mask = Image.new("L", (pw, ph), 0)
        md = ImageDraw.Draw(mask)
        top = pad_px + int(round(dy * S))
        md.rounded_rectangle((pad_px, top, pad_px + bw - 1, top + bh - 1), radius=int(r * S), fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(blur * S))
        marr = (np.asarray(mask, dtype=np.float32) * alpha).clip(0, 255).astype(np.uint8)
        patch = Image.new("RGBA", (pw, ph), (0, 0, 0, 255))
        patch.putalpha(Image.fromarray(marr, "L"))
        self._comp(bx0 - pad_px, by0 - pad_px, patch)

    def glass(self, box, r=26, tint=None, border_alpha=None, spec_alpha=None,
              sigma=14, shadow=True, glow=None, specular=True, blur_boost=True):
        t = self.t
        x0, y0, x1, y1 = box
        if shadow:
            self.shadow_clean(box, r, t["shadowA"], blur=22, dy=12)
            self.shadow_clean(box, r, t["shadowA"] * 0.55, blur=5, dy=2)
        if glow is not None:
            gc, ga = glow
            self.shadow_clean(box, r, ga, blur=30, dy=4)  # soft dark base
            # colored glow
            pad = 70
            bw = int(round((x1 - x0) * S)); bh = int(round((y1 - y0) * S))
            pp = pad * S
            m = Image.new("L", (bw + 2 * pp, bh + 2 * pp), 0)
            md = ImageDraw.Draw(m)
            md.rounded_rectangle((pp, pp + int(6 * S), pp + bw - 1, pp + bh - 1 + int(6 * S)), radius=int(r * S), fill=255)
            m = m.filter(ImageFilter.GaussianBlur(24 * S))
            arr = (np.asarray(m, dtype=np.float32) * ga).clip(0, 255).astype(np.uint8)
            cp = Image.new("RGBA", m.size, hex2rgb(gc) + (0,))
            cp.putalpha(Image.fromarray(arr, "L"))
            self._comp(x0 * S - pp, y0 * S - pp, cp)

        X0, Y0, X1, Y1 = [int(round(v * S)) for v in box]
        w, h = X1 - X0, Y1 - Y0
        rad = int(round(r * S))

        # 1. real backdrop blur crop
        crop = self.img.crop((X0, Y0, X1, Y1))
        if sigma > 0:
            crop = crop.filter(ImageFilter.GaussianBlur(sigma * S))
        if blur_boost:
            crop = ImageEnhance.Color(crop).enhance(1.22)
            crop = ImageEnhance.Brightness(crop).enhance(1.08 if t["isDark"] else 1.0)
        mask = rrect_mask(w, h, rad)
        base = self.img.crop((X0, Y0, X1, Y1))
        base.paste(crop, (0, 0), mask)

        # 2. tint + vertical specular gradient via numpy
        tint_a = t["tint"] if tint is None else tint
        spec_a = t["spec"] if spec_alpha is None else spec_alpha
        arr = np.asarray(base, dtype=np.float32).copy()
        white = np.array([255, 255, 255], dtype=np.float32)
        yy = np.linspace(0, 1, h, dtype=np.float32)[:, None]
        # v^2 decay to 0 at 62% height
        fall = np.clip(1.0 - yy / 0.62, 0, 1) ** 2
        # subtle bottom inner sheen
        bottom_sheen = np.clip((yy - 0.86) / 0.14, 0, 1) ** 2 * 0.035
        if t["isDark"]:
            eff = (tint_a + spec_a * fall * 0.55 + bottom_sheen)[..., None] if fall.ndim == 2 else None
        else:
            # light: tint base white alpha, extra top highlight up to +0.16
            extra_top = np.clip(1.0 - yy / 0.30, 0, 1) ** 1.5 * 0.16 if specular else np.zeros_like(yy)
            eff = (tint_a + extra_top + bottom_sheen * 0.4)[..., None]
        # blend RGB toward white by eff alpha
        rgb_new = arr[:, :, :3] * (1 - eff) + white[None, None, :] * eff
        arr[:, :, :3] = np.clip(rgb_new, 0, 255)
        # only composite inside rounded mask (outside stays untouched background)
        mask_f = (np.asarray(mask, dtype=np.float32) / 255.0)[:, :, None]
        arr[:, :, 3:4] = 255.0 * mask_f
        self._comp(X0, Y0, Image.fromarray(np.ascontiguousarray(arr.astype(np.uint8)), "RGBA"))

        # 3. per-side specular rim: bright top edge, softer sides, faint bottom
        ba = t["borderA"] if border_alpha is None else border_alpha
        rim_1d = np.clip(ba * (0.48 + 0.72 * (np.clip(1.0 - np.linspace(0, 1, h, dtype=np.float32) / 0.62, 0, 1) ** 2)), 0, 0.95)
        inner_s = max(1, int(round(1.6 * S)))
        outer = rrect_mask(w, h, rad)
        inner = Image.new("L", (w, h), 0)
        idr = ImageDraw.Draw(inner)
        idr.rounded_rectangle((inner_s, inner_s, w - 1 - inner_s, h - 1 - inner_s),
                              radius=max(0, rad - inner_s), fill=255)
        ring = np.asarray(outer, dtype=np.float32) - np.asarray(inner, dtype=np.float32)
        ra = (ring * rim_1d[:, None]).clip(0, 255).astype(np.uint8)
        rp = Image.new("RGBA", (w, h), (255, 255, 255, 255))
        rp.putalpha(Image.fromarray(ra, "L"))
        self._comp(X0, Y0, rp)

    def grad_fill(self, box, r, c1, c2, angle="diag", outline=None, outline_w=1):
        x0, y0, x1, y1 = [int(round(v * S)) for v in box]
        w, h = x1 - x0, y1 - y0
        if w <= 0 or h <= 0:
            return
        a, b = np.array(hex2rgb(c1), dtype=np.float32), np.array(hex2rgb(c2), dtype=np.float32)
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        if angle == "h":
            t = xx / max(1, w - 1)
        elif angle == "v":
            t = yy / max(1, h - 1)
        else:
            t = (xx / max(1, w - 1) * 0.55 + yy / max(1, h - 1) * 0.45)
        rgb = (a[None, None, :] * (1 - t[..., None]) + b[None, None, :] * t[..., None]).clip(0, 255).astype(np.uint8)
        m = rrect_mask(w, h, int(r * S))
        patch = Image.fromarray(rgb, "RGB").convert("RGBA")
        patch.putalpha(m)
        # inner top sheen
        yy1 = np.linspace(0, 1, h, dtype=np.float32)[:, None]
        sh = (np.clip(1 - yy1 / 0.45, 0, 1) ** 2 * 0.26) * np.asarray(m, dtype=np.float32) / 255.0
        sp = Image.new("RGBA", (w, h), (255, 255, 255, 255))
        sp.putalpha(Image.fromarray((sh * 255).clip(0, 255).astype(np.uint8), "L"))
        patch.alpha_composite(sp)
        self._comp(x0, y0, patch)
        if outline:
            self.rrect(box, r, outline=outline, width=outline_w)

    def dim_overlay(self, alpha=0.4, y0=0, y1=H):
        self.rect((0, y0, W, y1), (0, 0, 0, int(round(alpha * 255))))

    def blur_all(self, sigma=14, darken=0.35):
        self.img = self.img.filter(ImageFilter.GaussianBlur(sigma * S))
        if darken > 0:
            self.dim_overlay(darken)

    # ---------------- text ----------------
    def text(self, x, y, s, size=24, color=None, kind="reg", align="left", valign="top"):
        if not s:
            return 0
        f = font(kind, size)
        bbox = f.getbbox(s)
        tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
        col = rgba(color if color else self.t["ink"])
        pad = int(4 * S)
        patch = Image.new("RGBA", (tw + pad * 2, th + pad * 2), (0, 0, 0, 0))
        d = ImageDraw.Draw(patch)
        d.text((pad - bbox[0], pad - bbox[1]), s, font=f, fill=col)
        # position ink box
        if align == "left":
            px = x * S - pad
        elif align == "center":
            px = x * S - tw / 2.0 - pad
        else:
            px = x * S - tw - pad
        if valign == "top":
            py = y * S - pad
        elif valign == "middle":
            py = y * S - th / 2.0 - pad
        else:  # bottom
            py = y * S - th - pad
        self._comp(px, py, patch)
        return tw / S

    def tracked_text(self, x, y, s, size=18, color=None, kind="latinb", tracking=2.5):
        f = font(kind, size)
        col = rgba(color if color else self.t["dim"])
        cx = x * S
        # draw on local strip
        tw = sum(f.getlength(ch) for ch in s) + tracking * S * max(0, len(s) - 1)
        patch = Image.new("RGBA", (int(tw) + 16 * S, int(size * S * 2.2)), (0, 0, 0, 0))
        d = ImageDraw.Draw(patch)
        pen = 8 * S
        top_ink = min(f.getbbox(ch)[1] for ch in s if ch.strip())
        for ch in s:
            d.text((pen, 8 * S - top_ink), ch, font=f, fill=col)
            pen += f.getlength(ch) + tracking * S
        self._comp(x * S - 8 * S, y * S, patch)
        return tw / S

    def rich(self, x, y, segs, size=23, valign="top"):
        """segs: list of (text, color) or (text, color, kind). Baseline-aligned runs."""
        f0 = font("reg", size)
        # compute common baseline from first seg font
        yb = y + size * 1.05
        cx = x
        # measure total width
        widths = []
        for seg in segs:
            s, c = seg[0], seg[1]
            k = seg[2] if len(seg) > 2 else "reg"
            f = font(k, size)
            widths.append(f.getlength(s) / S)
        total_w = sum(widths)
        start_x = x
        if valign == "center":
            pass
        if isinstance(valign, str) and valign.startswith("align:"):
            pass
        for (seg, w) in zip(segs, widths):
            s, c = seg[0], seg[1]
            k = seg[2] if len(seg) > 2 else "reg"
            self.text_baseline(cx, yb, s, size, c, k)
            cx += w
        return total_w

    def text_baseline(self, x, yb, s, size, color, kind="reg"):
        f = font(kind, size)
        bbox = f.getbbox(s)
        # baseline in default la coords is roughly ascent; compute via anchor='ls'
        tw = f.getlength(s)
        pad = int(8 * S)
        patch = Image.new("RGBA", (int(tw) + pad * 2, int(size * S * 2.4)), (0, 0, 0, 0))
        d = ImageDraw.Draw(patch)
        base_y = size * S * 1.75
        d.text((pad, base_y), s, font=f, fill=rgba(color), anchor="ls")
        self._comp(x * S - pad, yb * S - base_y, patch)

    def text_width(self, s, size=24, kind="reg"):
        return font(kind, size).getlength(s) / S

    def wrap(self, text, max_w, size=23, kind="reg", max_lines=2):
        # tokenize into latin words / single CJK / spaces
        tokens = []
        buf = ""
        for ch in text:
            if ord(ch) < 128 and ch != " ":
                buf += ch
            else:
                if buf:
                    tokens.append(buf)
                    buf = ""
                tokens.append(ch)
        if buf:
            tokens.append(buf)
        lines, cur = [], ""
        for tok in tokens:
            cand = cur + tok
            if self.text_width(cand.strip() if not cur else cand, size, kind) <= max_w or not cur:
                cur = cand
            else:
                lines.append(cur.rstrip())
                cur = tok.lstrip()
                if len(lines) == max_lines:
                    break
        if cur and len(lines) < max_lines:
            lines.append(cur.rstrip())
        # if leftover tokens exist, add ellipsis
        consumed = "".join(lines).replace(" ", "")
        orig = text.replace(" ", "")
        if len(consumed) < len(orig) and lines:
            while lines[-1] and self.text_width(lines[-1] + "…", size, kind) > max_w:
                lines[-1] = lines[-1][:-1]
            lines[-1] = lines[-1] + "…"
        return lines[:max_lines]

    # ---------------- composite widgets ----------------
    def hairline(self, x0, y, x1, alpha=None):
        t = self.t
        if t["isDark"]:
            col = (255, 255, 255, int((alpha if alpha is not None else 0.08) * 255))
        else:
            col = rgba(t["line"], int((alpha if alpha is not None else 0.85) * 255))
        self.rect((x0, y, x1, y + 1.2), col)

    def divider_v(self, x, y0, y1, alpha=0.09):
        t = self.t
        col = (255, 255, 255, int(alpha * 255)) if t["isDark"] else rgba(t["line"], int(alpha * 3.5 * 255))
        self.rect((x, y0, x + 1.2, y1), col)

    def pill(self, x, y, h, label, bg=None, fg=None, size=20, kind="reg", border=None, dot=None, pad_x=None, icon=None):
        kind = kind or "reg"
        lw = self.text_width(label, size, kind)
        px = pad_x if pad_x is not None else (18 if size >= 21 else 14)
        extra = 0
        if dot:
            extra += 18
        if icon:
            extra += size + 10
        w = lw + px * 2 + extra
        self.rrect((x, y, x + w, y + h), h / 2, fill=bg, outline=border, width=1)
        tx = x + px
        cy = y + h / 2
        if dot:
            self.circle(tx + 4, cy, 4.5, fill=dot)
            tx += 17
        if icon:
            self.icon(icon, tx + size / 2, cy, size, fg, width=1.9)
            tx += size + 9
        self.text(tx, cy, label, size, fg, kind, valign="middle")
        return w

    def switch(self, x_right, cy, on=True):
        w, h = 52, 31
        x0, y0 = x_right - w, cy - h / 2
        t = self.t
        track = t["mint"] if on else (rgba("#FFFFFF", 52) if t["isDark"] else rgba("#787880", 62))
        self.rrect((x0, y0, x0 + w, y0 + h), h / 2, fill=track)
        kx = (x0 + w - h / 2) if on else (x0 + h / 2)
        self.shadow_clean((kx - h / 2 + 3, cy - h / 2 + 3, kx + h / 2 - 3, cy + h / 2 - 3), h / 2, 0.26, blur=3, dy=1.5)
        self.circle(kx, cy, h / 2 - 2.4, fill="#FFFFFF")

    def segmented(self, box, items, active_idx, count_labels=False):
        x0, y0, x1, y1 = box
        t = self.t
        r = (y1 - y0) / 2
        self.rrect(box, r, fill=rgba("#FFFFFF", 14) if t["isDark"] else rgba("#787880", 22),
                   outline=rgba("#FFFFFF", 30) if t["isDark"] else rgba("#FFFFFF", 160), width=1)
        n = len(items)
        pad = 5
        sw = (x1 - x0 - pad * 2) / n
        for i, label in enumerate(items):
            sx0 = x0 + pad + i * sw
            if i == active_idx:
                # active capsule shadow
                self.shadow_clean((sx0, y0 + pad, sx0 + sw, y1 - pad), r - 4, 0.22 if t["isDark"] else 0.14, blur=8, dy=3)
                if t["isDark"]:
                    self.rrect((sx0, y0 + pad, sx0 + sw, y1 - pad), r - 4, fill=rgba("#F4F6FA", 242))
                    fg = "#0B0E14"
                else:
                    self.rrect((sx0, y0 + pad, sx0 + sw, y1 - pad), r - 4, fill="#FFFFFF")
                    fg = t["ink"]
            else:
                fg = t["dim"] if not t["isDark"] else "#A9AEBB"
            self.text(sx0 + sw / 2, (y0 + y1) / 2, label, 21 if n >= 4 else 22,
                      fg, "bold" if i == active_idx else "reg", align="center", valign="middle")

    def badge(self, x, y, size, c1, c2, label=None, ic=None, ic_color="#FFFFFF", r_ratio=0.28, kind="latinb"):
        r = size * r_ratio
        self.shadow_clean((x, y, x + size, y + size), r, 0.26, blur=8, dy=3)
        self.grad_fill((x, y, x + size, y + size), r, c1, c2)
        if label:
            self.text(x + size / 2, y + size / 2 + 1, label, size * 0.40, ic_color, kind, align="center", valign="middle")
        elif ic:
            self.icon(ic, x + size / 2, y + size / 2, size * 0.54, ic_color, width=2.2)

    # ---------------- icons ----------------
    def icon(self, name, cx, cy, size, color, width=2.2):
        s = size / 2.0
        w = width

        def L(pts, closed=False):
            pp = [(cx + px * s, cy + py * s) for px, py in pts]
            if closed:
                pp = pp + [pp[0]]
            self.line(pp, color, w)

        if name == "home":
            L([(-0.85, -0.08), (0, -0.85), (0.85, -0.08)])
            L([(-0.64, -0.30), (-0.64, 0.82), (0.64, 0.82), (0.64, -0.30)])
            L([(-0.20, 0.82), (-0.20, 0.24), (0.20, 0.24), (0.20, 0.82)])
        elif name == "news":
            self.rrect((cx - 0.78 * s, cy - 0.82 * s, cx + 0.78 * s, cy + 0.82 * s), 0.22 * s, outline=color, width=w)
            L([(-0.44, -0.36), (0.44, -0.36)])
            L([(-0.44, 0.02), (0.44, 0.02)])
            L([(-0.44, 0.40), (0.18, 0.40)])
        elif name == "star" or name == "star_fill":
            pts = []
            for i in range(10):
                ang = -math.pi / 2 + i * math.pi / 5
                rr = 0.92 if i % 2 == 0 else 0.42
                pts.append((math.cos(ang) * rr, math.sin(ang) * rr))
            if name == "star_fill":
                self.poly([(cx + px * s, cy + py * s) for px, py in pts], color)
            else:
                L(pts, closed=True)
        elif name == "bookmark":
            L([(-0.56, 0.82), (-0.56, -0.68), (-0.44, -0.82), (0.44, -0.82), (0.56, -0.68), (0.56, 0.82), (0, 0.38)], closed=True)
        elif name == "bookmark_fill":
            self.poly([(cx + px * s, cy + py * s) for px, py in
                       [(-0.58, -0.82), (0.58, -0.82), (0.58, 0.84), (0, 0.36), (-0.58, 0.84)]], color)
        elif name == "settings" or name == "sliders":
            for yy, knob in ((-0.56, -0.30), (0.0, 0.34), (0.56, -0.14)):
                L([(-0.86, yy), (knob - 0.16, yy)])
                L([(knob + 0.16, yy), (0.86, yy)])
                self.circle(cx + knob * s, cy + yy * s, 0.17 * s, fill=color)
        elif name == "search":
            self.circle(cx - 0.12 * s, cy - 0.12 * s, 0.58 * s, outline=color, width=w)
            L([(0.33, 0.33), (0.84, 0.84)])
        elif name == "chev_r":
            L([(-0.25, -0.55), (0.30, 0.0), (-0.25, 0.55)])
        elif name == "chev_l":
            L([(0.25, -0.55), (-0.30, 0.0), (0.25, 0.55)])
        elif name == "chev_d":
            L([(-0.5, -0.22), (0, 0.28), (0.5, -0.22)])
        elif name == "ext":
            L([(-0.56, 0.56), (0.56, -0.56)])
            L([(-0.14, -0.56), (0.56, -0.56), (0.56, 0.14)])
        elif name == "x":
            L([(-0.52, -0.52), (0.52, 0.52)])
            L([(-0.52, 0.52), (0.52, -0.52)])
        elif name == "check":
            L([(-0.58, 0.04), (-0.14, 0.48), (0.62, -0.44)])
        elif name == "plus":
            L([(0, -0.6), (0, 0.6)])
            L([(-0.6, 0), (0.6, 0)])
        elif name == "refresh":
            self.arc(cx, cy, 0.68 * s, 38, 322, color, width=w)
            th = math.radians(322)
            px, py = cx + 0.68 * s * math.cos(th), cy + 0.68 * s * math.sin(th)
            # tangent for increasing angle is (-sin, cos)
            tx, ty = -math.sin(th), math.cos(th)
            tipx, tipy = px + 0.34 * s * tx, py + 0.34 * s * ty
            nx, ny = -ty, tx
            w1 = (tipx + nx * 0.24 * s - tx * 0.28 * s, tipy + ny * 0.24 * s - ty * 0.28 * s)
            w2 = (tipx - nx * 0.24 * s - tx * 0.28 * s, tipy - ny * 0.24 * s - ty * 0.28 * s)
            self.line([w1, (tipx, tipy), w2], color, width=w)
        elif name == "plane":
            # sleek send/plane silhouette
            self.poly([(cx + px * s, cy + py * s) for px, py in
                       [(0.92, -0.80), (-0.88, -0.05), (-0.24, 0.20), (0.04, 0.88), (0.20, 0.28)]], color)
        elif name == "moon":
            # exact crescent: outer circle minus offset circle on high-res mask
            R = int(round(s * S * 1.4))
            side = 2 * R + 16
            m = Image.new("L", (side, side), 0)
            md = ImageDraw.Draw(m)
            cc = side / 2.0
            r_out = s * S * 0.80
            md.ellipse((cc - r_out, cc - r_out, cc + r_out, cc + r_out), fill=255)
            r_in = s * S * 0.68
            ox, oy = cc + s * S * 0.36, cc - s * S * 0.24
            md.ellipse((ox - r_in, oy - r_in, ox + r_in, oy + r_in), fill=0)
            # rotate slightly so tips point upper-left/lower-right like iOS moon
            m = m.rotate(-25, resample=Image.Resampling.BICUBIC)
            patch = Image.new("RGBA", (side, side), rgba(color))
            patch.putalpha(m)
            self._comp(cx * S - side / 2, cy * S - side / 2, patch)
        elif name == "github":
            # authentic Octocat silhouette from simplified cubic bezier path (viewBox 16)
            pts16 = _octocat_points()
            self.poly([(cx + (px - 8.0) / 8.0 * s, cy + (py - 8.0) / 8.0 * s) for px, py in pts16], color)
        elif name == "sparkle":
            pts = []
            for i in range(8):
                ang = -math.pi / 2 + i * math.pi / 4
                rr = 0.95 if i % 2 == 0 else 0.30
                pts.append((math.cos(ang) * rr, math.sin(ang) * rr))
            self.poly([(cx + px * s, cy + py * s) for px, py in pts], color)
            self.poly([(cx + px * s * 0.32 + 0.48 * s, cy + py * s * 0.32 - 0.56 * s) for px, py in pts], color)
        elif name == "copy":
            self.rrect((cx - 0.76 * s, cy - 0.36 * s, cx + 0.36 * s, cy + 0.80 * s), 0.2 * s, outline=color, width=w)
            self.rrect((cx - 0.34 * s, cy - 0.80 * s, cx + 0.78 * s, cy + 0.36 * s), 0.2 * s,
                       fill=self.t["cardSolid"] if self.t["isDark"] else "#FFFFFF", outline=color, width=w)
        elif name == "share":
            L([(-0.62, -0.05), (-0.62, 0.78), (0.62, 0.78), (0.62, -0.05)])
            L([(0, -0.88), (0, 0.36)])
            L([(-0.36, -0.52), (0, -0.88), (0.36, -0.52)])
        elif name == "pin":
            self.poly([(cx + px * s, cy + py * s) for px, py in
                       [(-0.42, -0.82), (0.42, -0.82), (0.32, -0.30), (0.66, 0.02), (-0.66, 0.02), (-0.32, -0.30)]], color)
            L([(0, 0.02), (0, 0.86)])
        elif name == "wifi":
            self.arc(cx, cy + 0.25 * s, 0.85 * s, 220, 320, color, width=w)
            self.arc(cx, cy + 0.25 * s, 0.52 * s, 225, 315, color, width=w)
            self.circle(cx, cy + 0.42 * s, 0.14 * s, fill=color)
        elif name == "bell":
            self.arc(cx, cy + 0.1 * s, 0.56 * s, 180, 360, color, width=w)
            L([(-0.56, 0.1), (-0.56, 0.48), (0.56, 0.48), (0.56, 0.1)])
            self.arc(cx, cy + 0.50 * s, 0.20 * s, 0, 180, color, width=w)
        elif name == "shield":
            L([(0, -0.86), (0.72, -0.56), (0.72, 0.08), (0.40, 0.56), (0, 0.86), (-0.40, 0.56), (-0.72, 0.08), (-0.72, -0.56)], closed=True)
        elif name == "moon":
            self.arc(cx, cy, 0.74 * s, 115, 35 + 360, color, width=w + 1)
            self.arc(cx + 0.36 * s, cy - 0.34 * s, 0.56 * s, 165, 315, color, width=w - 0.2)
        elif name == "sun_text":
            self.text(cx, cy, "Aa", size * 0.62, color, "bold", align="center", valign="middle")
        elif name == "text_h":
            L([(-0.5, -0.7), (0.5, -0.7)])
            L([(0, -0.7), (0, 0.7)])
            L([(-0.28, 0.7), (0.28, 0.7)])
        elif name == "line_h":
            for yy in (-0.58, 0.0, 0.58):
                L([(-0.8, yy), (0.8, yy)])
        elif name == "vibrate":
            self.rrect((cx - 0.38 * s, cy - 0.68 * s, cx + 0.38 * s, cy + 0.68 * s), 0.18 * s, outline=color, width=w)
            L([(-0.66, -0.36), (-0.66, 0.36)])
            L([(0.66, -0.36), (0.66, 0.36)])
        elif name == "tag":
            L([(-0.8, 0.1), (-0.8, -0.8), (0.1, -0.8), (0.8, 0.1), (-0.1, 0.8)], closed=True)
            self.circle(cx - 0.4 * s, cy - 0.4 * s, 0.12 * s, fill=color)
        elif name == "download":
            L([(0, -0.8), (0, 0.3)])
            L([(-0.38, -0.06), (0, 0.32), (0.38, -0.06)])
            L([(-0.76, 0.42), (-0.76, 0.8), (0.76, 0.8), (0.76, 0.42)])
        elif name == "eye":
            pts_top = []
            pts_bot = []
            for i in range(17):
                xx = -0.88 + 1.76 * i / 16
                pts_top.append((cx + xx * s, cy - math.sin(math.pi * i / 16) * 0.52 * s))
                pts_bot.append((cx + xx * s, cy + math.sin(math.pi * i / 16) * 0.52 * s))
            self.line(pts_top, color, w)
            self.line(pts_bot, color, w)
            self.circle(cx, cy, 0.22 * s, fill=color)
        elif name == "clock":
            self.circle(cx, cy, 0.80 * s, outline=color, width=w)
            L([(0, -0.44), (0, 0), (0.32, 0.18)])
        elif name == "branch":
            self.circle(cx - 0.46 * s, cy - 0.62 * s, 0.20 * s, outline=color, width=w * 0.85)
            self.circle(cx - 0.46 * s, cy + 0.62 * s, 0.20 * s, outline=color, width=w * 0.85)
            self.circle(cx + 0.52 * s, cy - 0.30 * s, 0.20 * s, outline=color, width=w * 0.85)
            L([(-0.46, -0.40), (-0.46, 0.40)])
            L([(0.52, -0.08), (0.50, 0.25), (0.15, 0.50), (-0.26, 0.52)])
        elif name == "sort":
            L([(-0.45, -0.75), (-0.45, 0.75)])
            L([(-0.75, 0.45), (-0.45, 0.78), (-0.15, 0.45)])
            L([(0.45, 0.75), (0.45, -0.75)])
            L([(0.15, -0.45), (0.45, -0.78), (0.75, -0.45)])
        elif name == "code":
            L([(-0.36, -0.44), (-0.80, 0), (-0.36, 0.44)])
            L([(0.36, -0.44), (0.80, 0), (0.36, 0.44)])
        elif name == "hash":
            L([(-0.32, -0.78), (-0.44, 0.78)])
            L([(0.36, -0.78), (0.24, 0.78)])
            L([(-0.78, -0.28), (0.72, -0.28)])
            L([(-0.82, 0.28), (0.68, 0.28)])
        elif name == "mic":
            self.rrect((cx - 0.28 * s, cy - 0.75 * s, cx + 0.28 * s, cy + 0.25 * s), 0.28 * s, outline=color, width=w)
            self.arc(cx, cy - 0.02 * s, 0.50 * s, 0, 180, color, width=w)
            L([(0, 0.48), (0, 0.78)])
            L([(-0.25, 0.78), (0.25, 0.78)])
        elif name == "shift":
            L([(-0.62, 0.08), (0, -0.56), (0.62, 0.08)])
            L([(0, -0.5), (0, 0.6)])
            L([(-0.52, 0.6), (0.52, 0.6)])
        elif name == "globe":
            self.circle(cx, cy, 0.80 * s, outline=color, width=w)
            self.ellipse((cx - 0.36 * s, cy - 0.80 * s, cx + 0.36 * s, cy + 0.80 * s), outline=color, width=w * 0.85)
            L([(-0.80, 0), (0.80, 0)])
            self.arc(cx, cy - 0.62 * s, 0.62 * s, 35, 145, color, width=w * 0.75)
            self.arc(cx, cy + 0.62 * s, 0.62 * s, 215, 325, color, width=w * 0.75)
        elif name == "chat":
            self.rrect((cx - 0.82 * s, cy - 0.74 * s, cx + 0.82 * s, cy + 0.34 * s), 0.34 * s, outline=color, width=w)
            self.poly([(cx + px * s, cy + py * s) for px, py in
                       [(-0.42, 0.30), (-0.52, 0.82), (0.02, 0.34)]], color)
            for dx in (-0.36, 0.0, 0.36):
                self.circle(cx + dx * s, cy - 0.20 * s, 0.10 * s, fill=color)
        elif name in ("backspace", "back"):
            L([(-0.30, -0.66), (0.80, -0.66), (0.80, 0.66), (-0.30, 0.66), (-0.88, 0), (-0.30, -0.66)])
            L([(-0.05, -0.28), (0.48, 0.28)])
            L([(0.48, -0.28), (-0.05, 0.28)])

    # ---------------- system chrome ----------------
    def status_bar(self):
        t = self.t
        c = t["ink"]
        self.text(62, 52, "9:41", 28, c, "latinb", valign="middle")
        # signal bars
        for i, hh in enumerate((10, 14, 18, 23)):
            bx = 742 + i * 10
            self.rrect((bx, 66 - hh, bx + 6, 66), 2, fill=c)
        # wifi
        wx = 796
        self.arc(wx, 62, 14, 225, 315, c, width=2.6)
        self.arc(wx, 62, 8, 228, 312, c, width=2.6)
        self.circle(wx, 64, 2.4, fill=c)
        # battery
        self.rrect((820, 44, 864, 66), 6, outline=rgba(c if isinstance(c, str) else "#FFFFFF", 150), width=1.6)
        self.rrect((824, 48, 854, 62), 3.5, fill=c)
        self.rrect((866, 50, 870, 60), 2, fill=rgba(c if isinstance(c, str) else "#FFFFFF", 120))

    def home_indicator(self, y=1928):
        t = self.t
        col = (255, 255, 255, 150) if t["isDark"] else (17, 19, 24, 110)
        self.rrect((320, y, 580, y + 10), 5, fill=col)

    def bottom_fade(self, top=1700, bottom=1950):
        t = self.t
        X0, Y0, X1, Y1 = 0, int(top * S), DW, int(bottom * S)
        crop = self.img.crop((X0, Y0, X1, Y1))
        arr = np.asarray(crop, dtype=np.float32)
        bg = np.array(hex2rgb(t["bg"]), dtype=np.float32)
        yy = np.linspace(0, 1, Y1 - Y0, dtype=np.float32)[:, None, None]
        a = (np.clip((yy - 0.06) / 0.62, 0, 1) ** 1.4 * (0.86 if t["isDark"] else 0.92))
        rgb_out = arr[:, :, :3] * (1 - a) + bg[None, None, :] * a
        rgba_out = np.concatenate([np.clip(rgb_out, 0, 255), arr[:, :, 3:4]], axis=2)
        self._comp(X0, Y0, Image.fromarray(np.ascontiguousarray(rgba_out.astype(np.uint8)), "RGBA"))

    def dock(self, active=0, show=True):
        """§3.4 hard spec: NAV (40,1806)-(724,1902), SearchOrb (748,1798)-(860,1910), 24px gap."""
        if not show:
            return
        t = self.t
        self.bottom_fade(1660, 1950)
        # Nav capsule
        nav = (40, 1806, 724, 1902)
        self.glass(nav, r=48, tint=t["tintDock"], spec_alpha=t["specDock"], sigma=22, shadow=True)
        labels = [("首页", "home"), ("新闻", "news"), ("收藏", "star"), ("设置", "settings")]
        sw = (724 - 40) / 4.0
        for i, (lab, ic) in enumerate(labels):
            cx = 40 + sw * (i + 0.5)
            cy = (1806 + 1902) / 2
            if i == active:
                # mint glowing pill
                px0, px1 = cx - 74, cx + 74
                self.rrect((px0, 1818, px1, 1890), 36,
                           fill=rgba(t["mint"], 42 if t["isDark"] else 34),
                           outline=rgba(t["mint"], 118 if t["isDark"] else 105), width=1.4)
                icol = t["mint"]
                self.icon(ic, cx, cy - 13, 27, icol, width=2.2)
                self.text(cx, cy + 20, lab, 18, icol, "bold", align="center", valign="middle")
            else:
                icol = "#9BA0AD" if t["isDark"] else "#6C717C"
                self.icon(ic, cx, cy - 13, 26, icol, width=2.0)
                self.text(cx, cy + 20, lab, 17, icol, "reg", align="center", valign="middle")
        # Search orb
        self.glass((748, 1798, 860, 1910), r=56, tint=min(0.92, t["tintDock"] + 0.06), spec_alpha=t["specDock"] + 8 / 255,
                   sigma=24, shadow=True)
        self.icon("search", 804, 1854, 38, t["ink"], width=2.7)

    def save(self, path):
        out = self.img.convert("RGB").resize((W, H), Image.Resampling.LANCZOS)
        out.save(path, "PNG")


# ---------------- rich prompt card ----------------
BRANDS = {
    "Anthropic": ("#D97757", "#A84E32", "An"),
    "OpenAI": ("#19B893", "#0B7D63", None),   # glyph drawn custom? use label
    "xAI": ("#4B5263", "#1D212B", "X"),
    "DeepSeek": ("#5B7CFF", "#2F49D1", "DS"),
    "Google": ("#4C8DFF", "#2B5CD9", "G"),
    "Jailbreak": ("#9B7BFF", "#6346D8", "JB"),
    "Meta": ("#3B9BFF", "#1466D8", "M"),
    "Copilot": ("#40CEC8", "#1B8F8A", "Co"),
}


def brand_mark(cv, x, y, size, provider, mono_label=None):
    c1, c2, mono = BRANDS.get(provider, (BRANDS["Jailbreak"] if provider not in BRANDS else BRANDS[provider]))
    if provider == "OpenAI":
        cv.badge(x, y, size, c1, c2)
        # draw OpenAI-like hexagonal knot (6 rotated petals)
        cx, cy = x + size / 2, y + size / 2
        for k in range(6):
            ang = k * math.pi / 3
            ox = cx + math.cos(ang) * size * 0.16
            oy = cy + math.sin(ang) * size * 0.16
            cv.circle(ox, oy, size * 0.15, outline="#FFFFFF", width=2.0)
    elif provider == "Anthropic":
        cv.badge(x, y, size, c1, c2)
        # Claude-style sunburst strokes
        cx, cy = x + size / 2, y + size / 2 + size * 0.06
        for k in range(8):
            ang = k * math.pi / 4 + 0.2
            r0, r1 = size * 0.12, size * 0.30
            cv.line([(cx + math.cos(ang) * r0, cy + math.sin(ang) * r0),
                     (cx + math.cos(ang) * r1, cy + math.sin(ang) * r1)], "#FFFFFF", width=2.6)
    else:
        cv.badge(x, y, size, c1, c2, label=mono_label or mono)


def tag_chips(cv, x, y, tags):
    """tags: list of (label, kind_name) where kind_name in neutral/mint/violet/amber/azure/rose"""
    t = cv.t
    cx = x
    palette = {
        "neutral": ((rgba("#FFFFFF", 18) if t["isDark"] else rgba("#111318", 14)), t["inkSoft"]),
        "mint": (rgba(t["mint"], 30 if t["isDark"] else 26), t["mint"] if t["isDark"] else t["mintDeep"]),
        "violet": (rgba(t["violet"], 32 if t["isDark"] else 24), t["violet"]),
        "amber": (rgba(t["amber"], 32 if t["isDark"] else 28), t["amber"] if t["isDark"] else "#A86408"),
        "azure": (rgba(t["azure"], 32 if t["isDark"] else 24), t["azure"]),
        "rose": (rgba(t["rose"], 30 if t["isDark"] else 24), t["rose"]),
    }
    for label, k in tags:
        bg, fg = palette[k]
        w = cv.pill(cx, y, 33, label, bg=bg, fg=fg, size=18, kind="reg", pad_x=12)
        cx += w + 10
    return cx


def entry_card(cv, y, provider, title, sub, excerpt, tags, size_str, saved=False, pinned=False,
               h=216, accent=None):
    t = cv.t
    box = (40, y, 860, y + h)
    cv.glass(box, r=28)
    if pinned or accent:
        ac = accent or t["violet"]
        cv.rrect((40, y + 32, 45, y + h - 32), 3, fill=ac)
    brand_mark(cv, 64, y + 20, 56, provider)
    # title (truncate if too long for bookmark)
    tsize = 28
    while cv.text_width(title, tsize, "bold") > 560 and tsize > 22:
        tsize -= 1
    cv.text(138, y + 22, title, tsize, t["ink"], "bold")
    # provider · category · time subtitle (color provider)
    parts = sub.split(" · ")
    segs = []
    for i, p in enumerate(parts):
        col = t["inkSoft"] if i == 0 else t["dim"]
        segs.append((p + (" · " if i < len(parts) - 1 else ""), col))
    cv.rich(138, y + 64, segs, size=20)
    # bookmark top right
    bc = t["violet"] if saved else t["dim"]
    cv.icon("bookmark_fill" if saved else "bookmark", 818, y + 48, 28, bc, width=2.1)
    # excerpt 2 lines
    lines = cv.wrap(excerpt, 772, size=22, kind="reg", max_lines=2)
    for i, ln in enumerate(lines):
        cv.text(64, y + 100 + i * 31, ln, 22, t["inkSoft"])
    # bottom tags + size
    tag_chips(cv, 64, y + h - 48, tags)
    cv.text(836, y + h - 31, size_str, 20, t["dim"], "mono", align="right", valign="middle")


def top_title(cv, kicker, title, right_icon="refresh", right_dot=True):
    t = cv.t
    cv.status_bar()
    if kicker:
        if right_dot and kicker.startswith("● "):
            cv.circle(46, 121, 5, fill=t["mint"])
            cv.tracked_text(60, 111, kicker[2:], size=17, color=t["mint"], tracking=2.4)
        else:
            cv.tracked_text(42, 111, kicker, size=17, color=t["mint"], tracking=2.6)
    cv.text(40, 140, title, 50, t["ink"], "bold")
    if right_icon:
        cv.glass((792, 122, 860, 190), r=34, tint=t["tint"] + (0.03 if t["isDark"] else 0), sigma=14)
        cv.icon(right_icon, 826, 156, 30, t["mint"] if right_icon == "refresh" else t["inkSoft"], width=2.3)


def sheet_base(cv, y_top, radius=44):
    """Rich bottom-sheet material with blurred backdrop underneath."""
    t = cv.t
    X0, Y0, X1, Y1 = 0, int(y_top * S), DW, DH
    # blur whole region underneath
    crop = cv.img.crop((X0, Y0, X1, Y1)).filter(ImageFilter.GaussianBlur(26 * S))
    w, h = X1 - X0, Y1 - Y0
    m = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(m)
    rpx = int(radius * S)
    md.rounded_rectangle((0, 0, w - 1, h + rpx), radius=rpx, fill=255)
    # dark material overlay
    overlay = Image.new("RGBA", (w, h), hex2rgb(t["bgSoft"]) + (int(0.90 * 255 if t["isDark"] else 0.94 * 255),))
    # merge overlay over blurred crop
    merged = Image.alpha_composite(crop, overlay)
    cv.img.paste(merged, (X0, Y0), m)
    # top rim highlight & side borders
    rim_col = rgba("#FFFFFF", 62 if t["isDark"] else 245)
    cv.line([(radius, y_top + 1), (W - radius, y_top + 1)], rim_col, width=2.2)
    cv.arc(radius, y_top + radius, radius - 1, 180, 270, rim_col, width=2.0)
    cv.arc(W - radius, y_top + radius, radius - 1, 270, 360, rim_col, width=2.0)
    cv.line([(0.8, y_top + radius), (0.8, H)], rgba("#FFFFFF", 28 if t["isDark"] else 220), width=1.5)
    cv.line([(W - 0.8, y_top + radius), (W - 0.8, H)], rgba("#FFFFFF", 28 if t["isDark"] else 220), width=1.5)
    # grabber
    cv.rrect((410, y_top + 22, 490, y_top + 28), 3, fill=rgba("#FFFFFF", 72 if t["isDark"] else 110))
