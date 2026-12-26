# Папоротник, который цветёт раз в несколько ночей: куст, бутон, лепестки и горшок с кладом. Рисунок одобрен по fern_design.png.
# Запуск:  python3 tools/fern/fern_generator.py  → Assets/Fern/*.png. Двигает всё BG/Nights/fern_flower.gd
# Куст — в двух видах: холодный, как всё в ночном лесу, и согретый цветком (_lit); в игре один проступает поверх другого.
import skia, math, random, os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'Assets', 'Fern')
K = 4 / 3                      # точек рисунка в точке эскиза; в точке игры их две
INK = (14, 8, 6)

def col(t, a=255): return skia.Color(*[max(0, min(255, int(v))) for v in t], int(max(0, min(255, a))))
def mix(a, b, t): return tuple(p + (q - p) * t for p, q in zip(a, b))
def P(t, a=255, line=0, blur=0):
	p = skia.Paint(AntiAlias=True, Color=col(t, a))
	if line: p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(line); p.setStrokeCap(skia.Paint.kRound_Cap); p.setStrokeJoin(skia.Paint.kRound_Join)
	if blur: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
	return p

# Лист размером w×h точек эскиза, ноль — в (ax, ay)
def sheet(name, w, h, ax, ay, draw):
	surf = skia.Surface(round(w * K), round(h * K)); c = surf.getCanvas(); c.scale(K, K); c.translate(ax, ay); draw(c)
	surf.makeImageSnapshot().save(os.path.join(OUT, name + '.png')); print(name, surf.width(), surf.height(), 'ноль', round(ax * K), round(ay * K))

def blade(x, y, a, long, wide, bend=0.0):
	p = skia.Path(); dx, dy = math.cos(a), math.sin(a); nx, ny = -dy, dx
	at = lambda t, s: (x + dx * long * t + nx * (wide * s + bend * t * t), y + dy * long * t + ny * (wide * s + bend * t * t))
	p.moveTo(x, y); p.cubicTo(*at(.25, -1), *at(.65, -.8), *at(1, 0)); p.cubicTo(*at(.65, .8), *at(.25, 1), x, y); p.close(); return p

def frond(c, side, lean, long, dark, lit, curl=.05):
	pts = []; n = 19; a = -math.pi / 2 + side * lean; x, y = side * 5, 4
	for i in range(n + 1):
		pts.append((x, y, a)); a += side * (.02 + curl * (i / n) ** 1.2 * 1.9); x += math.cos(a) * long / n; y += math.sin(a) * long / n
	leaves = []
	for i in range(3, n + 1):
		t = i / n; size = long * .2 * (min(1, (t + .12) * 2.6) * (1 - t) ** .75) + 5
		for s in (-1, 1): leaves.append((blade(pts[i][0], pts[i][1], pts[i][2] + s * (1.12 - t * .5), size, 1.6 + size * .15, s * -size * .16), t, s))
	leaves.append((blade(*pts[-1], 9, 2.4), 1, 0))
	stem = skia.Path(); stem.moveTo(*pts[0][:2]); [stem.lineTo(*q[:2]) for q in pts[1:]]
	for q, t, s in leaves: c.drawPath(q, P(INK, 255, 3.6))
	c.drawPath(stem, P(INK, 255, 5.6))
	for q, t, s in leaves:
		cold = mix((20, 56, 36), (36, 86, 48), t) if dark else mix((34, 88, 44), (72, 142, 64), t)
		c.drawPath(q, P(mix(cold, (240, 192, 80), min(.9, lit * (.62 if -side * s > 0 else .2) * (1.2 - t * .6)))))
	c.drawPath(stem, P(mix((70, 82, 40), (224, 170, 80), lit * .6), 255, 2.4))

TOP = -128                     # цветок: на столько выше земли
def back(c, lit):
	for side, lean, long, curl in ((-1, .16, 118, .05), (1, .2, 124, .045), (-1, .62, 150, .05), (1, .66, 146, .052), (1, 1.12, 128, .03), (-1, 1.08, 132, .032)): frond(c, side, lean, long, True, .5 * lit, curl)
	stalk = skia.Path(); stalk.moveTo(0, 0); stalk.cubicTo(-7, -50, 6, -85, 0, TOP + 10)
	c.drawPath(stalk, P(INK, 255, 8)); c.drawPath(stalk, P(mix((70, 92, 44), (150, 150, 60), lit), 255, 4)); c.drawPath(stalk, P((255, 226, 130), 200 * lit, 1.4))
def front(c, lit):
	for side, lean, long, curl in ((-1, .4, 116, .075), (1, .44, 112, .08), (-1, .92, 134, .05), (1, .9, 138, .048)): frond(c, side, lean, long, False, .85 * lit, curl)
	r = random.Random(7)
	for i in range(70):        # трава поверх корней
		x = r.uniform(-1, 1) * 105; q = blade(x, 12, -math.pi / 2 + r.uniform(-.35, .35), r.uniform(8, 20), 2.2)
		c.drawPath(q, P(mix((24, 56, 34), (196, 150, 58), lit * max(0, 1 - abs(x) / 115 - r.uniform(0, .25))), 255 * min(1, (115 - abs(x)) / 25)))
for name, draw in (('back', back), ('front', front)):
	for lit in (0, 1): sheet(name + ('_lit' if lit else ''), 440, 220, 220, 200, lambda c: draw(c, lit))

# ── цветок: ноль — где лепестки сходятся ──
UP = -math.pi / 2
def petals(c, items, fill, edge):
	for a, long, wide, bend in items:
		q = blade(math.cos(UP + a) * 3, 0, UP + a, long, wide, bend); c.drawPath(q, P(edge, 255, 4)); c.drawPath(q, P(fill))
		vein = blade(math.cos(UP + a) * 3, -4, UP + a, long * .7, wide * .22, bend * .6); c.drawPath(vein, P(mix(fill, (255, 240, 190), .35)))
sheet('petals_1', 150, 100, 75, 80, lambda c: petals(c, ((-1.5, 40, 7, 16), (1.45, 43, 7, -17), (-1.02, 50, 8.5, 15), (1.05, 47, 8.5, -15), (-.52, 55, 9.5, 11), (.56, 58, 9.5, -12), (.02, 60, 10, 5)), (222, 58, 26), (66, 12, 8)))
sheet('petals_2', 150, 100, 75, 80, lambda c: petals(c, ((-.86, 36, 7, 10), (.84, 38, 7, -10), (-.36, 43, 8, 7), (.4, 41, 8, -7), (.03, 47, 8, -4)), (255, 146, 40), (176, 44, 14)))
def heart(c):
	petals(c, ((-.34, 25, 5.5, 4), (.36, 26, 5.5, -4), (0, 32, 6.5, 2)), (255, 232, 140), (240, 150, 50)); c.drawCircle(0, -5, 6, P((255, 252, 224)))
sheet('petals_3', 150, 100, 75, 80, heart)
def bud(c):
	for a, long, wide, bend, fill in ((-.16, 34, 8, 4, (150, 38, 22)), (.18, 33, 8, -4, (176, 50, 24)), (0, 38, 7, 0, (206, 74, 30))):
		q = blade(0, 2, UP + a, long, wide, bend); c.drawPath(q, P(INK, 255, 4)); c.drawPath(q, P(fill))
	for a, bend in ((-.62, 7), (.62, -7), (0, 0)):   # чашелистики
		q = blade(0, 4, UP + a, 17, 5, bend); c.drawPath(q, P(INK, 255, 3.4)); c.drawPath(q, P((58, 104, 50)))
sheet('bud', 70, 60, 35, 48, bud)

# ── горшок с кладом: глиняный, с горкой монет и красными алмазами ──
def pot(c):
	r = random.Random(4)
	body = skia.Path(); body.moveTo(-30, -58); body.cubicTo(-58, -46, -58, -8, -30, 4); body.lineTo(30, 4); body.cubicTo(58, -8, 58, -46, 30, -58); body.close()
	def coin(x, y, tilt):
		o = skia.Rect.MakeLTRB(x - 9, y - 9 * tilt, x + 9, y + 9 * tilt); c.drawOval(o, P(INK, 255, 4)); c.drawOval(o, P((214, 146, 34)))
		i = skia.Rect.MakeLTRB(x - 6, y - 6 * tilt, x + 6, y + 6 * tilt); c.drawOval(i, P((255, 208, 84))); c.drawArc(i, 200, 90, False, P((255, 246, 196), 255, 1.6))
	def gem(x, y, s):
		p = skia.Path(); p.addPoly([skia.Point(x - s, y - s * .3), skia.Point(x - s * .5, y - s), skia.Point(x + s * .5, y - s), skia.Point(x + s, y - s * .3), skia.Point(x, y + s)], True)
		c.drawPath(p, P(INK, 255, 4)); c.drawPath(p, P((206, 26, 44)))
		q = skia.Path(); q.addPoly([skia.Point(x - s * .5, y - s), skia.Point(x + s * .1, y - s), skia.Point(x - s * .2, y - s * .3), skia.Point(x - s, y - s * .3)], True); c.drawPath(q, P((255, 128, 132)))
	for row, (n, wide, y) in enumerate(((5, 23, -63), (4, 17, -70), (3, 10, -76), (1, 0, -81))):
		for i in range(n): coin((i / max(1, n - 1) * 2 - 1) * wide, y + r.uniform(-1.5, 1.5), r.uniform(.4, .75))
	gem(-13, -74, 8); gem(12, -79, 9); gem(26, -65, 7)
	c.drawPath(body, P(INK, 255, 5)); c.save(); c.clipPath(body, skia.ClipOp.kIntersect, True)
	c.drawPaint(skia.Paint(Shader=skia.GradientShader.MakeLinear([(-52, 0), (52, 0)], [col((96, 46, 30)), col((178, 96, 56)), col((196, 116, 70)), col((92, 44, 30))], [0, .35, .6, 1])))
	for y in (-40, -33): c.drawPath(skia.Path().moveTo(-60, y).cubicTo(-20, y + 9, 20, y + 9, 60, y), P((92, 40, 26), 255, 2))
	z = skia.Path(); z.moveTo(-56, -22)
	for i in range(14): z.lineTo(-56 + i * 9, -17 if i % 2 else -25)
	c.drawPath(z, P((236, 190, 120), 200, 2.2))
	for x, y, q in ((-34, -3, .5), (12, 1, .2), (36, -6, -.4)): c.drawPath(blade(x, y, UP + q, 18, 7), P((50, 34, 24), 190))   # земля пристала
	c.restore()
	rim = skia.RRect.MakeRectXY(skia.Rect.MakeLTRB(-35, -62, 35, -52), 5, 5); c.drawRRect(rim, P(INK, 255, 5)); c.drawRRect(rim, P((190, 108, 64))); c.drawLine(-29, -59.5, 20, -59.5, P((240, 176, 120), 200, 2))
sheet('pot', 130, 110, 65, 100, pot)
