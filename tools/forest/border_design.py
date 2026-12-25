# Эскиз границы второго уровня: слева предболотный лес, лавка, справа болото. Один неподвижный кадр, в игру не входит.
# Запуск:  python3 tools/forest/border_design.py [герой.png скелет.png]  → tools/forest/border_design.png
import os
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..', '..')
with open(os.path.join(HERE, 'swamp_design.py'), encoding='utf-8') as f: exec(f.read().split('# ── небо и луна ──')[0])
W = 1920; PATH = 646; EDGE = 1010   # где лес сменяется болотом
def surface():
	global surf, c
	surf = skia.Surface(int(W * K), int(H * K)); c = surf.getCanvas(); c.clear(0); c.scale(K, K)
def picture(path, x, y, k, tint=None, a=1.0):   # середина низа — в точке
	im = skia.Image.open(os.path.join(ROOT, path)); w, h = im.width() * k, im.height() * k
	p = skia.Paint(AntiAlias=True, Alphaf=a)
	if tint: p.setColorFilter(skia.ColorFilters.Matrix([tint[0], 0, 0, 0, 0, 0, tint[1], 0, 0, 0, 0, 0, tint[2], 0, 0, 0, 0, 0, 1, 0]))
	c.drawImageRect(im, skia.Rect.MakeXYWH(x - w / 2, y - h, w, h), SM, p)
def side(draw, left, soft):   # слой виден только слева или справа от границы
	c.saveLayer(); draw(); p = skia.Paint(BlendMode=skia.BlendMode.kDstIn, Shader=skia.GradientShader.MakeLinear([(EDGE - soft / 2, 0), (EDGE + soft / 2, 0)], [col((0, 0, 0), 255 if left else 0), col((0, 0, 0), 0 if left else 255)]))
	c.drawRect(skia.Rect.MakeWH(W, H), p); c.restore()

surface(); MOON = (1330, 118)
c.drawRect(skia.Rect.MakeWH(W, H), grad(0, WATER + 60, [(20, 42, 60), (38, 82, 92), (92, 142, 130), (146, 180, 146)], [0, .42, .8, 1]))
r = random.Random(4)
for i in range(110): c.drawCircle(r.uniform(0, W), r.uniform(0, 260), r.uniform(.5, 1.4), P((220, 240, 230), r.uniform(60, 190)))
glow(*MOON, 430, (120, 170, 130), 110); glow(*MOON, 170, (190, 220, 160), 120); c.drawCircle(*MOON, 56, P((240, 244, 214)))
for x, y, q in ((-20, -14, 13), (16, 8, 17), (-10, 26, 9), (24, -26, 7)): c.drawCircle(MOON[0] + x, MOON[1] + y, q, P((212, 222, 190)))

# ── даль: редкие сухостоины и низкие сосенки, без густого ельника ──
def ridge(y, t, seed, bump):
	r = random.Random(seed); c.drawPath(smooth([(-60, H)] + [(i * 90 - 60, y - r.uniform(0, bump)) for i in range(24)] + [(W + 80, H)]), P(t))
def dead(seed, y, t, moss, lo, hi, step):
	r = random.Random(seed); x = r.uniform(0, 60)
	while x < W: snag(seed * 100 + int(x), x, y + 4, r.uniform(lo, hi), r.uniform(8, 15) * hi / 260, r.uniform(-20, 20), t, moss); x += r.uniform(*step)
def small(seed, y, t, light, lo, hi, step):
	r = random.Random(seed); x = r.uniform(0, 40)
	while x < W: pine_young(seed * 100 + int(x), x, y + 3, r.uniform(lo, hi), t, light, t, 0); x += r.uniform(*step)
ridge(WATER - 6, (112, 156, 144), 1, 14); dead(3, WATER - 8, (112, 156, 144), None, 120, 210, (60, 130)); small(4, WATER - 6, (108, 152, 138), (124, 168, 148), 34, 74, (26, 70)); mist(WATER - 30, 46, (168, 204, 166), 70, 1)
ridge(WATER + 6, (78, 122, 116), 2, 10); dead(5, WATER, (78, 122, 116), (92, 134, 112), 170, 290, (150, 290)); small(6, WATER + 4, (72, 116, 104), (96, 140, 112), 50, 110, (50, 130)); mist(WATER - 6, 34, (160, 200, 160), 70, 2)

# ── вода справа ──
img = surf.makeImageSnapshot()
def water():
	r = random.Random(9); y = WATER
	while y < H:
		k = (y - WATER) / 190; h = 1.5 + 3 * k; src = max(4, (WATER - (y - WATER) * 2.3) * K); dx = math.sin(y * .9) * (1 + 7 * k) + r.uniform(-1, 1) * 3 * k
		c.drawImageRect(img, skia.Rect.MakeLTRB(0, max(0, src - h * 2.3 * K), W * K, src), skia.Rect.MakeLTRB(dx - 9, y, W + dx + 9, y + h + .6), SM); y += h
	c.drawRect(skia.Rect.MakeLTRB(0, WATER, W, H), grad(WATER, PATH + 30, [((20, 62, 62), 60), ((14, 48, 50), 150), ((8, 28, 32), 235)], [0, .5, 1]))
	for i in range(50): k = r.random(); oval(MOON[0] + r.gauss(0, 13 + 26 * k), WATER + 5 + k * 126, (9 + 34 * k) * r.uniform(.4, 1), .8 + 1.3 * k, P((226, 240, 196), 190 - 90 * k))
	for i in range(90): k = r.random(); y = WATER + 6 + k * 134; x = r.uniform(0, W); w = 10 + 40 * k; c.drawLine(x, y, x + w, y, P((150, 200, 176), 50 + 40 * k, .8 + k * .6))
side(water, False, 330)

# ── средний план слева: лесок на сырой земле ──
NEEDLE, NLIGHT, NB = (44, 78, 58), (104, 140, 88), (62, 52, 46)
def forest():
	ridge(568, (46, 82, 74), 7, 12)
	for s, x, h in ((1, 40, 90), (2, 150, 130), (3, 245, 74), (4, 420, 118), (5, 505, 66), (6, 640, 104), (7, 820, 80), (8, 905, 58)): pine_young(300 + s, x, 566, h, (50, 88, 72), (94, 134, 98), (58, 64, 58))
	mist(566, 26, (150, 190, 160), 40, 5); ridge(604, (30, 58, 50), 8, 9)
side(forest, True, 260)
P2 = 'Assets/World/Props/'
def pines(row, foot, tint):   # сухие сосны из чащи у домов монстров
	for n, x, k in row: picture(P2 + f'Чаща/сосна_{n}.png', x, foot, k, tint)
def bushes(row, foot, tint):
	for n, x, k in row: picture(P2 + f'Чаща/куст_{n}.png', x, foot, k, tint)
def far_pines(): pines(((3, 40, .3), (1, 185, .33), (4, 262, .26), (2, 400, .31), (3, 492, .27), (1, 640, .32), (4, 760, .3), (2, 985, .25)), 590, (.62, .92, .86))
side(far_pines, True, 200); mist(588, 30, (130, 172, 146), 46, 6)
pines(((4, 95, .43), (1, 215, .38), (2, 318, .48), (3, 452, .4), (4, 540, .36), (3, 604, .46), (1, 715, .4), (2, 900, .33), (3, 975, .27)), 616, (1, 1.1, 1.05))
for s, x, h in ((11, 30, 78), (12, 205, 120), (13, 385, 92), (14, 470, 142), (15, 640, 84), (16, 955, 64)): pine_young(400 + s, x, 620, h, NEEDLE, NLIGHT, NB, .25)
for x, y, w, s in ((205, 622, 210, 21), (470, 624, 250, 22), (690, 622, 160, 23), (930, 616, 190, 24)): hummock(x, y, w, 13, s, (34, 58, 42), (118, 128, 74))

bushes(((1, 150, .42), (2, 400, .46), (1, 655, .4), (2, 940, .36)), 634, (1, 1.12, 1.02))

# ── острова справа: сухие берёзы, болотные сосенки ──
B = ((188, 196, 182), (92, 116, 114), (34, 42, 42), (92, 122, 84))
for x, y, w, h, s in ((1235, 566, 230, 20, 1), (1660, 572, 270, 22, 2)): hummock(x, y, w, h, s, (30, 58, 46), (110, 126, 74))
hummock(1440, 548, 120, 12, 3, (40, 78, 66), (92, 122, 84)); pine_bog(51, 1440, 543, 74, 7, 10, (46, 62, 58), (48, 88, 72), (92, 132, 92))
birch(21, 1195, 560, 318, 20, 30, *B); birch(22, 1268, 564, 205, 14, -26, *B); birch(23, 1700, 566, 350, 22, -38, *B); birch(26, 1610, 566, 150, 13, 16, *B)
pine_bog(52, 1290, 566, 96, 9, 22, (48, 46, 42), NEEDLE, NLIGHT); pine_bog(53, 1770, 570, 120, 10, 26, (48, 46, 42), NEEDLE, NLIGHT); pine_young(54, 1655, 568, 62, NEEDLE, NLIGHT, NB, .5)
R = ((74, 96, 62), (112, 118, 70), (88, 58, 38), (170, 140, 90))
reeds(41, 1100, 584, 9, 80, 36, *R); reeds(42, 1500, 582, 8, 74, 30, *R); reeds(43, 1850, 586, 9, 84, 34, *R)
pads(51, 1390, 600, 9, 90, 11, 16, .25); pads(52, 1740, 608, 8, 80, 10, 18, .25)
for x, y, s in ((1150, 500, .9), (1360, 486, .7), (1560, 520, 1), (1830, 490, .8), (820, 520, .5)): glow(x, y, 46 * s, (70, 210, 190), 110); glow(x, y, 17 * s, (170, 250, 220), 200); c.drawCircle(x, y, 3.4 * s, P((232, 255, 240)))

# ── земля: слева трава и лужи, справа гать ──
def ground():
	c.drawRect(skia.Rect.MakeLTRB(0, 640, W, H), grad(640, H, [(30, 50, 36), (14, 28, 26)])); r = random.Random(3)
	for x, w in ((330, 80), (610, 60), (870, 95)): oval(x, 676, w, 7, P((58, 104, 100))); oval(x + 8, 675, w * .7, 3.5, P((112, 160, 144), 170))
	for i in range(2600): x = r.uniform(0, W); y = r.uniform(642, 716) if r.random() < .35 else r.uniform(640, 656); l = r.uniform(6, 15); c.drawLine(x, y, x + r.uniform(-5, 5), y - l, P(mix((34, 62, 42), (136, 134, 78), r.random() ** 1.6 * (1 - (y - 640) / 110)), 255, 1.4))
side(ground, True, 90)
def path():
	c.drawRect(skia.Rect.MakeLTRB(0, PATH + 10, W, H), grad(PATH + 10, H, [(16, 46, 48), (8, 28, 33)])); r = random.Random(12); x = 0
	while x < W + 20:
		q = r.uniform(10, 19); y = PATH + 16 + r.uniform(-2, 4); d = r.uniform(.6, .9); D = (20, 34, 36); c.drawRect(skia.Rect.MakeLTRB(x - q, PATH - 3, x + q, y), grad(PATH - 3, y, [mix(D, (156, 134, 94), d), (58, 46, 36)])); c.drawLine(x - q, PATH - 2, x - q, y, P((30, 24, 22), 255, 2))
		c.drawCircle(x, y, q, P((30, 24, 22))); c.drawCircle(x, y, q - 2.2, P(mix(D, (146, 112, 72), d))); c.drawCircle(x + 1, y - 1, q * .66, P(mix(D, (174, 138, 90), d))); [c.drawCircle(x + .5, y, q * k, P((104, 74, 48), 210, 1.1)) for k in (.62, .4, .18)]; x += q * 1.93
	for i in range(500):
		q = r.uniform(0, W)
		if math.sin(q * .021) + math.sin(q * .053 + 1) > .1: s = r.uniform(2.5, 6); oval(q, PATH - 2 + abs(r.gauss(0, 7)), s, s * .55, P(mix((48, 84, 44), (124, 156, 78), r.random())))
	c.drawRect(skia.Rect.MakeLTRB(0, PATH + 27, W, H), grad(PATH + 27, H, [((14, 44, 46), 215), ((7, 26, 31), 250)]))
side(path, False, 50); pads(61, 1420, 700, 8, 130, 10, 23, .3)

# ── лавка и фигуры ──
k = .39
for n in ('back', 'inside', 'front'):
	im = skia.Image.open(os.path.join(ROOT, f'Assets/World/Shop/shop1_{n}.png')); x = 800 - 600 * k; y = 651 - 1060 * k
	c.drawImageRect(im, skia.Rect.MakeXYWH(x, y, im.width() * k, im.height() * k), SM, skia.Paint(ColorFilter=skia.ColorFilters.Matrix([.8, 0, 0, 0, 0, 0, .84, 0, 0, 0, 0, 0, .84, 0, 0, 0, 0, 0, 1, 0])))
	if n == 'inside':
		for part in ('keeper',):
			f = os.path.join(ROOT, f'Assets/World/Shop/{part}.png')
			if os.path.exists(f): q = skia.Image.open(f); c.save(); c.clipRect(skia.Rect.MakeLTRB(0, 0, W, 600)); c.drawImageRect(q, skia.Rect.MakeXYWH(800 - q.width() * k / 2, 651 - 79 - q.height() * k / 2, q.width() * k, q.height() * k), SM); c.restore()
glow(800, 575, 150, (150, 100, 40), 80)
def figure(path, x, h, flip=False):
	im = skia.Image.open(path); px = im.toarray()[:, :, 3]; ys = px.any(1).nonzero()[0]; xs = px.any(0).nonzero()[0]; s = h / (ys[-1] - ys[0]); w = (xs[-1] - xs[0]) * s; y = 653
	oval(x, y, w * .42, 4.5, P((16, 20, 18), 150, blur=2.5)); c.save(); c.translate(x, y); c.scale(-1 if flip else 1, 1)
	c.drawImageRect(im, skia.Rect.MakeLTRB(xs[0], ys[0], xs[-1] + 1, ys[-1] + 1), skia.Rect.MakeXYWH(-w / 2, -h, w, h), SM, skia.Paint(ColorFilter=skia.ColorFilters.Matrix([.88, 0, 0, 0, 0, 0, .94, 0, 0, 0, 0, 0, .9, 0, 0, 0, 0, 0, 1, 0]))); c.restore()
if len(sys.argv) > 2: figure(sys.argv[1], 560, 112); figure(sys.argv[2], 1330, 106); figure(sys.argv[2], 130, 106, True)
picture(P2 + 'Передний_план/пень_2.png', 365, 672, .5); picture(P2 + 'Передний_план/пень_1.png', 1000, 672, .5); picture(P2 + 'Передний_план/куст_2.png', 1040, 676, .5)
reeds(72, 1890, 735, 11, 170, 40, (18, 44, 38), (30, 68, 50), (50, 32, 24), (150, 150, 96))
c.drawRect(skia.Rect.MakeWH(W, H), skia.Paint(Shader=skia.GradientShader.MakeRadial((W / 2, H * .5), 1150, [col((0, 0, 0), 0), col((0, 0, 0), 0), col((2, 14, 18), 130)], [0, .62, 1])))
surf.makeImageSnapshot().save(os.path.join(HERE, 'border_design.png'), skia.kPNG); print('Готово: tools/forest/border_design.png')
