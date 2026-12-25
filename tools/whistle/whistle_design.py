# Костяной свисток: крупно и в игре. Рисует эскиз и сразу картинку для игры (Assets/World/Collect/whistle.png).
# Запуск:  python3 tools/whistle/whistle_design.py [герой.png]  → tools/whistle/whistle_design.png
import os
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..', '..')
__file__ = os.path.join(ROOT, 'tools', 'yaga', 'yaga_design.py')   # кисти, болото и герой — оттуда
with open(__file__, encoding='utf-8') as f: exec(f.read().split('# ── кадр ──')[0])
with open(__file__, encoding='utf-8') as f: exec('def scene' + f.read().split('def scene')[1].split('def small')[0])
HERE = os.path.join(ROOT, 'tools', 'whistle')
LINE = 6; BONE_L = (246, 240, 216)

# ── свисток: середина в нуле, длина около 300, дуют слева, справа — куриная лапка ──
def claw():   # три пальца врозь и шпора: сразу видно, чья косточка
	for ink in (LINE * .8, 0):
		t = INK if ink else (214, 160, 66)
		for pts, w in (([(104, 0), (134, -26), (166, -44)], 15), ([(104, 2), (146, 2), (184, -4)], 16), ([(104, 4), (136, 28), (164, 46)], 15), ([(100, 6), (94, 28), (82, 42)], 12)):
			q = skia.PathMeasure(smooth(pts, False), False); L = q.getLength()
			for i in range(61): p = q.getPosTan(L * i / 60)[0]; c.drawCircle(p.x(), p.y(), w * (1 - .45 * i / 60) / 2 + ink, P(t))
	for (x, y), a in (((166, -44), -32), ((184, -4), -6), ((164, 46), 38), ((82, 42), 125)):   # когти
		c.save(); c.translate(x, y); c.rotate(a); k = skia.Path(); k.moveTo(-3, -5); k.quadTo(16, -7, 21, 5); k.quadTo(9, 3, -3, 5); k.close(); c.drawPath(k, P(INK, 255, LINE)); c.drawPath(k, P((92, 78, 70))); c.restore()
	for pts in (((118, -13), (124, -6)), ((134, -26), (140, -18)), ((126, -4), (126, 8)), ((144, -5), (144, 8)), ((119, 12), (113, 20)), ((136, 24), (129, 32))): c.drawLine(*pts[0], *pts[1], P((160, 108, 44), 255, 2.6))
def bone():
	p = skia.Path(); p.moveTo(-146, -15); p.cubicTo(-120, -20, -96, -15, -60, -14); p.cubicTo(-10, -12, 40, -13, 78, -17); p.cubicTo(90, -28, 112, -24, 112, -9); p.cubicTo(118, -2, 118, 6, 111, 11); p.cubicTo(110, 26, 88, 28, 78, 17)
	p.cubicTo(40, 14, -10, 14, -60, 16); p.cubicTo(-96, 18, -120, 24, -146, 13); p.cubicTo(-152, 6, -152, -8, -146, -15); p.close()
	def dark(): c.drawPath(smooth([(-150, 8), (-60, 6), (20, 5), (84, 6), (114, 2), (114, 34), (-150, 34)]), P(BONE_D))
	def lit():
		c.drawPath(smooth([(-136, -9), (-70, -8), (10, -7), (72, -10)], False), P(BONE_L, 255, 4.5))
		for a, b, d in ((-88, -2, 22), (20, 9, 26), (60, -3, 14)): c.drawLine(a, b, a + d, b + 1, P((140, 126, 100), 170, 2))
	shape(p, BONE, dark, lit)
	w = skia.Path(); w.addPoly([(-112, -22), (-88, -22), (-88, -2), (-106, -4)], True); c.save(); c.clipPath(p, doAntiAlias=True); c.drawPath(w, P((40, 28, 26))); c.restore(); c.drawLine(-88, -15, -88, -2, P(BONE_L, 255, 2.5))   # прорезь, где рождается свист
	for x in (-10, 16, 42): oval(x, -1, 7.4, 6.4, P(INK)); oval(x + .8, .4, 4.8, 4, P((66, 48, 40)))
def thread():   # красная нитка, бусина и пёрышко
	for x in (-66, -58, -50, -42): c.drawLine(x, -17, x - 3, 18, P(INK, 255, 11))
	for x in (-66, -58, -50, -42): c.drawLine(x, -15.5, x - 3, 16.5, P(RED, 255, 6.4)); c.drawLine(x - .8, -11, x - 1.4, -3, P(RED_L, 255, 2.4))
	line([(-54, 18), (-60, 40), (-50, 58)], 4, RED); line([(-50, 18), (-34, 36), (-32, 50)], 4, RED)
	c.save(); c.translate(-50, 60); c.rotate(12); q = skia.Path(); q.moveTo(0, 0); q.cubicTo(-20, 18, -18, 50, 2, 76); q.cubicTo(19, 50, 17, 18, 0, 0); q.close()
	shape(q, GREY_D, lambda: c.drawRect(skia.Rect.MakeLTRB(1, -5, 30, 80), P((84, 86, 92))), lambda: ([c.drawLine(1, y, s * 18, y + 13, P(GREY, 210, 2)) for y in range(12, 66, 9) for s in (-1, 1)], c.drawLine(0, 2, 2, 70, P(GREY_L, 255, 2.6)))); c.restore()
	c.drawCircle(-32, 54, 9 + LINE * .5, P(INK)); c.drawCircle(-32, 54, 9, P((96, 176, 92))); c.drawCircle(-35, 51, 3, P((206, 240, 170)))
def whistle(): claw(); bone(); thread()
def put(x, y, k, ang=0, light=0):
	if light: glow(x, y, light, (150, 236, 120), 105)
	c.save(); c.translate(x, y); c.rotate(ang); c.scale(k, k); whistle(); c.restore()

# ── картинка для игры: втрое крупнее, чем на земле ──
s = skia.Surface(384, 216); c = s.getCanvas(); c.clear(0); c.save(); c.translate(175, 74); c.scale(1.0, 1.0); whistle(); c.restore()
s.makeImageSnapshot().save(os.path.join(ROOT, 'Assets', 'World', 'Collect', 'whistle.png'), skia.kPNG)

# ── кадр ──
FW, FH = 1920, 1080
out = skia.Surface(FW, FH); c = out.getCanvas(); c.save(); c.scale(1.5, 1.5); scene()
for a, r in ((0, 330), (0, 190)): glow(330, 330, r, (70, 120, 110), 70)
put(320, 320, 1.55, -14)
if len(sys.argv) > 1: figure(sys.argv[1], 830, 118)
put(970, 634, .16, -8, 60)
c.restore(); out.makeImageSnapshot().save(os.path.join(HERE, 'whistle_design.png'), skia.kPNG); print('готово')
