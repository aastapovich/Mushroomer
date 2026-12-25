# Лужи предболотного леса: неровный берег, по краю сочная зелень, кое-где камышинка.
# Эскиз:  python3 tools/forest/puddle_design.py [герой.png]  → tools/forest/puddle_design.png
# Кисти — из swamp_generator.py. Он берёт отсюда всё до раздела «эскиз» и рисует слой fen_11.
import os
HERE = os.path.dirname(os.path.abspath(__file__))
if 'tufts' not in globals():
	with open(os.path.join(HERE, 'swamp_generator.py'), encoding='utf-8') as f: exec(f.read().split('# Земля перед героем')[0])
LUSH = ((22, 52, 34), (58, 104, 54), (132, 160, 84))   # зелень у воды сочнее, чем трава вокруг
DRY = ((20, 40, 30), (84, 92, 56))                     # а это трава вокруг
def lush(r, dry=0): k = r.random() ** 1.3 * 2; i = min(1, int(k)); return mix(mix(LUSH[i], LUSH[i + 1], k - i), mix(*DRY, r.random()), dry)
# Травинка с изгибом, книзу толще
def blade(r, x, y, h, lean, t):
	p = skia.Path(); w = r.uniform(.8, 1.5); tip = (x + lean, y - h); p.moveTo(x - w, y); p.quadTo(x + lean * .15 - w * .5, y - h * .6, *tip); p.quadTo(x + lean * .15 + w, y - h * .55, x + w, y); p.close(); c.drawPath(p, P(t))
def clump(r, x, y, h, n):   # кустик осоки: листья веером
	for i in range(n): q = (i + .5) / n * 2 - 1; blade(r, x + q * 4, y + r.uniform(-1, 1), h * (1 - .4 * abs(q)) * r.uniform(.8, 1.1), q * h * .55 + r.uniform(-2, 2), lush(r))
# Камышинка: тонкий стебель, один-два узких листа, маленький початок
def reed(r, x, y, h, lean):
	stem = (92, 122, 70); c.drawPath(smooth([(x, y), (x + lean * .3, y - h * .5), (x + lean, y - h)], False), P(stem, 255, 1.5))
	for s in (-1, 1): blade(r, x, y, h * r.uniform(.5, .8), s * r.uniform(7, 13), lush(r))
	c.save(); c.translate(x + lean, y - h); c.rotate(math.degrees(math.atan2(lean, h))); c.drawRoundRect(skia.Rect.MakeLTRB(-1.9, 0, 1.9, 10.5), 1.9, 1.9, P((132, 84, 50))); c.drawLine(.8, 2, .8, 8, P((196, 150, 98), 220, .8)); c.drawLine(0, 0, 0, -4.5, P(stem, 255, 1)); c.restore()
def puddle(seed, x, y, w, h, cane):
	r = random.Random(seed); a1, a2 = r.uniform(0, 6), r.uniform(0, 6)
	edge = lambda a, k=1: (x + math.cos(a) * w * k * (1 + .1 * math.sin(a * 2 + a1) + .06 * math.sin(a * 5 + a2)), y + math.sin(a) * h * k * (1 + .16 * math.sin(a * 3 + a2)))
	ring = lambda k: smooth([edge(i / 28 * math.tau, k) for i in range(28)])
	c.drawPath(ring(1.12), P((12, 24, 20), 235, blur=2)); shape = ring(1)          # сырая земля
	c.drawPath(shape, grad(y - h, y + h, [(20, 44, 44), (48, 84, 82), (70, 112, 106)], [0, .55, 1]))
	c.save(); c.clipPath(shape, doAntiAlias=True)
	for i in range(int(w * .5)): a = r.uniform(math.pi, math.tau); q = edge(a); c.drawLine(q[0], q[1], q[0] + r.uniform(-1, 1), q[1] + r.uniform(3, h * .9), P((16, 38, 34), 150, 1.6))   # отражение травы
	for i in range(int(w / 9)): q = x + r.uniform(-.7, .7) * w; l = r.uniform(5, 20); yy = y + r.uniform(-.1, .75) * h; c.drawLine(q, yy, q + l, yy, P((156, 196, 178), r.uniform(60, 130), .9))
	for i in range(int(w * .35)): s = r.choice((-1, 1)); oval(x + s * w * r.uniform(.5, .98), y + r.uniform(-.7, .7) * h, r.uniform(1, 2.2), .8, P(mix((62, 104, 56), (128, 160, 80), r.random())))   # ряска
	c.restore()
	# вокруг лужи сухая трава понемногу зеленеет
	for i in range(int(w * 3)): k = 1.06 + abs(r.gauss(0, .2)); a = r.uniform(0, math.tau); q = edge(a, k); blade(r, q[0], q[1] + (2 if q[1] > y else 0), r.uniform(4, 11), r.uniform(-5, 5), lush(r, min(1, (k - 1) * 2.6)))
	# дальний берег: трава то выше, то ниже
	high = lambda a: .35 + .65 * max(0, math.sin(a * 7 + a2) * .6 + math.sin(a * 13 + a1) * .5)
	for i in range(int(w * 1.9)): a = r.uniform(math.pi * .97, math.pi * 2.03); q = edge(a, r.uniform(1, 1.12)); blade(r, *q, r.uniform(8, 19) * high(a), r.uniform(-6, 6), lush(r, r.uniform(0, .45)))
	for i in range(3): a = r.uniform(math.pi * 1.05, math.pi * 1.95); clump(r, *edge(a, 1.05), r.uniform(14, 24), 8)
	if cane:
		q = edge(cane, 1.04); [reed(r, q[0] + dx, q[1] + 1, l, le) for dx, l, le in ((0, 46, 5), (7, 34, 9), (-6, 28, -6))[:1 + seed % 3]]; clump(r, *q, 13, 8)
	# ближний берег: короткая трава свисает на воду, местами вода видна до самого края
	for i in range(int(w * 2.6)):
		a = r.uniform(-.1, math.pi + .1); thick = .5 + .5 * math.sin(a * 4 + a1)
		if r.random() < thick ** 2: q = edge(a, r.uniform(1.02, 1.2)); blade(r, q[0], q[1] + 2, r.uniform(3, 6) + 6 * thick * (.4 + .6 * abs(math.cos(a))), r.uniform(-5, 5), lush(r, r.uniform(0, .4)))
	for a in (r.uniform(.05, .35), math.pi - r.uniform(.05, .35)): clump(r, *edge(a, 1.08), r.uniform(12, 17), 8)
# Большие и маленькие, на разном расстоянии: номер, место, ширина и глубина, где камышинка (0 — нет)
PUDDLES = ((1, 230, 692, 92, 9, 5.3), (5, 425, 687, 24, 3.6, 0), (2, 890, 690, 48, 6, 0), (3, 1330, 694, 150, 12, 3.75), (6, 1705, 688, 32, 4.5, 0), (4, 2120, 691, 70, 8, 5.0), (8, 2275, 696, 19, 3, 0))
# Земля перед героем: ступни на 650, трава ему по щиколотку, лужи
def fen11():
	c.drawRect(skia.Rect.MakeLTRB(0, 668, W, H), grad(664, H, [(22, 40, 30), (10, 20, 20)]))
	tufts(113, 664, 674, 1900, 7, 17, (26, 48, 34), (124, 120, 70)); tufts(114, 676, 716, 1500, 5, 12, (18, 36, 28), (60, 72, 46))
	for q in PUDDLES: puddle(*q)

# ── эскиз ──
if __name__ == '__main__':
	new = layer('', 2560, fen11, False); s = skia.Surface(1800, 1000); d = s.getCanvas(); d.clear(skia.Color(14, 26, 28))
	for row, x0 in enumerate((30, 1130)):
		d.save(); d.clipRect(skia.Rect.MakeXYWH(0, row * 500, 1800, 494)); d.translate(0, row * 500); d.scale(2.8, 2.8); d.translate(-x0, -(544 + UP))
		d.drawRect(skia.Rect.MakeXYWH(x0, 0, 700, 970), skia.Paint(Color=skia.Color(26, 52, 52)))
		for n in (6, 8, 9, 10): d.drawImage(skia.Image.open(os.path.join(OUT, f'fen_{n:02d}.png')), 0, 0)
		if len(sys.argv) > 1: hero = skia.Image.open(sys.argv[1]); a = hero.toarray()[..., 3]; ys = a.any(1).nonzero()[0]; xs = a.any(0).nonzero()[0]; k = 114 / (ys[-1] - ys[0]); d.drawImageRect(hero, skia.Rect.MakeLTRB(*map(float, (xs[0], ys[0], xs[-1] + 1, ys[-1] + 1))), skia.Rect.MakeXYWH(x0 + 285, 667 - 114 + UP, (xs[-1] - xs[0]) * k, 114), SM)
		d.drawImage(new, 0, 0); d.restore()
	s.makeImageSnapshot().save(os.path.join(HERE, 'puddle_design.png'), skia.kPNG)
