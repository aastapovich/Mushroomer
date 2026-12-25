# Эскиз дома Короля на втором уровне: хромой терем на костыле и дерево с сердцем. Один неподвижный кадр, в игру не входит.
# Запуск:  python3 tools/kinghouse/king_house_design.py [герой.png скелет.png]  → tools/kinghouse/king_house_design.png
import os, sys, math, random, skia
HERE0 = os.path.dirname(os.path.abspath(__file__)); TOOLS = os.path.join(HERE0, '..')
# кисти — от дома монстров первого уровня, чтобы дома были роднёй
M = {'__file__': os.path.join(TOOLS, 'house', 'monster_house.py'), '__name__': 'brush'}
with open(M['__file__'], encoding='utf-8') as f: exec(f.read().split('def chimney(')[0], M)
Z = 3; M['K'] = Z; M['W'], M['H'] = 760, 620; M['FW'], M['FH'] = 760 * Z, 620 * Z
Art, C, mixc, INK, LOG, BOARD, EDGE = (M[n] for n in ('Art', 'C', 'mixc', 'INK', 'LOG', 'BOARD', 'EDGE'))
SWAMP = (0x2a2a20, 0x4b4a35, 0x13150f)          # брёвна отсырели и позеленели
GOLD = (0x7c5f24, 0xc29c44, 0x42300f); BONE = (0xb9b294, 0xdcd6bb, 0x7c755c); CLOTH = (0x6d1418, 0x9a2a28, 0x3a090d); RAG = (0xa79f86, 0xc9c2a8, 0x6f6851)
GAME = False                                    # для игры окна и дверь насквозь, без дыма: king_house_generator.py
FLOOR = -22                                     # пол стоит на сваях
DOORWAY = (20, FLOOR, 19, -96, 28, -113, 47, -120, 66, -113, 75, -96, 74, FLOOR)

class turned:                                   # всё внутри наклонено вокруг точки
	def __init__(s, a, x, y, deg): s.a, s.v = a, (x, y, deg)
	def __enter__(s): x, y, d = s.v; s.a.c.save(); s.a.c.translate(x, y); s.a.c.rotate(d); s.a.c.translate(-x, -y)
	def __exit__(s, *e): s.a.c.restore()
def inside(a, q): a.c.save(); a.c.clipPath(q, True)
def light(a, col, alpha, x, y, r, ry=None):
	a.c.save(); a.c.translate(x, y); a.c.scale(1, (ry or r) / r); a.c.drawCircle(0, 0, r, skia.Paint(AntiAlias=True, BlendMode=skia.BlendMode.kPlus, Shader=skia.GradientShader.MakeRadial((0, 0), r, [C(col, alpha), C(col, alpha * .3), C(col, 0)], [0, .45, 1]))); a.c.restore()

def skull(a, x, y, k, turn=0, eyes=None):
	a.c.save(); a.c.translate(x, y); a.c.rotate(turn); a.c.scale(k, k)
	a.poly(BONE[0], -7, 5, 7, 5, 6, 13, -6, 13, ink=1.6, t=.08); a.dot(BONE[0], 0, 0, 10, 9.4, ink=1.6); a.poly(BONE[0], -6, 4, 6, 4, 5.4, 12, -5.4, 12)
	a.dot(BONE[1], -3, -4, 4.6, 3.2, a=190); a.dot(BONE[2], 6, 3, 3, 5, a=130)
	for s in (-1, 1): a.dot(0x100c0a, s * 3.9, 1.4, 2.9, 3.2); eyes and (light(a, eyes, 200, s * 3.9, 1.4, 7), a.dot(eyes, s * 3.9, 1.6, 1.3))
	a.poly(0x100c0a, 0, 4.6, 1.5, 7.4, -1.5, 7.4); [a.line(0x2a2418, .9, i * 2.2, 9, i * 2.2, 13, t=0) for i in (-2, -1, 0, 1, 2)]; a.c.restore()

OLD = ((0x3b382f, 0x7b7564, 0x17150f), (0x2f3026, 0x656a52, 0x12140d), (0x3f3022, 0x7a6146, 0x18100a), (0x46433a, 0x8d8877, 0x1d1b15))   # дерево поседело, позеленело, подгнило
def old_log(a, x0, x1, y, w, warp, wood):       # старое бревно: кривое, в трещинах, со стёртым верхом и гнилью
	r = a.r; n = 13; up, dn = [], []
	for i in range(n + 1): x = x0 + (x1 - x0) * i / n; c = y + warp(x) + r.uniform(-.8, .8); k = w * r.uniform(.44, .56); up += [(x, c - k)]; dn += [(x, c + k)]
	q = a.path([v for p in up + dn[::-1] for v in p], True, .13); a.c.drawPath(q, a.p(INK, 3)); a.c.drawPath(q, a.p(wood[0])); inside(a, q)
	for i in range(n): a.line(wood[2], w * .34, up[i][0], dn[i][1] - w * .06, up[i + 1][0], dn[i + 1][1] - w * .06, a=215, t=0)
	for i in range(n):                          # стёртый до седины верх, местами
		if r.random() < .72: a.line(wood[1], w * r.uniform(.1, .24), up[i][0], up[i][1] + w * .22, up[i + 1][0] - r.uniform(0, 6), up[i + 1][1] + w * .22, a=r.randint(110, 220), t=0)
	for _ in range(int((x1 - x0) / 13)):        # трещины вдоль, рядом светлый скол
		u = r.uniform(x0, x1 - 12); l = r.uniform(10, 58); o = r.uniform(-.36, .36) * w; v = (u, y + warp(u) + o, u + l * .5, y + warp(u + l * .5) + o + r.uniform(-.8, .8), u + l, y + warp(u + l) + o); a.line(0x0b0906, r.uniform(.7, 1.9), *v, a=235); a.line(wood[1], .6, *[c - (1 if k % 2 else 0) for k, c in enumerate(v)], a=120)
	for _ in range(r.randint(0, 3)): u = r.uniform(x0 + 8, x1 - 8); v = y + warp(u) + r.uniform(-1.5, 1.5); a.dot(wood[2], u, v, 3.4, 2.4); a.dot(wood[1], u, v, 2.2, 1.5, a=170); a.dot(0x0b0906, u, v, 1.1, .8)
	if r.random() < .5:                         # гниль с дырочками от жуков
		u = r.uniform(x0 + 15, x1 - 15)
		for _ in range(26): a.dot(r.choice((0x57371f, 0x3a2415, 0x120c08)), u + r.gauss(0, 9), y + warp(u) + r.uniform(-.45, .45) * w, r.uniform(.6, 2.2), r.uniform(.5, 1.4), a=r.randint(120, 230))
	a.c.restore()
def logs(a, half, top, bottom, step, w, taper, seed, sway=0.):   # стена просела посередине и завалилась вбок (sway)
	r = a.r = random.Random(seed); y = bottom - w / 2; k = 0; ends = []
	while y > top:
		n = (bottom - y) / (bottom - top); h = half - taper * n; x0, x1 = -h - r.uniform(-3, 8) + sway * n, h + r.uniform(-3, 8) + sway * n; dip = 9 * n + 2; warp = lambda x, dip=dip, z=h + 12: dip * math.cos(x / z * 1.57) - dip * .45 + x * .012
		wood = tuple(mixc(v, INK, r.uniform(0, .2)) for v in r.choice(OLD)); old_log(a, x0, x1, y, w * 1.06, warp, wood)
		for x, s in ((x0, -1), (x1, 1)):
			if r.random() < .24: a.poly(wood[0], x - s * 2, y + warp(x) - w * .45, x + s * 6, y + warp(x) - w * .3, x + s * 2, y + warp(x) - 1.5, x + s * 11, y + warp(x) + 1, x + s * 3, y + warp(x) + 2.5, x + s * 7, y + warp(x) + w * .36, x - s * 2, y + warp(x) + w * .45, ink=1.5); a.line(wood[1], 1, x, y + warp(x) - 2, x + s * 7, y + warp(x) + .6, t=0)   # обломан
			else: ends.append((x, y + warp(x), wood))
		if k:                                   # из щелей лезут мох и пакля
			for _ in range(r.randint(3, 6)):
				u = r.uniform(x0 + 10, x1 - 10); v = y + warp(u) + w * .52; a.moss(u, v, r.uniform(5, 15), 1.5, 14, r.choice((0x47602a, 0x59703a, 0x3b5030)))
				if r.random() < .45: [a.line(r.choice((0x8a8262, 0x5f7040, 0x47602a)), 1.1, u + o, v, u + o + r.uniform(-2, 2), v + r.uniform(4, 11), a=220) for o in (-3, 0, 3)]
		y -= step; k += 1
	for x, v, wood in ends:                     # торцы растрескались
		a.butt(x, v, w * r.uniform(.46, .56), wood); [a.line(0x0b0906, 1.1, x, v, x + math.cos(g) * w * .46, v + math.sin(g) * w * .46, a=230, t=0) for g in (r.uniform(0, 2), r.uniform(2, 4), r.uniform(4, 6))]
def shelf(a, x, y, k, s=1):                     # трутовик на бревне
	for i, z in enumerate((1, .74, .5)[:2 + (k > 1)]): u, v = x + i * 3 * s, y + i * 6 * k; a.poly(mixc(0xa58a5c, 0x5a4630, i * .3), u - 8 * k * z, v, u - 5 * k * z, v - 5 * k * z, u + 5 * k * z, v - 5 * k * z, u + 8 * k * z, v, ink=1.3, t=.1); a.line(0xdcc99a, 1.1, u - 7 * k * z, v - .8, u + 7 * k * z, v - .8, a=210, t=0)
def web(a, x, y, sx, sy, l):                    # паутина в углу
	P = [(x + sx * l * math.cos(g), y + sy * l * math.sin(g)) for g in (0.05, .42, .8, 1.18, 1.52)]; [a.line(0xc4ccc4, .6, x, y, *p, a=120, t=0) for p in P]
	for k in (.35, .6, .85): [a.line(0xc4ccc4, .6, x + (p[0] - x) * k, y + (p[1] - y) * k, x + ((p[0] + u[0]) / 2 - x) * k * .9, y + ((p[1] + u[1]) / 2 - y) * k * .9, x + (u[0] - x) * k, y + (u[1] - y) * k, a=110) for p, u in zip(P, P[1:])]
PAINT = (0x3d6a66, 0x2f544f, 0x4d7a70)          # когда-то ставни были бирюзовые
def shutter(a, x, y, w, h, side, ang, low=False, gone=()):   # ставня: x, y — верхний угол у окна; висит на одной петле
	r = a.r
	with turned(a, x, y + (h if low else 0), ang):
		for i in range(3):
			if i in gone: continue
			b = w / 3; u = x + side * (i * b + .6); v = x + side * ((i + 1) * b - .4); t0, t1 = r.uniform(-3, 2), r.uniform(-3, 4); q = a.poly(0x4a443a, u, y + t0, v, y + t0 + r.uniform(-1.5, 1.5), v, y + h + t1, u, y + h + t1 + r.uniform(-2, 2), ink=1.4); inside(a, q)
			for _ in range(9): g = r.uniform(y, y + h - 8); a.line(r.choice(PAINT), r.uniform(1.2, 3), r.uniform(min(u, v), max(u, v)), g, r.uniform(min(u, v), max(u, v)), g + r.uniform(6, 18), a=r.randint(120, 230), t=0)   # краска облезла
			a.line(0x0b0906, 1, (u + v) / 2, y + r.uniform(4, h * .4), (u + v) / 2 + r.uniform(-1, 1), y + r.uniform(h * .6, h), a=220, t=0); a.line(0x8d8877, .8, min(u, v) + .9, y + 2, min(u, v) + .9, y + h - 2, a=150, t=0); a.c.restore()
		for g in (.17, .8): a.beam(3.6, x + side * .5, y + h * g + r.uniform(-1.5, 1.5), x + side * (w - .5), y + h * g + r.uniform(-1.5, 1.5), wood=OLD[2]); a.dot(0x8a5a34, x + side * 3, y + h * g, 1.3); a.dot(0x8a5a34, x + side * (w - 3), y + h * g, 1.3)
		if 1 not in gone: u, v = x + side * w * .5, y + h * .46; a.c.drawPath(a.path((u, v + 5, u - 5, v - 1, u - 4.4, v - 4.4, u - 1.6, v - 5, u, v - 3, u + 1.6, v - 5, u + 4.4, v - 4.4, u + 5, v - 1), True, .12), a.p(0x0b0906))   # прорезное сердечко

def fence(a):                                   # частокол позади дома
	a.r = random.Random(5)
	for x in list(range(-262, -120, 15)) + list(range(118, 206, 15)):
		h = a.R(58, 92) * (1 - .25 * (x > 160)); l = a.R(-5, 5); c = tuple(mixc(v, 0x101a18, .42) for v in BOARD)
		a.poly(c[0], x - 6, 4, x - 5 + l, -h, x + l, -h - 15, x + 5.5 + l, -h, x + 6.5, 4, ink=1.7); a.line(c[1], 1.1, x - 3, 0, x - 2.4 + l, -h + 2, a=170, t=0); a.line(c[2], 2.4, x + 4, 0, x + 3.4 + l, -h + 2, t=0)
		if x in (-247, -157, 193): skull(a, x + l, -h - 20, .95, a.R(-10, 10))
	for y in (-24, -50): a.beam(5, -270, y + 2, -200, y - 2, -118, y, wood=EDGE); a.beam(5, 112, y, 206, y + 3, wood=EDGE)

def piles(a):                                   # сваи и темнота под полом
	a.poly(0x070908, -118, FLOOR, 122, FLOOR, 128, 4, -124, 4)
	for x in (-112, -76, -38, 4, 92, 116): a.beam(11, x, 3, x + 1, FLOOR + 2, wood=SWAMP)
	a.moss(0, 0, 118, 3, 60)
	a.r = random.Random(17); old_log(a, -134, 137, FLOOR, 10, lambda x: 2.4 * math.sin(x * .035 + 1), OLD[0]); [a.dot(0x8a5a34, x, FLOOR, 1.6) for x in (-118, -50, 118)]

def ground_floor(a):
	a.poly(0x0a0b09, -112, FLOOR, 112, FLOOR, 104, -152, -104, -152); logs(a, 113, -150, FLOOR - 4, 13.6, 13, 7, 3, -10)
	hole = a.poly(0x060606, -72, -121, -66, -137, -48, -134, -38, -140, -22, -133, -18, -122, -30, -117, -44, -121, -56, -115, ink=2); light(a, 0xff5a20, 40, -46, -124, 16)
	# заплата и бинт на углу: дому тоже досталось
	for x, y, l, d in ((-46, -133, 31, 11), (-42, -122, 29, -9)):   # дыра заколочена крест-накрест
		with turned(a, x, y, d): a.poly(OLD[3][0], x - l, y - 5, x + l - 3, y - 6, x + l, y - 1, x + l - 4, y + 5, x - l + 2, y + 6, x - l - 3, y + 1, ink=1.6); a.line(OLD[3][1], 1.4, x - l + 3, y - 3, x + l - 6, y - 4, a=190, t=0); a.line(0x0b0906, 1, x - l + 8, y + 1.5, x + l * .4, y + 1, a=220, t=0); [a.dot(0x8a5a34, x + q, y, 1.6) for q in (-l + 6, l - 8)]
	for i in range(4): a.poly(RAG[i % 2], -121, -47 - i * 8, -92, -52 - i * 8, -92, -43 - i * 8, -121, -38 - i * 8, ink=1.4); a.line(RAG[2], 1, -119, -40 - i * 8, -94, -44.6 - i * 8, a=200)
	a.poly(RAG[0], -94, -62, -84, -56, -88, -44, -80, -36, -92, -44, -95, -54, ink=1.4, t=.1)

def window(a, x, y, w, h, bones=False, ang=0):   # перекошенная арка, внутри красный огонь
	with turned(a, x, y - h / 2, ang): opening(a, x, y, w, h, bones)
def opening(a, x, y, w, h, bones):
	a.glow(0xff5a20, 120, x, y - h * .5, w * 1.9, h * 1.4); v = (x - w / 2, y, x - w / 2, y - h * .62, x - w * .3, y - h * .92, x, y - h, x + w * .3, y - h * .92, x + w / 2, y - h * .62, x + w / 2, y)
	q = a.path(v); a.c.drawPath(q, a.p(INK, 13)); a.c.drawPath(q, a.p(OLD[2][0], 9)); a.c.drawPath(q, a.p(OLD[2][1], 1.6)); a.c.drawPath(q, a.p(INK, 3))
	if GAME: a.erase(*v)
	else: a.c.drawPath(q, skia.Paint(AntiAlias=True, Shader=skia.GradientShader.MakeRadial((x, y - h * .32), h * .8, [C(0xffd070), C(0xf0702a), C(0x7a1a10)], [0, .45, 1])))
	if bones:                                   # решётка из костей
		for i in (-1, 0, 1): bx = x + i * w * .27; a.line(INK, 6.4, bx, y, bx + 1, y - h * .84, t=0); a.line(BONE[0], 3.6, bx, y - 1, bx + 1, y - h * .82, t=0); a.line(BONE[1], 1, bx - .8, y - 3, bx, y - h * .8, a=200, t=0)
	else: a.line(INK, 4.6, x, y, x, y - h, t=0); a.line(EDGE[0], 2.6, x, y, x, y - h, t=0); a.line(INK, 4.6, x - w / 2, y - h * .5, x + w / 2, y - h * .5, t=0); a.line(EDGE[0], 2.6, x - w / 2, y - h * .5, x + w / 2, y - h * .5, t=0)
	a.beam(6, x - w * .74, y + 3, x - w * .2, y + .6, x + w * .72, y + 1.6, wood=OLD[0], nails=True); a.moss(x - w * .3, y - 1.4, w * .3, 1.4, 14)

def door(a):                                    # дверь — пасть: клыки сверху и снизу, над ней лосиный череп
	q = a.path(DOORWAY); a.c.drawPath(q, a.p(INK, 17)); a.c.drawPath(q, a.p(EDGE[0], 12)); a.c.drawPath(q, a.p(EDGE[1], 2)); a.c.drawPath(q, a.p(INK, 3)); a.c.drawPath(q, a.p(0x060505)); inside(a, q)
	light(a, 0xff4a18, 90, 47, -30, 60, 70)
	a.c.restore()
	if GAME: a.erase(*DOORWAY)
	for x, l in ((25, 13), (34, 20), (43, 15), (52, 17), (61, 21), (70, 12)): y = -100 - 15 * math.cos((x - 47) / 29 * 1.3); a.poly(BONE[0], x - 4.4, y - 3, x + 4.4, y - 3, x + .6, y + l, ink=1.4); a.line(BONE[1], 1.1, x - 2, y, x - .4, y + l * .6, a=200, t=0)
	for x, l in ((25, 9), (69, 10)): a.poly(BONE[0], x - 4.4, FLOOR, x + 4.4, FLOOR, x, FLOOR - l, ink=1.4)
	# мостки к двери
	for i, (l, t) in enumerate(((0, 1.5), (-3, -2), (16, 3), (-4, -1.5))): a.beam(7.4, 12 - i * 3.4 + l, FLOOR + 3 + i * 6.2 + t, 84 + i * 4.4 - (l > 9) * 6, FLOOR + 3.4 + i * 6.2 - t, wood=OLD[i % 4]); a.moss(20 + i * 17, FLOOR + i * 6.2, 9, 1.4, 9)
def antlers(a, x, y):
	for s in (-1, 1):
		P = lambda *v: [c * s + x if i % 2 == 0 else c + y for i, c in enumerate(v)]
		for col, w in ((INK, 3.6), (BONE[2], 0), (BONE[0], -1.8)):
			a.line(col, 6.4 + w, *P(6, -3, 22, -8, 38, -4, 50, -20)); a.line(col, 5 + w * .9, *P(22, -8, 25, -25)); a.line(col, 5 + w * .9, *P(34, -6, 41, -26)); a.line(col, 4.6 + w * .9, *P(14, -6, 14, -19))
	a.poly(BONE[0], x - 11, y - 10, x + 11, y - 10, x + 12, y + 1, x + 6, y + 12, x + 5, y + 27, x - 5, y + 27, x - 6, y + 12, x - 12, y + 1, ink=1.8, t=.12); a.poly(BONE[1], x - 7, y - 7, x + 1, y - 8, x - 1, y + 20, x - 3, y + 20, x - 4, y + 8, a=170, t=.1)
	for s in (-1, 1): a.dot(0x100c0a, x + s * 6.4, y + 2, 2.9, 3.8); light(a, 0xff3a18, 230, x + s * 6.4, y + 2, 9); a.dot(0xff8a40, x + s * 6.4, y + 2.4, 1.3); a.dot(0x1c1610, x + s * 2, y + 23, 1.1, 2)

def banner(a, x, y, w, h):                      # рваное знамя: череп в короне
	v = (x - w / 2, y, x + w / 2, y, x + w * .52, y + h * .8, x + w * .3, y + h * .72, x + w * .16, y + h, x - w * .04, y + h * .8, x - w * .2, y + h * .97, x - w * .34, y + h * .74, x - w * .5, y + h * .88)
	q = a.poly(CLOTH[0], *v, ink=1.7); inside(a, q)
	for i in (-.3, .05, .36): a.line(CLOTH[2], 4.5, x + w * i, y, x + w * i + 2, y + h, a=170, t=0); a.line(CLOTH[1], 1.8, x + w * i - 4, y, x + w * i - 3, y + h, a=200, t=0)
	a.line(GOLD[0], 2, x - w * .43, y, x - w * .43, y + h, t=0); a.line(GOLD[0], 2, x + w * .43, y, x + w * .43, y + h, t=0); a.c.restore()
	skull(a, x, y + h * .42, .9); a.poly(GOLD[1], x - 8, y + h * .42 - 8, x - 9, y + h * .42 - 17, x - 4, y + h * .42 - 12, x, y + h * .42 - 19, x + 4, y + h * .42 - 12, x + 9, y + h * .42 - 17, x + 8, y + h * .42 - 8, ink=1.3)
	a.beam(4.6, x - w * .66, y, x + w * .66, y, wood=EDGE); [a.dot(GOLD[1], x + s * w * .66, y, 3.2, ink=1.2) for s in (-1, 1)]

def tower(a):                                   # верхний ярус нависает и клонится на костыль
	a.poly(0x0a0b09, -118, -166, 118, -166, 110, -272, -110, -272); logs(a, 116, -270, -168, 13.2, 12.6, 5, 8, 5)
	window(a, -58, -196, 36, 52, False, 4); window(a, 62, -196, 36, 52, False, -4)
	shutter(a, -79, -250, 15, 50, -1, -12); shutter(a, -37, -247, 14, 49, 1, 7, True, (2,)); shutter(a, 42, -246, 14, 49, -1, 0, False, (0,)); shutter(a, 83, -248, 15, 50, 1, 17, True)
	shelf(a, -100, -186, 1); web(a, 112, -268, -1, 1, 26); banner(a, 2, -262, 48, 86)
	for x in (-104, -62, -20, 20, 62, 104): a.beam(9, x, -158, x + a.R(-3, 3), -148 + a.R(-3, 3), wood=OLD[2]); a.butt(x, -150 + a.R(-2, 2), 5.6, OLD[2])      # концы балок
	old_log(a, -136, 26, -160, 12, lambda x: 3 * math.sin(x * .03), OLD[0]); old_log(a, 14, 134, -158, 11, lambda x: (x - 14) * .045 - 3, OLD[2])   # обвязка лопнула пополам
	a.poly(OLD[2][0], 12, -165, 3, -160, 11, -158, 5, -153, 16, -152, ink=1.4); [a.dot(0x8a5a34, x, -160, 1.8) for x in (-122, -44, 32, 118)]
	for x in (-96, -28, 70, 112): a.moss(x, -154, 13, 1.8, 18, 0x59703a); [a.line(a.r.choice((0x47602a, 0x5f7040)), 1.4, x + i * 4, -153, x + i * 4 + a.R(-2, 2), -153 + a.R(6, 18)) for i in range(-2, 3)]

def spike(a, x, w, h, lean, top, broken=False): # зубец короны: доска, обитая потемневшим золотом
	q = a.poly(GOLD[0], x - w / 2, -296, x - w * .42 + lean * .6, -296 - h * .55, x + lean, -296 - h, x + w * .42 + lean * .6, -296 - h * .55, x + w / 2, -296, ink=2.2) if not broken else a.poly(GOLD[0], x - w / 2, -296, x - w * .43, -296 - h * .4, x - w * .2, -296 - h * .33, x - w * .06, -296 - h * .52, x + w * .14, -296 - h * .36, x + w * .4, -296 - h * .46, x + w / 2, -296, ink=2.2)
	inside(a, q); a.poly(GOLD[2], x + w * .12, -290, x + lean + 1, -300 - h, x + w, -300 - h, x + w, -290, a=150); a.line(GOLD[1], 2.4, x - w * .36, -298, x - w * .3 + lean * .6, -296 - h * .52, x + lean - 1, -296 - h + 6, t=0)
	for _ in range(16): a.dot(a.r.choice((0x3c5a3a, 0x4a3512, 0x2c4430)), x + a.R(-w / 2, w / 2), -296 - a.R(0, h) ** 1, a.R(1, 3.6), a.R(.8, 2.4), a=a.R(70, 170))
	for y in (.12, .34): a.line(GOLD[2], 1, x - w * .5, -296 - h * y, x + w * .5, -296 - h * y, a=200, t=0)
	a.c.restore()
	if top and not broken: a.dot(GOLD[1], x + lean, -298 - h, 6.4, ink=2); a.dot(0xf3dc8c, x + lean - 2, -300 - h, 2)
def crown(a):                                   # крыша — помятая корона
	a.r = random.Random(12)
	for x, l in ((-66, -5), (0, 0), (66, 5)): spike(a, x, 40, 62, l, False)
	spike(a, -104, 46, 88, -17, True); spike(a, -38, 50, 112, -5, True); spike(a, 36, 50, 118, 5, True); spike(a, 103, 46, 90, 16, True, broken=True)
	# обломок зубца висит на гвозде, соседний перевязан
	with turned(a, 122, -300, 156): a.poly(GOLD[0], 112, -300, 132, -302, 126, -346, 119, -334, ink=2); a.line(GOLD[1], 2, 116, -303, 121, -332, t=0); a.dot(GOLD[1], 126, -349, 5.6, ink=1.8)
	for i in range(3): a.poly(RAG[i % 2], 15 + i * 1.4, -329 - i * 8, 59 - i * 1.4, -334 - i * 8, 58 - i * 1.4, -325 - i * 8, 16 + i * 1.4, -320 - i * 8, ink=1.4)
	a.poly(RAG[0], 57, -333, 70, -328, 66, -316, 74, -308, 62, -314, 58, -324, ink=1.4, t=.1)
	q = a.poly(GOLD[0], -130, -298, 0, -304, 130, -298, 124, -272, 0, -277, -124, -272, ink=2.4, t=.06); inside(a, q); a.line(GOLD[1], 3, -128, -294, 0, -300, 128, -294); a.line(GOLD[2], 7, -124, -274, 0, -279, 124, -274, a=190)
	for _ in range(44): a.dot(a.r.choice((0x3c5a3a, 0x4a3512, 0x2c4430)), a.R(-126, 126), a.R(-300, -274), a.R(1, 4), a.R(.8, 2), a=a.R(70, 160))
	a.c.restore()
	for x, col in ((-94, 0x9a2028), (-47, 0x2f7a4a), (0, 0x9a2028), (47, 0x2f7a4a)): y = -289 + abs(x) * .03; a.dot(GOLD[2], x, y, 10, 8.4, ink=1.6); a.dot(col, x, y, 7.4, 6); a.dot(mixc(col, 0xffffff, .55), x - 2.4, y - 2, 2, 1.4)
	a.dot(0x120d0a, 94, -287, 8, 6.4, ink=1.6)                                                                # этот камень выпал
	for x0, n in ((-112, 9), (-20, 6), (70, 10)):                                                              # мох свисает
		for i in range(n): a.line(a.r.choice((0x33502c, 0x47662f, 0x263c26)), 2.2, x0 + i * 4, -272, x0 + i * 4 + a.R(-2, 2), -272 + a.R(7, 24))

def chimney(a):
	with turned(a, 120, -190, 7):
		q = a.poly(0x241f1c, 128, -176, 128, -262, 148, -262, 148, -176, ink=2); inside(a, q)
		for k in range(12):
			for i in range(-1, 3): c = a.r.choice((0x3d3a33, 0x49453c, 0x2f2d28)); x = 128 + i * 11 + (5 if k % 2 else 0); a.poly(c, x, -262 + k * 7.6, x + 9.8, -262 + k * 7.6, x + 9.8, -256 + k * 7.6, x, -256 + k * 7.6); a.line(mixc(c, 0xffffff, .2), .8, x + 1, -261 + k * 7.6, x + 8, -261 + k * 7.6, a=130, t=0)
		a.c.restore(); a.poly(0x3d3a33, 123, -270, 153, -271, 153, -260, 123, -259, ink=2); a.beam(6, 100, -186, 150, -178, wood=EDGE)
	for i in range(0 if GAME else 9): k = i / 9; x = 152 + k * k * 46 + math.sin(k * 8) * 7; y = -274 - k * 92; r = 6 + 15 * k; a.glow(0x5fae5a, 80 * (1 - k), x, y, r * 1.7); a.dot(0x55745a, x, y, r, r * .88, a=95 * (1 - k) + 8); a.dot(0x9cc08c, x - r * .3, y - r * .3, r * .55, r * .45, a=80 * (1 - k))

def crutch(a):                                  # исполинский костыль держит дом
	for v in ((-226, 6, -204, -100, -180, -204), (-207, -92, -176, -128, -130, -211)): a.beam(15, *v, wood=EDGE)
	a.beam(8, -194, -152, -152, -160, wood=EDGE)
	a.line(INK, 25, -192, -209, -120, -220, t=0); a.line(RAG[0], 20, -192, -209, -120, -220, t=0); [a.line(RAG[2], 1.8, x, -222 - (x + 174) * .15, x + 7, -203 - (x + 174) * .15, t=0) for x in range(-194, -122, 9)]; a.line(RAG[1], 3, -190, -214, -124, -225, a=200, t=0)
	for i in range(3): a.line(INK, 6, -210 + i * 2.4, -62 - i * 7, -192 + i * 2.4, -58 - i * 7, t=0); a.line(0x8a7448, 3.4, -210 + i * 2.4, -62 - i * 7, -192 + i * 2.4, -58 - i * 7, t=0)

def lantern(a):                                 # череп-фонарь с болотным огнём
	a.beam(5, 96, -106, 124, -112, wood=EDGE); a.line(INK, 2.4, 122, -110, 122, -94, t=0); skull(a, 122, -84, 1.1, 4, 0x8affb0); light(a, 0x40d890, 120, 122, -82, 46)

def yard(a):
	a.r = random.Random(9)
	for x, w in ((-170, 52), (150, 40)): a.dot(0x16302e, x, 8, w, 5.5); a.dot(0x4d8078, x + 5, 7, w * .72, 2.6, a=150)
	a.line(INK, 6, -70, 6, -44, 1); a.line(BONE[0], 3.6, -70, 6, -44, 1); [a.dot(BONE[0], *v, 2.6) for v in ((-71, 4), (-70, 8), (-43, -1), (-43, 3))]; skull(a, -88, -1, 1.05, -14); skull(a, 104, 0, .85, 16)
	for _ in range(260):
		x = a.R(-272, 210)
		if not 8 < x < 92: y = a.R(3, 12); a.line(a.r.choice((0x2a4630, 0x3c5a36, 0x55683c, 0x6e6e42)), 1.3, x, y, x + a.R(-3, 3), y - a.R(6, 17), a=230)

def house():
	a = Art(7); a.c.translate(-60, 230); fence(a); chimney(a); piles(a); ground_floor(a); window(a, -52, -52, 44, 52, True, -5); shutter(a, -76, -106, 17, 50, -1, 13, True); shutter(a, -28, -101, 16, 50, 1, -9, False, (1,)); shelf(a, 100, -52, 1.1); shelf(a, 4, -36, .8); web(a, 84, -140, 1, 1, 24); door(a)
	with turned(a, 0, -160, -4): tower(a); crown(a)
	antlers(a, 47, -140)
	crutch(a); lantern(a); yard(a); return a.s.makeImageSnapshot()

BARK = (0x2b2822, 0x57503f, 0x141210)
def tree(open_heart=True):                      # старое дерево: сердце дома бьётся в дупле
	a = Art(21); a.c.translate(0, 230); r = a.r; tips = []
	def branch(x, y, ang, l, w, deep):
		pts = [(x, y, w)]; n = 7
		for i in range(n): ang += r.uniform(-.24, .24) - .05 * math.cos(ang); x += math.cos(ang) * l / n; y += math.sin(ang) * l / n; pts.append((x, y, w * (1 - (i + 1) / n * .66)))
		all_.append(pts); tips.append((x, y))
		if deep: [branch(*pts[r.choice(k)][:2], ang + s * r.uniform(.5, .95), l * r.uniform(.5, .68), pts[4][2] * .8, deep - 1) for s, k in ((-1, (3, 4)), (1, (5, 6)))]
	all_ = []; branch(-8, -186, -2.2, 124, 34, 2); branch(8, -188, -1.2, 138, 36, 2); branch(22, -146, -.5, 96, 19, 1); branch(-20, -138, -2.85, 78, 16, 1)
	q = a.path((-96, 8, -58, -6, -38, -34, -33, -78, -36, -120, -34, -160, -26, -196, -4, -212, 22, -206, 32, -166, 37, -122, 36, -78, 44, -36, 66, -8, 104, 8, 40, 12, 0, 7, -40, 12), True, .14); a.c.drawPath(q, a.p(INK, 5.6))
	for ink in (2.6, 0):
		if not ink: a.c.drawPath(q, a.p(BARK[0]))
		for pts in all_: [a.line(INK if ink else BARK[0], p[2] + ink * 2, p[0], p[1], u[0], u[1], t=0) for p, u in zip(pts, pts[1:])]
	for pts in all_: [a.line(BARK[1], max(1, p[2] * .16), p[0] - p[2] * .2, p[1] - p[2] * .26, u[0] - u[2] * .2, u[1] - u[2] * .26, a=150, t=0) for p, u in zip(pts, pts[1:])]
	inside(a, q); a.poly(BARK[2], 18, -220, 60, -220, 120, 14, 30, 14, 20, -60, a=170, t=.1)
	for i in range(34): x = r.uniform(-32, 34); y = r.uniform(-205, -20); l = r.uniform(20, 60); s = 1 + max(0, y + l + 50) / 60; a.line(BARK[2] if i % 3 else BARK[1], r.uniform(1, 2.6), x, y, x + r.uniform(-4, 4), y + l * .5, x * s, y + l, a=210)
	a.moss(-40, -4, 40, 6, 40); a.moss(-24, -150, 8, 34, 30); a.c.restore()
	hole = (-20, -84, -17, -112, -2, -125, 14, -113, 19, -84, 12, -58, -2, -50, -14, -58); a.poly(BARK[1], *[v * 1.0 for v in hole], ink=9, t=.15); q = a.path(hole, True, .15); a.c.drawPath(q, a.p(BARK[1], 9)); a.c.drawPath(q, a.p(BARK[2], 3)); a.c.drawPath(q, a.p(0x060a08))
	if open_heart:
		light(a, 0x30e070, 190, 0, -86, 78); h = a.path((0, -68, -14, -84, -13, -97, -5, -100, 0, -93, 5, -100, 13, -97, 14, -84), True, .13); a.c.drawPath(h, a.p(0x0c4a26, 4)); a.c.drawPath(h, a.p(0x35d86a)); a.dot(0xd0ffd8, -6, -92, 3, 2.4)
		[a.line(0x35d86a, 1.8, *v, a=150) for v in ((-12, -74, -26, -60, -30, -36, -46, -14), (11, -74, 24, -58, 30, -34, 50, -10), (0, -66, 2, -40, -4, -16))]
	for x, y in tips:                           # лишайник бородами и редкие листья
		for i in range(5): u = x + r.uniform(-9, 9); a.line(r.choice((0x5c7a58, 0x44604a, 0x7a9068)), 1.4, u, y, u + r.uniform(-2, 2), y + r.uniform(12, 40), a=210)
	for _ in range(90): x, y = r.choice(tips); a.dot(r.choice((0x7c7a2c, 0x5c6a2c, 0x8a5a28)), x + r.gauss(0, 18), y + r.gauss(0, 14), 2.6, 1.6, a=220)
	for x, y, k in ((-52, -8, 1), (-40, -4, .7), (54, -6, .9)): a.poly(0xa89c7a, x - 2.6 * k, y + 6, x + 2.6 * k, y + 6, x + 2 * k, y - 6 * k, x - 2 * k, y - 6 * k, ink=1.2); a.poly(0x7a3426, x - 9 * k, y - 5 * k, x, y - 14 * k, x + 9 * k, y - 5 * k, ink=1.3, t=.12)
	for _ in range(90): x = r.uniform(-104, 110); y = r.uniform(4, 13); a.line(r.choice((0x2a4630, 0x3c5a36, 0x55683c)), 1.3, x, y, x + r.uniform(-3, 3), y - r.uniform(5, 14))
	return a.s.makeImageSnapshot()

def scene():
	# лес второго уровня без лавки и воды
	with open(os.path.join(TOOLS, 'forest', 'border_design.py'), encoding='utf-8') as f: code = f.read()
	head, tail = code.split('# ── лавка и фигуры ──'); figure = 'def figure(' + tail.split('def figure(')[1].split('\nif len(')[0]
	B = {'__file__': os.path.join(TOOLS, 'forest', 'border_design.py'), '__name__': 'forest'}; keep = sys.argv; exec(head.replace('W = 1920; PATH = 646; EDGE = 1010', 'W = 1280; PATH = 646; EDGE = 2600') + figure, B); c = B['c']; SM = B['SM']
	c.drawRect(skia.Rect.MakeWH(1280, 720), skia.Paint(BlendMode=skia.BlendMode.kMultiply, Color=skia.Color(199, 209, 214)))
	def put(im, x, y, k): c.drawImageRect(im, skia.Rect.MakeXYWH(x - 380 * k, y - 540 * k, 760 * k, 620 * k), SM, skia.Paint(AntiAlias=True, ColorFilter=skia.ColorFilters.Matrix([.92, 0, 0, 0, 0, 0, .98, 0, 0, 0, 0, 0, .96, 0, 0, 0, 0, 0, 1, 0])))
	B['oval'](430, 655, 230, 9, B['P']((6, 12, 12), 170, blur=5)); B['oval'](1010, 655, 100, 7, B['P']((6, 12, 12), 170, blur=4))
	put(tree(), 1010, 652, 1.18); put(house(), 480, 652, 1.18)
	if len(sys.argv) > 2: B['figure'](sys.argv[1], 865, 112); B['figure'](sys.argv[2], 690, 106)
	c.drawRect(skia.Rect.MakeWH(1280, 720), skia.Paint(Shader=skia.GradientShader.MakeRadial((640, 370), 800, [skia.Color(0, 0, 0, 0), skia.Color(0, 0, 0, 0), skia.Color(2, 12, 16, 205)], [0, .5, 1])))
	B['surf'].makeImageSnapshot().save(os.path.join(HERE0, 'king_house_design.png'), skia.kPNG); print('Готово: tools/kinghouse/king_house_design.png')
if __name__ == '__main__': scene()
