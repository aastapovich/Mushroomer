# Эскиз «Ночь, когда цветёт папоротник»: один неподвижный кадр. Одобрен; части для игры рисует fern_generator.py
# Запуск:  python3 tools/fern/fern_design.py СНИМОК_НОЧНОГО_ЛЕСА.png  → tools/fern/fern_design.png
# Снимок — из игры, без счётчиков; Лукьян стоит посередине и смотрит вправо.
import skia, math, random, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
back = skia.Image.open(sys.argv[1]); W, H = back.width(), back.height()
surf = skia.Surface(W, H); c = surf.getCanvas(); c.drawImage(back, 0, 0)
K = 1.5                        # точек снимка в точке игры
GROUND = H * .905; AT = W * .665
INK = (14, 8, 6)

def col(t, a=255): return skia.Color(*[max(0, min(255, int(v))) for v in t], int(a))
def mix(a, b, k): return tuple(x + (y - x) * k for x, y in zip(a, b))
def P(t, a=255, w=None, blur=0, add=False):
	p = skia.Paint(AntiAlias=True, Color=col(t, a))
	if w: p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(w); p.setStrokeCap(skia.Paint.kRound_Cap); p.setStrokeJoin(skia.Paint.kRound_Join)
	if blur: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
	if add: p.setBlendMode(skia.BlendMode.kPlus)
	return p
def glow(x, y, rx, ry, t, a):
	c.save(); c.translate(x, y); c.scale(rx, ry)
	c.drawCircle(0, 0, 1, skia.Paint(AntiAlias=True, BlendMode=skia.BlendMode.kPlus, Shader=skia.GradientShader.MakeRadial((0, 0), 1, [col(t, a), col(t, a * .35), col(t, 0)], [0, .4, 1]))); c.restore()

# Листочек или лепесток: остриё смотрит под углом a
def blade(x, y, a, long, wide, bend=0.0):
	p = skia.Path(); dx, dy = math.cos(a), math.sin(a); nx, ny = -dy, dx
	at = lambda t, s: (x + dx * long * t + nx * (wide * s + bend * t * t), y + dy * long * t + ny * (wide * s + bend * t * t))
	p.moveTo(x, y); p.cubicTo(*at(.25, -1), *at(.65, -.8), *at(1, 0)); p.cubicTo(*at(.65, .8), *at(.25, 1), x, y); p.close(); return p

# Вайя: дуга от корня, по сторонам парные листочки — посередине длиннее, к кончику совсем мелкие, конец завивается.
# lit — насколько её греет цветок
def frond(side, lean, long, dark, lit, curl=.05):
	pts = []; n = 19; a = -math.pi / 2 + side * lean; x, y = AT + side * 5, GROUND + 4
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

r = random.Random(7)
# ── глаза в чаще: клад сторожат ──
for x, y, s in ((.075, .795, .8), (.205, .815, 1.0), (.83, .79, .85), (.885, .81, 1.05), (.955, .785, .75)):
	for d in (-1, 1):
		ex, ey = W * x + d * 8 * s, H * y; glow(ex, ey, 22 * s, 22 * s, (255, 40, 20), 170); c.drawCircle(ex, ey, 3.6 * s, P((255, 96, 60)))
# ── свет на лесу и на траве ──
TOP = GROUND - 128
glow(AT, TOP, 620, 430, (255, 120, 30), 74); glow(AT, TOP, 270, 230, (255, 170, 60), 92)
glow(AT, GROUND + 14, 430, 44, (255, 160, 60), 150)
# ── куст: дальние вайи, ближние, между ними цветок ──
for side, lean, long, curl in ((-1, .16, 118, .05), (1, .2, 124, .045), (-1, .62, 150, .05), (1, .66, 146, .052), (1, 1.12, 128, .03), (-1, 1.08, 132, .032)): frond(side, lean, long, True, .5, curl)
stalk = skia.Path(); stalk.moveTo(AT, GROUND); stalk.cubicTo(AT - 7, GROUND - 50, AT + 6, GROUND - 85, AT, TOP + 10)
c.drawPath(stalk, P(INK, 255, 8)); c.drawPath(stalk, P((150, 150, 60), 255, 4)); c.drawPath(stalk, P((255, 226, 130), 200, 1.4))
for side, lean, long, curl in ((-1, .4, 116, .075), (1, .44, 112, .08), (-1, .92, 134, .05), (1, .9, 138, .048)): frond(side, lean, long, False, .85, curl)
# ── цветок: языки пламени, каждый изогнут по-своему ──
glow(AT, TOP, 130, 130, (255, 190, 80), 190)
def flame(a, long, wide, bend, fill, edge):
	q = blade(AT + math.cos(a) * 3, TOP + 10, a, long, wide, bend); c.drawPath(q, P(edge, 255, 4)); c.drawPath(q, P(fill))
UP = -math.pi / 2; RED, DARK = (222, 58, 26), (66, 12, 8)
for a, long, wide, bend in ((-1.5, 40, 7, 16), (1.45, 43, 7, -17), (-1.02, 50, 8.5, 15), (1.05, 47, 8.5, -15), (-.52, 55, 9.5, 11), (.56, 58, 9.5, -12), (.02, 60, 10, 5)): flame(UP + a, long, wide, bend, RED, DARK)
for a, long, wide, bend in ((-.86, 36, 7, 10), (.84, 38, 7, -10), (-.36, 43, 8, 7), (.4, 41, 8, -7), (.03, 47, 8, -4)): flame(UP + a, long, wide, bend, (255, 146, 40), (176, 44, 14))
for a, long, wide, bend in ((-.34, 25, 5.5, 4), (.36, 26, 5.5, -4), (0, 32, 6.5, 2)): flame(UP + a, long, wide, bend, (255, 232, 140), (240, 150, 50))
c.drawCircle(AT, TOP + 5, 6, P((255, 252, 224))); glow(AT, TOP - 4, 46, 50, (255, 226, 150), 170)
# ── искры поднимаются ──
for i in range(46):
	k = r.random() ** 1.3; x = AT + r.gauss(0, 26 + 80 * k); y = TOP - 10 - 300 * k; s = r.uniform(1.4, 3.6) * (1.1 - k * .6)
	glow(x, y, s * 6, s * 6, (255, 150, 50), 190 * (1 - k * .6)); c.drawCircle(x, y, s, P((255, 230, 150), 255 * (1 - k * .5)))
# ── тёплый край на Лукьяне и длинная тень от него ──
glow(W * .52, GROUND - 60, 70, 95, (255, 150, 60), 66)
c.drawOval(skia.Rect.MakeLTRB(W * .40, GROUND + 1, W * .505, GROUND + 13), P((0, 6, 6), 130, blur=4))
# трава поверх корней
for i in range(70):
	x = AT + r.uniform(-1, 1) * 115; h = r.uniform(8, 20); d = abs(x - AT) / 200; q = blade(x, GROUND + 12, -math.pi / 2 + r.uniform(-.35, .35), h, 2.2)
	c.drawPath(q, P(mix((196, 150, 58), (24, 56, 34), min(1, d * 1.3 + r.uniform(0, .25)))))
surf.makeImageSnapshot().save(os.path.join(HERE, 'fern_design.png'))
