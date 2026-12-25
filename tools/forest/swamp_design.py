# Эскиз нового места — болота. Один неподвижный кадр, в игру пока не входит.
# Запуск:  python3 tools/forest/swamp_design.py [герой.png скелет.png]  → tools/forest/swamp_design.png
# Краски, деревья и кочки до строки «небо и луна» берёт отсюда swamp_generator.py: он рисует слои для игры.
# Фигуры — снимки из игры на прозрачном фоне; без них рисуется пустое болото.
import skia, math, random, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
W, H, K = 1280, 720, 1.5
WATER = 505   # дальний берег
PATH = 640    # гать, по ней ходят
surf = skia.Surface(int(W * K), int(H * K)); c = surf.getCanvas(); c.scale(K, K)
SM = skia.SamplingOptions(skia.FilterMode.kLinear, skia.MipmapMode.kLinear)

def col(t, a=255): return skia.Color(*[max(0, min(255, int(v))) for v in t[:3]], int(a))
def mix(a, b, k): return tuple(x + (y - x) * k for x, y in zip(a, b))
def P(t, a=255, w=None, blur=0, add=False):
	p = skia.Paint(AntiAlias=True, Color=col(t, a))
	if w: p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(w); p.setStrokeCap(skia.Paint.kRound_Cap); p.setStrokeJoin(skia.Paint.kRound_Join)
	if blur: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
	if add: p.setBlendMode(skia.BlendMode.kPlus)
	return p
def grad(y0, y1, cols, pos=None):
	return skia.Paint(AntiAlias=True, Shader=skia.GradientShader.MakeLinear([(0, y0), (0, y1)], [col(*x) if isinstance(x[0], tuple) else col(x) for x in cols], pos))
def glow(x, y, r, t, a=255):
	p = skia.Paint(AntiAlias=True, BlendMode=skia.BlendMode.kPlus, Shader=skia.GradientShader.MakeRadial((x, y), r, [col(t, a), col(t, a * .35), col(t, 0)], [0, .4, 1]))
	c.drawCircle(x, y, r, p)
def oval(x, y, rx, ry, p): c.drawOval(skia.Rect.MakeLTRB(x - rx, y - ry, x + rx, y + ry), p)
def smooth(pts, close=True):
	p = skia.Path(); n = len(pts)
	if close:
		p.moveTo((pts[-1][0] + pts[0][0]) / 2, (pts[-1][1] + pts[0][1]) / 2)
		for i in range(n): a, b = pts[i], pts[(i + 1) % n]; p.quadTo(*a, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
		p.close()
	else:
		p.moveTo(*pts[0])
		for a, b in zip(pts[1:-1], pts[2:]): p.quadTo(*a, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
		p.lineTo(*pts[-1])
	return p

# ── деревья ──
# Ствол сужается кверху; возвращает точки (x, y, полширины)
def trunk(r, x, y, h, w, lean):
	bend = r.uniform(-14, 14); n = 24; out = []
	for i in range(n + 1):
		t = i / n; out.append((x + lean * t + bend * math.sin(t * math.pi), y - h * t, w * .5 * (1 - t * .72) + w * .7 * max(0, 1 - t * 8) ** 2))
	return out
def trunk_path(m, r, jag=True):
	left = [(x - w, y) for x, y, w in m]; right = [(x + w, y) for x, y, w in m][::-1]
	x, y, w = m[-1]; top = [(x - w * .6, y - r.uniform(8, 16)), (x, y - 2), (x + w * .5, y - r.uniform(16, 28))] if jag else [(x, y - 10)]
	p = skia.Path(); pts = left + top + right; p.moveTo(*pts[0]); [p.lineTo(*q) for q in pts[1:]]; p.close(); return p
# Кривой сук; с него свисает мох
def bough(r, x, y, side, L, w, t, moss, depth=0):
	a = r.uniform(-.75, -.05); n = 7; pts = [(x, y)]
	for i in range(n):
		a += r.uniform(-.25, .32); x += side * math.cos(a) * L / n; y += math.sin(a) * L / n; pts.append((x, y))
	for i in range(n): c.drawLine(*pts[i], *pts[i + 1], P(t, 255, max(1, w * (1 - i / n))))
	for i in range(2, n):
		if depth < 1 and r.random() < .55: bough(r, *pts[i], side if r.random() < .7 else -side, L * .42, w * .5, t, moss, depth + 1)
		if moss and r.random() < .6: beard(r, *pts[i], r.uniform(14, 46), moss)
def beard(r, x, y, L, t):   # мох редкими тонкими прядями, а не гребёнкой
	if r.random() > .3: return
	for i in range(3): q = x + (i - 1) * 2; l = L * r.uniform(.3, .7); c.drawPath(smooth([(q, y - 1), (q + r.uniform(-2, 2), y + l * .5), (q + r.uniform(-3, 3), y + l)], False), P(t, 190, 1.2))
def snag(seed, x, y, h, w, lean, t, moss):
	r = random.Random(seed); m = trunk(r, x, y, h, w, lean)
	for i in range(int(3 + h / 80)):
		q = m[int(r.uniform(.35, .95) * 24)]; bough(r, q[0], q[1], r.choice((-1, 1)), r.uniform(45, 100) * h / 330, w * .3, t, moss)
	p = trunk_path(m, r); c.drawPath(p, P(t)); return m, p
# Сухая берёза: верх обломан, сучья голые и короткие, кора облезла, снизу мох
def birch(seed, x, y, h, w, lean, bark, shade, dark, moss):
	r = random.Random(seed); m = trunk(r, x, y, h, w, lean); at = lambda k: m[min(24, int(k * 24))]
	for i in range(int(4 + h / 45)):
		k = r.uniform(.38, .97); q = at(k); s = r.choice((-1, 1)); L = r.uniform(16, 74) * (1.3 - k) * h / 330; a = r.uniform(-.9, -.15); px, py = q[0], q[1]; n = 5
		for j in range(n):
			a += r.uniform(-.2, .42); nx = px + s * math.cos(a) * L / n; ny = py + math.sin(a) * L / n; c.drawLine(px, py, nx, ny, P(dark, 255, max(1, w * .22 * (1 - j / n))))
			if j > 1 and r.random() < .6: t = a + r.uniform(-1, 1); l = L * r.uniform(.12, .3); c.drawLine(nx, ny, nx + s * math.cos(t) * l, ny + math.sin(t) * l, P(dark, 255, 1))
			px, py = nx, ny
		if L > 34 and r.random() < .35: beard(r, px, py, r.uniform(10, 24), moss)
	p = trunk_path(m, r); c.drawPath(p, P(bark)); c.save(); c.clipPath(p, doAntiAlias=True)
	side = skia.Path(); side.addPoly([(q[0] - q[2] - 9, q[1]) for q in m] + [(q[0] - q[2] * .1, q[1]) for q in m][::-1], True)
	c.drawPath(side, P(shade, 215, blur=1.2))  # луна справа, тень слева
	for i in range(int(h / 60)):  # кора отвалилась: видна бурая древесина
		q = at(r.uniform(.1, .9)); hh = r.uniform(8, 20); oval(q[0] + r.uniform(-.6, .6) * q[2], q[1], q[2] * r.uniform(.5, .9), hh, P((92, 76, 62))); oval(q[0] + r.uniform(-.4, .6) * q[2], q[1] + 2, q[2] * .35, hh * .7, P((58, 46, 40)))
	for i in range(int(h / 8)):
		q = at(r.random() ** 1.2); d = r.uniform(.3, 1.1) * q[2]; xx = q[0] + r.uniform(-1, 1) * q[2]; c.drawLine(xx - d, q[1], xx + d, q[1] + r.uniform(-1, 1), P(dark, 235, r.uniform(1, 3)))
	for i in range(int(w * 3)): q = at(r.uniform(0, .16)); oval(q[0] + r.uniform(-1, 1) * q[2], q[1] + 3, r.uniform(2, 4), r.uniform(1.5, 2.5), P(mix((40, 66, 44), moss, r.random())))
	c.restore()
# Молодая сосенка: мутовки веток кверху, хвоя пучками. sick — сколько хвои порыжело
def pine_young(seed, x, y, h, col, light, bark, sick=.15):
	r = random.Random(seed); lean = r.uniform(-.05, .05) * h; c.drawLine(x, y, x + lean, y - h, P(bark, 255, max(1.6, h * .03))); n = max(4, int(h / 15))
	for i in range(n + 1):
		t = .16 + .84 * i / n; cx = x + lean * t; cy = y - h * t; L = h * .34 * (1.12 - t) * r.uniform(.75, 1.15)
		for s in ((-1, 1) if i < n else (0,)):
			ex = cx + s * L; ey = cy - L * r.uniform(.25, .5) if s else cy - h * .07
			if s and r.random() < .1: c.drawLine(cx, cy, ex, ey, P(bark, 255, 1.2)); continue  # голая ветка
			c.drawLine(cx, cy, ex, ey, P(bark, 255, 1.4)); rust = r.random() < sick
			for j in range(max(8, int(L * 1.5))):
				f = .2 + .8 * j / max(8, int(L * 1.5)); px = cx + (ex - cx) * f; py = cy + (ey - cy) * f; a = -math.pi / 2 + r.uniform(-1.25, 1.25) + s * .45; l = r.uniform(4, 7.5) * (h / 110) ** .4
				c.drawLine(px, py, px + math.cos(a) * l, py + math.sin(a) * l, P((128, 96, 52) if rust else mix(col, light, max(0, min(1, .35 + s * .25 + r.uniform(-.35, .4)))), 255, 1.2))
# Болотная сосна: кривая, низкая, хвоя только клоком наверху
def pine_bog(seed, x, y, h, w, lean, bark, col, light):
	r = random.Random(seed); m = trunk(r, x, y, h, w, lean); c.drawPath(trunk_path(m, r, False), P(bark)); tufts = [(m[-1][0], m[-1][1], 1)]
	for i in range(5):
		q = m[int(r.uniform(.35, .95) * 24)]; s = r.choice((-1, 1)); L = h * r.uniform(.14, .3); e = (q[0] + s * L, q[1] - L * r.uniform(.1, .45)); c.drawLine(q[0], q[1], *e, P(bark, 255, max(1.2, w * .22)))
		if i > 1: tufts.append((*e, .7))
	for tx, ty, k in tufts:
		for j in range(int(80 * k)):
			px = tx + r.gauss(0, h * .07 * k); py = ty + r.gauss(0, h * .025); a = -math.pi / 2 + r.uniform(-1.3, 1.3); c.drawLine(px, py, px + math.cos(a) * 7, py + math.sin(a) * 6, P(mix(col, light, max(0, min(1, r.random() * .7 + (px - tx) / h * 2))), 255, 1.3))
def firs(seed, y, t, lo, hi, step, base):
	r = random.Random(seed); x = -30
	while x < W + 40:
		h = r.uniform(lo, hi); w = h * r.uniform(.2, .28); p = skia.Path(); p.moveTo(x, y - h); n = 7
		for s in (1, -1):
			for i in (range(1, n + 1) if s > 0 else range(n, 0, -1)):
				k = i / n; a = (x + s * w * k * r.uniform(.8, 1.1), y - h + h * k); b = (x + s * w * k * .55, y - h + h * k - 3)
				[p.lineTo(*q) for q in ((a, b) if s > 0 else (b, a))]
		p.close(); c.drawPath(p, P(t)); x += r.uniform(*step)
	pts = [(-40, base)] + [(i * 80 - 40, y - 6 - r.uniform(0, 14)) for i in range(18)] + [(W + 60, base)]
	c.drawPath(smooth(pts), P(t))
def mist(y, h, t, a, seed):
	r = random.Random(seed)
	for i in range(16): oval(r.uniform(-60, W + 60), y + r.uniform(-h, h) * .5, r.uniform(120, 260), r.uniform(.35, .8) * h, P(t, a, blur=h * .5))
# Камыш: стебли, листья, коричневые початки
def reeds(seed, x, y, n, h, spread, stem, leaf, head, rim=None):
	r = random.Random(seed)
	for i in range(n):
		q = x + r.uniform(-spread, spread); l = h * r.uniform(.6, 1.05); lean = r.uniform(-.16, .16) * l; top = (q + lean, y - l)
		for s in (-1, 1):
			b = l * r.uniform(.5, .85); dx = s * r.uniform(8, 24); p = skia.Path(); p.moveTo(q - 2, y); p.quadTo(q + dx * .2, y - b * .7, q + dx, y - b); p.quadTo(q + dx * .35, y - b * .5, q + 2, y); p.close(); c.drawPath(p, P(mix(leaf, stem, r.random())))
		c.drawPath(smooth([(q, y), (q + lean * .3, y - l * .5), top], False), P(stem, 255, 1.8))
		if r.random() < .6:
			c.save(); c.translate(*top); c.rotate(math.degrees(math.atan2(lean, l))); c.drawRoundRect(skia.Rect.MakeLTRB(-3.2, 2, 3.2, 21), 3.2, 3.2, P(head))
			if rim: c.drawLine(1.6, 5, 1.6, 18, P(rim, 200, 1.1))
			c.drawLine(0, 2, 0, -7, P(stem, 255, 1.2)); c.restore()

# ── кочки и кувшинки ──
def hummock(x, y, w, h, seed, t=(26, 58, 46), light=(82, 128, 74)):
	r = random.Random(seed); oval(x, y + 3, w * .62, 6, P((6, 22, 26), 130, blur=3))
	pts = [(x + math.cos(math.pi + math.pi * i / 8) * w / 2 * r.uniform(.92, 1.05), y + math.sin(math.pi + math.pi * i / 8) * h * r.uniform(.8, 1.1)) for i in range(9)] + [(x + w * .4, y + 4), (x - w * .4, y + 4)]
	c.drawPath(smooth(pts), P(t))
	for i in range(int(w * 1.1)):
		a = r.uniform(-.96, .96); q = x + a * w / 2; yy = y - h * math.sqrt(1 - a * a) * r.uniform(.75, .95); l = r.uniform(6, 15); k = max(0, min(1, .45 + a * .5 + r.uniform(-.3, .3)))
		c.drawLine(q, yy + 3, q + r.uniform(-5, 5), yy - l, P(mix(t, light, k), 255, 1.5))
def pads(seed, x, y, n, sx, sy, s, flower=0):
	r = random.Random(seed)
	for i in sorted((r.uniform(-sy, sy), r.uniform(-sx, sx)) for _ in range(n)):
		q, yy = x + i[1], y + i[0]; w = s * r.uniform(.7, 1.15); oval(q, yy + 1.6, w, w * .27, P((6, 26, 26), 200)); rect = skia.Rect.MakeLTRB(q - w, yy - w * .27, q + w, yy + w * .27); a = r.uniform(0, 300)
		c.drawArc(rect, a, 322, True, P((56, 112, 74))); c.drawArc(rect.makeInset(w * .16, w * .05), a, 322, True, P((78, 138, 84)))
		if r.random() < flower:
			for j in range(7): b = math.pi * (j + .5) / 7; c.drawLine(q, yy - 1, q - math.cos(b) * w * .46, yy - 2 - math.sin(b) * w * .46, P((250, 232, 240) if j % 2 else (232, 196, 216), 255, w * .15))
			c.drawCircle(q, yy - 3, w * .12, P((250, 214, 110)))

# ── небо и луна ──
MOON = (905, 128)
c.drawRect(skia.Rect.MakeWH(W, H), grad(0, WATER, [(18, 40, 58), (38, 84, 92), (98, 152, 134), (150, 186, 146)], [0, .42, .8, 1]))
r = random.Random(4)
for i in range(70): c.drawCircle(r.uniform(0, W), r.uniform(0, 260), r.uniform(.5, 1.4), P((220, 240, 230), r.uniform(60, 190)))
glow(*MOON, 430, (120, 170, 130), 120); glow(*MOON, 170, (190, 220, 160), 130)
c.drawCircle(*MOON, 58, P((240, 244, 214)))
for x, y, q in ((-20, -14, 13), (16, 8, 17), (-10, 26, 9), (24, -26, 7)): c.drawCircle(MOON[0] + x, MOON[1] + y, q, P((212, 222, 190)))
def cloud(x, y, w, a):
	r = random.Random(int(x)); p = skia.Path(); p.addRoundRect(skia.Rect.MakeLTRB(x - w / 2, y - 8, x + w / 2, y + 8), 8, 8)
	for i in range(7): t = (i + .5) / 7; q = skia.Path(); q.addCircle(x - w / 2 + w * t, y - 5, w * .085 * (1.7 - abs(t - .5) * 2) * r.uniform(.8, 1.15)); p = skia.Op(p, q, skia.PathOp.kUnion_PathOp)
	c.drawPath(p, P((150, 194, 176), a)); c.save(); c.clipPath(p, doAntiAlias=True); q = skia.Path(p); q.offset(-3, 5); c.drawPath(q, P((60, 104, 108), a)); c.restore()
cloud(780, 172, 250, 225); cloud(1130, 88, 210, 170); cloud(330, 96, 300, 150)

# ── дальний берег ──
firs(1, WATER - 8, (106, 154, 142), 60, 120, (24, 46), WATER + 6); mist(WATER - 34, 46, (168, 204, 166), 70, 1)
firs(2, WATER, (68, 116, 112), 90, 190, (40, 92), WATER + 8); mist(WATER - 12, 34, (160, 200, 160), 75, 2)
for a in ((11, 95, 230, 17, 20), (12, 500, 205, 14, -14), (13, 1180, 250, 18, -24), (14, 705, 170, 12, 16)): snag(a[0], a[1], WATER + 4, a[2], a[3], a[4], (50, 92, 94), (74, 122, 104))

# ── вода: отражает всё, что выше берега ──
img = surf.makeImageSnapshot(); depth = PATH - WATER + 50
c.save(); c.clipRect(skia.Rect.MakeLTRB(0, WATER, W, H)); r = random.Random(9); y = WATER
while y < H:
	k = (y - WATER) / depth; h = 1.5 + 3 * k; src = (WATER - (y - WATER) * 2.3) * K; dx = math.sin(y * .9) * (1 + 7 * k) + r.uniform(-1, 1) * 3 * k
	src = max(4, src); c.drawImageRect(img, skia.Rect.MakeLTRB(0, src - h * 2.3 * K if src > h * 2.3 * K else 0, W * K, src), skia.Rect.MakeLTRB(dx - 9, y, W + dx + 9, y + h + .6), SM); y += h
c.drawRect(skia.Rect.MakeLTRB(0, WATER, W, H), grad(WATER, PATH + 40, [((20, 62, 62), 60), ((14, 48, 50), 150), ((8, 28, 32), 235)], [0, .5, 1])); c.restore()
for i in range(46):  # лунная дорожка
	k = r.random(); y = WATER + 5 + k * 120; w = (9 + 34 * k) * r.uniform(.4, 1); oval(MOON[0] + r.gauss(0, 13 + 26 * k), y, w, .8 + 1.3 * k, P((226, 240, 196), 190 - 90 * k))
for i in range(60):
	k = r.random(); y = WATER + 6 + k * 128; x = r.uniform(0, W); w = 10 + 40 * k; c.drawLine(x, y, x + w, y, P((150, 200, 176), 50 + 40 * k, .8 + k * .6))
mist(WATER + 4, 20, (176, 212, 172), 60, 3)

# ── кочки в воде, берёзы и коряги среднего плана ──
hummock(205, 566, 210, 22, 1); hummock(1085, 572, 250, 24, 2); hummock(560, 548, 120, 13, 3, (38, 80, 66)); hummock(785, 560, 84, 11, 4, (38, 80, 66))
B = ((206, 216, 200), (104, 134, 130), (28, 42, 44), (196, 178, 84))
birch(21, 165, 560, 400, 21, 26, *B); birch(22, 238, 564, 300, 14, -20, *B); birch(23, 1128, 566, 430, 23, -34, *B)
m, p = snag(31, 1040, 568, 290, 30, 34, (32, 58, 58), (92, 136, 92))
c.drawPath(smooth([(q[0] + q[2] - 1.2, q[1]) for q in m[1:]], False), P((132, 172, 138), 190, 1.8))
hummock(1092, 582, 270, 17, 6); hummock(200, 576, 230, 15, 7)
reeds(41, 335, 576, 9, 88, 34, (54, 94, 66), (70, 118, 74), (88, 58, 38)); reeds(42, 925, 582, 8, 78, 30, (54, 94, 66), (70, 118, 74), (88, 58, 38), (170, 140, 90))
pads(51, 470, 592, 9, 90, 13, 15, .3); pads(52, 760, 602, 8, 80, 11, 17, .35); pads(53, 60, 600, 5, 50, 9, 16)

# Кто-то смотрит из воды — намёк на новую хозяйку этого места
x, y = 640, 583
oval(x, y + 2, 46, 5, P((6, 24, 26), 170, blur=2)); c.drawArc(skia.Rect.MakeLTRB(x - 24, y - 20, x + 24, y + 20), 180, 180, True, P((20, 46, 40)))
r = random.Random(7)
for i in range(22): q = x + (i - 10.5) * 2.2; c.drawPath(smooth([(x + (q - x) * .4, y - 19), (q, y - 12), (q + (q - x) * .35, y + r.uniform(1, 5))], False), P(mix((30, 66, 48), (84, 128, 72), r.random()), 255, 2))
for s in (-1, 1): glow(x + s * 8, y - 6, 15, (170, 220, 60), 150); oval(x + s * 8, y - 6, 4.6, 3.4, P((236, 240, 120))); oval(x + s * 8, y - 6, 1.3, 3, P((20, 30, 16)))
for q in (52, 68): c.drawArc(skia.Rect.MakeLTRB(x - q, y - 3, x + q, y + 9), 10, 160, False, P((160, 206, 180), 110, 1.1))

# ── болотные огоньки ──
for x, y, s in ((420, 498, 1), (872, 520, .8), (1210, 480, 1.1), (92, 478, .8), (705, 470, .65), (300, 440, .6), (985, 440, .55)):
	glow(x, y, 46 * s, (70, 210, 190), 120); glow(x, y, 17 * s, (170, 250, 220), 220); p = skia.Path(); p.moveTo(x, y - 13 * s); p.quadTo(x + 7 * s, y, x, y + 5 * s); p.quadTo(x - 7 * s, y, x, y - 13 * s); c.drawPath(p, P((232, 255, 240)))
	oval(x, max(WATER + 14, y + 74), 20 * s, 2, P((150, 240, 214), 110, blur=1.5))

# ── гать: брёвна поперёк тропы, видны торцы ──
c.drawRect(skia.Rect.MakeLTRB(0, PATH + 18, W, H), grad(PATH + 18, H, [(10, 34, 36), (5, 18, 22)]))
c.drawRect(skia.Rect.MakeLTRB(0, PATH - 9, W, PATH + 12), grad(PATH - 9, PATH + 12, [(112, 92, 64), (62, 48, 36)]))
r = random.Random(12); x = -10
while x < W + 20:
	q = r.uniform(10, 19); y = PATH + 11 + r.uniform(-2, 4); d = r.uniform(.58, .86)
	c.drawRect(skia.Rect.MakeLTRB(x - q, PATH - 9 + r.uniform(-1, 1.5), x + q, y), grad(PATH - 9, y, [mix((20, 34, 36), (150, 128, 90), d), (58, 46, 36)]))
	c.drawLine(x - q, PATH - 8, x - q, y, P((30, 24, 22), 255, 2)); c.drawLine(x - q * .3, PATH - 6, x - q * .2, y, P((66, 52, 40), 170, 1))
	c.drawCircle(x, y, q, P((30, 24, 22))); c.drawCircle(x, y, q - 2.2, P(mix((20, 34, 36), (146, 112, 72), d))); c.drawCircle(x + 1, y - 1, q * .66, P(mix((20, 34, 36), (174, 138, 90), d)))
	for k in (.62, .4, .18): c.drawCircle(x + .5, y, q * k, P((104, 74, 48), 210, 1.1))
	if r.random() < .5:
		a = r.uniform(0, 6.28); c.drawLine(x, y, x + math.cos(a) * q * .8, y + math.sin(a) * q * .8, P((60, 42, 32), 255, 1.3))
	x += q * 1.93
for i in range(520):  # мох на брёвнах, клочьями
	q = r.uniform(0, W)
	if math.sin(q * .021) + math.sin(q * .053 + 1) > .1: s = r.uniform(2.5, 6); oval(q, PATH - 8 + abs(r.gauss(0, 7)), s, s * .55, P(mix((48, 84, 44), (124, 156, 78), r.random())))
c.drawRect(skia.Rect.MakeLTRB(0, PATH + 22, W, H), grad(PATH + 22, H, [((8, 32, 34), 200), ((4, 16, 20), 250)]))
for i in range(40): q = r.uniform(0, W); y = r.uniform(PATH + 28, H - 6); c.drawLine(q, y, q + r.uniform(14, 50), y, P((112, 164, 146), 60, 1.1))

# ── фигуры ──
def figure(path, x, h, flip=False):
	im = skia.Image.open(path); px = im.toarray()[:, :, 3]; ys = px.any(1).nonzero()[0]; xs = px.any(0).nonzero()[0]
	s = h / (ys[-1] - ys[0]); w = (xs[-1] - xs[0]) * s; ground = PATH + 2
	oval(x, ground, w * .42, 4.5, P((16, 20, 18), 150, blur=2.5))
	src = skia.Rect.MakeLTRB(xs[0], ys[0], xs[-1] + 1, ys[-1] + 1); dst = skia.Rect.MakeXYWH(-w / 2, -h, w, h)
	c.save(); c.translate(x, ground); c.scale(-1 if flip else 1, 1)
	rim = skia.Paint(ColorFilter=skia.ColorFilters.Blend(col((206, 232, 180)), skia.BlendMode.kSrcIn), AntiAlias=True)  # лунная кромка отделяет от фона
	c.save(); c.translate(1.5 * (-1 if flip else 1), -1.3); c.drawImageRect(im, src, dst, SM, rim); c.restore()
	c.drawImageRect(im, src, dst, SM, skia.Paint(ColorFilter=skia.ColorFilters.Matrix([.86, 0, 0, 0, 0, 0, .94, 0, 0, 0, 0, 0, .9, 0, 0, 0, 0, 0, 1, 0]))); c.restore()
if len(sys.argv) > 2:
	glow(455, 590, 110, (120, 130, 80), 60); figure(sys.argv[1], 455, 112)
	figure(sys.argv[2], 822, 106); figure(sys.argv[2], 985, 106)

# ── передний план: камыш и кувшинки, тёмные, по краям ──
pads(61, 330, 694, 8, 120, 12, 24, .3); pads(62, 860, 698, 9, 150, 12, 25, .25)
D = ((18, 44, 38), (30, 68, 50), (50, 32, 24), (150, 150, 96))
reeds(71, 40, 730, 13, 190, 60, *D); reeds(72, 1232, 730, 14, 205, 62, *D); reeds(73, 640, 730, 6, 62, 40, *D); reeds(74, 1120, 730, 5, 80, 26, *D)
mist(PATH + 42, 16, (130, 176, 152), 26, 8)
c.drawRect(skia.Rect.MakeWH(W, H), skia.Paint(Shader=skia.GradientShader.MakeRadial((W / 2, H * .5), 800, [col((0, 0, 0), 0), col((0, 0, 0), 0), col((2, 14, 18), 130)], [0, .62, 1])))
surf.makeImageSnapshot().save(os.path.join(HERE, 'swamp_design.png'), skia.kPNG); print('Готово: tools/forest/swamp_design.png')
