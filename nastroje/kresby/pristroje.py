#!/usr/bin/env python3
"""Potlač prístrojov (ističe, chrániče, vypínač, bojler, reflektor, štítky) -> godot/textury/pristroje.png (atlas 1024x1024, RGBA)."""
import cairocffi as cairo, math, random, os
S = 1024
im = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
c = cairo.Context(im)
rnd = random.Random(7)
C8, CS, BR = 'Barlow Condensed ExtraBold', 'Barlow Condensed SemiBold', 'Barlow'


def rgb(h, a=1.0):
    c.set_source_rgba((h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255, a)


def text(x, y, t, font, vel, farba, stred=True, a=1.0):
    c.select_font_face(font); c.set_font_size(vel); e = c.text_extents(t)
    c.move_to(x - e[2] / 2 - e[0] if stred else x, y); rgb(farba, a); c.show_text(t)


def obd(x, y, w, h, r, farba, a=1.0, ciara=None):
    c.new_sub_path()
    for cx, cy, u in ((x + w - r, y + r, -.5), (x + w - r, y + h - r, 0), (x + r, y + h - r, .5), (x + r, y + r, 1)):
        c.arc(cx, cy, r, u * math.pi, (u + .5) * math.pi)
    c.close_path(); rgb(farba, a)
    if ciara: c.set_line_width(ciara); c.stroke()
    else: c.fill()


def znacka_istica(x, y, k, farba=0x26282b):
    """schematická značka ističa: prívod, kontakt s krížikom, oblúk (tepelná) a štvorček (magnetická spúšť)"""
    c.save(); c.translate(x, y); c.scale(k, k); rgb(farba); c.set_line_width(3)
    c.move_to(0, 0); c.line_to(0, 18); c.stroke()
    c.move_to(-4, 14); c.line_to(4, 22); c.move_to(4, 14); c.line_to(-4, 22); c.stroke()
    c.move_to(-12, 22); c.line_to(0, 46); c.line_to(0, 54); c.stroke()
    c.rectangle(-6, 54, 12, 10); c.stroke()
    c.move_to(0, 64); c.line_to(0, 68); c.arc(0, 74, 6, -math.pi / 2, math.pi / 2); c.line_to(0, 92); c.stroke()
    c.restore()


def ramik(x, y, t, vel=22):
    c.select_font_face(CS); c.set_font_size(vel); e = c.text_extents(t)
    rgb(0x26282b); c.set_line_width(2); c.rectangle(x - e[2] / 2 - 6, y - vel * .82, e[2] + 12, vel * 1.02); c.stroke(); text(x, y, t, CS, vel, 0x26282b)


def istic(x0, w, hod, pas):
    """čelo jednopólového ističa: hore je miesto na páčku, dole potlač"""
    m = x0 + w / 2
    obd(x0 + 10, 14, w - 20, 26, 5, pas); text(m, 34, hod, C8, 22, 0xffffff)
    text(m, 238, hod, C8, 56, 0x1a1c1f)
    text(m, 262, '230/400 V ~', CS, 19, 0x3a3e43)
    ramik(x0 + 40, 292, '6000'); ramik(x0 + 82, 292, '3')
    znacka_istica(x0 + w - 22, 268, .72)
    text(x0 + 52, 326, 'EN 60898-1', CS, 17, 0x5a6067)


istic(0, 140, 'B10', 0xe8821a)
istic(144, 140, 'B16', 0x2f6fd6)

# chránič s ističom, 2 moduly (35 x 45)
x0 = 288
obd(x0 + 10, 14, 260, 26, 5, 0x2a9a48); text(x0 + 140, 34, 'FI  30 mA', C8, 22, 0xffffff)
text(x0 + 70, 238, 'B16', C8, 56, 0x1a1c1f); text(x0 + 70, 264, '230 V ~', CS, 20, 0x3a3e43)
ramik(x0 + 44, 296, '6000'); ramik(x0 + 92, 296, '3')
text(x0 + 70, 330, 'EN 61009-1', CS, 17, 0x5a6067)
text(x0 + 200, 222, 'I∆n 0,03 A', C8, 25, 0x1a1c1f); text(x0 + 200, 330, 'typ A', CS, 18, 0x3a3e43)
c.save(); c.translate(x0 + 200, 246); rgb(0x26282b); c.set_line_width(2.6)
for dx in (-14, 14): c.move_to(dx, 0); c.line_to(dx, 22); c.line_to(dx - 9, 40); c.move_to(dx, 42); c.line_to(dx, 62); c.stroke()
c.save(); c.scale(1, .36); c.arc(0, 144, 28, 0, math.tau); c.restore(); c.stroke(); c.restore()
text(x0 + 200, 76, 'TEST', C8, 22, 0x1a1c1f)

# chránič s ističom 3f, 4 moduly (70 x 45)
x0, w = 572, 450
obd(x0 + 10, 12, w - 20, 24, 5, 0x2a9a48); text(x0 + w / 2, 31, 'FI  30 mA  4P', C8, 21, 0xffffff)
text(x0 + 96, 192, 'C16', C8, 52, 0x1a1c1f); text(x0 + 96, 216, '400 V ~', CS, 20, 0x3a3e43); ramik(x0 + 72, 246, '6000'); ramik(x0 + 118, 246, '3')
text(x0 + 236, 184, 'I∆n 0,03 A', C8, 25, 0x1a1c1f); text(x0 + 236, 210, 'typ A   50 Hz', CS, 18, 0x3a3e43); text(x0 + 236, 234, 'EN 61009-1', CS, 17, 0x5a6067)
for i, t in enumerate(('1', '3', '5', 'N')): text(x0 + 330 + i * 28, 178, t, C8, 18, 0x1a1c1f); text(x0 + 330 + i * 28, 262, ('2', '4', '6', 'N')[i], C8, 18, 0x1a1c1f)
rgb(0x26282b); c.set_line_width(2.4)
for i in range(4): xx = x0 + 330 + i * 28; c.move_to(xx, 184); c.line_to(xx, 200); c.line_to(xx - 9, 216); c.move_to(xx, 218); c.line_to(xx, 246); c.stroke()
c.save(); c.translate(x0 + 372, 232); c.scale(1, .16); c.arc(0, 0, 56, 0, math.tau); c.restore(); c.stroke()
text(x0 + 372, 66, 'TEST', C8, 20, 0x1a1c1f)

# hlavný vypínač, 3 moduly (52,5 x 45)
x0, y0, w = 572, 300, 336
obd(x0 + 10, y0 + 10, w - 20, 24, 5, 0xc8322a); text(x0 + w / 2, y0 + 29, 'HLAVNÝ VYPÍNAČ', C8, 20, 0xffffff)
text(x0 + 74, y0 + 206, '40 A', C8, 46, 0x1a1c1f); text(x0 + 74, y0 + 230, '400 V ~  3P', CS, 20, 0x3a3e43); text(x0 + 74, y0 + 254, 'EN 60947-3', CS, 17, 0x5a6067)
rgb(0x26282b); c.set_line_width(2.6)
for i in range(3):
    xx = x0 + 200 + i * 44; c.move_to(xx, y0 + 190); c.line_to(xx, y0 + 206); c.line_to(xx - 11, y0 + 226); c.move_to(xx, y0 + 228); c.line_to(xx, y0 + 252); c.stroke()
    text(xx, y0 + 184, str(1 + 2 * i), C8, 17, 0x1a1c1f); text(xx, y0 + 270, str(2 + 2 * i), C8, 17, 0x1a1c1f)
c.set_dash([6, 4]); c.move_to(x0 + 194, y0 + 217); c.line_to(x0 + 284, y0 + 217); c.set_line_width(2); c.stroke(); c.set_dash([])

# výstražný trojuholník
c.save(); c.translate(100, 470)
for r, f in ((96, 0x141414), (84, 0xf6cf12)):
    c.new_path()
    for i in range(3):
        u = i * math.tau / 3 - math.pi / 2; c.line_to(math.cos(u) * r, 26 + math.sin(u) * r)
    c.close_path(); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_width(12); rgb(f); c.stroke_preserve(); c.fill()
rgb(0x141414)
for i, p in enumerate([(8, -44), (-22, 16), (-3, 14), (-14, 62), (24, -2), (4, 0), (18, -40)]): (c.move_to if i == 0 else c.line_to)(*p)
c.close_path(); c.fill(); c.restore()

# teplomer bojlera (kruhový ciferník)
c.save(); c.translate(128, 700); c.new_path()
c.arc(0, 0, 126, 0, 7); rgb(0xf8f6ef); c.fill()
for a0, a1, f in ((.75, 1.25, 0x3f7fd0), (1.25, 1.85, 0x3fa85a), (1.85, 2.25, 0xd2402f)):
    c.new_path(); c.arc(0, 0, 100, a0 * math.pi, a1 * math.pi); rgb(f); c.set_line_width(12); c.stroke()
for i in range(17):
    u = math.pi * (.75 + 1.5 * i / 16); d = 24 if i % 4 == 0 else 13
    c.move_to(math.cos(u) * 118, math.sin(u) * 118); c.line_to(math.cos(u) * (118 - d), math.sin(u) * (118 - d)); rgb(0x1b1c1e); c.set_line_width(4 if i % 4 == 0 else 2); c.stroke()
    if i % 4 == 0: text(math.cos(u) * 72, math.sin(u) * 72 + 9, str(i * 5), C8, 27, 0x1b1c1e)
text(0, 70, '°C', C8, 30, 0x1b1c1e); c.restore()

# stupnica gombíka bojlera
c.save(); c.translate(390, 700); c.new_path(); c.arc(0, 0, 124, 0, 7); rgb(0xeceae3); c.fill()
for i in range(28):
    u0 = math.pi * (.75 + 1.5 * i / 28); r0 = 4 + i * .55
    c.new_path(); c.arc(0, 0, 100, u0, u0 + .13); rgb(0xd2402f if i > 17 else 0x5b6168); c.set_line_width(r0); c.stroke()
for t, u in (('0', .72), ('ECO', 1.5), ('MAX', 2.27)): text(math.cos(u * math.pi) * 98, math.sin(u * math.pi) * 98 + (34 if u != 1.5 else -4 + 40), t, C8, 24, 0x26282b)
c.restore()

# štítok bojlera
x0, y0 = 208, 372
obd(x0, y0, 356, 190, 10, 0xf7f6f1); obd(x0 + 3, y0 + 3, 350, 184, 8, 0x8e959c, 1, 2.5)
text(x0 + 18, y0 + 44, 'OHRIEVAČ VODY', C8, 36, 0x20242a, False); obd(x0 + 18, y0 + 56, 320, 4, 1, 0x2f6fd6)
for i, (a, b) in enumerate((('Objem', '80 l'), ('Príkon', '2 000 W'), ('Napätie', '230 V ~ 50 Hz'), ('Tlak', '0,6 MPa'))):
    text(x0 + 18, y0 + 88 + i * 27, a, CS, 24, 0x5a6067, False); text(x0 + 130, y0 + 88 + i * 27, b, C8, 25, 0x20242a, False)
text(x0 + 318, y0 + 168, 'IP24', C8, 26, 0x20242a)

# LED čipy reflektora: lesklá vanička, žlté čipy v mriežke
x0, y0, w, h = 572, 590, 320, 224
g = cairo.LinearGradient(x0, y0, x0 + w, y0 + h); g.add_color_stop_rgb(0, .93, .94, .95); g.add_color_stop_rgb(.5, .74, .76, .78); g.add_color_stop_rgb(1, .9, .91, .92)
c.set_source(g); c.rectangle(x0, y0, w, h); c.fill()
for a, b, d, e, f, al in ((0, 0, w, 0, 0xffffff, .35), (0, h, w, h, 0x3a3f45, .35), (0, 0, 0, h, 0x3a3f45, .16), (w, 0, w, h, 0x3a3f45, .22)):
    c.new_path(); c.move_to(x0 + a, y0 + b); c.line_to(x0 + d, y0 + e); c.line_to(x0 + (w - 46 if d == w else 46), y0 + (h - 40 if e == h else 40)); c.line_to(x0 + (46 if a == 0 else w - 46), y0 + (40 if b == 0 else h - 40)); c.close_path(); rgb(f, al); c.fill()
c.rectangle(x0 + 46, y0 + 40, w - 92, h - 80); rgb(0xf2f1ea); c.fill(); c.rectangle(x0 + 46, y0 + 40, w - 92, h - 80); rgb(0x9aa0a6); c.set_line_width(2); c.stroke()
for i in range(8):
    for j in range(5):
        x, y = x0 + 60 + i * 26, y0 + 52 + j * 25.5
        obd(x, y, 18, 16, 2.5, 0xb9bcc0); obd(x + 2, y + 2, 14, 12, 2, 0xf3d338); obd(x + 5, y + 4, 8, 6, 2, 0xffe97a)
for dx in (52, w - 62):
    for dy in (46, h - 54): c.new_path(); c.arc(x0 + dx + 4, y0 + dy + 4, 5, 0, 7); rgb(0x8a9097); c.fill()

# popisná karta rozvádzača
x0, y0, w, h = 0, 836, 640, 184
obd(x0, y0, w, h, 6, 0xf4f0e2)
text(x0 + 16, y0 + 34, 'ROZVÁDZAČ  RS1', C8, 30, 0x20242a, False); text(x0 + w - 150, y0 + 34, '3 PEN ~ 50 Hz  230/400 V  /  TN-C-S', CS, 19, 0x4a4f55)
rgb(0x6b7178); c.set_line_width(1.6)
for i in range(13): c.move_to(x0 + 16 + i * 50.6, y0 + 50); c.line_to(x0 + 16 + i * 50.6, y0 + 150)
for y in (50, 76, 150): c.move_to(x0 + 16, y0 + y); c.line_to(x0 + 16 + 12 * 50.6, y0 + y)
c.stroke()
for i in range(12): text(x0 + 41 + i * 50.6, y0 + 70, str(i + 1), C8, 19, 0x20242a)


def rukou(x, y, w_, riadky):
    for r in range(riadky):
        c.move_to(x, y + r * 16); xx = x
        while xx < x + w_ * (1 if r == 0 else .7):
            c.rel_curve_to(2, -9 - rnd.random() * 4, 4, 5, 6, -1 + rnd.random() * 2); xx += 6
        rgb(0x23408e, .85); c.set_line_width(1.7); c.stroke()


for i in (0, 3, 4, 5, 6, 8, 10): rukou(x0 + 24 + i * 50.6, y0 + 100, 34, 2)
text(x0 + 16, y0 + 172, 'Vypni hlavný vypínač a over skúšačkou, že je zariadenie bez napätia.', CS, 18, 0xa8281e, False)

# štítky strojov
def plech(x0, y0, w, h, nadpis, r):
    g = cairo.LinearGradient(x0, y0, x0 + w, y0 + h); g.add_color_stop_rgb(0, .82, .83, .84); g.add_color_stop_rgb(.45, .66, .68, .7); g.add_color_stop_rgb(1, .8, .81, .82)
    c.set_source(g); c.rectangle(x0, y0, w, h); c.fill(); obd(x0 + 5, y0 + 5, w - 10, h - 10, 5, 0x2a2e33, .8, 2)
    text(x0 + 20, y0 + 32, nadpis, C8, 27, 0x1b1e22, False)
    for i, t in enumerate(r): text(x0 + 20 + (i % 2) * (w * .48), y0 + 56 + (i // 2) * 22, t, CS, 20, 0x2a2e33, False)
    for dx in (13, w - 13):
        for dy in (13, h - 13): c.new_path(); c.arc(x0 + dx, y0 + dy, 4, 0, 7); rgb(0x4a4f55); c.fill()


plech(648, 836, 372, 88, 'SIRÉNA MOTOROVÁ', ['3 ~ 400 V 50 Hz', '1,5 kW   2 800 ot.'])
plech(648, 930, 372, 90, 'ČERPADLO', ['3 ~ 400 V 50 Hz', '1,1 kW   IP54', 'Q 60 l/min', 'H 42 m'])
# krytie IP44 so striekajúcou vodou
text(960, 700, 'IP44', C8, 46, 0x3a4047); text(960, 730, '16 A  250 V ~', CS, 21, 0x3a4047)
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/textury/pristroje.png')
im.write_to_png(out)
