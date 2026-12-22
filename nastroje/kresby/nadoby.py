#!/usr/bin/env python3
"""Vlastné kresby na debny, truhlice, kufre a cievky -> godot/textury/nadoby.png (atlas 1024x1024, RGBA)."""
import cairocffi as cairo, math, random, sys
S = 1024
im = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
c = cairo.Context(im)
rnd = random.Random(4)


def rgb(h, a=1.0):
    c.set_source_rgba((h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255, a)


def list_(x, y, uhol, dl, sir, farba, zilka=None):
    c.save(); c.translate(x, y); c.rotate(uhol)
    c.move_to(0, 0); c.curve_to(dl * .3, -sir, dl * .75, -sir * .7, dl, 0); c.curve_to(dl * .75, sir * .7, dl * .3, sir, 0, 0)
    rgb(farba); c.fill()
    if zilka is not None:
        c.move_to(dl * .08, 0); c.line_to(dl * .85, 0); rgb(zilka, .8); c.set_line_width(2); c.stroke()
    c.restore()


def tulipan(x, y, k, uhol, f1, f2, f3):
    c.save(); c.translate(x, y); c.rotate(uhol); c.scale(k, k)
    for s in (-1, 1):
        c.move_to(0, 0); c.curve_to(s * 34, -4, s * 36, -40, s * 25, -64); c.curve_to(s * 16, -48, s * 6, -40, 0, -36); c.close_path(); rgb(f1); c.fill()
    c.move_to(0, 0); c.curve_to(-22, -20, -14, -52, 0, -70); c.curve_to(14, -52, 22, -20, 0, 0); rgb(f2); c.fill()
    for i in range(3):
        c.arc(0, -18 - i * 13, 3.4 - i * .6, 0, 7); rgb(f3); c.fill()
    c.restore()


def ruzica(x, y, r, f1, f2, f3, n=8):
    for i in range(n):
        u = i * math.tau / n
        c.arc(x + math.cos(u) * r * .62, y + math.sin(u) * r * .62, r * .36, 0, 7); rgb(f1); c.fill()
    c.arc(x, y, r * .5, 0, 7); rgb(f2); c.fill()
    c.arc(x, y, r * .2, 0, 7); rgb(f3); c.fill()


def panel(x0, y0, w):
    """Maľovaný panel truhlice: džbánok s tulipánmi, symetricky, na krémovom podklade."""
    c.save(); c.translate(x0, y0); c.scale(w / 512, w / 512)
    c.rectangle(0, 0, 512, 512); c.clip()
    rgb(0xe9dcb8); c.paint()
    # rám s vlnovkou a bodkami
    rgb(0x8e2a20); c.set_line_width(9); c.rectangle(20, 20, 472, 472); c.stroke()
    rgb(0x2d5a4a); c.set_line_width(3.5); c.rectangle(34, 34, 444, 444); c.stroke()
    for sx, sy, u in ((34, 34, 0), (478, 34, math.pi / 2), (478, 478, math.pi), (34, 478, -math.pi / 2)):
        c.save(); c.translate(sx, sy); c.rotate(u); c.move_to(0, 0); c.line_to(62, 0); c.curve_to(44, 10, 10, 44, 0, 62); c.close_path(); rgb(0x2d5a4a); c.fill()
        c.arc(17, 17, 6, 0, 7); rgb(0xe3b64a); c.fill(); c.restore()
    cx = 256
    zel, zel2, cer, tm, zlt, mod = 0x2f6349, 0x86a56a, 0xb8321f, 0x7c1d18, 0xe3b64a, 0x2c4f7c
    # stonky
    c.set_line_cap(cairo.LINE_CAP_ROUND); rgb(zel)
    for s in (-1, 1):
        for (a, b, d, e, x, y, lw) in ((40, 300, 90, 270, 118, 205, 6), (60, 350, 150, 350, 158, 300, 6), (20, 260, 50, 190, 62, 132, 5)):
            c.move_to(cx, 372); c.curve_to(cx + s * a, b, cx + s * d, e, cx + s * x, y); c.set_line_width(lw); c.stroke()
    c.move_to(cx, 372); c.line_to(cx, 150); c.set_line_width(7); c.stroke()
    for s in (-1, 1):
        b = 0 if s > 0 else math.pi
        for (x, y, u, d, w_) in ((14, 300, -.75, 66, 13), (12, 250, -.95, 58, 11), (9, 205, -1.1, 46, 9), (62, 318, .15, 52, 11), (112, 322, -1.2, 44, 10), (70, 262, -1.9, 40, 9), (92, 232, -.2, 40, 9), (40, 190, -.3, 36, 8)):
            list_(cx + s * x, y, u if s > 0 else math.pi - u, d, w_, zel, zel2)
    tulipan(cx, 158, 1.35, 0, cer, 0xd8553a, zlt)
    for s in (-1, 1):
        tulipan(cx + s * 118, 212, 1.0, s * .45, mod, 0x5f86b4, zlt)
        tulipan(cx + s * 160, 306, .8, s * .95, cer, 0xd8553a, zlt)
        ruzica(cx + s * 63, 126, 21, zlt, cer, 0xf4ead0)
        ruzica(cx + s * 196, 170, 13, cer, zlt, tm, 6)
        ruzica(cx + s * 112, 402, 15, mod, zlt, tm, 7)
        list_(cx + s * 126, 404, 0 if s > 0 else math.pi, 46, 9, zel, zel2)
        list_(cx + s * 100, 404, math.pi if s > 0 else 0, 34, 8, zel, zel2)
    # srdce na stonke
    c.save(); c.translate(cx, 268); c.scale(1.15, 1.15)
    c.move_to(0, 26); c.curve_to(-46, -6, -26, -38, 0, -16); c.curve_to(26, -38, 46, -6, 0, 26); rgb(cer); c.fill_preserve(); rgb(tm); c.set_line_width(2.5); c.stroke()
    c.arc(0, -2, 4.5, 0, 7); rgb(zlt); c.fill(); c.restore()
    # džbánok
    c.move_to(cx - 26, 356); c.curve_to(cx - 20, 380, cx - 62, 392, cx - 58, 424); c.curve_to(cx - 54, 450, cx - 34, 456, cx - 30, 460); c.line_to(cx + 30, 460)
    c.curve_to(cx + 34, 456, cx + 54, 450, cx + 58, 424); c.curve_to(cx + 62, 392, cx + 20, 380, cx + 26, 356); c.close_path(); rgb(mod); c.fill()
    for s in (-1, 1):
        c.arc(cx + s * 58, 398, 17, 0, 7); rgb(mod); c.set_line_width(7); c.stroke()
    rgb(0xe9dcb8); c.set_line_width(3)
    for y in (382, 446):
        c.move_to(cx - 40, y); c.line_to(cx + 40, y); c.stroke()
    for i in range(5):
        c.arc(cx - 36 + i * 18, 415, 5.2, 0, 7); rgb(zlt); c.fill()
    # ošúchaná maľba: drobné škrabance a fľaky podkladu
    for _ in range(260):
        x, y = rnd.uniform(0, 512), rnd.uniform(0, 512); r = rnd.random() ** 3 * 7 + .6
        c.save(); c.translate(x, y); c.rotate(rnd.uniform(-.3, .3)); c.scale(rnd.uniform(1, 5), 1); c.arc(0, 0, r * .5, 0, 7); c.restore(); rgb(rnd.choice((0xd2c096, 0x6f4e30, 0xded0aa)), rnd.uniform(.25, .75)); c.fill()
    c.restore()


def text(x, y, t, font, vel, farba, vaha=cairo.FONT_WEIGHT_NORMAL, sklon=cairo.FONT_SLANT_NORMAL, a=1.0, stred=True, max_w=None):
    c.select_font_face(font, sklon, vaha); c.set_font_size(vel)
    e = c.text_extents(t)
    if max_w and e[2] > max_w:
        c.set_font_size(vel * max_w / e[2]); e = c.text_extents(t)
    c.move_to(x - (e[2] / 2 + e[0] if stred else 0), y); rgb(farba, a); c.show_text(t)


def osuchaj(x, y, w, h, n, vel=5):
    """Vygumuje fliačky z nápisu (šablóna na starom dreve a plechu)."""
    c.save(); c.rectangle(x, y, w, h); c.clip(); c.set_operator(cairo.OPERATOR_DEST_OUT)
    for _ in range(n):
        c.save(); c.translate(rnd.uniform(x, x + w), rnd.uniform(y, y + h)); c.scale(rnd.uniform(1, 4), 1); c.arc(0, 0, rnd.random() ** 2 * vel + .5, 0, 7); c.restore()
        c.set_source_rgba(0, 0, 0, rnd.uniform(.4, 1)); c.fill()
    c.restore()


def sablona(x, y, r1, r2, farba):
    c.push_group()
    text(x + 256, y + 128, r1, 'Barlow Condensed ExtraBold', 128, farba, max_w=470)
    text(x + 256, y + 212, r2, 'Barlow Condensed SemiBold', 74, farba, max_w=440)
    # mostíky šablóny
    c.set_operator(cairo.OPERATOR_DEST_OUT); c.set_source_rgba(0, 0, 0, 1)
    c.rectangle(x, y + 82, 512, 6); c.fill(); c.rectangle(x, y + 184, 512, 5); c.fill()
    c.set_operator(cairo.OPERATOR_OVER)
    osuchaj(x, y, 512, 256, 900)
    c.pop_group_to_source(); c.paint_with_alpha(.88)


panel(0, 0, 512)
sablona(512, 0, 'JRD LIPOVEC', 'SKLAD č. 2', 0x1a1612)
sablona(512, 256, 'DHZ LIPOVEC', 'VÝSTROJ', 0xf2efe6)

# kartón: fixka a značky krehké
x, y = 0, 512
c.save(); c.translate(x + 250, y + 92); c.rotate(-.035); text(0, 0, 'KUCHYŇA', 'DejaVu Sans', 74, 0x1b2a5c, max_w=400); c.set_line_width(5); c.move_to(-196, 22); c.curve_to(-60, 12, 90, 30, 200, 14); rgb(0x1b2a5c); c.stroke(); c.restore()
text(x + 250, y + 162, 'taniere + poháre', 'DejaVu Sans', 34, 0x1b2a5c, max_w=330)
c.set_line_join(cairo.LINE_JOIN_ROUND)
for i in range(2):           # šípky hore
    ax = x + 60 + i * 44; c.move_to(ax, y + 246); c.line_to(ax, y + 196); c.move_to(ax - 14, y + 211); c.line_to(ax, y + 193); c.line_to(ax + 14, y + 211); rgb(0x2a1a12, .85); c.set_line_width(7); c.stroke()
gx = x + 420                 # pohár
c.move_to(gx - 20, y + 188); c.line_to(gx + 20, y + 188); c.curve_to(gx + 20, y + 216, gx + 6, y + 220, gx + 3, y + 222); c.line_to(gx + 3, y + 240); c.line_to(gx + 16, y + 246); c.line_to(gx - 16, y + 246); c.line_to(gx - 3, y + 240); c.line_to(gx - 3, y + 222); c.curve_to(gx - 6, y + 220, gx - 20, y + 216, gx - 20, y + 188); rgb(0x2a1a12, .85); c.fill()
c.push_group_with_content(cairo.CONTENT_COLOR_ALPHA); c.pop_group()
osuchaj(0, 512, 512, 256, 220, 2)

# prepravný kufor: nálepka
x, y = 512, 512
def zaobl(x, y, w, h, r):
    c.new_sub_path(); c.arc(x + w - r, y + r, r, -math.pi / 2, 0); c.arc(x + w - r, y + h - r, r, 0, math.pi / 2); c.arc(x + r, y + h - r, r, math.pi / 2, math.pi); c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi); c.close_path()
zaobl(x + 16, y + 16, 480, 224, 18); rgb(0xf4f1e8); c.fill()
zaobl(x + 28, y + 28, 456, 200, 12); rgb(0x1d1f24); c.set_line_width(5); c.stroke()
c.rectangle(x + 30, y + 30, 452, 62); rgb(0xc33a22); c.fill()
text(x + 256, y + 78, 'KULTÚRNY DOM LIPOVEC', 'Barlow Condensed ExtraBold', 52, 0xffffff, max_w=420)
text(x + 256, y + 160, 'OZVUČENIE', 'Barlow ExtraBold', 58, 0x1d1f24, max_w=400)
text(x + 256, y + 206, 'neklopiť · nesadať · nepožičiavať', 'Barlow SemiBold', 31, 0x1d1f24, max_w=420)
osuchaj(512, 512, 512, 256, 120, 3)

# manometer
cx, cy = 128, 896
c.arc(cx, cy, 124, 0, 7); rgb(0xf6f4ee); c.fill()
for i in range(41):
    u = math.radians(135 + i * 270 / 40); d = 22 if i % 5 == 0 else 11
    c.move_to(cx + math.cos(u) * 110, cy + math.sin(u) * 110); c.line_to(cx + math.cos(u) * (110 - d), cy + math.sin(u) * (110 - d)); rgb(0x17181a); c.set_line_width(5 if i % 5 == 0 else 2.5); c.stroke()
    if i % 10 == 0:
        text(cx + math.cos(u) * 70, cy + math.sin(u) * 70 + 10, str(i // 10 * 4), 'Barlow SemiBold', 30, 0x17181a)
c.new_sub_path(); c.arc(cx, cy, 104, math.radians(338), math.radians(405)); rgb(0xc8281c); c.set_line_width(9); c.stroke()
text(cx, cy + 62, 'bar', 'Barlow SemiBold', 26, 0x17181a)
u = math.radians(147); c.move_to(cx - math.cos(u) * 20, cy - math.sin(u) * 20); c.line_to(cx + math.cos(u) * 92, cy + math.sin(u) * 92); rgb(0x17181a); c.set_line_width(7); c.stroke()
c.arc(cx, cy, 12, 0, 7); c.fill()

# straty a nálezy
x, y = 256, 768
c.rectangle(x + 6, y + 40, 244, 176); rgb(0xf3eee0); c.fill()
c.rectangle(x + 14, y + 48, 228, 160); rgb(0x2a5a8c); c.set_line_width(5); c.stroke()
text(x + 128, y + 104, 'STRATY', 'Barlow Condensed ExtraBold', 58, 0x2a5a8c); text(x + 128, y + 148, 'A NÁLEZY', 'Barlow Condensed ExtraBold', 50, 0xb8321f)
text(x + 128, y + 188, 'opýtaj sa pani riaditeľky', 'Barlow SemiBold', 20, 0x33302a, max_w=205)

# štítky cievok: typ kábla ako na skutočnom obale
for i, (typ, pr) in enumerate((('CYKY-J', '3×1,5'), ('CYKY-O', '3×1,5'), ('CYKY-J', '3×2,5'), ('CYKY-J', '5×2,5'))):
    x, y = 512 + (i % 2) * 256, 768 + (i // 2) * 128
    c.rectangle(x + 4, y + 4, 248, 120); rgb(0xf5f3ec); c.fill()
    c.rectangle(x + 4, y + 4, 248, 30); rgb((0x2f6fd0, 0x4a4d52, 0xc8641e, 0xb8281c)[i]); c.fill()
    text(x + 128, y + 27, 'KÁBEL INŠTALAČNÝ', 'Barlow SemiBold', 21, 0xffffff)
    text(x + 128, y + 82, typ + ' ' + pr, 'Barlow Condensed ExtraBold', 50, 0x17181a, max_w=228)
    text(x + 14, y + 114, '450/750 V', 'Barlow SemiBold', 18, 0x33302a, stred=False)
    r2 = random.Random(i); bx = x + 140
    while bx < x + 240:
        w = r2.choice((1.5, 2.5, 4)); c.rectangle(bx, y + 94, w, 24); rgb(0x17181a); c.fill(); bx += w + r2.choice((1.5, 2.5, 3.5))
im.write_to_png(sys.argv[1])
