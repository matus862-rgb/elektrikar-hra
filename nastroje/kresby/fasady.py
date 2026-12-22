#!/usr/bin/env python3
"""Vlastné kresby do dediny: vitráž kostola, ciferník, plagáty na obecnú tabuľu -> godot/textury/fasady.png (1024x1024 RGBA)."""
import cairocffi as cairo, math, random, sys
S = 1024
im = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(im); rnd = random.Random(8)

def rgb(h, a=1.0): c.set_source_rgba((h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255, a)

def text(x, y, t, font, vel, farba, max_w=None, stred=True, rot=0.0):
    c.select_font_face(font); c.set_font_size(vel); e = c.text_extents(t)
    if max_w and e[2] > max_w: c.set_font_size(vel * max_w / e[2]); e = c.text_extents(t)
    c.save(); c.translate(x, y); c.rotate(rot); c.move_to(-(e[2] / 2 + e[0]) if stred else 0, 0); rgb(farba); c.show_text(t); c.restore()

# --- vitráž 0,0 – 384×1024: sklenené tabuľky v olove, uprostred medailón s kalichom -------------
W, H = 384, 1024
c.save(); c.rectangle(0, 0, W, H); c.clip(); rgb(0x14161c); c.paint()
def tabulka(body, f):
    c.move_to(*body[0]); [c.line_to(*b) for b in body[1:]]; c.close_path()
    g = cairo.LinearGradient(body[0][0], body[0][1], body[2 % len(body)][0], body[2 % len(body)][1]); j = rnd.uniform(.82, 1.12)
    r, gg, b = ((f >> s & 255) / 255 for s in (16, 8, 0)); g.add_color_stop_rgb(0, min(1, r * j * 1.1), min(1, gg * j * 1.1), min(1, b * j * 1.1)); g.add_color_stop_rgb(1, r * j * .8, gg * j * .8, b * j * .8)
    c.set_source(g); c.fill_preserve(); rgb(0x101114); c.set_line_width(6); c.stroke()
modre, zlte, cerv, zel = (0x2f5fae, 0x3f7fc8, 0x244a8c), (0xe8b23a, 0xf0cc6a), (0xb02a28, 0xc8423a), (0x3f8a54, 0x5aa868)
# kosoštvorcová sieť
k = 64
for r in range(-1, H // k + 1):
    for s in range(-1, W // k + 2):
        x, y = s * k + (k / 2 if r % 2 else 0), r * k
        d = [(x, y), (x + k / 2, y + k), (x, y + 2 * k), (x - k / 2, y + k)]
        tabulka(d, rnd.choice(modre + ((0x86b4dc,) if rnd.random() < .5 else (0x5a4a9c,))))
# okrajový pás
for y in range(0, H, 64):
    for x in (0, W - 40): tabulka([(x, y), (x + 40, y), (x + 40, y + 64), (x, y + 64)], (cerv + zlte)[(y // 64) % 4])
for x in range(40, W - 40, 61): tabulka([(x, H - 44), (x + 61, H - 44), (x + 61, H), (x, H)], (zlte + cerv)[(x // 61) % 4])
def medailon(cy, R, f1, f2):
    n = 12
    for i in range(n):
        a, b = i * math.tau / n, (i + 1) * math.tau / n
        tabulka([(192 + math.cos(a) * R * .7, cy + math.sin(a) * R * .7), (192 + math.cos(a) * R, cy + math.sin(a) * R), (192 + math.cos(b) * R, cy + math.sin(b) * R), (192 + math.cos(b) * R * .7, cy + math.sin(b) * R * .7)], (f1, f2)[i % 2])
    c.arc(192, cy, R * .7, 0, 7); rgb(0x7fb2e0); c.fill_preserve(); rgb(0x101114); c.set_line_width(7); c.stroke()
medailon(560, 138, 0xb02a28, 0xe8b23a)
c.arc(192, 508, 21, 0, 7); rgb(0xf6ecd0); c.fill_preserve(); rgb(0x101114); c.set_line_width(4); c.stroke()
c.move_to(152, 532); c.curve_to(152, 586, 182, 588, 186, 594); c.line_to(186, 622); c.line_to(160, 640); c.line_to(224, 640); c.line_to(198, 622); c.line_to(198, 594); c.curve_to(202, 588, 232, 586, 232, 532); c.close_path(); rgb(0xf0c24a); c.fill_preserve(); rgb(0x101114); c.set_line_width(5); c.stroke()
medailon(250, 84, 0x3f8a54, 0xe8b23a)
c.rectangle(183, 212, 18, 80); c.rectangle(164, 230, 56, 18); rgb(0xf6ecd0); c.fill()
medailon(850, 84, 0x3f8a54, 0xe8b23a)
for i in range(7):                                   # strapec hrozna
    q = [(172, 830), (192, 830), (212, 830), (182, 848), (202, 848), (192, 866), (192, 812)][i]; c.arc(q[0], q[1], 11, 0, 7); rgb(0x6a3a9c if i < 6 else 0x3f8a54); c.fill_preserve(); rgb(0x101114); c.set_line_width(3); c.stroke()
c.restore()

# --- ciferník 384,0 – 512×512 ---------------------------------------------------------------------
cx, cy = 640, 256
c.arc(cx, cy, 254, 0, 7); rgb(0x4a3a22); c.fill(); c.arc(cx, cy, 240, 0, 7); rgb(0xf4ead2); c.fill(); c.arc(cx, cy, 232, 0, 7); rgb(0x1a1712); c.set_line_width(4); c.stroke(); c.arc(cx, cy, 208, 0, 7); c.set_line_width(3); c.stroke()
for i in range(60):
    u = i * math.tau / 60; c.move_to(cx + math.cos(u) * 210, cy + math.sin(u) * 210); c.line_to(cx + math.cos(u) * 230, cy + math.sin(u) * 230); c.set_line_width(9 if i % 5 == 0 else 3); rgb(0x1a1712); c.stroke()
for i, r in enumerate('XII I II III IIII V VI VII VIII IX X XI'.split()):
    u = i * math.tau / 12 - math.pi / 2; c.save(); c.translate(cx + math.cos(u) * 168, cy + math.sin(u) * 168); c.rotate(u + math.pi / 2); c.select_font_face('DejaVu Serif', cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD); c.set_font_size(58); e = c.text_extents(r); c.scale(min(1, 78 / e[2]), 1.15); c.move_to(-e[2] / 2 - e[0], 21); rgb(0x1a1712); c.show_text(r); c.restore()

# --- plagáty 384,512 …: 3 × (200×283) ----------------------------------------------------------------
def list_(x, y, w, h, f):
    c.rectangle(x, y, w, h); rgb(f); c.fill()
x, y = 392, 520
list_(x, y, 200, 283, 0x7a1720)
for i in range(26):
    c.arc(x + rnd.uniform(8, 192), y + rnd.uniform(8, 275), rnd.uniform(1.5, 5), 0, 7); rgb(rnd.choice((0xf0c24a, 0xd8553a, 0xf4ead2)), .7); c.fill()
text(x + 100, y + 62, 'KATARÍNSKA', 'Barlow Condensed ExtraBold', 44, 0xf0c24a, 180); text(x + 100, y + 112, 'ZÁBAVA', 'Barlow Condensed ExtraBold', 58, 0xf4ead2, 180)
c.new_path(); c.arc(x + 100, y + 164, 30, 0, 7); rgb(0xc9ced6); c.fill()
for i in range(-2, 3): c.move_to(x + 72, y + 164 + i * 10); c.line_to(x + 128, y + 164 + i * 10); c.move_to(x + 100 + i * 10, y + 136); c.line_to(x + 100 + i * 10, y + 192); rgb(0x7a8088); c.set_line_width(1.6); c.stroke()
text(x + 100, y + 225, 'kultúrny dom Lipovec', 'Barlow SemiBold', 19, 0xf4ead2, 180); text(x + 100, y + 252, 'hrá LIPOVČANKA', 'Barlow SemiBold', 20, 0xf0c24a, 180)
x = 604
list_(x, y, 200, 283, 0xeef2ec); c.rectangle(x + 8, y + 8, 184, 267); rgb(0x1f6a42); c.set_line_width(5); c.stroke()
text(x + 100, y + 52, 'VIANOČNÝ', 'Barlow Condensed ExtraBold', 42, 0xb3261e, 168); text(x + 100, y + 96, 'JARMOK', 'Barlow Condensed ExtraBold', 52, 0x1f6a42, 168)
for i, s in enumerate((62, 48, 34)):
    c.move_to(x + 100, y + 108 + i * 24); c.line_to(x + 100 - (34 + i * 10), y + 150 + i * 26); c.line_to(x + 100 + (34 + i * 10), y + 150 + i * 26); c.close_path(); rgb(0x1f6a42); c.fill()
for i in range(12): c.arc(x + 100 + rnd.uniform(-1, 1) * (12 + i * 3), y + 134 + i * 6, 3.4, 0, 7); rgb(rnd.choice((0xb3261e, 0xf0c24a))); c.fill()
text(x + 100, y + 236, 'dvor pri obecnom úrade', 'Barlow SemiBold', 18, 0x2a2c30, 170); text(x + 100, y + 260, 'medovina · koláče · punč', 'Barlow SemiBold', 17, 0x2a2c30, 170)
x = 816
list_(x, y, 200, 283, 0xf6e9a8); text(x + 100, y + 46, 'OZNAM', 'Barlow Condensed ExtraBold', 44, 0x17181a)
c.move_to(x + 108, y + 62); c.line_to(x + 78, y + 116); c.line_to(x + 99, y + 116); c.line_to(x + 88, y + 158); c.line_to(x + 126, y + 98); c.line_to(x + 104, y + 98); c.line_to(x + 120, y + 62); c.close_path(); rgb(0xc8281c); c.fill()
for i, t in enumerate(('Výpadky elektriny', 'v celej obci rieši', 'náš elektrikár.', 'Volajte aj v noci!')): text(x + 100, y + 186 + i * 24, t, 'Barlow SemiBold', 20, 0x17181a, 176)
im.write_to_png(sys.argv[1])
