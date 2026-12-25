# Слои болота для игры → Assets/World/Swamp. Запуск:  python3 tools/forest/swamp_generator.py
# layer_… — болото (01 и 02 общие с лесом), fen_… — предболотный лес по другую сторону лавки.
# Имена и размеры — как у леса (BG/bg.tscn): кадр 1280×720 и запас 247 точек сверху. Слой стыкуется сам с собой:
# всё нарисовано трижды со сдвигом на ширину. Краски и деревья — из swamp_design.py.
import os
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, '..', '..', 'Assets', 'World', 'Swamp')
with open(os.path.join(HERE, 'swamp_design.py'), encoding='utf-8') as f: exec(f.read().split('# ── небо и луна ──')[0])
os.makedirs(OUT, exist_ok=True)
UP = 247                  # запас над кадром
PATH = 658                # дальний край брёвен: башмаки героя нарисованы на 664–668, посередине настила
B = ((178, 186, 172), (84, 106, 106), (30, 38, 40), (84, 112, 78))   # сухая берёза
NEEDLE, NLIGHT, NB = (40, 70, 54), (92, 124, 80), (56, 48, 42)       # сосенки: хвоя, свет, кора
GLOOM = (.78, .82, .84)   # насколько всё темнее эскиза

def layer(name, width, draw, save=True):
	global c, W
	W = width; s = skia.Surface(width, 720 + UP); c = s.getCanvas(); c.clear(0); c.translate(0, UP)
	c.saveLayer(None, skia.Paint(ColorFilter=skia.ColorFilters.Matrix([GLOOM[0], 0, 0, 0, 0, 0, GLOOM[1], 0, 0, 0, 0, 0, GLOOM[2], 0, 0, 0, 0, 0, 1, 0])))
	for dx in (-width, 0, width): c.save(); c.translate(dx, 0); draw(); c.restore()
	c.restore()
	im = s.makeImageSnapshot()
	if save: im.save(os.path.join(OUT, name + '.png'), skia.kPNG)
	return im

def sky():
	c.drawRect(skia.Rect.MakeLTRB(0, -UP, W, H), grad(-UP, 520, [(12, 30, 48), (22, 50, 68), (46, 96, 100), (104, 158, 138), (150, 186, 146)], [0, .35, .65, .9, 1]))
	r = random.Random(4)
	for i in range(110): c.drawCircle(r.uniform(4, W - 4), r.uniform(-UP, 270), r.uniform(.5, 1.4), P((220, 240, 230), r.uniform(60, 190)))
# Гряда, сухостой и сосенки. Волны гряды укладываются в ширину целое число раз
def ridge(y, t, bump, seed):
	k = math.tau / W; c.drawPath(smooth([(-9, H + 9)] + [(x, y - bump * (.5 + .3 * math.sin(x * k * 3 + seed) + .2 * math.sin(x * k * 7 + seed * 2))) for x in range(0, W + 1, 20)] + [(W + 9, H + 9)]), P(t)); c.drawRect(skia.Rect.MakeLTRB(-1, y + 4, W + 1, H), P(t))
def dead(seed, y, t, moss, lo, hi, step):
	r = random.Random(seed); x = r.uniform(0, 60)
	while x < W - 20: snag(seed * 100 + int(x), x, y + 4, r.uniform(lo, hi), r.uniform(8, 15) * hi / 260, r.uniform(-20, 20), t, moss); x += r.uniform(*step)
def small(seed, y, t, light, bark, lo, hi, step, sick=0):
	r = random.Random(seed); x = r.uniform(0, 40)
	while x < W - 15: pine_young(seed * 100 + int(x), x, y + 3, r.uniform(lo, hi), t, light, bark, sick); x += r.uniform(*step)
# Дальний ельник: силуэты автора (Props/Чаща/pine4–7). Белая каёмка убрана, цвет — как у гряды, под которую уходит низ
PROPS = os.path.join(HERE, '..', '..', 'Assets', 'World', 'Props', 'Чаща')
def outline(n):
	a = skia.Image.open(os.path.join(PROPS, f'pine{n}.png')).toarray(colorType=skia.kRGBA_8888_ColorType, alphaType=skia.kUnpremul_AlphaType).astype(float)
	dark = 1 - (a[..., :3].mean(2) - 40).clip(0, 120) / 120; dark[-3:] = 0   # снизу у рисунков тонкая черта
	a[..., 3] *= dark; a[..., :3] = 255; return skia.Image.fromarray(a.astype('uint8'), colorType=skia.kRGBA_8888_ColorType, copy=True)
SPRUCE = [outline(n) for n in (4, 5, 6, 7)]
def spruces(seed, foot, t, lo, hi, step):
	r = random.Random(seed); x = r.uniform(0, 80); last = -1; paint = skia.Paint(ColorFilter=skia.ColorFilters.Blend(col(t), skia.BlendMode.kSrcIn))
	while x < W - 120:
		n = r.choice([i for i in range(4) if i != last]); last = n; im = SPRUCE[n]; k = r.uniform(lo, hi); w, h = im.width() * k, im.height() * k
		c.save(); c.translate(x + w / 2, foot - h); c.scale(r.choice((-1, 1)), 1); c.drawImageRect(im, skia.Rect.MakeXYWH(-w / 2, 0, w, h), SM, paint); c.restore(); x += w + r.uniform(*step)
def far_trees(base=lambda: None): spruces(11, WATER - 6, (112, 158, 144), .8, 1.1, (-60, 60)); base(); dead(3, WATER - 8, (106, 150, 138), None, 120, 210, (60, 130)); small(4, WATER - 6, (102, 146, 132), (118, 162, 142), (102, 146, 132), 34, 74, (26, 70))
def far(): far_trees(lambda: ridge(WATER - 6, (106, 150, 138), 14, 1)); mist(WATER - 30, 46, (168, 204, 166), 50, 1)
def near_trees(base=lambda: None): spruces(12, WATER + 4, (72, 114, 108), .85, 1.15, (120, 420)); base(); dead(5, WATER, (72, 114, 108), (86, 126, 104), 170, 290, (150, 290)); small(6, WATER + 4, (66, 108, 96), (90, 132, 104), (66, 108, 96), 50, 110, (50, 130))
def near(): near_trees(lambda: ridge(WATER + 4, (72, 114, 108), 10, 2)); mist(WATER - 6, 34, (160, 200, 160), 45, 2)

# ── предболотный лес ──
# те же сосны и кусты, что у домов монстров
def props(row, foot, tint):
	for name, x, k in row:
		im = skia.Image.open(os.path.join(PROPS, name + '.png')); w, h = im.width() * k, im.height() * k
		c.drawImageRect(im, skia.Rect.MakeXYWH(x - w / 2, foot - h, w, h), SM, skia.Paint(ColorFilter=skia.ColorFilters.Matrix([tint[0], 0, 0, 0, 0, 0, tint[1], 0, 0, 0, 0, 0, tint[2], 0, 0, 0, 0, 0, 1, 0])))
def pines(seed, foot, tint, lo, hi, step):   # одинаковые рядом не стоят
	r = random.Random(seed); x = 40; row = []; last = 0
	while x < W - 40: n = r.choice([i for i in (1, 2, 3, 4) if i != last]); last = n; row.append((f'сосна_{n}', x, r.uniform(lo, hi))); x += r.uniform(*step)
	props(row, foot, tint)
def bushes(seed, foot, tint, lo, hi, step):
	r = random.Random(seed); x = 90; row = []
	while x < W - 60: row.append((f'куст_{r.choice((1, 2))}', x, r.uniform(lo, hi))); x += r.uniform(*step)
	props(row, foot, tint)
def tufts(seed, y0, y1, n, lo, hi, dark, light):
	r = random.Random(seed)
	for i in range(n): x = r.uniform(0, W); y = r.uniform(y0, y1); c.drawLine(x, y, x + r.uniform(-5, 5), y - r.uniform(lo, hi), P(mix(dark, light, r.random() ** 1.6), 255, 1.4))
def fen3(): spruces(13, 556, (56, 94, 88), .8, 1.1, (200, 560)); ridge(556, (56, 94, 88), 12, 3); small(31, 552, (54, 92, 80), (84, 124, 96), (54, 88, 80), 60, 130, (60, 170)); mist(556, 26, (150, 190, 160), 34, 5)
def fen5(): ridge(586, (42, 74, 70), 10, 4); pines(51, 592, (.56, .84, .8), .26, .35, (80, 150)); mist(588, 26, (130, 172, 146), 34, 6)
def fen6(): ridge(612, (30, 56, 50), 8, 5); pines(61, 618, (.86, .98, .92), .34, .5, (95, 190)); small(62, 620, NEEDLE, NLIGHT, NB, 60, 140, (90, 230), .25); tufts(63, 606, 624, 1500, 6, 14, (32, 54, 42), (110, 116, 70))
def fen8(): ridge(634, (24, 44, 38), 5, 6); small(81, 636, (34, 60, 46), (84, 112, 72), NB, 40, 90, (170, 420), .35); bushes(82, 642, (.86, .96, .88), .38, .52, (190, 420)); tufts(83, 628, 644, 1700, 6, 15, (28, 48, 36), (112, 112, 64))
def fen9(): ridge(652, (18, 32, 30), 3, 7); props((('сосна_2', 330, .62), ('сосна_1', 1010, .56), ('сосна_4', 1640, .6), ('сосна_3', 2230, .58)), 664, (.5, .6, .58)); tufts(93, 648, 660, 1500, 6, 14, (18, 34, 28), (76, 82, 50))
def fen10(): ridge(666, (12, 24, 24), 3, 8); tufts(103, 660, 672, 1700, 7, 17, (12, 26, 24), (46, 58, 40))
# Земля перед героем и лужи — в puddle_design.py
with open(os.path.join(HERE, 'puddle_design.py'), encoding='utf-8') as f: exec(f.read().split('# ── эскиз ──')[0])
def snags():
	for a in ((11, 95, 230, 17, 20), (12, 500, 205, 14, -14), (13, 1180, 250, 18, -24), (14, 760, 170, 12, 16), (15, 1560, 215, 15, 22), (16, 1905, 260, 19, -18), (17, 2300, 185, 13, -12)):
		snag(a[0], a[1], WATER + 6, a[2], a[3], a[4], (46, 84, 84), (70, 112, 94))
def haze(y, h, a, seed): return lambda: mist(y, h, (150, 214, 186), a, seed)

# Сама вода: только небо в ней и рябь. Отражения — отдельные рисунки mirror_…: каждое едет вместе со своим слоем
def water():
	c.drawRect(skia.Rect.MakeLTRB(0, WATER, W, H), grad(WATER, H, [(84, 126, 114), (108, 152, 130), (72, 122, 114), (46, 96, 100)], [0, .2, .5, 1]))
	r = random.Random(9)
	c.drawRect(skia.Rect.MakeLTRB(0, WATER, W, H), grad(WATER, PATH + 30, [((20, 62, 62), 60), ((14, 48, 50), 150), ((8, 28, 32), 235)], [0, .5, 1]))
	for i in range(120):
		k = r.random(); y = WATER + 6 + k * 134; x = r.uniform(0, W); w = 10 + 40 * k; c.drawLine(x, y, x + w, y, P((150, 200, 176), 50 + 40 * k, .8 + k * .6))
	mist(WATER + 4, 20, (176, 212, 172), 45, 3)
	shore()

# Дальний берег прячет прямую кромку воды: заливчики, кусты, осока, сосенки, камыш
SHORE, SHORE_L = (40, 74, 68), (88, 124, 84)
def bay(x): k = x * math.tau / W; return WATER + 13 + 6 * math.sin(k * 3 + 1) + 5 * math.sin(k * 8 + 2) + 2.5 * math.sin(k * 19)
def swell(x): k = x * math.tau / W; return .55 + 1.25 * max(0, .45 + .5 * math.sin(k * 5 + .6) + .45 * math.sin(k * 11 + 2.2))   # где заросли выше, где ниже
def bush(r, x, y, w, h, t):   # охапка веток с листвой: гуще к середине
	for i in range(int(w / 7)): q = x + r.uniform(-.4, .4) * w; c.drawPath(smooth([(x + (q - x) * .4, y), (q, y - h * .5), (q + r.uniform(-9, 9), y - h * r.uniform(.8, 1.12))], False), P(mix(t, (20, 40, 40), .4), 255, 1.6))
	for i in range(int(w * h / 9)):
		u = r.uniform(-1, 1); v = r.random() ** .8; q = x + u * w / 2; z = y - v * h * math.sqrt(max(0, 1 - u * u)) * r.uniform(.8, 1.06)
		c.save(); c.translate(q, z); c.rotate(r.uniform(-70, 70)); oval(0, 0, r.uniform(2.2, 4.4), r.uniform(1.2, 2.2), P(mix(t, SHORE_L, max(0, min(1, v * .5 + u * .22 + r.uniform(-.3, .3)))))); c.restore()
def growth():
	spruces(14, WATER + 8, (52, 90, 86), .34, .62, (40, 330))
	r = random.Random(15); x = 10
	while x < W - 10: w = r.uniform(46, 128); bush(r, x, bay(x) - 3, w, w * r.uniform(.24, .4) * swell(x), mix(SHORE, (52, 90, 86), r.random() * .8)); x += w * r.uniform(.42, .95)
	x = 30
	while x < W - 30: pine_young(1500 + int(x), x, bay(x) - 2, r.uniform(38, 92), SHORE, SHORE_L, (44, 60, 54), .12); x += r.uniform(60, 210)
	for i in range(3400):   # осока сплошь: сначала дальняя, кустиками, потом по кромке
		x = r.uniform(0, W); k = x * math.tau / W; z = r.uniform(9, 24) * (.75 + .45 * math.sin(k * 31) * math.sin(k * 13 + 1)); y = WATER - r.uniform(0, 8); c.drawLine(x, y, x + r.uniform(-6, 6), y - z, P(mix((52, 90, 86), SHORE_L, r.random() ** 2.4), 255, 1.3))
	for i in range(5200):
		x = r.uniform(0, W); y = bay(x) - r.uniform(-2, 9); c.drawLine(x, y, x + r.uniform(-5, 5), y - r.uniform(6, 13) * (.7 + .5 * swell(x)), P(mix(SHORE, SHORE_L, r.random() ** 1.7), 255, 1.3))
	for i, x in enumerate((130, 420, 800, 1240, 1500, 1880, 2100, 2420)): reeds(150 + i, x, bay(x) + 2, 7, 46, 26, (56, 82, 62), (78, 104, 68), (74, 54, 42))
def shore():
	c.drawPath(smooth([(x, WATER - 9 - 4 * swell(x) - 4 * math.sin(x * math.tau / W * 23) * math.sin(x * math.tau / W * 9)) for x in range(0, W + 1, 10)] + [(x, bay(x)) for x in range(W, -1, -10)]), P(SHORE))
	growth()
	r = random.Random(16)
	for i in range(46): x = r.uniform(20, W - 20); y = bay(x) + r.uniform(2, 16); w = r.uniform(8, 40); oval(x, y, w, 1.5, P(mix((26, 58, 54), (96, 134, 100), r.random()), 170))   # ряска у берега, не ровной чертой
	mist(WATER + 2, 24, (150, 190, 160), 22, 9)

R = ((66, 86, 56), (100, 106, 64), (80, 52, 34), (150, 124, 82))
def bog(q, x, y, h, w, lean): pine_bog(q, x, y, h, w, lean, (44, 42, 38), NEEDLE, NLIGHT)
def shoot(q, x, h): pine_young(q, x, 568, h, NEEDLE, NLIGHT, NB, .5)
def isle_1(): hummock(230, 566, 230, 22, 1); birch(21, 190, 560, 330, 21, 30, *B); birch(22, 263, 564, 215, 14, -26, *B); bog(35, 318, 562, 84, 8, -16); hummock(225, 576, 250, 16, 7)
def isle_2(): hummock(1085, 572, 250, 24, 2); birch(23, 1128, 566, 370, 23, -38, *B); bog(32, 1040, 566, 112, 10, 26); shoot(36, 1190, 66); hummock(1092, 582, 270, 16, 6)
def isle_3(): hummock(1720, 564, 210, 20, 5); birch(24, 1690, 560, 290, 17, 18, *B); bog(33, 1768, 562, 128, 11, -24); shoot(37, 1640, 54); hummock(1722, 574, 230, 16, 9)
def isle_4(): hummock(2330, 570, 260, 24, 8); birch(25, 2370, 564, 350, 22, -30, *B); birch(26, 2280, 566, 170, 13, 20, *B); bog(34, 2432, 568, 96, 9, 22); shoot(38, 2310, 60); hummock(2332, 580, 280, 16, 10)
def isle_5(): hummock(660, 548, 120, 13, 3, (38, 80, 66)); bog(31, 660, 543, 78, 7, 10)
def isle_6(): hummock(1430, 552, 90, 11, 4, (38, 80, 66))
ISLES = [(isle_5, 551), (isle_6, 555), (isle_1, 579), (isle_2, 585), (isle_3, 577), (isle_4, 583)] + [(lambda a=a: reeds(*a, *R), a[2]) for a in ((41, 370, 576, 9, 88, 34), (42, 925, 582, 8, 78, 30), (43, 1560, 578, 9, 84, 36), (44, 2150, 580, 7, 76, 28))]
def islands(): [draw() for draw, _ in ISLES]
# Валун в воде: видна только круглая макушка, под ней тёмное отражение и круги
def boulder(seed, x, y, w, h):
	r = random.Random(seed); top = skia.Path(); pts = []
	for i in range(13): a = math.pi + math.pi * i / 12; pts.append((x + math.cos(a) * w / 2 * r.uniform(.96, 1.03), y + math.sin(a) * h * r.uniform(.93, 1.05)))
	top.addPath(smooth(pts, False)); top.lineTo(x + w / 2, y); top.quadTo(x, y + h * .3, x - w / 2, y); top.close()
	oval(x, y + h * .32, w * .5, h * .42, P((5, 20, 24), 150)); oval(x, y + 1, w * .6, h * .2, P((5, 20, 24), 170))
	c.save(); c.clipPath(top, doAntiAlias=True)
	c.drawPath(top, grad(y - h, y + h * .25, [(92, 106, 98), (52, 66, 64), (18, 32, 34)], [0, .55, 1]))
	oval(x + w * .34, y - h * .1, w * .34, h * .8, P((14, 26, 30), 90))
	for i in range(int(w * .9)):   # мох на макушке
		q = r.gauss(0, .2); oval(x + q * w, y - h * math.sqrt(max(0, 1 - 4 * q * q)) * r.uniform(.8, 1.02), r.uniform(2.5, 5), r.uniform(1.4, 2.6), P(mix((44, 78, 44), (112, 144, 74), r.random())))
	c.restore()
	for k, a in ((.54, 120), (.68, 60)): c.drawArc(skia.Rect.MakeLTRB(x - w * k, y - h * .22 * k, x + w * k, y + h * .62 * k), 8, 164, False, P((150, 196, 176), a, 1.2))
ROCKS = ((56, 640, 606, 78, 27), (57, 702, 613, 40, 14), (58, 1010, 598, 50, 17), (59, 1590, 612, 92, 31), (60, 1668, 604, 44, 15), (61, 2270, 606, 60, 22))
CANE = ((44, 84, 60), (62, 110, 68), (80, 52, 36), (170, 140, 90)); CANES = ((45, 1130, 618, 6, 62, 26), (46, 2130, 618, 6, 58, 24))
def lilies():
	for b in ROCKS: boulder(*b)
	pads(51, 470, 598, 9, 90, 11, 16, .3); pads(52, 800, 606, 8, 80, 10, 18, .35); pads(53, 1350, 600, 8, 90, 10, 17, .3); pads(54, 1900, 606, 9, 100, 11, 18, .3); pads(55, 2440, 600, 6, 60, 9, 16)
	for a in CANES: reeds(*a, *CANE)

# Гать: брёвна поперёк тропы, видны торцы, под ними вода
def path():
	c.drawRect(skia.Rect.MakeLTRB(0, PATH + 10, W, H), grad(PATH + 10, H, [(16, 46, 48), (8, 28, 33)]))
	r = random.Random(12); x = 0; logs = []
	while x < W: q = r.uniform(10, 19); logs.append((x + q, q)); x += q * 1.93
	fit = W / x; dirt = (20, 34, 36)
	for x, q in logs:
		x *= fit; q *= fit; y = PATH + 16 + r.uniform(-2, 4); d = r.uniform(.6, .9); top = PATH + r.uniform(-1, 1.5)
		hump = q * .62; back = skia.Path(); back.moveTo(x - q, y); back.lineTo(x - q, top); back.cubicTo(x - q * .8, top - hump * 1.2, x + q * .8, top - hump * 1.2, x + q, top); back.lineTo(x + q, y); back.close()   # дальний торец: виден верх овала
		c.drawPath(back, P((30, 24, 22), 255, 4)); c.drawPath(back, grad(top - hump, y, [mix(dirt, (156, 134, 94), d), (58, 46, 36)]))
		c.drawPath(smooth([(x - q * .7, top - hump * .42), (x - q * .25, top - hump * .72), (x + q * .3, top - hump * .7)], False), P(mix(dirt, (196, 172, 124), d), 170, 1.4))
		c.drawLine(x - q, top + 1, x - q, y, P((30, 24, 22), 255, 2)); c.drawLine(x - q * .3, top + 3, x - q * .2, y, P((66, 52, 40), 170, 1))
		c.drawCircle(x, y, q, P((30, 24, 22))); c.drawCircle(x, y, q - 2.2, P(mix(dirt, (146, 112, 72), d))); c.drawCircle(x + 1, y - 1, q * .66, P(mix(dirt, (174, 138, 90), d)))
		for k in (.62, .4, .18): c.drawCircle(x + .5, y, q * k, P((104, 74, 48), 210, 1.1))
		if r.random() < .5: a = r.uniform(0, 6.28); c.drawLine(x, y, x + math.cos(a) * q * .8, y + math.sin(a) * q * .8, P((60, 42, 32), 255, 1.3))
	for i in range(1040):  # мох клочьями; волны целое число раз укладываются в ширину
		q = r.uniform(0, W); t = q / W * math.tau
		if math.sin(t * 9) + math.sin(t * 22 + 1) > .1: s = r.uniform(2.5, 6); oval(q, PATH + 1 + abs(r.gauss(0, 7)), s, s * .55, P(mix((48, 84, 44), (124, 156, 78), r.random())))
	c.drawRect(skia.Rect.MakeLTRB(0, PATH + 27, W, H), grad(PATH + 27, H, [((14, 44, 46), 215), ((7, 26, 31), 250)]))
	for i in range(80): q = r.uniform(0, W); y = r.uniform(PATH + 33, H - 5); c.drawLine(q, y, q + r.uniform(14, 50), y, P((112, 164, 146), 70, 1.1))

# Перед героем. Он не должен теряться: высокий камыш редкий, остальной ему по щиколотку
def front():
	pads(61, 330, 700, 8, 120, 10, 23, .3); pads(62, 1060, 703, 9, 150, 9, 24, .25); pads(63, 1800, 700, 8, 130, 10, 23, .3)
	D = ((18, 44, 38), (30, 68, 50), (50, 32, 24), (150, 150, 96))
	reeds(71, 60, 735, 11, 165, 46, *D); reeds(72, 1420, 735, 11, 175, 48, *D)
	for s, x in ((73, 690), (74, 1180), (75, 2020), (76, 2330)): reeds(s, x, 735, 6, 72, 34, *D)

# Лунная дорожка на воде: стоит под луной, с камерой не едет
def glitter():
	r = random.Random(5)
	for i in range(52):
		k = r.random(); y = WATER + 4 + k * 128; w = (9 + 34 * k) * r.uniform(.4, 1); oval(W / 2 + r.gauss(0, 13 + 26 * k), y, w, .8 + 1.3 * k, P((226, 240, 196), 190 - 90 * k))

# Отражения, как у настоящего зеркала: всё, что выше воды, перевёрнуто у своей ноги (base), прямо под собой и в полный рост.
# С глубиной тают. Дрожат они уже в игре (BG/swamp_side.gd). Кадр обрезан: только вода, от строки WATER
def mirror(name, items, alpha, reach, soft=1.0):
	global c, W
	out = skia.Surface(2560, H - WATER); o = out.getCanvas(); o.clear(0)
	for draw, base in items:
		shot = layer('', 2560, draw, False); foot = base if callable(base) else lambda x: base; step = 4 if callable(base) else 2560
		s = skia.Surface(2560, H - WATER); c = s.getCanvas(); c.clear(0); c.translate(0, -WATER)
		for x in range(0, 2560, step):
			y = foot(x + step / 2); c.save(); c.clipRect(skia.Rect.MakeLTRB(x, y, x + step, H)); c.translate(0, y); c.scale(1, -1); c.translate(0, -y); c.drawImage(shot, 0, -UP, SM); c.restore()
		y = foot(0); melt = skia.Paint(BlendMode=skia.BlendMode.kDstIn, Shader=skia.GradientShader.MakeLinear([(0, y), (0, y + reach)], [col((0, 0, 0), 255), col((0, 0, 0), 190), col((0, 0, 0), 0)], [0, .45, 1])); c.drawRect(skia.Rect.MakeLTRB(0, WATER, 2560, H), melt)
		o.drawImage(s.makeImageSnapshot(), 0, 0, skia.SamplingOptions(), skia.Paint(Alphaf=alpha, ImageFilter=skia.ImageFilters.Blur(soft, .5)))
	out.makeImageSnapshot().save(os.path.join(OUT, name + '.png'), skia.kPNG)
mirror('mirror_01', [(far_trees, WATER)], .4, 200, 1.6); mirror('mirror_02', [(near_trees, WATER + 6)], .55, 200, 1.3); mirror('mirror_03', [(snags, WATER + 8)], .7, 200, 1.1)
mirror('mirror_05', [(growth, lambda x: bay(x) - 2)], .8, 150, .9); mirror('mirror_06', ISLES, .85, 150, .7)
mirror('mirror_08', [(lambda b=b: boulder(*b), b[2] + 2) for b in ROCKS] + [(lambda a=a: reeds(*a, *CANE), a[2]) for a in CANES], .7, 90, .6)
layer('layer_00', 1280, sky); layer('layer_01', 2560, far); layer('layer_02', 2560, near); layer('layer_03', 2560, snags)
layer('layer_04', 1280, haze(WATER - 60, 60, 40, 21)); layer('layer_05', 2560, water); layer('layer_06', 2560, islands)
layer('layer_07', 1280, haze(WATER + 60, 34, 26, 22)); layer('layer_08', 2560, lilies); layer('layer_09', 2560, path); layer('layer_11', 2560, front)
for n, draw in ((3, fen3), (5, fen5), (6, fen6), (8, fen8), (9, fen9), (10, fen10), (11, fen11)): layer(f'fen_{n:02d}', 2560, draw)
W = 1280; s = skia.Surface(1280, 967); c = s.getCanvas(); c.clear(0); c.translate(0, UP); glitter(); s.makeImageSnapshot().save(os.path.join(OUT, 'glitter.png'), skia.kPNG)

# Макушка кикиморы над водой (Mobs/kikimora_eyes.gd), вдвое крупнее, чем в игре. Глаза рисует игра
TOP = os.path.join(HERE, '..', '..', 'Assets', 'Enemy', 'Kikimora'); os.makedirs(TOP, exist_ok=True)
s = skia.Surface(116, 46); c = s.getCanvas(); c.clear(0); c.scale(2, 2); c.translate(29, 23)
c.drawArc(skia.Rect.MakeLTRB(-24, -20, 24, 20), 180, 180, True, P((20, 46, 40))); r = random.Random(7)
for i in range(22): q = (i - 10.5) * 2.2; c.drawPath(smooth([(q * .4, -19), (q, -12), (q * 1.12, 2)], False), P(mix((30, 66, 48), (84, 128, 72), r.random()), 255, 2))
s.makeImageSnapshot().save(os.path.join(TOP, 'top.png'), skia.kPNG)
print('Готово:', os.path.abspath(OUT))
