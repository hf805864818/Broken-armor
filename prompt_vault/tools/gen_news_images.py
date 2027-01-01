import os
from PIL import Image, ImageDraw, ImageFilter

OUT = r"C:\Users\Administrator\.dsh\profiles\desktop\ai-jailbreak-reader\prompt_vault\assets\news"
os.makedirs(OUT, exist_ok=True)


def vgrad(w, h, top, bottom):
    img = Image.new("RGB", (1, h))
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        px[0, y] = (
            int(top[0] + (bottom[0] - top[0]) * t),
            int(top[1] + (bottom[1] - top[1]) * t),
            int(top[2] + (bottom[2] - top[2]) * t),
        )
    return img.resize((w, h), Image.BILINEAR)


def rounded(draw, box, r, fill=None, outline=None, width=1):
    draw.rounded_rectangle(box, radius=r, fill=fill, outline=outline, width=width)


# ---------------- 1) liquid dock ----------------
W, H = 1080, 720
bg = vgrad(W, H, (11, 16, 22), (23, 34, 34))
aura = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(aura)
d.ellipse([120, 300, 760, 900], fill=(61, 220, 132, 46))
d.ellipse([520, 120, 1180, 620], fill=(124, 108, 255, 40))
aura = aura.filter(ImageFilter.GaussianBlur(80))
img = Image.alpha_composite(bg.convert("RGBA"), aura)

glass = Image.new("RGBA", (W, H), (0, 0, 0, 0))
g = ImageDraw.Draw(glass)
# 底部胶囊
rounded(g, [90, 556, 800, 668], 56, fill=(255, 255, 255, 26), outline=(255, 255, 255, 110), width=2)
# 选中胶囊
rounded(g, [104, 566, 286, 658], 46, fill=(61, 220, 132, 74), outline=(61, 220, 132, 150), width=2)
# 搜索球
g.ellipse([822, 550, 946, 674], fill=(61, 220, 132, 58), outline=(255, 255, 255, 130), width=2)

# 上缘高光
hl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
h = ImageDraw.Draw(hl)
rounded(h, [96, 558, 794, 590], 16, fill=(255, 255, 255, 90))
hl = hl.filter(ImageFilter.GaussianBlur(6))
glass = Image.alpha_composite(glass, hl)
img = Image.alpha_composite(img, glass)

d2 = ImageDraw.Draw(img)
# 四个 tab 图标
cx = [185, 340, 495, 650]
for i, x in enumerate(cx):
    col = (12, 34, 24, 255) if i == 0 else (206, 222, 216, 255)
    d2.ellipse([x - 13, 592, x + 13, 618], outline=col, width=4)
    d2.rectangle([x - 12, 626, x + 12, 634], fill=col)
# 搜索图标
d2.ellipse([866, 596, 898, 628], outline=(236, 255, 245, 255), width=4)
d2.line([896, 626, 910, 640], fill=(236, 255, 245, 255), width=4)

# 上方卡片轮廓，示意「底栏浮在内容上」
ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
o = ImageDraw.Draw(ov)
for k, y0 in enumerate([120, 260, 400]):
    rounded(o, [90, y0, 990, y0 + 118], 30, fill=(255, 255, 255, 18), outline=(255, 255, 255, 46), width=2)
    o.rounded_rectangle([118, y0 + 28, 118 + 420 - k * 60, y0 + 52], radius=12, fill=(255, 255, 255, 64))
    o.rounded_rectangle([118, y0 + 70, 118 + 640 - k * 90, y0 + 88], radius=9, fill=(255, 255, 255, 34))
img = Image.alpha_composite(img, ov.filter(ImageFilter.GaussianBlur(0.4)))

img.convert("RGB").save(os.path.join(OUT, "liquid-dock.png"), "PNG", optimize=True)

# ---------------- 2) news flow ----------------
W2, H2 = 1080, 720
bg2 = vgrad(W2, H2, (9, 14, 20), (16, 30, 40))
aura2 = Image.new("RGBA", (W2, H2), (0, 0, 0, 0))
a2 = ImageDraw.Draw(aura2)
a2.ellipse([-140, -160, 620, 620], fill=(64, 168, 255, 44))
a2.ellipse([560, 320, 1280, 1040], fill=(61, 220, 132, 40))
aura2 = aura2.filter(ImageFilter.GaussianBlur(90))
img2 = Image.alpha_composite(bg2.convert("RGBA"), aura2)


def layer(fn):
    """在独立透明层上作画再合成：ImageDraw 的 alpha 是替换而非混合。"""
    global img2
    lay = Image.new("RGBA", (W2, H2), (0, 0, 0, 0))
    fn(ImageDraw.Draw(lay))
    img2 = Image.alpha_composite(img2, lay)


# 三张错位页面卡：中间那张是当前页（mint 描边）
def _pages(dr):
    rounded(dr, [30, 196, 610, 640], 40, fill=(255, 255, 255, 14),
            outline=(255, 255, 255, 34), width=2)
    rounded(dr, [240, 164, 820, 610], 40, fill=(255, 255, 255, 26),
            outline=(255, 255, 255, 62), width=2)
    rounded(dr, [450, 132, 1040, 578], 40, fill=(255, 255, 255, 40),
            outline=(61, 220, 132, 150), width=3)


layer(_pages)

# 顶部胶囊条（当前分类高亮）
CAPS = [(60, 156, True), (176, 296, False), (316, 436, False), (456, 596, False)]


def _caps(dr):
    for x0, x1, on in CAPS:
        dr.rounded_rectangle(
            [x0, 54, x1, 106], radius=26,
            fill=(61, 220, 132, 84) if on else (255, 255, 255, 22),
            outline=(61, 220, 132, 160) if on else (255, 255, 255, 52), width=2,
        )
        dr.rounded_rectangle(
            [x0 + 22, 74, x1 - 22, 86], radius=6,
            fill=(190, 255, 220, 150) if on else (255, 255, 255, 60),
        )


layer(_caps)


# 只有最前那张卡片画内容，后面两张留空壳，避免三层内容互相穿透
def _rows(dr):
    for k, base in enumerate([472]):
        for row in range(3):
            y0 = 168 + row * 132
            dr.rounded_rectangle([base + 26, y0, base + 500, y0 + 104], radius=24,
                                 fill=(255, 255, 255, 24),
                                 outline=(255, 255, 255, 44), width=2)
            dr.rounded_rectangle([base + 52, y0 + 22, base + 52 + 300,
                                  y0 + 44], radius=10, fill=(255, 255, 255, 96))
            dr.rounded_rectangle([base + 52, y0 + 58, base + 52 + 380,
                                  y0 + 74], radius=8, fill=(255, 255, 255, 48))
            dr.rounded_rectangle([base + 52, y0 + 84, base + 52 + 150, y0 + 95],
                                 radius=6, fill=(61, 220, 132, 120))


layer(_rows)


# 页码指示点
def _dots(dr):
    for i in range(3):
        cx = 502 + i * 40
        r = 9 if i == 1 else 6
        dr.ellipse([cx - r, 622 - r, cx + r, 622 + r],
                   fill=(61, 220, 132, 230) if i == 1 else (255, 255, 255, 80))


layer(_dots)

img2.convert("RGB").save(os.path.join(OUT, "news-flow.png"), "PNG", optimize=True)

for f in ("liquid-dock.png", "news-flow.png"):
    p = os.path.join(OUT, f)
    print(f, os.path.getsize(p), Image.open(p).size)
