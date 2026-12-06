#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""مولّد السبرايتات البرمجي — بكسل آرت 16x16 بلوحة Kenney Tiny.
يولّد assets/gen/sprites.png (أطلس) + sprites.json (الاسم → عمود/صف)."""
import json, os
from PIL import Image, ImageDraw

P = {
    "ink":    (63, 38, 49, 255),
    "ink2":   (119, 56, 51, 255),
    "grass":  (132, 198, 105, 255),
    "grass2": (78, 151, 76, 255),
    "grass3": (71, 159, 74, 255),
    "soil":   (234, 165, 108, 255),
    "soil2":  (207, 130, 84, 255),
    "soil3":  (189, 108, 74, 255),
    "red":    (195, 75, 53, 255),
    "red2":   (170, 44, 35, 255),
    "cream":  (254, 201, 156, 255),
    "cream2": (253, 214, 180, 255),
    "white":  (255, 255, 255, 255),
    "slate":  (139, 155, 180, 255),
    "slate2": (82, 96, 124, 255),
    "water":  (90, 130, 190, 255),
    "water2": (64, 100, 160, 255),
    "yellow": (253, 190, 83, 255),
    "orange": (227, 134, 40, 255),
    "wood":   (157, 106, 68, 255),
    "wood2":  (118, 59, 54, 255),
    "leaf":   (93, 168, 84, 255),
    "purple": (155, 109, 214, 255),
    "purple2":(110, 70, 160, 255),
    "skin":   (240, 190, 150, 255),
    "blue":   (92, 130, 200, 255),
    "gray":   (192, 203, 220, 255),
    "heart_dark": (58, 26, 40, 255),
    "heart":      (154, 48, 74, 255),
    "heart2":     (196, 106, 138, 255),
    "heart_glow": (232, 150, 175, 255),
    "none":   (0, 0, 0, 0),
}

SIZE = 16
COLS = 16
sprites = []          # (name, Image)
cursor = [0, 0]       # col, row
atlas_w = COLS * SIZE


def new_tile():
    return Image.new("RGBA", (SIZE, SIZE), P["none"])


def px(d, x, y, c):
    if 0 <= x < SIZE and 0 <= y < SIZE:
        d.point((x, y), P.get(c, c))


def rect(d, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px(d, x, y, c)


def ellipse(d, x0, y0, x1, y1, c, fill=True):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            nx = (2 * x - x0 - x1) / max(1, (x1 - x0))
            ny = (2 * y - y0 - y1) / max(1, (y1 - y0))
            v = nx * nx + ny * ny
            if (fill and v <= 1.0) or (not fill and 0.55 <= v <= 1.0):
                px(d, x, y, c)


def line(d, x0, y0, x1, y1, c):
    steps = max(abs(x1 - x0), abs(y1 - y0)) + 1
    for i in range(steps):
        t = i / max(1, steps - 1)
        px(d, round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), c)


def outline(d, c):
    for i in range(SIZE):
        if d.getpixel((i, 0))[3] > 0 and d.getpixel((i, 1))[3] == 0:
            px(d, i, 0, c)
    # بسيطة: تُستخدم يدوياً عند الحاجة


def save(name, img):
    sprites.append((name, img))


def T(name):
    img = new_tile()
    d = ImageDraw.Draw(img)
    return img, d


# ---------------------------------------------------------------- المزارع (8 اتجاهات/إطارات)
def farmer(dir_char, frame):
    img, d = T(dir_char + "_" + str(frame))
    skin, hair = "skin", "ink2"
    shirt = "grass2"
    pants = "slate2"
    leg_shift = 0 if frame == 0 else 1
    # أرجل
    if dir_char in ("down", "up"):
        rect(d, 5, 12 - leg_shift, 6, 14, pants)
        rect(d, 9, 12 - (1 - leg_shift), 10, 14, pants)
    else:
        rect(d, 6, 12 - leg_shift, 7, 14, pants)
        rect(d, 9, 12 - (1 - leg_shift), 10, 14, pants)
    # جسم
    rect(d, 5, 8, 10, 12, shirt)
    rect(d, 4, 9, 4, 11, shirt)
    rect(d, 11, 9, 11, 11, shirt)
    # رأس
    rect(d, 5, 3, 10, 7, skin)
    rect(d, 4, 2, 11, 3, hair)
    if dir_char == "up":
        rect(d, 5, 3, 10, 6, hair)
    elif dir_char == "down":
        px(d, 6, 5, "ink"); px(d, 9, 5, "ink")
    elif dir_char == "left":
        px(d, 5, 5, "ink"); rect(d, 5, 3, 6, 4, hair)
    else:
        px(d, 10, 5, "ink"); rect(d, 9, 3, 10, 4, hair)
    return img

for dc in ("down", "up", "left", "right"):
    for f in (0, 1):
        save("farmer_" + dc + "_" + str(f), farmer(dc, f))

# ---------------------------------------------------------------- الحيوانات
def chicken(frame):
    img, d = T("chicken_" + str(frame))
    bob = 0 if frame == 0 else 1
    rect(d, 5, 6 - bob, 11, 11 - bob, "white")
    rect(d, 10, 3 - bob, 13, 6 - bob, "white")
    px(d, 13, 4 - bob, "ink")
    rect(d, 12, 2 - bob, 13, 2 - bob, "red")
    rect(d, 4, 8 - bob, 5, 9 - bob, "red")
    rect(d, 6, 11, 7, 13 + bob - bob, "orange")
    rect(d, 9, 11, 10, 13, "orange")
    px(d, 6, 7 - bob, "ink")
    return img

def cow(frame):
    img, d = T("cow_" + str(frame))
    bob = 0 if frame == 0 else 1
    rect(d, 2, 5 - bob, 12, 11, "cream")
    rect(d, 3, 6 - bob, 5, 8, "ink")
    rect(d, 8, 7 - bob, 11, 9, "ink")
    rect(d, 11, 3 - bob, 14, 6 - bob, "cream")
    px(d, 13, 4 - bob, "ink"); px(d, 14, 5 - bob, "ink")
    rect(d, 13, 6 - bob, 14, 7 - bob, "skin")
    rect(d, 3, 11, 4, 13 + bob, "ink")
    rect(d, 10, 11, 11, 13 + bob, "ink")
    px(d, 11, 4 - bob, "ink")
    return img

save("chicken_0", chicken(0)); save("chicken_1", chicken(1))
save("cow_0", cow(0)); save("cow_1", cow(1))

# ---------------------------------------------------------------- التربة والمحاصيل
def soil(state):
    img, d = T("soil_" + state)
    base = {"dry": "soil", "tilled": "soil2", "watered": "soil3", "grass": "grass"}[state]
    rect(d, 0, 0, 15, 15, base)
    dark = {"dry": "soil2", "tilled": "soil3", "watered": "ink2", "grass": "grass2"}[state]
    if state in ("tilled", "watered"):
        for y in (3, 7, 11):
            rect(d, 1, y, 14, y, dark)
    elif state == "dry":
        for x, y in ((3, 3), (9, 5), (5, 10), (12, 12)):
            px(d, x, y, dark)
    else:
        for x, y in ((2, 4), (6, 2), (11, 7), (4, 12), (13, 13), (8, 9)):
            px(d, x, y, "grass2")
    return img

save("soil_grass", soil("grass"))
save("soil_dry", soil("dry"))
save("soil_tilled", soil("tilled"))
save("soil_watered", soil("watered"))

def crop(kind, stage):
    img, d = T("crop_" + kind + "_" + str(stage))
    stem = "grass3" if kind == "turnip" else "purple"
    bulb = "cream" if kind == "turnip" else "purple"
    h = [3, 5, 7, 9][stage]
    for i in range(h):
        px(d, 8, 15 - i, stem)
        if stage >= 1:
            px(d, 7, 15 - i, stem); px(d, 9, 15 - i, "grass2" if kind == "turnip" else "purple2")
    if stage >= 2:
        rect(d, 6, 14, 10, 15, bulb if stage == 3 else "grass2")
        if stage == 3:
            px(d, 8, 13, bulb)
            px(d, 6, 14, "white"); px(d, 10, 14, "white")
    return img

for k in ("turnip", "moonroot"):
    for s in range(4):
        save("crop_" + k + "_" + str(s), crop(k, s))

# ---------------------------------------------------------------- الأشجار والنباتات
img, d = T("tree")
rect(d, 7, 10, 8, 14, "wood2")
ellipse(d, 2, 1, 13, 10, "grass2")
ellipse(d, 4, 2, 11, 7, "grass3")
px(d, 5, 3, "leaf"); px(d, 10, 5, "leaf")
save("tree", img)

img, d = T("bush")
ellipse(d, 3, 6, 12, 14, "grass2")
ellipse(d, 5, 5, 10, 9, "grass3")
for x, y in ((6, 8), (10, 10), (5, 11)):
    px(d, x, y, "red")
save("bush", img)

img, d = T("mushroom")
rect(d, 7, 10, 8, 14, "cream")
ellipse(d, 4, 5, 11, 9, "red")
px(d, 6, 6, "white"); px(d, 9, 8, "white")
save("mushroom", img)

img, d = T("wood_pile")
rect(d, 1, 8, 14, 11, "wood")
rect(d, 2, 5, 13, 8, "wood2")
line(d, 2, 8, 13, 8, "ink2")
line(d, 2, 5, 13, 5, "ink2")
rect(d, 3, 9, 4, 10, "soil"); rect(d, 11, 6, 12, 7, "soil")
save("wood_pile", img)

img, d = T("beehive")
ellipse(d, 4, 4, 11, 13, "orange")
line(d, 4, 7, 11, 7, "yellow")
line(d, 4, 10, 11, 10, "yellow")
rect(d, 7, 2, 8, 3, "ink2")
px(d, 3, 3, "yellow"); px(d, 12, 5, "yellow")
save("beehive", img)

img, d = T("salt_flat")
rect(d, 1, 9, 14, 14, "gray")
rect(d, 2, 7, 13, 9, "white")
for x, y in ((4, 6), (9, 5), (12, 7)):
    px(d, x, y, "slate")
save("salt_flat", img)

# ---------------------------------------------------------------- المباني والمزايا
img, d = T("well")
ellipse(d, 2, 9, 13, 14, "slate")
ellipse(d, 3, 8, 12, 12, "slate2")
rect(d, 6, 9, 9, 11, "water")
rect(d, 3, 2, 4, 8, "wood2")
rect(d, 11, 2, 12, 8, "wood2")
rect(d, 2, 1, 13, 2, "red")
save("well", img)

def portal(frame):
    img, d = T("portal_" + str(frame))
    glow = "purple" if frame == 0 else "slate"
    rect(d, 2, 3, 4, 14, "slate2")
    rect(d, 11, 3, 13, 14, "slate2")
    rect(d, 2, 1, 13, 3, "slate2")
    ellipse(d, 5, 4, 10, 13, glow, fill=False)
    for x, y in ((6, 6), (9, 8), (7, 11), (8, 5)) if frame == 0 else ((7, 7), (6, 10), (9, 5)):
        px(d, x, y, "white")
    return img

save("portal_0", portal(0)); save("portal_1", portal(1))

img, d = T("altar")
rect(d, 2, 11, 13, 14, "slate")
rect(d, 4, 7, 11, 11, "slate2")
ellipse(d, 6, 2, 9, 6, "yellow")
px(d, 7, 3, "white")
save("altar", img)

img, d = T("bed")
rect(d, 1, 3, 14, 14, "wood")
rect(d, 2, 4, 13, 13, "red")
rect(d, 2, 4, 13, 7, "white")
rect(d, 1, 2, 14, 3, "wood2")
save("bed", img)

img, d = T("radio")
rect(d, 3, 4, 12, 13, "wood2")
rect(d, 4, 5, 11, 9, "cream")
ellipse(d, 5, 10, 7, 12, "ink2", fill=False)
rect(d, 9, 10, 11, 12, "orange")
rect(d, 10, 0, 11, 3, "slate")
save("radio", img)

img, d = T("shop_counter")
rect(d, 1, 6, 14, 14, "wood")
rect(d, 1, 5, 14, 6, "wood2")
rect(d, 3, 8, 12, 12, "soil2")
save("shop_counter", img)

img, d = T("sign")
rect(d, 7, 9, 8, 14, "wood2")
rect(d, 2, 3, 13, 9, "wood")
line(d, 4, 5, 11, 5, "ink2")
line(d, 4, 7, 9, 7, "ink2")
save("sign", img)

img, d = T("coop")
rect(d, 2, 6, 13, 14, "red")
rect(d, 1, 3, 14, 6, "red2")
rect(d, 6, 9, 9, 14, "ink2")
rect(d, 4, 7, 5, 8, "yellow")
rect(d, 10, 7, 11, 8, "yellow")
save("coop", img)

img, d = T("fishing_spot")
ellipse(d, 1, 8, 14, 14, "water")
ellipse(d, 2, 9, 13, 13, "water2")
line(d, 8, 1, 8, 7, "slate")
ellipse(d, 7, 7, 9, 9, "red")
save("fishing_spot", img)

# ---------------------------------------------------------------- العناصر والأدوات
def item_base(d):
    pass

img, d = T("egg")
ellipse(d, 5, 4, 10, 13, "cream")
px(d, 6, 5, "white"); px(d, 9, 8, "cream2")
save("egg", img)

img, d = T("egg_moon")
ellipse(d, 5, 4, 10, 13, "cream")
ellipse(d, 6, 6, 9, 10, "yellow", fill=False)
save("egg_moon", img)

img, d = T("milk")
rect(d, 5, 6, 10, 13, "white")
rect(d, 6, 3, 9, 5, "slate")
rect(d, 6, 8, 9, 10, "blue")
save("milk", img)

img, d = T("wool")
ellipse(d, 4, 5, 11, 12, "white")
ellipse(d, 5, 6, 10, 11, "gray")
save("wool", img)

img, d = T("feed")
rect(d, 3, 7, 12, 13, "soil2")
rect(d, 4, 5, 11, 7, "soil")
px(d, 6, 4, "yellow"); px(d, 9, 4, "yellow")
save("feed", img)

def fish(rare):
    img, d = T("fish_rare" if rare else "fish")
    c = "yellow" if rare else "slate"
    ellipse(d, 3, 6, 11, 10, c)
    line(d, 12, 5, 14, 8, c)
    line(d, 14, 8, 12, 11, c)
    px(d, 5, 7, "ink")
    return img

save("fish", fish(False)); save("fish_rare", fish(True))

img, d = T("turnip_item")
ellipse(d, 5, 7, 10, 13, "cream")
line(d, 7, 3, 8, 6, "grass3")
line(d, 9, 4, 8, 6, "grass2")
save("turnip_item", img)

img, d = T("berry")
ellipse(d, 4, 6, 8, 11, "red")
ellipse(d, 7, 7, 11, 12, "red2")
line(d, 7, 3, 8, 5, "grass3")
save("berry", img)

img, d = T("honey")
rect(d, 4, 6, 11, 13, "orange")
rect(d, 5, 4, 10, 5, "wood2")
rect(d, 6, 8, 9, 10, "yellow")
save("honey", img)

img, d = T("wood_item")
rect(d, 2, 6, 13, 9, "wood")
rect(d, 3, 10, 12, 12, "wood2")
px(d, 4, 7, "soil"); px(d, 11, 11, "soil")
save("wood_item", img)

img, d = T("salt_item")
ellipse(d, 5, 6, 10, 12, "white")
px(d, 7, 8, "slate"); px(d, 9, 9, "gray")
save("salt_item", img)

img, d = T("mushroom_item")
ellipse(d, 5, 6, 10, 9, "red")
rect(d, 7, 10, 8, 13, "cream")
save("mushroom_item", img)

img, d = T("depth_crystal")
line(d, 8, 2, 11, 8, "slate")
line(d, 11, 8, 8, 14, "slate")
line(d, 8, 14, 5, 8, "slate")
line(d, 5, 8, 8, 2, "slate")
line(d, 8, 4, 9, 8, "white")
save("depth_crystal", img)

img, d = T("depth_bone")
line(d, 4, 11, 11, 4, "white")
ellipse(d, 10, 2, 13, 5, "gray")
ellipse(d, 2, 10, 5, 13, "gray")
save("depth_bone", img)

img, d = T("rope_coil")
ellipse(d, 3, 4, 12, 13, "wood", fill=False)
ellipse(d, 5, 6, 10, 11, "soil2", fill=False)
save("rope_coil", img)

img, d = T("moonroot_item")
ellipse(d, 5, 8, 10, 13, "purple")
line(d, 8, 3, 8, 7, "purple2")
px(d, 6, 3, "purple"); px(d, 10, 4, "purple")
save("moonroot_item", img)

# الأدوات
img, d = T("tool_hoe")
line(d, 4, 13, 11, 4, "wood")
rect(d, 10, 2, 13, 4, "slate")
save("tool_hoe", img)

img, d = T("tool_can")
rect(d, 4, 6, 11, 13, "slate")
rect(d, 11, 5, 13, 6, "slate2")
line(d, 12, 7, 14, 9, "blue")
rect(d, 6, 4, 9, 5, "slate2")
save("tool_can", img)

img, d = T("tool_rod")
line(d, 4, 13, 12, 2, "wood")
line(d, 12, 2, 14, 6, "slate")
ellipse(d, 13, 7, 14, 8, "red")
save("tool_rod", img)

img, d = T("tool_knife")
line(d, 5, 11, 10, 6, "gray")
line(d, 10, 6, 12, 3, "white")
line(d, 3, 13, 6, 10, "wood2")
save("tool_knife", img)

img, d = T("tool_bells")
rect(d, 6, 3, 9, 4, "wood2")
ellipse(d, 5, 5, 8, 9, "yellow")
ellipse(d, 8, 6, 11, 10, "yellow")
px(d, 6, 10, "orange"); px(d, 9, 11, "orange")
save("tool_bells", img)

img, d = T("tool_scythe")
line(d, 4, 13, 9, 5, "wood")
line(d, 9, 5, 13, 3, "slate")
line(d, 13, 3, 13, 6, "white")
save("tool_scythe", img)

# ---------------------------------------------------------------- رموز الأقمار التسعة
moon_glyphs = {
    "moon_1": "circle", "moon_2": "sprout", "moon_3": "bell", "moon_4": "bone",
    "moon_5": "wave", "moon_6": "drop", "moon_7": "cup", "moon_8": "cloud", "moon_9": "crescent",
}
for name, g in moon_glyphs.items():
    img, d = T(name)
    ellipse(d, 3, 3, 12, 12, "yellow", fill=False)
    if g == "circle":
        ellipse(d, 6, 6, 9, 9, "yellow")
    elif g == "sprout":
        line(d, 8, 11, 8, 6, "yellow")
        px(d, 6, 7, "yellow"); px(d, 10, 6, "yellow")
    elif g == "bell":
        ellipse(d, 5, 5, 10, 10, "yellow")
        px(d, 7, 12, "yellow"); px(d, 8, 12, "yellow")
    elif g == "bone":
        line(d, 5, 10, 10, 5, "yellow")
        px(d, 4, 11, "yellow"); px(d, 11, 4, "yellow")
    elif g == "wave":
        line(d, 4, 8, 6, 6, "yellow"); line(d, 6, 6, 8, 8, "yellow")
        line(d, 8, 8, 10, 6, "yellow"); line(d, 10, 6, 12, 8, "yellow")
    elif g == "drop":
        line(d, 8, 4, 10, 9, "yellow"); line(d, 10, 9, 8, 12, "yellow")
        line(d, 8, 12, 6, 9, "yellow"); line(d, 6, 9, 8, 4, "yellow")
    elif g == "cup":
        rect(d, 5, 6, 10, 10, "yellow")
        rect(d, 7, 11, 8, 12, "yellow")
    elif g == "cloud":
        ellipse(d, 4, 7, 7, 10, "yellow")
        ellipse(d, 6, 6, 10, 9, "yellow")
        ellipse(d, 9, 7, 12, 10, "yellow")
    elif g == "crescent":
        ellipse(d, 4, 4, 11, 11, "yellow")
        ellipse(d, 6, 3, 12, 10, (45, 45, 70, 255))
    save(name, img)

# ---------------------------------------------------------------- تأثيرات
for f in range(3):
    img, d = T("sparkle_" + str(f))
    r = 2 + f
    c = ["white", "yellow", "orange"][f]
    for dx, dy in ((0, -r), (0, r), (-r, 0), (r, 0)):
        line(d, 8, 8, 8 + dx, 8 + dy, c)
    px(d, 8, 8, "white")
    save("sparkle_" + str(f), img)

img, d = T("shadow")
ellipse(d, 2, 5, 13, 10, (63, 38, 49, 90))
save("shadow", img)

# ---------------------------------------------------------------- قلب الصمت (M11)
for f in range(3):
    img, d = T("heart_vein_" + str(f))
    # خط متموّج داكن ينبض: سماكة العرق تتغير مع الإطار
    for y in range(16):
        x = 8 + (2 if (y // 4) % 2 == 0 else -2)
        c = "heart" if (y + f) % 3 == 0 else "heart_dark"
        rect(d, x - 1 - f, y, x + 1 + f, y, c)
    if f == 2:
        px(d, 6, 3, "heart_glow")
        px(d, 11, 12, "heart_glow")
    save("heart_vein_" + str(f), img)

img, d = T("heart_crystal")
line(d, 8, 1, 3, 8, "heart_dark")
line(d, 8, 1, 13, 8, "heart_dark")
line(d, 3, 8, 8, 14, "heart_dark")
line(d, 13, 8, 8, 14, "heart_dark")
rect(d, 3, 8, 13, 8, "heart_dark")
ellipse(d, 6, 6, 10, 10, "heart")
px(d, 8, 8, "heart_glow")
px(d, 6, 7, "heart2")
save("heart_crystal", img)

img, d = T("finale_altar")
rect(d, 2, 11, 13, 14, "slate2")
rect(d, 3, 10, 12, 11, "heart_dark")
rect(d, 6, 8, 9, 10, "slate2")
ellipse(d, 5, 2, 10, 7, "heart")
rect(d, 7, 1, 8, 2, "heart2")
px(d, 6, 4, "heart_glow")
px(d, 9, 5, "heart_glow")
save("finale_altar", img)

img, d = T("witness")
ellipse(d, 4, 1, 11, 7, "heart_dark")
rect(d, 5, 4, 10, 8, "ink")
rect(d, 3, 8, 12, 14, "heart_dark")
line(d, 7, 9, 7, 13, "heart")
px(d, 6, 5, "heart_glow")
px(d, 9, 5, "heart_glow")
save("witness", img)

# ---------------------------------------------------------------- سكان القرية (M13)
# الجار العجوز — هيئة مبكرة: قبعة قش وجلباب فاتح وعصا
img, d = T("npc_elder")
rect(d, 4, 1, 11, 2, "yellow")
rect(d, 5, 2, 10, 3, "cream2")
rect(d, 6, 4, 9, 6, "skin")
px(d, 7, 5, "ink")
px(d, 8, 5, "ink")
rect(d, 6, 6, 9, 6, "gray")
rect(d, 4, 7, 11, 13, "cream")
rect(d, 6, 9, 9, 9, "wood2")
line(d, 11, 8, 12, 14, "wood")
save("npc_elder", img)

# الجار العجوز — هيئة متأخرة (الفصل 3): انحناء أعمق وعينان خاويتان وجلباب داكن
img, d = T("npc_elder_late")
rect(d, 4, 2, 11, 3, "slate2")
rect(d, 5, 3, 10, 4, "slate2")
rect(d, 6, 5, 9, 7, "gray")
px(d, 7, 6, "heart_glow")
px(d, 8, 6, "heart_glow")
rect(d, 4, 8, 11, 13, "ink")
rect(d, 6, 10, 9, 10, "heart_dark")
line(d, 11, 9, 12, 14, "wood2")
save("npc_elder_late", img)

# صاحب المتجر — هيئة مبكرة: طاقية رمادية ومريول أزرق
img, d = T("npc_shop")
rect(d, 5, 1, 10, 2, "slate")
rect(d, 6, 3, 9, 6, "skin")
px(d, 7, 5, "ink")
px(d, 8, 5, "ink")
rect(d, 4, 7, 11, 13, "blue")
rect(d, 6, 8, 9, 12, "cream2")
rect(d, 6, 12, 9, 13, "wood2")
save("npc_shop", img)

# صاحب المتجر — هيئة متأخرة: وجه باهت ومعطف داكن ورِفوف فارغة
img, d = T("npc_shop_late")
rect(d, 5, 1, 10, 2, "ink")
rect(d, 6, 3, 9, 6, "gray")
px(d, 7, 5, "ink")
px(d, 8, 5, "ink")
rect(d, 4, 7, 11, 13, "ink")
rect(d, 6, 9, 9, 9, "heart_dark")
rect(d, 6, 12, 9, 13, "heart_dark")
save("npc_shop_late", img)

# حارس الإذاعة — هيئة مبكرة: سماعة رأس وسترة بنفسجية
img, d = T("npc_radio")
line(d, 4, 2, 11, 2, "slate2")
rect(d, 3, 2, 4, 5, "slate2")
rect(d, 11, 2, 12, 5, "slate2")
rect(d, 6, 3, 9, 6, "skin")
px(d, 7, 5, "ink")
px(d, 8, 5, "ink")
rect(d, 4, 7, 11, 13, "purple")
rect(d, 6, 9, 9, 10, "yellow")
rect(d, 6, 12, 9, 13, "wood2")
save("npc_radio", img)

# حارس الإذاعة — هيئة متأخرة: تشويش ساكن يتوهج حول السماعة
img, d = T("npc_radio_late")
line(d, 4, 2, 11, 2, "ink")
rect(d, 3, 2, 4, 5, "ink")
rect(d, 11, 2, 12, 5, "ink")
rect(d, 6, 3, 9, 6, "gray")
px(d, 7, 5, "heart_glow")
px(d, 8, 5, "heart_glow")
rect(d, 4, 7, 11, 13, "purple2")
rect(d, 6, 9, 9, 10, "slate2")
px(d, 2, 6, "gray")
px(d, 13, 9, "gray")
px(d, 3, 12, "heart_glow")
save("npc_radio_late", img)

# ---------------------------------------------------------------- التجميع في أطلس
atlas = Image.new("RGBA", (atlas_w, ((len(sprites) + COLS - 1) // COLS) * SIZE), P["none"])
mapping = {}
for i, (name, img) in enumerate(sprites):
    col, row = i % COLS, i // COLS
    atlas.paste(img, (col * SIZE, row * SIZE))
    mapping[name] = {"x": col * SIZE, "y": row * SIZE, "w": SIZE, "h": SIZE}

out_dir = os.path.join(os.path.dirname(__file__), "..", "assets", "gen")
os.makedirs(out_dir, exist_ok=True)
atlas.save(os.path.join(out_dir, "sprites.png"))
with open(os.path.join(out_dir, "sprites.json"), "w", encoding="utf-8") as f:
    json.dump(mapping, f, ensure_ascii=False, indent=1)
print("sprites:", len(mapping), "| atlas:", atlas.size)

# ورقة معاينة مكبّرة
Zx = 4
prev = Image.new("RGB", (COLS * (SIZE * Zx + 8) + 8, ((len(sprites) + COLS - 1) // COLS) * (SIZE * Zx + 8) + 8), (45, 45, 70))
for i, (name, img) in enumerate(sprites):
    col, row = i % COLS, i // COLS
    big = img.resize((SIZE * Zx, SIZE * Zx), Image.NEAREST)
    prev.paste(big, (8 + col * (SIZE * Zx + 8), 8 + row * (SIZE * Zx + 8)), big)
prev.save("/workspace/silence-of-the-fields/.vibe/tool-results/gen_preview.png")
print("preview saved")
