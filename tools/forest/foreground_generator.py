# Передний план: кусты, валуны и пни перед героем, за ближней травой. Запуск:
#   python3 -m pip install skia-python  &&  python3 tools/forest/foreground_generator.py [папка]
# Без папки рисует в Assets/World/Props/Передний_план. Картинки вдвое крупнее, чем в игре.
# Низ картинки — земля (его прикрывает трава), середина — где предмет стоит.
# Грибов и костей нет нарочно: их игрок примет за врагов и добычу.
import skia, math, random, os, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'Assets', 'World', 'Props', 'Передний_план')
K = 2
SINK = 10  # столько снизу уходит под траву

def mix(a, b, k): return tuple(x + (y - x) * k for x, y in zip(a, b))
def P(col, a=255, w=None):
	p = skia.Paint(AntiAlias=True, Color=skia.Color(*[max(0, min(255, int(v))) for v in col], a))
	if w: p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(w); p.setStrokeCap(skia.Paint.kRound_Cap)
	return p
def blob(pts):
	p = skia.Path(); p.moveTo(*pts[0])
	for i in range(len(pts)):  # сглаженный многоугольник: кривые через середины сторон
		a, b = pts[i], pts[(i + 1) % len(pts)]
		p.quadTo(*a, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
	p.close(); return p
def save(name, w, h, draw, seed):
	s = skia.Surface(int(w * K), int(h * K)); c = s.getCanvas(); c.clear(0)
	c.scale(K, K); c.translate(w / 2, h - SINK)  # начало координат — земля под серединой
	draw(c, random.Random(seed))
	s.makeImageSnapshot().save(os.path.join(OUT, name + '.png'), skia.kPNG)

# Листва: тёмная к земле, светлая к макушке, самые светлые листья — на кромке сверху
LEAF = ((20, 42, 30), (36, 72, 50), (64, 104, 74), (104, 140, 102))
def leaf(c, x, y, s, ang, col):
	c.save(); c.translate(x, y); c.rotate(math.degrees(ang))
	c.drawOval(skia.Rect.MakeLTRB(-s, -s * .45, s, s * .45), P(col)); c.restore()

def moved(path, dx, dy): q = skia.Path(path); q.offset(dx, dy); return q
def minus(a, b): return skia.Op(a, b, skia.PathOp.kDifference_PathOp)

# Куст — несколько шапок листвы разной высоты, внутри листья
def bush(w, h):
	def draw(c, r):
		n = r.randint(3, 5); caps = []
		for i in range(n):
			t = (i + .5) / n * 2 - 1
			rad = (w / n) * r.uniform(.62, .85) + h * .12
			caps.append((t * (w / 2 - rad * .8), -h * (1 - .45 * t * t) * r.uniform(.85, 1) + rad, rad))
		top = lambda x: min([cy - math.sqrt(max(0, cr * cr - (x - cx) ** 2)) for cx, cy, cr in caps if abs(x - cx) < cr] or [0])
		for i in range(4):  # ветки внутри куста
			x = r.uniform(-w * .3, w * .3); c.drawLine(x * .3, SINK, x, top(x) * .7, P((40, 32, 26), 255, 2.2))
		body = skia.Path(); body.addOval(skia.Rect.MakeLTRB(-w * .48, -h * .45, w * .48, SINK + 2))
		for cx, cy, cr in caps:
			q = skia.Path(); q.addCircle(cx, cy, cr); body = skia.Op(body, q, skia.PathOp.kUnion_PathOp)
		c.drawPath(body, P(LEAF[0]))
		leaves = []
		for i in range(int(w * h / 12)):
			x = r.uniform(-w / 2, w / 2) * .95; t = r.random() ** .6; y = top(x) * t
			leaves.append((t + r.uniform(-.15, .15) - abs(x) / w * .3, x, y))
		for t, x, y in sorted(leaves):
			k = min(.999, max(0, t)) * 2.2; col = mix(LEAF[int(k)], LEAF[int(k) + 1], k % 1)
			leaf(c, x, y, r.uniform(3.5, 6.5), r.uniform(-.7, .7) + (x / w) * 1.2, col)
		for i in range(int(w / 6)):  # кромка от луны
			x = r.uniform(-w * .45, w * .45); leaf(c, x, top(x) * r.uniform(.9, 1.0) + 2, r.uniform(3, 5), r.uniform(-.5, .5), LEAF[3])
		for i in range(r.randint(1, 3)):  # сухой прутик торчит из макушки
			x = r.uniform(-w * .3, w * .3); y = top(x) + 4; a = -math.pi / 2 + r.uniform(-.7, .7); l = r.uniform(8, 16)
			c.drawLine(x, y, x + math.cos(a) * l, y + math.sin(a) * l, P((52, 42, 34), 255, 1.1))
	return draw

# Трава перед камнем и пнём: прячет место, где они уходят в землю. Трава растёт гуще и выше к середине
GRASS = ((14, 28, 20), (38, 62, 38), (84, 98, 56))
def grass(c, r, w):
	blades = sorted((r.uniform(1, SINK), r.uniform(-w / 2, w / 2)) for i in range(int(w * 2.6)))
	for y, x in blades:  # ближние стебли поверх дальних
		high = r.uniform(6, 15) * (1 - .45 * (2 * x / w) ** 2)
		k = r.random() ** 1.5 * 2; col = mix(GRASS[int(k)], GRASS[min(2, int(k) + 1)], k % 1)
		c.drawLine(x, y, x + r.uniform(-4, 4), y - high, P(col, 255, r.uniform(1.1, 1.8)))

STONE = ((48, 54, 62), (84, 92, 102), (128, 136, 144))
MOSS = ((34, 70, 42), (66, 112, 64))
def stone(w, h):
	def draw(c, r):
		pts = []
		for i in range(9):
			a = math.pi + math.pi * i / 8
			pts.append((math.cos(a) * w / 2 * r.uniform(.9, 1.05), math.sin(a) * h * r.uniform(.85, 1.05) + SINK * .6))
		pts += [(w * .4, SINK * .7), (-w * .4, SINK * .7)]
		path = blob(pts); c.save(); c.clipPath(path, doAntiAlias=True)
		c.drawPath(path, P(STONE[1]))
		c.drawPath(minus(path, moved(path, -w * .22, -h * .28)), P(STONE[0]))  # тень справа снизу
		c.drawPath(minus(path, moved(path, w * .06, h * .12)), P(STONE[2]))  # свет на макушке слева
		for i in range(int(w / 2.5)):  # мох на макушке
			x = r.uniform(-w * .45, w * .35); y = -h * r.uniform(.55, 1.1) * math.sqrt(max(0, 1 - (x / (w / 2)) ** 2))
			c.drawOval(skia.Rect.MakeLTRB(x - 4, y - 2.5, x + 4, y + 2.5), P(MOSS[r.random() < .4]))
		for i in range(2):  # трещины
			x = r.uniform(-w * .25, w * .2); c.drawLine(x, -h * .5, x + r.uniform(-8, 8), -h * .1, P(STONE[0], 255, 1.2))
		c.restore(); grass(c, r, w * 1.1)
	return draw

BARK = ((24, 19, 16), (40, 31, 26), (74, 66, 58)); WOOD = ((44, 34, 27), (66, 52, 40))
# Старый пень: ствол прямой, срез тонкий и наискось, низ расходится пологими корнями.
# Тёмный, кора местами отвалилась — видна серая труха. tilt — насколько правый край среза ниже левого
def stump(w, h, broken):
	def draw(c, r):
		tilt = h * r.uniform(.12, .2)
		left, right = (-w / 2, -h), (w / 2, -h + tilt)
		path = skia.Path(); path.moveTo(-w * 1.05, SINK)
		path.cubicTo(-w * .75, SINK * .2, -w * .52, -h * .05, -w * .5, -h * .35)
		path.lineTo(*left)
		if broken:  # зубцы вместо среза
			n = r.randint(5, 6)
			for i in range(1, n * 2):
				x = -w / 2 + w * i / (n * 2); peak = i % 2 == 1
				path.lineTo(x + r.uniform(-2, 2), -h * (r.uniform(1.08, 1.3) if peak else r.uniform(.85, .97)))
		path.lineTo(*right)
		path.lineTo(w * .5, -h * .35)
		path.cubicTo(w * .52, -h * .05, w * .75, SINK * .2, w * 1.05, SINK); path.close()
		c.save(); c.clipPath(path, doAntiAlias=True)
		c.drawPath(path, P(BARK[1]))
		c.drawPath(minus(path, moved(path, -w * .28, 0)), P(BARK[0]))  # тень справа
		for i in range(r.randint(2, 3)):  # кора отвалилась
			x = r.uniform(-w * .4, w * .2); y = -h * r.uniform(.4, .8)
			c.drawOval(skia.Rect.MakeLTRB(x - w * .06, y - h * .2, x + w * .06, y + h * .2), P(BARK[2], 150))
		for i in range(int(w / 5)):  # борозды коры, внизу расходятся вместе с корнями
			x = r.uniform(-w * .45, w * .45); c.drawLine(x, -h * r.uniform(.75, 1.2), x * r.uniform(1.2, 1.6), -h * r.uniform(-.1, .25), P((16, 12, 10), 255, r.uniform(1.2, 2.4)))
		for i in range(int(w / 2.5)):  # мох у земли
			x = r.uniform(-w * .95, w * .9); y = r.uniform(-h * .22, SINK * .4)
			c.drawOval(skia.Rect.MakeLTRB(x - 4.5, y - 2.2, x + 4.5, y + 2.2), P(MOSS[r.random() < .15]))
		c.restore()
		if not broken:  # срез: тонкий, неровный край, гниль в середине
			c.save(); c.translate(0, -h + tilt / 2); c.rotate(math.degrees(math.atan2(tilt, w)))
			ry = w * .07; rect = skia.Rect.MakeLTRB(-w * .5, -ry, w * .5, ry)
			c.drawOval(rect, P(WOOD[1])); c.drawOval(rect.makeInset(w * .12, ry * .3), P(WOOD[0], 255, 1))
			c.drawOval(skia.Rect.MakeLTRB(-w * .12, -ry * .45, w * .1, ry * .45), P((20, 15, 12)))
			oval = skia.Path(); oval.addOval(rect); c.save(); c.clipPath(oval, doAntiAlias=True)
			for i in range(r.randint(3, 5)):  # отколы по краю
				x = r.uniform(-w * .45, w * .45); c.drawCircle(x, ry * r.choice((1, -1)) * .9, r.uniform(1.5, 3), P(BARK[0]))
			c.restore()
			c.drawOval(rect, P(BARK[0], 255, 1.5)); c.restore()
		grass(c, r, w * 2.1)
	return draw

os.makedirs(OUT, exist_ok=True)
save('куст_1', 100, 70, bush(90, 44), 1)
save('куст_2', 72, 56, bush(64, 34), 2)
save('куст_3', 120, 76, bush(110, 52), 3)
save('куст_4', 58, 48, bush(50, 28), 4)
save('валун_1', 80, 50, stone(70, 32), 5)
save('валун_2', 54, 40, stone(46, 22), 6)
save('валун_3', 102, 60, stone(92, 40), 7)
save('пень_1', 100, 72, stump(44, 40, False), 8)
save('пень_2', 90, 72, stump(38, 38, True), 9)
save('пень_3', 116, 62, stump(52, 30, False), 10)
print('Готово:', os.path.abspath(OUT))
