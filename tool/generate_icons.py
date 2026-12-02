"""KiwiText — генерация логотипа, иконок и фирменных ассетов.

Птица киви + срез плода киви. Рисуется векторными примитивами Pillow
в нормализованной сетке 1000×1000 и сглаживается даунсемплингом.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import math
import random

ROOT = Path(__file__).resolve().parents[1]
FONTS = ROOT / "assets" / "fonts"
IMAGES = ROOT / "assets" / "images"
ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"
IMAGES.mkdir(parents=True, exist_ok=True)

# Киви-палитра
BODY_HI = (156, 113, 72)
BODY_LO = (89, 58, 34)
BODY_DARK = (67, 43, 25)
BODY_LIGHT = (194, 150, 102)
WING = (76, 50, 29)
BEAK_HI = (224, 188, 133)
BEAK_LO = (172, 127, 76)
LEG = (189, 146, 94)
LEG_DARK = (119, 82, 48)
SKIN = (158, 109, 62)
SKIN_DARK = (99, 65, 36)
FLESH = (169, 206, 82)
FLESH_HI = (202, 229, 122)
CORE = (246, 242, 216)
SEED = (34, 35, 24)
LEAF = (127, 176, 62)
LEAF_DARK = (82, 124, 40)
INK = (58, 42, 26)
CREAM = (251, 253, 244)
KIWI_GREEN = (127, 176, 62)
KIWI_GREEN_LIGHT = (214, 232, 171)
KIWI_GREEN_DARK = (152, 190, 87)


# ---------- helpers ----------

def bezier(start, segments, n=36):
    pts = [start]
    p0 = start
    for c1, c2, p3 in segments:
        for i in range(1, n + 1):
            t = i / n
            u = 1 - t
            x = (u ** 3) * p0[0] + 3 * (u ** 2) * t * c1[0] + 3 * u * (t ** 2) * c2[0] + (t ** 3) * p3[0]
            y = (u ** 3) * p0[1] + 3 * (u ** 2) * t * c1[1] + 3 * u * (t ** 2) * c2[1] + (t ** 3) * p3[1]
            pts.append((x, y))
        p0 = p3
    return pts


def gradient(size, top, bottom):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(size):
        t = y / max(1, size - 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        d.line([(0, y), (size, y)], fill=c + (255,))
    return img


def fill_mask(img, mask, color):
    layer = Image.new("RGBA", img.size, color + (255,))
    img.alpha_composite(Image.composite(layer, Image.new("RGBA", img.size, (0, 0, 0, 0)), mask))


def tight_square(img, pad=0.03, out_size=1024):
    bbox = img.getbbox()
    if bbox is None:
        return img
    content = img.crop(bbox)
    side = int(max(content.width, content.height) * (1 + pad * 2))
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.alpha_composite(
        content,
        ((side - content.width) // 2, (side - content.height) // 2),
    )
    return canvas.resize((out_size, out_size), Image.LANCZOS)


def tight_crop(img, pad=0.03, max_size=1400):
    bbox = img.getbbox()
    if bbox is None:
        return img
    content = img.crop(bbox)
    pad_px = int(max(content.width, content.height) * pad)
    canvas = Image.new("RGBA", (content.width + pad_px * 2, content.height + pad_px * 2), (0, 0, 0, 0))
    canvas.alpha_composite(content, (pad_px, pad_px))
    if max(canvas.size) > max_size:
        scale = max_size / max(canvas.size)
        canvas = canvas.resize((int(canvas.width * scale), int(canvas.height * scale)), Image.LANCZOS)
    return canvas


def draw_badge(art: Image.Image, size=512, ring=True):
    S = size * 4
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = int(S * 0.02)
    d.ellipse([m, m, S - m, S - m], fill=CREAM + (255,))
    if ring:
        d.ellipse([m, m, S - m, S - m], outline=(127, 176, 62, 120), width=max(2, int(S * 0.012)))
    inner = int(S * 0.86)
    a = art.resize((inner, inner), Image.LANCZOS)
    img.alpha_composite(a, ((S - inner) // 2, (S - inner) // 2))
    return img.resize((size, size), Image.LANCZOS)


def draw_rect_badge(art: Image.Image, width=1200, height=900):
    """Кремовая плашка-капсула для горизонтального логотипа."""
    S = 2
    W, H = width * S, height * S
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = int(H * 0.035)
    rad = int(H * 0.24)
    d.rounded_rectangle([m, m, W - m, H - m], radius=rad, fill=CREAM + (255,))
    d.rounded_rectangle([m, m, W - m, H - m], radius=rad,
                        outline=(127, 176, 62, 110), width=max(2, int(H * 0.008)))
    pad = int(W * 0.05)
    avail_w = W - pad * 2
    avail_h = H - pad * 2
    scale = min(avail_w / art.width, avail_h / art.height)
    aw, ah = int(art.width * scale), int(art.height * scale)
    a = art.resize((aw, ah), Image.LANCZOS)
    img.alpha_composite(a, ((W - aw) // 2, (H - ah) // 2))
    return img.resize((width, height), Image.LANCZOS)


def draw_bird(size=2048):
    S = size
    k = S / 1000.0
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def P(x, y):
        return (x * k, y * k)

    def poly(points):
        return [P(x, y) for x, y in points]

    def w(v):
        return max(1, int(v * k))

    # --- legs (behind the body) ---
    leg_w = w(24)
    for (x1, y1, x2, y2) in [(424, 840, 398, 922), (530, 842, 560, 924)]:
        d.line([P(x1, y1), P(x2, y2)], fill=LEG, width=leg_w)
    # toes
    toe_w = w(16)
    toes = [
        ((398, 922), (342, 948)), ((398, 922), (390, 956)), ((398, 922), (438, 944)),
        ((560, 924), (510, 950)), ((560, 924), (562, 958)), ((560, 924), (612, 942)),
    ]
    for a, b in toes:
        d.line([P(*a), P(*b)], fill=LEG, width=toe_w)
    # claws
    for a, b in toes:
        tip = (b[0] + (b[0] - a[0]) * 0.12, b[1] + (b[1] - a[1]) * 0.12)
        d.ellipse([P(tip[0] - 5, tip[1] - 5), P(tip[0] + 5, tip[1] + 5)], fill=LEG_DARK)

    # --- tail tuft ---
    tail = [
        (255, 615), (200, 592), (236, 628), (184, 636), (242, 660),
        (220, 690), (270, 686), (305, 660), (292, 625),
    ]
    d.polygon(poly(tail), fill=BODY_DARK)
    d.line([P(220, 640), P(284, 650)], fill=BODY_LIGHT + (70,), width=w(3))
    d.line([P(232, 666), P(292, 672)], fill=BODY_LIGHT + (55,), width=w(3))

    # --- body + neck + head silhouette ---
    body_pts = bezier(
        (247, 612),
        [
            ((250, 470), (320, 390), (420, 355)),
            ((480, 340), (505, 310), (520, 260)),
            ((540, 210), (590, 200), (630, 235)),
            ((675, 265), (700, 300), (690, 345)),
            ((680, 385), (650, 405), (620, 420)),
            ((690, 465), (735, 545), (730, 650)),
            ((725, 770), (650, 860), (540, 890)),
            ((430, 920), (300, 885), (245, 790)),
            ((205, 725), (200, 650), (247, 612)),
        ],
    )
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).polygon(poly(body_pts), fill=255)
    body_grad = gradient(S, BODY_HI, BODY_LO)
    img.alpha_composite(Image.composite(body_grad, Image.new("RGBA", (S, S), (0, 0, 0, 0)), mask))

    # lower shade
    shade_mask = Image.new("L", (S, S), 0)
    sd = ImageDraw.Draw(shade_mask)
    sd.ellipse([P(220, 660), P(760, 990)], fill=90)
    shade = Image.new("RGBA", (S, S), BODY_DARK + (255,))
    shade = Image.composite(shade, Image.new("RGBA", (S, S), (0, 0, 0, 0)), shade_mask)
    img.alpha_composite(Image.composite(shade, Image.new("RGBA", (S, S), (0, 0, 0, 0)), mask))

    # --- wing (back, left) ---
    wing_pts = bezier(
        (312, 520),
        [
            ((240, 590), (238, 718), (300, 780)),
            ((356, 820), (398, 760), (380, 690)),
            ((365, 630), (350, 560), (312, 520)),
        ],
    )
    d.polygon(poly(wing_pts), fill=WING)
    for i in range(5):
        y = 610 + i * 32
        d.line([P(288, y), P(352, y + 28)], fill=BODY_LIGHT + (90,), width=w(3))

    # --- feather strokes along the back/neck ---
    strokes = [
        (270, 520, 292, 495), (278, 575, 312, 552), (286, 640, 306, 610),
        (420, 363, 430, 392), (455, 350, 458, 380), (500, 300, 514, 330),
        (545, 245, 560, 272), (585, 228, 598, 256), (620, 232, 636, 260),
        (660, 285, 640, 300), (672, 330, 650, 340),
        (700, 520, 674, 530), (714, 580, 686, 590), (720, 640, 692, 648),
        (712, 705, 682, 712),
    ]
    for x1, y1, x2, y2 in strokes:
        d.line([P(x1, y1), P(x2, y2)], fill=BODY_LIGHT + (160,), width=w(2.6))

    # --- fruit slice ---
    slice_layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(slice_layer)
    cx, cy = 515, 650
    rx, ry = 145, 176

    def ell(px, py, ax, ay, fill):
        sd.ellipse([P(px - ax, py - ay), P(px + ax, py + ay)], fill=fill + (255,))

    # outer kiwi skin ring
    ell(cx, cy, rx + 17, ry + 17, SKIN_DARK)
    ell(cx, cy, rx + 7, ry + 7, SKIN)
    # cream rim
    ell(cx, cy, rx + 3, ry + 3, CORE)
    # flesh
    ell(cx, cy, rx, ry, FLESH)
    ell(cx, cy, rx * 0.74, ry * 0.78, FLESH_HI)
    # core
    ell(cx, cy, rx * 0.27, ry * 0.36, CORE)
    # seeds around the core
    seed_count = 11
    for i in range(seed_count):
        a = (i / seed_count) * math.tau + 0.18
        sx = cx + math.cos(a) * rx * 0.52
        sy = cy + math.sin(a) * ry * 0.57
        sw, sh = 7, 13
        sd.ellipse([P(sx - sw, sy - sh), P(sx + sw, sy + sh)], fill=SEED + (255,))
        hx, hy = sx - sw * 0.35, sy - sh * 0.35
        sd.ellipse([P(hx - 1.6, hy - 2.4), P(hx + 1.6, hy + 2.4)], fill=(246, 242, 216, 110))
    # thin highlight arc on flesh
    sd.arc([P(cx - rx * 0.92, cy - ry * 0.94), P(cx + rx * 0.92, cy + ry * 0.94)],
           200, 330, fill=(230, 244, 180, 180), width=w(5))
    slice_layer = slice_layer.rotate(-8, center=P(cx, cy), resample=Image.BICUBIC)
    img.alpha_composite(slice_layer)

    # --- soft head feather strokes (smooth kiwi head) ---
    for x1, y1, x2, y2 in [(566, 215, 580, 235), (594, 208, 606, 230), (622, 216, 632, 236)]:
        d.line([P(x1, y1), P(x2, y2)], fill=BODY_LIGHT + (85,), width=w(2.4))

    # --- beak ---
    beak_pts = [
        (666, 300), (760, 306), (870, 318), (960, 332), (985, 340),
        (960, 346), (870, 343), (758, 346), (666, 350),
        (652, 336), (652, 314),
    ]
    bmask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(bmask).polygon(poly(beak_pts), fill=255)
    beak_grad = gradient(S, BEAK_HI, BEAK_LO)
    img.alpha_composite(Image.composite(beak_grad, Image.new("RGBA", (S, S), (0, 0, 0, 0)), bmask))
    d.line([P(682, 329), P(972, 342)], fill=SKIN_DARK + (190,), width=w(3))
    d.line([P(700, 318), P(962, 333)], fill=(255, 244, 218, 120), width=w(2))
    d.ellipse([P(735, 311), P(745, 321)], fill=SKIN_DARK)

    # --- eye ---
    d.ellipse([P(616, 262), P(650, 296)], fill=(245, 241, 220))
    d.ellipse([P(620, 266), P(646, 292)], fill=INK)
    d.ellipse([P(631, 271), P(640, 280)], fill=(250, 250, 242))
    d.arc([P(610, 252), P(652, 282)], 200, 330, fill=BODY_DARK, width=w(4))

    # --- soft ground shadow (very light) ---
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    shd = ImageDraw.Draw(shadow)
    shd.ellipse([P(330, 944), P(620, 978)], fill=(40, 28, 16, 30))
    shadow = shadow.filter(ImageFilter.GaussianBlur(int(9 * k)))
    img.alpha_composite(shadow)

    return img.resize((1024, 1024), Image.LANCZOS)


def draw_mark(bird: Image.Image, size=2048):
    """Big bird in front; small T peeks from behind its right side."""
    S = size
    k = S / 1000.0
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    t_color = (58, 83, 36)
    font = ImageFont.truetype(str(FONTS / "PlayfairDisplay.ttf"), int(430 * k))
    try:
        font.set_variation_by_axes([820])
    except Exception:
        pass
    bbox = font.getbbox("T")
    t_x = int(560 * k)
    baseline = int(830 * k)
    t_y = baseline - bbox[3]
    d.text((t_x, t_y), "T", font=font, fill=t_color + (255,))

    bird_size = int(830 * k)
    b = bird.resize((bird_size, bird_size), Image.LANCZOS)
    img.alpha_composite(b, (int(30 * k), int(60 * k)))

    return img.resize((1024, 1024), Image.LANCZOS)


def draw_icon(mark: Image.Image, size=2048):
    S = size
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # фон: свежая киви-зелень
    for y in range(S):
        t = y / max(1, S - 1)
        c = tuple(int(KIWI_GREEN_LIGHT[i] + (KIWI_GREEN_DARK[i] - KIWI_GREEN_LIGHT[i]) * t) for i in range(3))
        d.line([(0, y), (S, y)], fill=c + (255,))
    # деликатные листья
    rnd = random.Random(23)
    for _ in range(4):
        cx, cy = rnd.randint(0, S), rnd.randint(0, S)
        rw, rh = rnd.randint(S // 9, S // 5), rnd.randint(S // 30, S // 14)
        leaf = Image.new("RGBA", (rw * 2, rh * 2), (0, 0, 0, 0))
        ld = ImageDraw.Draw(leaf)
        ld.ellipse([0, 0, rw * 2 - 1, rh * 2 - 1], fill=(255, 255, 255, 26))
        leaf = leaf.rotate(rnd.randint(0, 180), expand=True)
        img.alpha_composite(leaf, (cx - leaf.width // 2, cy - leaf.height // 2))
    # кремовый медальон
    m = int(S * 0.075)
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.ellipse([m, m + int(S * 0.02), S - m, S - m + int(S * 0.02)], fill=(40, 60, 22, 55))
    shadow = shadow.filter(ImageFilter.GaussianBlur(int(S * 0.025)))
    img.alpha_composite(shadow)
    d.ellipse([m, m, S - m, S - m], fill=CREAM + (255,))
    d.ellipse([m, m, S - m, S - m], outline=(255, 255, 255, 180), width=max(2, int(S * 0.004)))
    # знак внутри
    mark_w = int(S * 0.80)
    mark_h = int(mark_w * mark.height / mark.width)
    mimg = mark.resize((mark_w, mark_h), Image.LANCZOS)
    img.alpha_composite(mimg, ((S - mark_w) // 2, (S - mark_h) // 2))
    return img.resize((size, size), Image.LANCZOS)


def draw_badge_bird(bird: Image.Image, size=512):
    """Птица на кремовом медальоне — для вкладок/пустых состояний."""
    S = size * 4
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = int(S * 0.02)
    d.ellipse([m, m, S - m, S - m], fill=CREAM + (255,))
    d.ellipse([m, m, S - m, S - m], outline=(127, 176, 62, 70), width=max(2, int(S * 0.01)))
    b = bird.resize((int(S * 0.88), int(S * 0.88)), Image.LANCZOS)
    img.alpha_composite(b, (int(S * 0.06), int(S * 0.035)))
    return img.resize((size, size), Image.LANCZOS)


def save_png(img, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print("saved", path, img.size)


def main():
    bird_full = draw_bird(2048)
    bird = tight_square(bird_full, 0.02, 1024)
    mark_full = draw_mark(bird_full, 2048)
    mark = tight_crop(mark_full, 0.035, 1400)
    icon = draw_icon(mark, 2048)
    badge = draw_badge(bird, 512)
    mark_badge = draw_rect_badge(mark, 1024, 1024)

    save_png(bird, IMAGES / "kiwi_bird.png")
    save_png(mark, IMAGES / "kiwi_mark.png")
    save_png(badge, IMAGES / "kiwi_badge.png")
    save_png(mark_badge, IMAGES / "kiwi_mark_badge.png")
    save_png(icon, IMAGES / "kiwi_icon.png")

    # Windows .ico
    ico = icon.resize((256, 256), Image.LANCZOS)
    ico.save(IMAGES / "kiwi_icon.ico",
             sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print("saved", IMAGES / "kiwi_icon.ico")

    # Android legacy + adaptive foreground
    for folder, sz in [("mipmap-mdpi", 48), ("mipmap-hdpi", 72), ("mipmap-xhdpi", 96),
                       ("mipmap-xxhdpi", 144), ("mipmap-xxxhdpi", 192)]:
        save_png(icon.resize((sz, sz), Image.LANCZOS), ANDROID_RES / folder / "ic_launcher.png")
        fg = Image.new("RGBA", (sz * 4, sz * 4), (0, 0, 0, 0))
        fd = ImageDraw.Draw(fg)
        m = int(sz * 4 * 0.20)
        fd.ellipse([m, m, sz * 4 - m, sz * 4 - m], fill=CREAM + (255,))
        ms = int(sz * 4 * 0.62)
        mh = int(ms * mark.height / mark.width)
        mm = mark.resize((ms, mh), Image.LANCZOS)
        fg.alpha_composite(mm, ((sz * 4 - ms) // 2, (sz * 4 - mh) // 2))
        save_png(fg.resize((sz, sz), Image.LANCZOS), ANDROID_RES / folder / "ic_launcher_foreground.png")

    v26 = ANDROID_RES / "mipmap-anydpi-v26"
    v26.mkdir(parents=True, exist_ok=True)
    (v26 / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '</adaptive-icon>\n', encoding="utf-8")
    values = ANDROID_RES / "values"
    values.mkdir(parents=True, exist_ok=True)
    (values / "colors.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<resources>\n'
        '    <color name="ic_launcher_background">#BFD98A</color>\n'
        '    <color name="kiwi_background">#0B100A</color>\n'
        '</resources>\n', encoding="utf-8")

    # Web
    web = ROOT / "web"
    save_png(icon.resize((32, 32), Image.LANCZOS), web / "favicon.png")
    for sz in (192, 512):
        save_png(icon.resize((sz, sz), Image.LANCZOS), web / "icons" / f"Icon-{sz}.png")
        save_png(icon.resize((sz, sz), Image.LANCZOS), web / "icons" / f"Icon-maskable-{sz}.png")

    # Горизонтальный логотип для витрины RuStore
    lock = Image.new("RGBA", (1800, 760), (0, 0, 0, 0))
    lock_h = 620
    lock_w = int(lock_h * mark.width / mark.height)
    mk = mark.resize((lock_w, lock_h), Image.LANCZOS)
    lock.alpha_composite(mk, (60, (760 - lock_h) // 2))
    font_big = ImageFont.truetype(str(FONTS / "PlayfairDisplay-Italic.ttf"), 260)
    try:
        font_big.set_variation_by_axes([800])
    except Exception:
        pass
    font_small = ImageFont.truetype(str(FONTS / "Nunito.ttf"), 160)
    try:
        font_small.set_variation_by_axes([800])
    except Exception:
        pass
    d = ImageDraw.Draw(lock)
    d.text((740, 190), "Kiwi", font=font_small, fill=INK + (255,))
    d.text((1050, 130), "Text", font=font_big, fill=INK + (255,))
    d.line([(755, 520), (1450, 520)], fill=KIWI_GREEN + (255,), width=10)
    save_png(lock, IMAGES / "kiwi_logo.png")
    print("done")


if __name__ == "__main__":
    main()
