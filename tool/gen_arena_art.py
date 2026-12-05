#!/usr/bin/env python3
"""Draw the plaza-battle sprites. Original characters, modest full clothing, one style."""

from PIL import Image, ImageDraw, ImageFilter

S = 2
OUT = (36, 28, 52, 255)
W, H = 320, 440


def sc(v):
    return int(v * S)


def shade(color, f=0.72):
    r, g, b = color[:3]
    a = color[3] if len(color) > 3 else 255
    return (int(r * f), int(g * f), int(b * f), a)


def lift(color, add=48):
    r, g, b = color[:3]
    return (min(255, r + add), min(255, g + add), min(255, b + add), 255)


def poly(draw, pts, fill, outline=OUT, w=2.4):
    p = [(sc(x), sc(y)) for x, y in pts]
    rad = max(1, int(w * S / 2))
    for ox in range(-rad, rad + 1):
        for oy in range(-rad, rad + 1):
            if ox * ox + oy * oy > rad * rad:
                continue
            draw.polygon([(x + ox, y + oy) for x, y in p], fill=outline)
    draw.polygon(p, fill=fill)


def ell(draw, box, fill, outline=OUT, w=2.4):
    x0, y0, x1, y1 = [sc(v) for v in box]
    rad = max(1, int(w * S / 2))
    draw.ellipse((x0 - rad, y0 - rad, x1 + rad, y1 + rad), fill=outline)
    draw.ellipse((x0, y0, x1, y1), fill=fill)


def line(draw, a, b, fill, w=3):
    draw.line((sc(a[0]), sc(a[1]), sc(b[0]), sc(b[1])), fill=fill, width=max(1, int(w * S)))


def canvas():
    img = Image.new("RGBA", (sc(W), sc(H)), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def finish(img, path):
    img.resize((W, H), Image.Resampling.LANCZOS).save(path, "PNG")


def backdrop_shadow(draw):
    ell(draw, (108, 400, 214, 428), (40, 30, 50, 70), outline=(40, 30, 50, 0), w=0)


def boots(draw, color, left, right):
    for cx in (left, right):
        poly(draw, [(cx - 16, 372), (cx + 18, 372), (cx + 20, 404), (cx - 20, 404)], shade(color, 0.45))
        poly(draw, [(cx - 14, 378), (cx + 12, 378), (cx + 14, 398), (cx - 16, 398)], color)


def pants(draw, color, y0=292):
    dark = shade(color, 0.78)
    poly(draw, [(138, y0), (170, y0), (166, 384), (132, 384)], color)
    poly(draw, [(182, y0), (150, y0 + 4), (154, 384), (188, 384)], dark)
    boots(draw, (46, 40, 52), 148, 176)


def skirt(draw, color, y0=286):
    dark = shade(color, 0.8)
    poly(draw, [(124, y0), (196, y0), (214, 392), (106, 392)], color)
    poly(draw, [(158, y0), (196, y0), (214, 392), (168, 392)], dark)
    boots(draw, (46, 40, 52), 136, 186)


def sleeves(draw, color, skin, y=176, reach=86):
    dark = shade(color, 0.78)
    # Left arm, long sleeve to the wrist. No bare midriff; cuff meets the glove edge.
    poly(draw, [(128, y + 8), (108, y + 58), (96, y + reach), (118, y + reach + 6), (132, y + 64), (148, y + 18)], color)
    poly(draw, [(204, y + 10), (214, y + 62), (228, y + reach), (206, y + reach + 4), (196, y + 60), (186, y + 16)], dark)
    ell(draw, (88, y + reach - 6, 120, y + reach + 22), skin)
    ell(draw, (206, y + reach - 8, 238, y + reach + 20), skin)


def coat_body(draw, color, accent, hem=300, bulk=0):
    dark = shade(color, 0.8)
    x0, x1 = 118 - bulk, 202 + bulk
    poly(draw, [(x0, 176), (x1, 176), (x1 + 8, hem), (x0 - 8, hem)], color)
    poly(draw, [(160, 176), (x1, 176), (x1 + 8, hem), (164, hem)], dark)
    # High closed collar.
    poly(draw, [(146, 158), (174, 158), (180, 196), (160, 186), (140, 196)], accent)
    line(draw, (160, 186), (160, hem - 6), shade(accent, 0.7), 2)
    # A cloth sash in a darker shade of the same garment, not a gap.
    line(draw, (x0 + 6, hem - 38), (x1 - 6, hem - 38), shade(color, 0.62), 7)


def head(draw, skin, cx=160, cy=112, r=48):
    ell(draw, (cx - r, cy - r + 6, cx + r, cy + r + 8), skin)


def eyes(draw, iris, narrow=False, calm=False):
    y = 116
    gap = 22
    h = 9 if narrow else 14
    w = 13
    for cx in (160 - gap, 160 + gap):
        ell(draw, (cx - w, y - h, cx + w, y + h + (0 if narrow else 2)), (252, 252, 255))
        ell(draw, (cx - 6, y - h + 5, cx + 6, y + h - 1), iris, outline=iris, w=1)
        ell(draw, (cx - 2.4, y, cx + 3.2, y + h - 2), (24, 18, 32), outline=(24, 18, 32), w=0)
        ell(draw, (cx - 7, y - h + 3, cx - 2, y - 2), (255, 255, 255), outline=(255, 255, 255), w=0)
        # Upper lash. Thin on the king, a little longer on wide eyes. Never a heavy brow.
        line(draw, (cx - w, y - h + 2), (cx + w, y - h + 1), (36, 28, 44), 1.6 if narrow or calm else 2.2)
    by = y - h - 8
    col = (92, 78, 82, 255) if calm else (48, 36, 52, 255)
    width = 1.15 if calm else (1.5 if narrow else 1.8)
    line(draw, (160 - gap - 8, by + 2), (160 - gap + 8, by), col, width)
    line(draw, (160 + gap + 8, by + 2), (160 + gap - 8, by), col, width)


def mouth(draw):
    line(draw, (152, 146), (168, 147), (186, 112, 120, 255), 1.5)


def hair_back(draw, style, color):
    # Only the back of the head and lengths that fall behind the shoulders.
    ell(draw, (106, 62, 214, 128), color)
    if style == "long":
        poly(draw, [(104, 108), (86, 280), (118, 286), (128, 120)], color)
        poly(draw, [(216, 108), (234, 280), (202, 286), (192, 120)], color)
    elif style == "bob":
        poly(draw, [(98, 110), (92, 196), (132, 188), (128, 114)], color)
        poly(draw, [(222, 110), (228, 196), (188, 188), (192, 114)], color)
    elif style == "twin":
        poly(draw, [(108, 124), (78, 250), (108, 256), (136, 132)], color)
        poly(draw, [(212, 124), (242, 250), (212, 256), (184, 132)], color)
    elif style == "braid":
        poly(draw, [(186, 140), (214, 176), (204, 312), (182, 312), (196, 178), (170, 148)], color)


def hair_front(draw, style, color, streak=None):
    # Bangs stop above the eyes so the face stays readable.
    poly(draw, [(112, 104), (128, 64), (154, 98)], color, outline=color, w=1)
    poly(draw, [(148, 100), (160, 58), (176, 100)], color, outline=color, w=1)
    poly(draw, [(170, 98), (196, 62), (210, 106)], color, outline=color, w=1)
    if style == "short":
        poly(draw, [(108, 96), (118, 132), (136, 108)], color, outline=color, w=1)
        poly(draw, [(212, 96), (202, 132), (184, 108)], color, outline=color, w=1)
    elif style == "spiky":
        for a, b, c, d, e, f in (
            (124, 96, 112, 46, 150, 90),
            (150, 88, 164, 34, 180, 86),
            (178, 90, 210, 40, 214, 100),
        ):
            poly(draw, [(a, b), (c, d), (e, f)], color)
    elif style == "bun":
        ell(draw, (188, 36, 240, 90), color)
        ell(draw, (200, 48, 228, 78), lift(color, 36), outline=color, w=1)
    elif style == "hood":
        poly(draw, [(96, 150), (112, 74), (160, 50), (210, 74), (226, 150), (198, 118), (160, 104), (122, 118)], color)
    elif style == "braid":
        for y in range(186, 300, 16):
            line(draw, (186, y), (206, y + 6), shade(color, 0.62), 1.5)
    elif style == "twin":
        ell(draw, (78, 118, 112, 146), lift(color, 24))
        ell(draw, (208, 118, 242, 146), lift(color, 24))
    if streak:
        poly(draw, [(174, 66), (190, 58), (182, 104), (166, 98)], streak, outline=streak, w=1)
    line(draw, (134, 74), (152, 64), lift(color, 90), 2.4)


def weapon(draw, kind, color):
    if kind == "sword":
        poly(draw, [(228, 248), (246, 86), (258, 90), (240, 252)], color)
        poly(draw, [(236, 78), (268, 70), (258, 96)], lift(color, 20))
        poly(draw, [(220, 246), (248, 246), (244, 262), (224, 262)], (120, 72, 48))
    elif kind == "bow":
        line(draw, (78, 70), (70, 150), (92, 92, 86), 4)
        line(draw, (70, 150), (86, 230), (92, 92, 86), 4)
        line(draw, (78, 70), (86, 230), (40, 36, 48), 1.4)
        poly(draw, [(86, 120), (108, 116), (86, 132)], (196, 164, 92))
    elif kind == "spear":
        line(draw, (246, 36), (246, 400), (120, 84, 62), 4)
        poly(draw, [(246, 24), (266, 64), (246, 78), (226, 64)], color)
    elif kind == "staff":
        line(draw, (236, 48), (236, 390), (110, 78, 64), 4)
        ell(draw, (214, 28, 258, 72), color)
        ell(draw, (224, 38, 248, 62), lift(color, 60), outline=color, w=1)
    elif kind == "shield":
        poly(draw, [(78, 168), (124, 160), (132, 250), (100, 286), (70, 246)], color)
        poly(draw, [(92, 188), (112, 184), (116, 230), (96, 250), (84, 226)], lift(color, 30), outline=color, w=1)
        poly(draw, [(214, 230), (232, 120), (244, 124), (226, 234)], (210, 214, 220))
    elif kind == "hammer":
        line(draw, (236, 150), (236, 390), (110, 78, 56), 5)
        poly(draw, [(200, 96), (274, 96), (274, 150), (200, 150)], color)
        line(draw, (200, 122), (274, 122), shade(color, 0.7), 2)
    elif kind == "fan":
        poly(draw, [(214, 230), (300, 150), (286, 210), (230, 250)], color)
        line(draw, (220, 228), (292, 168), shade(color, 0.6), 1.5)
        line(draw, (226, 240), (280, 196), shade(color, 0.6), 1.5)
    elif kind == "lance":
        line(draw, (240, 40), (240, 400), (70, 96, 120), 3.4)
        poly(draw, [(240, 22), (258, 58), (240, 70), (222, 58)], color)
    elif kind == "blade":
        poly(draw, [(210, 250), (250, 140), (262, 146), (222, 256)], color)
        poly(draw, [(206, 248), (228, 248), (224, 266), (202, 266)], (90, 64, 48))
    elif kind == "lantern":
        line(draw, (230, 150), (230, 300), (120, 82, 54), 3)
        poly(draw, [(208, 168), (252, 168), (246, 230), (214, 230)], color)
        poly(draw, [(216, 184), (244, 184), (240, 214), (220, 214)], (255, 214, 140), outline=(255, 214, 140), w=1)
        poly(draw, [(206, 160), (254, 160), (248, 172), (212, 172)], (92, 64, 48))
    elif kind == "dual":
        poly(draw, [(96, 240), (78, 120), (92, 116), (110, 236)], color)
        poly(draw, [(214, 246), (250, 130), (262, 136), (226, 252)], color)
    elif kind == "flames":
        poly(draw, [(86, 230), (40, 170), (70, 188), (78, 150), (104, 210)], (232, 120, 64))
        poly(draw, [(230, 236), (286, 176), (256, 196), (270, 150), (214, 214)], (232, 120, 64))
        poly(draw, [(92, 210), (70, 180), (100, 196)], (255, 206, 120), outline=(255, 206, 120), w=1)
    elif kind == "drum":
        ell(draw, (210, 210, 292, 292), color)
        ell(draw, (224, 224, 278, 278), lift(color, 30), outline=color, w=1)
        line(draw, (236, 168), (250, 214), (240, 230, 220), 3)
        line(draw, (268, 160), (262, 214), (240, 230, 220), 3)
    elif kind == "umbrella":
        poly(draw, [(70, 150), (160, 118), (250, 150), (160, 162)], color)
        line(draw, (160, 130), (160, 300), (90, 70, 60), 3)
        line(draw, (90, 146), (230, 146), shade(color, 0.65), 1.6)
    elif kind == "flute":
        line(draw, (118, 156), (230, 142), color, 4)
        ell(draw, (140, 146, 150, 156), (40, 30, 36), outline=(40, 30, 36), w=0)
        ell(draw, (168, 142, 178, 152), (40, 30, 36), outline=(40, 30, 36), w=0)
    elif kind == "kite":
        line(draw, (200, 230), (250, 90), (230, 226, 210), 1.5)
        poly(draw, [(250, 48), (286, 100), (250, 150), (214, 100)], color)
        poly(draw, [(250, 70), (270, 100), (250, 128), (230, 100)], lift(color, 40), outline=color, w=1)
    elif kind == "moon":
        poly(draw, [(220, 260), (262, 70), (278, 78), (236, 268)], color)
        poly(draw, [(258, 86), (292, 60), (286, 100), (250, 112)], lift(color, 30))
    elif kind == "starbow":
        line(draw, (74, 64), (64, 150), color, 4)
        line(draw, (64, 150), (86, 236), color, 4)
        line(draw, (74, 64), (86, 236), (230, 230, 240), 1.4)
        star(draw, 96, 78, 16, (255, 220, 140))


def star(draw, cx, cy, r, color):
    pts = []
    for i in range(8):
        ang = -3.14159 / 2 + i * 3.14159 / 4
        rad = r if i % 2 == 0 else r * 0.45
        pts.append((cx + rad * __import__("math").cos(ang), cy + rad * __import__("math").sin(ang)))
    poly(draw, pts, color, outline=shade(color, 0.6), w=1.2)


def draw_face(draw, spec):
    skin = spec["skin"]
    head(draw, skin)
    # Ears, small and plain.
    ell(draw, (108, 112, 124, 136), skin, w=1.5)
    ell(draw, (196, 112, 212, 136), skin, w=1.5)
    hair_front(draw, spec["hair"], spec["hair_color"], spec.get("streak"))
    eyes(draw, spec["eyes"], narrow=spec.get("narrow", False), calm=spec.get("calm", False))
    # A short nose mark. No facial hair anywhere.
    line(draw, (160, 132), (160, 140), shade(skin, 0.72), 1.3)
    if not spec.get("hide_mouth"):
        mouth(draw)
    mark = spec.get("mark")
    if mark == "glasses":
        for box in ((124, 106, 152, 132), (168, 106, 196, 132)):
            draw.arc([sc(v) for v in box], 0, 360, fill=(48, 56, 64, 255), width=max(2, int(1.6 * S)))
        line(draw, (152, 118), (168, 118), (48, 56, 64), 1.5)
    elif mark == "ribbon":
        poly(draw, [(198, 70), (232, 62), (224, 88), (200, 84)], spec.get("accent"))
    elif mark == "flower":
        ell(draw, (200, 62, 224, 86), (226, 120, 132))
        ell(draw, (208, 70, 216, 78), (255, 220, 160), outline=(255, 220, 160), w=0)
    elif mark == "star":
        star(draw, 210, 70, 10, (240, 204, 110))
    elif mark == "band":
        poly(draw, [(120, 78), (204, 72), (202, 84), (122, 90)], spec.get("accent"))


def draw_person(spec):
    img, draw = canvas()
    backdrop_shadow(draw)
    cloth = spec["cloth"]
    accent = spec["accent"]
    skin = spec["skin"]
    outfit = spec["outfit"]
    hair_back(draw, spec["hair"], spec["hair_color"])
    if outfit in ("robe", "dress"):
        skirt(draw, cloth, 250 if outfit == "robe" else 246)
        coat_body(draw, cloth, accent, hem=268, bulk=2 if outfit == "robe" else 0)
    elif outfit == "hakama":
        pants(draw, spec.get("pants", shade(cloth, 0.55)), 268)
        coat_body(draw, cloth, accent, hem=286, bulk=0)
    elif outfit == "armor":
        pants(draw, (42, 44, 56))
        coat_body(draw, cloth, accent, hem=300, bulk=16)
        line(draw, (112, 230), (220, 230), lift(cloth, 30), 3)
    else:
        pants(draw, spec.get("pants", (42, 46, 64)))
        coat_body(draw, cloth, accent, hem=304 if outfit == "jacket" else 312, bulk=0)
    sleeves(draw, cloth, skin, reach=78 if outfit == "armor" else 92)
    ell(draw, (146, 156, 174, 178), skin, w=1.2)
    if spec.get("scarf"):
        # Neck only. The face stays clear.
        poly(draw, [(132, 162), (190, 158), (198, 186), (160, 194), (124, 184)], spec["scarf"])
    draw_face(draw, spec)
    weapon(draw, spec["weapon"], spec["weapon_color"])
    return img


PEOPLE = {
    "rino": dict(skin=(236, 206, 184), hair="short", hair_color=(32, 30, 40), streak=(186, 48, 58), cloth=(36, 52, 110), accent=(186, 48, 58), outfit="coat", weapon="sword", weapon_color=(226, 230, 236), eyes=(64, 116, 176), narrow=True, pants=(28, 32, 48)),
    "mira": dict(skin=(228, 196, 176), hair="long", hair_color=(24, 78, 84), cloth=(78, 102, 72), accent=(232, 214, 170), outfit="jacket", weapon="bow", weapon_color=(150, 96, 54), eyes=(86, 140, 120), pants=(36, 40, 48), mark="band"),
    "kaito": dict(skin=(214, 170, 140), hair="bun", hair_color=(92, 58, 40), cloth=(150, 54, 58), accent=(232, 206, 150), outfit="hakama", weapon="spear", weapon_color=(220, 220, 226), eyes=(92, 64, 48), narrow=True, pants=(64, 48, 40)),
    "yuna": dict(skin=(236, 210, 200), hair="bob", hair_color=(120, 48, 78), cloth=(64, 58, 130), accent=(196, 168, 214), outfit="dress", weapon="staff", weapon_color=(180, 140, 220), eyes=(110, 80, 150), mark="ribbon"),
    "haru": dict(skin=(232, 204, 186), hair="short", hair_color=(24, 24, 28), cloth=(118, 122, 132), accent=(70, 74, 86), outfit="armor", weapon="shield", weapon_color=(168, 176, 186), eyes=(70, 86, 110), narrow=True),
    "sora": dict(skin=(240, 214, 196), hair="long", hair_color=(186, 206, 214), cloth=(236, 240, 244), accent=(126, 176, 198), outfit="robe", weapon="fan", weapon_color=(126, 186, 206), eyes=(80, 140, 170)),
    "daichi": dict(skin=(206, 164, 132), hair="spiky", hair_color=(48, 36, 32), cloth=(122, 84, 54), accent=(72, 52, 40), outfit="jacket", weapon="hammer", weapon_color=(150, 154, 162), eyes=(84, 60, 44), narrow=True, pants=(58, 46, 40)),
    "aoi": dict(skin=(230, 206, 196), hair="long", hair_color=(28, 36, 58), cloth=(150, 196, 214), accent=(240, 246, 250), outfit="coat", weapon="lance", weapon_color=(210, 236, 244), eyes=(70, 130, 160), scarf=(240, 246, 250)),
    "shin": dict(skin=(220, 186, 162), hair="hood", hair_color=(48, 52, 64), cloth=(46, 50, 62), accent=(90, 96, 112), outfit="jacket", weapon="blade", weapon_color=(200, 204, 210), eyes=(150, 86, 70), narrow=True, pants=(32, 34, 42)),
    "hana": dict(skin=(236, 204, 186), hair="braid", hair_color=(150, 84, 62), cloth=(214, 168, 162), accent=(120, 64, 72), outfit="coat", weapon="lantern", weapon_color=(240, 196, 120), eyes=(150, 96, 80), mark="flower"),
    "ryo": dict(skin=(232, 198, 176), hair="spiky", hair_color=(20, 22, 32), cloth=(28, 30, 40), accent=(186, 150, 72), outfit="jacket", weapon="dual", weapon_color=(214, 218, 224), eyes=(96, 64, 52), narrow=True, pants=(24, 26, 34)),
    "nari": dict(skin=(214, 158, 132), hair="twin", hair_color=(92, 32, 48), cloth=(128, 36, 52), accent=(212, 164, 86), outfit="hakama", weapon="flames", weapon_color=(232, 140, 70), eyes=(140, 70, 60), pants=(64, 32, 40)),
    "toka": dict(skin=(168, 112, 78), hair="short", hair_color=(36, 26, 22), cloth=(196, 132, 64), accent=(92, 48, 36), outfit="coat", weapon="drum", weapon_color=(176, 64, 58), eyes=(72, 48, 36), narrow=True),
    "kumo": dict(skin=(236, 214, 204), hair="bob", hair_color=(24, 24, 28), cloth=(176, 180, 188), accent=(96, 104, 120), outfit="coat", weapon="umbrella", weapon_color=(214, 90, 96), eyes=(70, 70, 90)),
    "ren": dict(skin=(230, 200, 180), hair="short", hair_color=(72, 140, 120), cloth=(46, 110, 112), accent=(186, 214, 196), outfit="robe", weapon="flute", weapon_color=(220, 196, 140), eyes=(60, 110, 100), narrow=True, mark="glasses"),
    "mio": dict(skin=(236, 206, 176), hair="bob", hair_color=(196, 150, 72), cloth=(176, 92, 58), accent=(240, 214, 170), outfit="dress", weapon="kite", weapon_color=(230, 96, 86), eyes=(120, 86, 50)),
    "yoru": dict(skin=(228, 208, 196), hair="long", hair_color=(236, 236, 240), cloth=(22, 22, 30), accent=(186, 190, 210), outfit="coat", weapon="moon", weapon_color=(220, 224, 236), eyes=(120, 130, 170), narrow=True, pants=(18, 18, 26)),
    "sena": dict(skin=(234, 206, 196), hair="braid", hair_color=(32, 36, 92), cloth=(28, 32, 78), accent=(230, 196, 110), outfit="dress", weapon="starbow", weapon_color=(64, 78, 150), eyes=(230, 180, 90), mark="star"),
}


def draw_king():
    spec = dict(
        skin=(238, 216, 202),
        hair="short",
        hair_color=(28, 28, 32),
        cloth=(16, 16, 20),
        accent=(24, 24, 28),
        outfit="robe",
        weapon="none",
        weapon_color=(0, 0, 0),
        eyes=(86, 96, 118),
        narrow=False,
        calm=True,
        hide_mouth=False,
    )
    img, draw = canvas()
    backdrop_shadow(draw)
    hair_back(draw, "short", (28, 28, 32))
    # Black thobe to the ankles, closed from collar to hem.
    skirt(draw, (12, 12, 16), 236)
    poly(draw, [(126, 170), (194, 170), (186, 252), (134, 252)], (16, 16, 20))
    sleeves(draw, (12, 12, 16), spec["skin"], reach=96)
    draw_face(draw, spec)
    # Scarf sits under the mouth and covers the chin, then wraps the neck with one tail on the chest.
    poly(draw, [(124, 156), (198, 152), (192, 184), (160, 192), (122, 180)], (8, 8, 12))
    poly(draw, [(178, 164), (210, 178), (196, 250), (172, 236)], (8, 8, 12))
    line(draw, (136, 166), (186, 162), (32, 32, 38), 1.4)
    return img


def draw_swallow():
    img, draw = canvas()
    backdrop_shadow(draw)
    poly(draw, [(70, 230), (160, 150), (250, 230), (160, 200)], (48, 56, 72))
    poly(draw, [(110, 220), (160, 170), (150, 210)], (120, 150, 170))
    ell(draw, (150, 140, 210, 190), (36, 40, 52))
    ell(draw, (176, 150, 196, 168), (250, 220, 120))
    ell(draw, (186, 156, 192, 162), (30, 24, 28), outline=(30, 24, 28), w=0)
    poly(draw, [(196, 160), (250, 168), (196, 178)], (214, 140, 70))
    return img


def draw_paper():
    img, draw = canvas()
    backdrop_shadow(draw)
    poly(draw, [(120, 150), (200, 150), (214, 300), (106, 300)], (236, 228, 196))
    poly(draw, [(150, 80), (170, 80), (180, 156), (140, 156)], (236, 228, 196))
    ell(draw, (142, 48, 178, 92), (250, 242, 220))
    line(draw, (148, 68), (158, 66), (40, 40, 50), 1.5)
    line(draw, (166, 66), (176, 68), (40, 40, 50), 1.5)
    line(draw, (230, 40), (210, 300), (180, 90, 70), 3)
    poly(draw, [(230, 28), (248, 58), (214, 52)], (200, 80, 70))
    return img


def draw_bow_turret():
    img, draw = canvas()
    backdrop_shadow(draw)
    poly(draw, [(70, 300), (250, 300), (280, 392), (40, 392)], (120, 112, 100))
    poly(draw, [(100, 318), (220, 318), (236, 360), (84, 360)], (176, 154, 126))
    # Upright bow, string facing the enemy, mounted on the stone.
    line(draw, (160, 300), (160, 150), (96, 70, 48), 7)
    line(draw, (160, 150), (108, 70), (96, 70, 48), 7)
    line(draw, (160, 150), (212, 70), (96, 70, 48), 7)
    line(draw, (108, 78), (212, 78), (230, 220, 190), 2)
    poly(draw, [(154, 70), (166, 70), (160, 40)], (210, 180, 90))
    ell(draw, (142, 250, 178, 286), (90, 64, 48))
    return img


def draw_cannon():
    img, draw = canvas()
    backdrop_shadow(draw)
    poly(draw, [(46, 318), (274, 318), (296, 400), (24, 400)], (108, 104, 100))
    poly(draw, [(78, 300), (150, 300), (140, 360), (60, 360)], (150, 110, 72))
    # Barrel aimed upward, one solid piece.
    poly(draw, [(150, 250), (168, 250), (210, 120), (188, 112)], (150, 146, 138))
    ell(draw, (176, 96, 222, 140), (70, 68, 74))
    ell(draw, (188, 108, 210, 128), (40, 38, 44), outline=(40, 38, 44), w=1)
    ell(draw, (120, 330, 200, 372), (70, 66, 62))
    return img


def draw_nest():
    img, draw = canvas()
    backdrop_shadow(draw)
    poly(draw, [(80, 250), (240, 250), (200, 300), (120, 300)], (110, 74, 52))
    poly(draw, [(120, 300), (200, 300), (186, 340), (134, 340)], (150, 110, 72))
    ell(draw, (130, 250, 190, 300), (86, 58, 44))
    for cx, col in ((120, (48, 56, 72)), (168, (70, 80, 96)), (210, (48, 56, 72))):
        poly(draw, [(cx - 18, 248), (cx, 228), (cx + 18, 248), (cx, 240)], col)
        ell(draw, (cx - 6, 232, cx + 6, 244), (255, 214, 140))
    return img


def draw_gate():
    img, draw = canvas()
    backdrop_shadow(draw)
    poly(draw, [(70, 120), (250, 120), (236, 150), (84, 150)], (176, 92, 86))
    poly(draw, [(96, 150), (124, 150), (124, 360), (96, 360)], (214, 186, 150))
    poly(draw, [(196, 150), (224, 150), (224, 360), (196, 360)], (214, 186, 150))
    poly(draw, [(124, 168), (196, 168), (196, 330), (124, 330)], (236, 224, 190))
    line(draw, (140, 190), (140, 310), (190, 150, 130), 2)
    line(draw, (180, 190), (180, 310), (190, 150, 130), 2)
    line(draw, (128, 240), (192, 240), (190, 150, 130), 2)
    return img


def draw_dew():
    img, draw = canvas()
    backdrop_shadow(draw)
    ell(draw, (110, 70, 210, 250), (170, 220, 200, 180), outline=(70, 120, 110), w=3)
    ell(draw, (130, 100, 190, 180), (210, 245, 230), outline=(210, 245, 230), w=0)
    poly(draw, [(146, 48), (174, 48), (180, 84), (140, 84)], (120, 150, 130))
    # Mist rings, the spell's radius made visible.
    ell(draw, (70, 250, 250, 390), (120, 190, 160, 40), outline=(90, 160, 130, 180), w=3)
    ell(draw, (100, 280, 220, 370), (180, 230, 190, 50), outline=(200, 255, 220, 0), w=0)
    return img


def draw_stone():
    img = Image.new("RGBA", (sc(200), sc(160)), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    poly(draw, [(30, 90), (70, 40), (140, 28), (180, 70), (160, 120), (80, 132)], (168, 160, 148))
    poly(draw, [(70, 48), (130, 36), (150, 78), (90, 86)], (196, 188, 176), outline=(196, 188, 176), w=1)
    line(draw, (80, 70), (120, 110), (110, 100, 92), 2)
    line(draw, (130, 60), (150, 100), (110, 100, 92), 2)
    out = img.resize((200, 160), Image.Resampling.LANCZOS)
    return out


def draw_icon():
    img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((8, 8, 248, 248), radius=58, fill=(22, 16, 48, 255))
    d.ellipse((46, 46, 210, 210), outline=(228, 178, 84, 255), width=16)
    d.ellipse((78, 78, 178, 178), outline=(120, 108, 86, 255), width=6)
    # Ki flame.
    d.polygon([(128, 58), (158, 118), (128, 102), (98, 118)], fill=(255, 246, 226, 255))
    d.polygon([(128, 74), (146, 110), (128, 98), (110, 110)], fill=(126, 224, 198, 255))
    d.rounded_rectangle((108, 150, 148, 214), radius=10, fill=(14, 14, 18, 255))
    d.ellipse((114, 124, 142, 154), fill=(236, 214, 198, 255))
    d.ellipse((120, 134, 126, 140), fill=(70, 78, 96, 255))
    d.ellipse((130, 134, 136, 140), fill=(70, 78, 96, 255))
    d.polygon([(112, 148), (144, 148), (148, 166), (108, 164)], fill=(10, 10, 14, 255))
    return img


def draw_plaza():
    img = Image.new("RGB", (900, 1400), (214, 178, 136))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 899, 1399), fill=(168, 124, 86))
    d.rectangle((34, 34, 865, 1365), fill=(214, 178, 136))
    d.rectangle((48, 48, 851, 1351), outline=(120, 86, 58), width=6)
    tile = 72
    for y in range(64, 1320, tile):
        for x in range(64, 820, tile):
            odd = ((x // tile) + (y // tile)) % 2 == 0
            base = (228, 198, 158) if odd else (206, 168, 124)
            d.rectangle((x + 3, y + 3, x + tile - 6, y + tile - 6), fill=base)
            if (x // tile + y // tile) % 4 == 0:
                star_draw(d, x + tile / 2, y + tile / 2, 14, (186, 142, 98))
    # Open center, no water. A stone medallion only.
    d.ellipse((330, 560, 570, 840), outline=(150, 108, 70), width=8)
    d.ellipse((370, 610, 530, 790), outline=(176, 136, 96), width=3)
    star_draw(d, 450, 700, 36, (176, 132, 90))
    # Mid line is only a joint in the paving.
    d.line((70, 700, 830, 700), fill=(168, 124, 88), width=4)
    for lx, ly in ((92, 92), (808, 92), (92, 1308), (808, 1308)):
        d.rectangle((lx - 16, ly - 40, lx + 16, ly + 8), fill=(92, 64, 48))
        d.polygon([(lx - 22, ly - 40), (lx, ly - 70), (lx + 22, ly - 40)], fill=(196, 92, 64))
        d.ellipse((lx - 10, ly - 58, lx + 10, ly - 38), fill=(255, 196, 110))
    # Side arches, decorative, not bridges and not towers that shoot.
    for y in (280, 1040):
        d.arc((40, y, 150, y + 120), 270, 90, fill=(120, 84, 58), width=8)
        d.arc((750, y, 860, y + 120), 90, 270, fill=(120, 84, 58), width=8)
    return img


def star_draw(d, cx, cy, r, color):
    import math
    pts = []
    for i in range(8):
        ang = -math.pi / 2 + i * math.pi / 4
        rad = r if i % 2 == 0 else r * 0.42
        pts.append((cx + rad * math.cos(ang), cy + rad * math.sin(ang)))
    d.polygon(pts, fill=color)


def draw_chest(open_=False):
    img = Image.new("RGBA", (360, 300), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((40, 110, 320, 260), radius=18, fill=(164, 36, 48, 255))
    d.rounded_rectangle((52, 122, 308, 248), radius=14, fill=(196, 52, 64, 255))
    if open_:
        d.polygon([(48, 120), (180, 40), (312, 120), (300, 140), (180, 70), (60, 140)], fill=(140, 28, 40, 255))
        d.ellipse((130, 150, 230, 210), fill=(255, 206, 110, 255))
        d.polygon([(180, 160), (196, 186), (180, 180), (164, 186)], fill=(255, 244, 210, 255))
    else:
        d.pieslice((48, 48, 312, 180), 180, 360, fill=(140, 28, 40, 255))
        d.pieslice((64, 64, 296, 168), 180, 360, fill=(186, 48, 60, 255))
        d.rounded_rectangle((164, 150, 196, 200), radius=6, fill=(228, 184, 90, 255))
    d.rectangle((70, 168, 290, 182), fill=(120, 24, 36, 255))
    return img


def main():
    import os
    root = os.path.join(os.path.dirname(__file__), "..", "assets", "arena")
    os.makedirs(root, exist_ok=True)
    for name, spec in PEOPLE.items():
        if spec["weapon"] == "none":
            continue
        finish(draw_person(spec), os.path.join(root, f"{name}.png"))
        print(name)
    finish(draw_king(), os.path.join(root, "king.png"))
    finish(draw_swallow(), os.path.join(root, "swallow.png"))
    finish(draw_paper(), os.path.join(root, "paper.png"))
    finish(draw_bow_turret(), os.path.join(root, "bow.png"))
    finish(draw_cannon(), os.path.join(root, "cannon.png"))
    finish(draw_nest(), os.path.join(root, "nest.png"))
    finish(draw_gate(), os.path.join(root, "gate.png"))
    finish(draw_dew(), os.path.join(root, "dew.png"))
    draw_stone().save(os.path.join(root, "stone.png"))
    draw_icon().save(os.path.join(root, "icon.png"))
    draw_plaza().save(os.path.join(root, "plaza.png"), quality=95)
    draw_chest(False).save(os.path.join(root, "chest.png"))
    draw_chest(True).save(os.path.join(root, "chest_open.png"))
    print("done", root)


if __name__ == "__main__":
    main()
