# Утренние грибы: красный, синий, золотой, поднос с прилавка и глаз избушки в чердачном окошке.
# Запуск:  python3 tools/morning/morning_generator.py [куда]     (втрое крупнее, чем на экране; обычно Assets/World/Morning)
import skia, math, random, os, sys
OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), '../../Assets/World/Morning')); os.makedirs(OUT, exist_ok=True)
K = 3; INK = 0x120b08
c = None
def C(h, a=255): return skia.Color(h >> 16 & 255, h >> 8 & 255, h & 255, int(a))
def P(h, a=255, w=None, blur=0, sh=None):
	p = skia.Paint(AntiAlias=True, Color=C(h, a))
	if w: p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(w); p.setStrokeCap(skia.Paint.kRound_Cap); p.setStrokeJoin(skia.Paint.kRound_Join)
	if blur: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
	if sh: p.setShader(sh)
	return p
def lin(x0, y0, x1, y1, *cs): return skia.GradientShader.MakeLinear([(x0, y0), (x1, y1)], [C(h) for h in cs])
def rad(x, y, r, *cs): return skia.GradientShader.MakeRadial((x, y), r, [C(h) for h in cs])
def path(start, *curves, close=True):
	p = skia.Path(); p.moveTo(*start)
	for q in curves: (p.lineTo if len(q) == 2 else p.quadTo if len(q) == 4 else p.cubicTo)(*q)
	if close: p.close()
	return p
def shape(p, paint, w=3.0): c.drawPath(p, paint); c.drawPath(p, P(INK, w=w))
def oval(x, y, rx, ry, paint): c.drawOval(skia.Rect.MakeLTRB(x - rx, y - ry, x + rx, y + ry), paint)
def part(name, w, h, draw):   # середина низа — в точке 0,0
	global c
	s = skia.Surface(w * K, h * K); c = s.getCanvas(); c.clear(0); c.scale(K, K); c.translate(w / 2, h - 8); draw(); s.makeImageSnapshot().save(os.path.join(OUT, name + '.png'), skia.kPNG)
def stem(w, h, light, dark, skirt=True):
	p = path((-w * .62, 0), (-w * .75, -h * .22, -w * .36, -h * .5, -w * .4, -h), (w * .4, -h), (w * .36, -h * .5, w * .75, -h * .22, w * .62, 0), (0, 5, -w * .62, 0))
	shape(p, P(0, sh=lin(-w * .6, 0, w * .6, 0, light, light, dark)))
	c.save(); c.clipPath(p, True)
	for x in (-.25, .02, .24): c.drawPath(path((w * x, -h), (w * x * .8, -h * .5, w * x * 1.7, -2), close=False), P(dark, 170, w=1.3))
	c.restore()
	if skirt: shape(path((-w * .5, -h * .74), (0, -h * .62, w * .5, -h * .74), (w * .78, -h * .5), (w * .4, -h * .55), (w * .18, -h * .43), (-w * .1, -h * .52), (-w * .4, -h * .42), (-w * .78, -h * .5)), P(light), 2.2)
def cap(p, *cs, at=(-14, -58), r=60):
	c.drawPath(p, P(0, sh=rad(*at, r, *cs))); c.save(); c.clipPath(p, True)
def end(p, shine):
	c.drawPath(shine, P(0xffffff, 120, w=3.4)); c.restore(); c.drawPath(p, P(INK, w=3.2))
# Красный — крепыш-мухомор, шляпа чуть нахлобучена
def red():
	stem(23, 37, 0xf2e6d2, 0xb39b84); p = path((-36, -30), (-37, -56, -20, -76, 2, -75), (24, -74, 38, -54, 36, -30), (0, -20, -36, -30))
	cap(p, 0xff6a4c, 0xd22f2c, 0x861420)
	for x, y, q in ((-19, -52, 6.5), (3, -64, 6), (20, -48, 7), (0, -42, 5), (-30, -38, 4), (32, -35, 4), (-12, -33, 3.2), (14, -33, 3)): oval(x, y + 1, q, q * .78, P(0x5c0e16, 130)); oval(x, y, q, q * .78, P(0xfff3e0))
	end(p, path((-29, -46), (-26, -62, -13, -69), close=False))
# Синий — острая шляпа, по ней бегут молнии, края светятся
def blue():
	stem(15, 40, 0xdcecf4, 0x7f9fb8, False); p = path((-31, -30), (-20, -44, -14, -76, 4, -92), (10, -72, 22, -46, 32, -30), (20, -24, 14, -31, 6, -25), (-4, -31, -12, -24, -31, -30))
	cap(p, 0x8ff0ff, 0x2f8fe0, 0x173a86, at=(2, -44), r=54)
	for pts in (((2, -84), (-6, -66), (1, -64), (-8, -46), (0, -45), (-7, -31)), ((14, -58), (9, -47), (15, -46), (11, -34)), ((-15, -52), (-19, -42), (-13, -41), (-18, -31))):
		q = path(pts[0], *pts[1:], close=False); c.drawPath(q, P(0x9ff4ff, 200, w=6, blur=2.5)); c.drawPath(q, P(0xf4ffff, w=2.2))
	end(p, path((-22, -38), (-14, -52, -9, -64), close=False))
# Золотой — широкая шляпа-монета с насечкой по краю
def gold():
	stem(21, 33, 0xf8e6b4, 0xb98d48); p = path((-40, -33), (-40, -48, -24, -62, 0, -62), (24, -62, 40, -48, 40, -33), (38, -25, 22, -22, 0, -22), (-22, -22, -38, -25, -40, -33))
	cap(p, 0xfff3a8, 0xf4bc35, 0xa8640f, at=(-12, -52), r=62)
	c.drawPath(path((-41, -34), (0, -21, 41, -34), close=False), P(0x7d4508, 190, w=1.8))
	for i in range(-6, 7): x = i * 6.2; y = -28 + x * x * -.0036; c.drawLine(x, y, x * 1.02, y + 9, P(0x7d4508, 200, w=1.8))
	oval(0, -46, 13, 9.5, P(0xc98518)); oval(0, -46.8, 13, 9.5, P(0xffdf73)); oval(0, -46.8, 13, 9.5, P(0x8a5210, w=1.6))
	c.drawPath(path((-7, -46), (-6, -52, 0, -53), (6, -52, 7, -46)), P(0xa8640f)); c.drawPath(path((-2, -46), (-2, -41), (2, -41), (2, -46)), P(0xa8640f))
	end(p, path((-32, -42), (-26, -53, -13, -57), close=False))
# Поднос: резная доска с бортиком и ручками, стоит на прилавке
def tray():
	for sx in (-1, 1):
		c.save(); c.scale(sx, 1)
		grip = path((108, -14), (128, -20, 136, -9), (134, 2, 110, 0)); shape(grip, P(0, sh=lin(108, -18, 136, 2, 0xb87c42, 0x74441e)), 3)
		oval(123, -8, 5, 3.4, P(INK)); c.restore()
	shape(path((-116, -14), (0, -20, 116, -14), (112, 1), (0, 5, -112, 1)), P(0, sh=lin(0, -18, 0, 4, 0xc58a4c, 0x8a5426)), 3.4)
	c.drawPath(path((-111, -10), (0, -15, 111, -10), close=False), P(0xffd79a, 110, w=2))
	for y, a in ((-6, 90), (-2, 120)): c.drawPath(path((-106, y), (-30, y - 5, 20, y - 1), (70, y + 2, 106, y), close=False), P(0x4a2810, a, w=1.3))
	for x in range(-96, 97, 16): c.drawPath(path((x - 4, -4), (x, -8), (x + 4, -4), (x, 0)), P(0x5a3214, 150))
# Глаз избушки, лист 5×4 клетки по 64. Строки — крыша лавки: солома, тёс, красный лемех, синий лемех.
# Столбцы: белок, веко, прищур от удовольствия, закрыт, зрачок. Места окошек — Building/hut_eye.gd
ROOFS = ((0x3f3012, 0x6b5522, 0x2c210c, 0xb09a50), (0x2b190f, 0x5a3820, 0x1c0f08, 0x8a5c36), (0x4a1a12, 0x86392a, 0x2a0d08, 0xb8604a), (0x1a333c, 0x376472, 0x0e1f26, 0x6fa3b0))
def eyes():
	r = random.Random(2)
	for row, (dark, light, line, shine) in enumerate(ROOFS):
		for col in range(5):
			c.save(); c.translate(col * 64 + 32, row * 64 + 56)
			if col == 4:
				if row == 0: oval(0, 0, 9, 10.5, P(0x2a1206)); oval(0, 0, 5.5, 8.5, P(0x050202)); oval(-3, -5, 2.6, 2.6, P(0xffffff))
				c.restore(); continue
			hole = skia.Path()
			if row: hole.addOval(skia.Rect.MakeLTRB(-23, -47, 23, -1))
			else: hole.addRect(skia.Rect.MakeLTRB(-23, -47, 23, -1))
			c.clipPath(hole, True)
			fur = P(0, sh=lin(0, -50, 0, -4, dark, light))
			def hairs(n, low):
				for _ in range(n):
					x = r.uniform(-24, 24); y = r.uniform(-50, low)
					c.drawLine(x, y, x + (r.uniform(-4, 4) if row == 0 else 0), y + r.uniform(8, 16), P(r.choice((shine, line, light)), 170, w=1.3))
			if col == 0:
				c.drawPaint(P(0x0c0705)); oval(0, -22, 21, 19, P(0, sh=rad(-3, -26, 24, 0xfff6c8, 0xffd45e, 0xc97a1c)))
			elif col == 1:
				lid = path((-26, -50), (26, -50), (26, -30), (4, -38, -26, -22)); c.drawPath(lid, fur); c.save(); c.clipPath(lid, True); hairs(26, -36); c.restore()
				c.drawPath(path((26, -30), (4, -38, -26, -22), close=False), P(INK, w=2.6)); c.drawPath(path((-22, -9), (0, 0, 22, -9), (26, 4), (-26, 4)), P(light))
			else:
				c.drawPaint(fur); hairs(44, -6)
				if col == 2:   # щёлка дугой: доволен
					slit = path((-19, -13), (-13, -36, 0, -36), (13, -36, 19, -13), (11, -25, 0, -25), (-11, -25, -19, -13)); c.drawPath(slit, P(0xffc84a, 150, w=7, blur=4))
					c.drawPath(slit, P(0, sh=lin(0, -36, 0, -14, 0xfff6c8, 0xffb93a))); c.drawPath(slit, P(INK, w=2.2)); c.drawPath(path((-13, -8), (0, -13, 13, -8), close=False), P(INK, 150, w=1.8))
				else:
					c.drawPath(path((-18, -25), (0, -11, 18, -25), close=False), P(INK, w=3))
					for x, y in ((-11, -20), (0, -17), (11, -20)): c.drawLine(x, y, x * 1.25, y + 6, P(INK, w=1.8))
			c.restore()
for name, w, h, draw in (('red', 96, 96, red), ('blue', 88, 112, blue), ('gold', 100, 84, gold), ('tray', 300, 110, tray)): part(name, w, h, draw)
surface = skia.Surface(5 * 64 * K, 4 * 64 * K); c = surface.getCanvas(); c.clear(0); c.scale(K, K); eyes()
surface.makeImageSnapshot().save(os.path.join(OUT, 'eyes.png'), skia.kPNG)
