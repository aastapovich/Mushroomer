# Ворона Бабы-яги для игры: части для Mobs/crow_rig.gd, коряга в воде, шляпа отдельно и голова Лукьяна без шляпы.
# Запуск:  python3 tools/crow/crow_generator.py     — пишет в Assets/Enemy/Crow и Assets/Player/Peasant
# Печатает левый верхний угол каждой части: эти числа стоят в SPOTS у crow_rig.gd. Ворона смотрит влево, лапы в точке 0,0.
import skia, math, os, random, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..', '..')
INK = (13, 13, 18); LINE = 6
F, F_D, F_L, F_FAR = (41, 41, 49), (25, 25, 31), (108, 114, 138), (18, 18, 23)      # чёрное перо, тень, отблеск, дальнее перо
BEAK, BEAK_D, BEAK_L = (196, 150, 74), (138, 94, 42), (238, 204, 132)
LEG, LEG_D = (176, 128, 66), (112, 76, 38)
RED, RED_D = (184, 40, 40), (120, 24, 32)
WOOD, WOOD_D, WOOD_L = (104, 78, 56), (62, 45, 34), (146, 116, 84)
SM = skia.SamplingOptions(skia.FilterMode.kLinear, skia.MipmapMode.kLinear)
c = None
def col(t, a=255): return skia.Color(*[int(v) for v in t], int(a))
def P(t, a=255, w=0, blur=0):
	p = skia.Paint(AntiAlias=True, Color=col(t, a))
	if w: p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(w); p.setStrokeCap(skia.Paint.kRound_Cap); p.setStrokeJoin(skia.Paint.kRound_Join)
	if blur: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
	return p
def smooth(pts, closed=True, t=.17):
	n = len(pts); p = skia.Path(); p.moveTo(*pts[0])
	g = lambda j: pts[j % n] if closed else pts[max(0, min(n - 1, j))]
	for i in range(n if closed else n - 1):
		a, b, d, e = g(i - 1), g(i), g(i + 1), g(i + 2)
		p.cubicTo(b[0] + (d[0] - a[0]) * t, b[1] + (d[1] - a[1]) * t, d[0] - (e[0] - b[0]) * t, d[1] - (e[1] - b[1]) * t, *d)
	if closed: p.close()
	return p
def curve(start, *q):
	p = skia.Path(); p.moveTo(*start)
	for v in q: (p.lineTo if len(v) == 2 else p.quadTo if len(v) == 4 else p.cubicTo)(*v)
	p.close(); return p
def shape(p, t, inside=None, w=LINE):
	c.drawPath(p, P(INK, w=w * 2)); c.drawPath(p, P(t))
	if inside: c.save(); c.clipPath(p, True); inside(); c.restore()
def oval(x, y, rx, ry, p): c.drawOval(skia.Rect.MakeLTRB(x - rx, y - ry, x + rx, y + ry), p)
def feather(x, y, a, L, w, t=F, dark=F_D):   # перо от точки: закруглённый конец, стержень и надрез
	c.save(); c.translate(x, y); c.rotate(a)
	p = curve((0, -w * .3), (L * .5, -w * .75, L * .88, -w * .45), (L * 1.04, -w * .1, L * .94, w * .32), (L * .5, w * .7, 0, w * .35))
	shape(p, t, lambda: c.drawRect(skia.Rect.MakeLTRB(0, w * .1, L * 1.1, w), P(dark)))
	c.drawLine(L * .1, 0, L * .84, -w * .04, P(F_L, 150, 2.4)); c.drawLine(L * .7, w * .5, L * .62, w * .18, P(INK, 255, 2.6)); c.restore()
def flower(x, y, r):
	for i in range(5): b = i * math.tau / 5; oval(x + math.cos(b) * r * .62, y + math.sin(b) * r * .62, r * .42, r * .42, P((250, 226, 140)))
	oval(x, y, r * .34, r * .34, P((255, 250, 226)))
def scales(rows):   # чешуйки пера
	for x, y, r in rows: c.drawArc(skia.Rect.MakeLTRB(x - r, y - r, x + r, y + r), 20, 130, False, P(F_L, 120, 2.6))
def eye(x, y, r, look=(-.28, .1), lid=-20):
	oval(x, y, r + LINE * .8, r + LINE * .8, P(INK)); oval(x, y, r, r, P((250, 206, 70))); oval(x - r * .1, y - r * .1, r * .72, r * .72, P((255, 236, 140)))
	oval(x + look[0] * r, y + look[1] * r, r * .36, r * .46, P(INK)); oval(x + look[0] * r - r * .12, y + look[1] * r - r * .2, r * .13, r * .13, P((255, 255, 255)))
	c.save(); q = skia.Path(); q.addCircle(x, y, r + 1); c.clipPath(q, True); c.translate(x, y); c.rotate(lid); c.drawRect(skia.Rect.MakeLTRB(-r * 2, -r * 2, r * 2, -r * .32), P(F_D)); c.drawLine(-r * 2, -r * .32, r * 2, -r * .32, P(INK, 255, LINE)); c.restore()
def beak(open_):   # клюв от точки 0,0 влево; open_ — насколько раскрыт
	if open_:
		shape(curve((4, -8), (-60, 6, -86, 30), (-60, 44, 8, 34)), (112, 26, 34)); shape(curve((-8, 20), (-44, 14, -66, 30), (-40, 40, -4, 32)), (214, 92, 92), w=2)
		shape(curve((8, 18), (-46, 40, -104, 62), (-66, 78, -20, 62), (8, 54, 14, 34)), BEAK, lambda: c.drawPath(curve((-104, 66), (-50, 60, 20, 40), (20, 90), (-100, 90)), P(BEAK_D)))
	up = curve((2, -44), (-70, -52, -122, -10), (-146, 14, -150, 34), (-128, 14, -96, 12), (-46, 12, 6, 8))
	def deco():
		c.drawPath(curve((-150, 40), (-120, 6, -80, 2), (-40, -2, 10, 0), (10, 30), (-150, 44)), P(BEAK_D)); c.drawPath(smooth([(-18, -36), (-66, -34), (-108, -10)], False), P(BEAK_L, 255, 6)); oval(-34, -20, 7, 3.4, P(INK))
	shape(up, BEAK, deco)
def tuft(x, y, items):
	for a, L, w in items: feather(x, y, a, L, w)
def leg(x, y, x1, y1):
	c.drawLine(x, y, x1, y1, P(INK, 255, 22)); c.drawLine(x, y, x1, y1, P(LEG, 255, 11)); c.drawLine(x + 2.5, y, x1 + 2.5, y1, P(LEG_D, 255, 4))
	for k in (.35, .55, .75): u, v = x + (x1 - x) * k, y + (y1 - y) * k; c.drawLine(u - 4, v, u + 4, v, P(LEG_D, 255, 2))
def claws(x, y):   # пальцы обхватили ветку
	for dx, bend in ((-26, -8), (-8, -2), (14, 6)):
		p = smooth([(x, y - 8), (x + dx, y - 6), (x + dx + bend, y + 16)], False); c.drawPath(p, P(INK, 255, 21)); c.drawPath(p, P(LEG, 255, 10))
		shape(curve((x + dx + bend - 5, y + 14), (x + dx + bend - 6, y + 28, x + dx + bend - 1, y + 34), (x + dx + bend + 6, y + 26, x + dx + bend + 5, y + 14)), (58, 48, 46), w=3)
def scarf_band(tails=True):   # платок в цветочек, как у хозяйки. Узел сзади
	if tails:
		shape(curve((26, -246), (70, -286, 112, -278), (100, -258, 112, -240), (70, -238, 30, -236)), RED_D); shape(curve((26, -240), (70, -230, 96, -196), (76, -194, 66, -180), (40, -206, 22, -232)), RED_D)
	bib = curve((-142, -228), (-90, -196, -20, -222), (10, -236, 30, -252), (34, -226, 16, -208), (-20, -176, -58, -142), (-86, -164, -136, -190), (-152, -208, -142, -228))
	def deco():
		c.drawPath(curve((40, -260), (10, -190), (-58, -130), (-66, -160), (-10, -200), (20, -250)), P(RED_D)); [flower(x, y, r) for x, y, r in ((-118, -204, 11), (-80, -188, 12), (-52, -164, 9), (-38, -200, 11), (-2, -212, 9))]
		c.drawPath(smooth([(-138, -222), (-86, -203), (-30, -214), (22, -240)], False), P((226, 84, 70), 255, 3))
	shape(bib, RED, deco)
	if tails: shape(smooth([(14, -252), (30, -258), (40, -244), (30, -230), (14, -234)]), RED)
SLIM = .84   # стройнее, чем нарисована: тело сжато, голова и лапы прежние
def perched(with_head=True):   # смотрит влево, лапы на ветке в точке 0,0
	c.save(); c.translate(-26, 0); c.scale(SLIM, 1); c.translate(26, 0)
	for x, y, a, L, w in ((84, -104, 24, 150, 34), (80, -92, 34, 158, 36), (70, -80, 45, 146, 36)): feather(x, y, a, L, w, F_D, F_FAR)
	leg(-6, -56, 2, -4); leg(-52, -58, -46, -4)
	body = smooth([(-92, -240), (-136, -170), (-122, -96), (-72, -50), (-6, -40), (62, -62), (100, -108), (92, -178), (48, -232), (-20, -262)])
	def deco():
		c.drawPath(smooth([(-128, -60), (-60, -66), (30, -70), (120, -140), (120, -20), (0, -10), (-120, -20)]), P(F_D)); scales([(x, y, 15) for x, y in ((-100, -150), (-72, -128), (-104, -112), (-76, -92), (-46, -104), (-48, -72), (-16, -76))])
	shape(body, F, deco)
	for x, d in ((-52, 1), (-6, 1)): shape(curve((x - 26, -74), (x - 30, -34, x + 2, -26), (x + 28, -36, x + 24, -76)), F, lambda: c.drawRect(skia.Rect.MakeLTRB(x + 4, -80, x + 40, -20), P(F_D)), 5)
	c.drawPath(smooth([(-84, -88), (-76, -66), (-52, -72), (-29, -84), (-6, -72), (18, -66), (26, -88), (-28, -112)]), P(F))
	c.restore()
	for x in (-46, 2): claws(x, 2)
	c.save(); c.translate(-26, 0); c.scale(SLIM, 1); c.translate(26, 0)
	for i, (a, L, w) in enumerate(((52, 172, 40), (45, 184, 42), (38, 178, 42), (30, 160, 42))): feather(-14 + i * 14, -196 - i * 6, a, L, w)   # сложенное крыло
	shoulder = smooth([(-44, -190), (-30, -232), (14, -246), (62, -222), (88, -176), (76, -150), (52, -158), (36, -136), (14, -148), (-6, -132), (-22, -152), (-40, -158)])
	shape(shoulder, F, lambda: (c.drawPath(smooth([(-36, -212), (10, -234), (56, -210)], False), P(F_L, 255, 6)), scales([(x, y, 15) for x, y in ((-14, -190), (16, -198), (46, -190), (2, -166), (32, -168), (60, -166))])))
	c.restore()
	if with_head: head(True)
def head(open_, lid=-20):
	tuft(-16, -300, ((-6, 58, 24), (14, 62, 26), (32, 54, 26))); scarf_band()
	for a, L in ((-112, 48), (-88, 58), (-62, 54)): feather(-62, -328, a, L, 22)
	c.save(); c.translate(-116, -278); c.scale(.8, .84); beak(open_); c.restore()
	skull = smooth([(-138, -262), (-144, -304), (-116, -346), (-66, -358), (-18, -336), (4, -288), (-2, -246), (-36, -226), (-94, -222), (-128, -236)])
	shape(skull, F, lambda: (c.drawPath(smooth([(-20, -350), (30, -300), (10, -220), (-60, -214), (-30, -260)]), P(F_D)), c.drawPath(smooth([(-112, -334), (-72, -346), (-34, -330)], False), P(F_L, 255, 6)), scales([(-34, -262, 13), (-14, -284, 13), (-56, -244, 13)])))
	oval(-6, -254, 11, 14, P(INK, 255, 10)); oval(-6, -254, 11, 14, P((236, 180, 60), 255, 5))   # серьга хозяйки
	eye(-88, -298, 27, (-.3, .12), lid)
def wing(n, L, w, a0, a1, t, dark):   # раскрытое крыло от плеча 0,0: маховые веером, кроющие поверх
	for i in range(n): k = i / (n - 1); feather(math.cos(math.radians(a0)) * 34 * (1 - k), math.sin(math.radians(a0)) * 78 * (1 - k), a0 + (a1 - a0) * k, L * (1 - .38 * k), w, t, dark)
	for i in range(n - 1): k = i / (n - 2); feather(math.cos(math.radians(a0)) * 20 * (1 - k), math.sin(math.radians(a0)) * 40 * (1 - k), a0 + 4 + (a1 - a0) * k, L * .55 * (1 - .3 * k), w * .9, t, dark)
def flying(hat):   # летит влево, шляпа в лапах
	c.save(); c.translate(6, -206); far_wing(); c.restore()
	flying_body(); head(False, -14)
	c.save(); c.translate(34, -196); near_wing(); c.restore()
	w = 206; h = w * hat.height() / hat.width(); c.save(); c.translate(32, -62); c.rotate(-9); c.drawImageRect(hat, skia.Rect.MakeXYWH(-w / 2, -10, w, h), SM); c.restore()
	for x in (14, 48): claws(x, -52)
def flying_body():
	c.save(); c.translate(0, -180); c.scale(1, SLIM); c.translate(0, 180); flying_shape(); c.restore()
def flying_shape():
	for a in (16, 4, -8): feather(120, -150, a, 160, 38, F_D, F_FAR)
	for x in (18, 52): leg(x, -110, x - 4, -58)
	body = smooth([(-92, -236), (-104, -170), (-52, -118), (30, -100), (104, -118), (156, -152), (120, -186), (40, -222), (-20, -254)])
	shape(body, F, lambda: (c.drawPath(smooth([(-100, -130), (0, -134), (170, -160), (150, -80), (-60, -80)]), P(F_D)), scales([(x, y, 14) for x, y in ((-62, -158), (-30, -140), (4, -134), (40, -130))])))
def limb(pts):   # ветка по точкам x, y, толщина: плавно сужается
	left, right = [], []
	for i, (x, y, w) in enumerate(pts):
		a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]; d = math.hypot(b[0] - a[0], b[1] - a[1]); nx, ny = (a[1] - b[1]) / d * w / 2, (b[0] - a[0]) / d * w / 2
		left.append((x + nx, y + ny)); right.append((x - nx, y - ny))
	return smooth(left + right[::-1])
def snag():   # коряга: сухая тонкая ольха; сук, на котором сидит ворона, — в точке 0,0
	trunk = [(122, 330, 58), (116, 260, 42), (108, 180, 35), (113, 100, 32), (120, 30, 27), (114, -30, 19), (122, -74, 12), (118, -108, 3)]
	branch = [(116, 62, 25), (78, 34, 20), (30, 15, 17), (-30, 11, 15), (-90, 14, 12), (-144, 4, 9), (-188, -16, 6), (-226, -22, 2)]
	thin = [[(-118, 11, 8), (-142, 30, 6), (-172, 36, 4), (-190, 50, 1.5)], [(-152, 2, 7), (-168, -26, 5), (-166, -48, 3), (-176, -66, 1.5)], [(62, 28, 9), (44, 52, 6), (40, 74, 3), (28, 90, 1.5)],
		[(114, 96, 18), (152, 74, 12), (190, 60, 9), (222, 28, 6), (252, 14, 2)], [(196, 56, 7), (224, 60, 5), (250, 50, 3), (270, 54, 1.5)], [(168, 68, 7), (178, 40, 5), (172, 18, 3), (180, 0, 1.5)],
		[(117, -14, 11), (140, -40, 7), (146, -66, 4), (160, -84, 1.5)], [(110, 158, 11), (84, 140, 6), (74, 120, 2)]]
	wood = [limb(q) for q in thin + [branch, trunk]]
	for q in wood: c.drawPath(q, P(INK, w=LINE * 1.7))   # сначала вся обводка: в развилках не остаётся швов
	for q in wood: c.drawPath(q, P(WOOD))
	r = random.Random(5)
	for pts, q in zip(thin + [branch, trunk], wood):
		up = pts is trunk; c.save(); c.clipPath(q, True)
		side = [(x + (w * .3 if up else 0), y + (0 if up else w * .34)) for x, y, w in pts]; c.drawPath(smooth(side, False), P(WOOD_D, 200, max(w for _, _, w in pts) * .42))   # тень с одной стороны
		c.drawPath(smooth([(x - (w * .3 if up else 0), y - (0 if up else w * .28)) for x, y, w in pts], False), P(WOOD_L, 170, 3))
		if pts is trunk or pts is branch:
			for _ in range(16 if up else 9):   # трещины вдоль коры
				k = r.uniform(0, len(pts) - 1.6); i = int(k); f = k - i; a, b = pts[i], pts[i + 1]; o = r.uniform(-.25, .3)
				x, y = a[0] + (b[0] - a[0]) * f + (a[2] * o if up else 0), a[1] + (b[1] - a[1]) * f + (0 if up else a[2] * o); d = math.hypot(b[0] - a[0], b[1] - a[1]); L = r.uniform(12, 30)
				c.drawLine(x, y, x + (b[0] - a[0]) / d * L, y + (b[1] - a[1]) / d * L, P(INK, 120, 2.2))
		c.restore()
	oval(110, 128, 7, 13, P(INK)); oval(111, 129, 3.6, 8.5, P((32, 22, 18)))   # дупло от сучка
	for x, y, rx, ry in ((92, 40, 17, 5), (72, 26, 12, 4), (-84, 9, 13, 3.4), (-106, 9, 8, 3), (166, 66, 12, 3.6), (102, 230, 9, 15), (98, 262, 11, 18), (106, 200, 5, 10)):   # мох
		oval(x, y, rx, ry, P((62, 90, 44))); oval(x - rx * .15, y - ry * .25, rx * .7, ry * .55, P((112, 146, 70), 200))
	for x, y, L in ((-96, 14, 26), (-86, 14, 15), (84, 40, 24), (172, 70, 20)): c.drawPath(smooth([(x, y), (x + 2, y + L * .5), (x - 1, y + L)], False), P((84, 116, 58), 220, 2.6))   # свисает лишайник

def parts(where):   # те же мазки, что в tools/hero/peasant_generator.py, но шляпа отдельно, а под ней — волосы
	src = open(os.path.join(ROOT, 'tools', 'hero', 'peasant_generator.py'), encoding='utf-8').read().split('# закрытые глаза')[0]
	rows = src.split('\n'); cut = next(i for i, s in enumerate(rows) if s.startswith('q=h.O(FELT,-5.2'))
	setup, hat = '\n'.join(rows[:cut]), '\n'.join(rows[cut:])
	setup = setup.replace("os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Assets','Player','Peasant')", repr(os.path.abspath(where)))
	hair = """
q=h.O(HAIR,-7.3,-2.4,-7.4,-6,-5.6,-9.2,-2,-10.8,2,-10.4,4.8,-8.4,5.8,-5.2,5.4,-4.2,4.2,-6.4,2.4,-6.9,1.6,-5,.2,-6.9,-1.4,-5.6,-2.2,-1.6,-3.2,-1.4,-4.4,-2)
h.clip(q); h.F(HAIR_D,-8,-2,-7,-9,-4,-10,-5,-6,-4.6,-1); [h.L(HAIR_D,.4,x,y,x+.5,y+1.8) for x,y in((-3.4,-9.4),(-1.2,-9.8),(1.2,-9.6),(3.2,-8.6))]; [h.L(HAIR_L,.45,x,y,x+.3,y+1.6) for x,y in((-2.4,-9.6),(2.2,-9.4),(.1,-9.9))]; h.end()
for v in((-3,-10.4,-3.6,-12.6),(-.4,-10.8,-.2,-13.2),(1.8,-10.4,3,-12.2)): h.L(INK,1.7,*v); h.L(HAIR,.8,*v)
h.name='head_bare'; h.save()
"""
	exec(setup + hair, {'__file__': __file__}); exec(rows and setup.split('# ── голова')[0] + "\nh=Part('hat',18,13,9,15.5)\n" + hat, {'__file__': __file__})

# ─── Части для игры ──────────────────────────────────────────────────────────
K = .7   # точек картинки на единицу рисунка
def save_part(name, box, draw, blur=0):
	global c
	l, t, r, b = box; s = skia.Surface(round((r - l) * K), round((b - t) * K)); c = s.getCanvas(); c.scale(K, K); c.translate(-l, -t); draw()
	s.makeImageSnapshot().save(os.path.join(OUT, name + '.png'), skia.kPNG); print('"%s": Vector2(%d, %d),' % (name, l, t), end=' ')
def game():
	global eye
	full = eye
	def blind(x, y, r, look=(0, 0), lid=-20):   # глаз без зрачка: он ездит отдельно
		oval(x, y, r + LINE * .8, r + LINE * .8, P(INK)); oval(x, y, r, r, P((250, 206, 70))); oval(x - r * .1, y - r * .1, r * .72, r * .72, P((255, 236, 140)))
		c.save(); q = skia.Path(); q.addCircle(x, y, r + 1); c.clipPath(q, True); c.translate(x, y); c.rotate(lid); c.drawRect(skia.Rect.MakeLTRB(-r * 2, -r * 2, r * 2, -r * .32), P(F_D)); c.drawLine(-r * 2, -r * .32, r * 2, -r * .32, P(INK, 255, LINE)); c.restore()
	eye = blind
	save_part('head_shut', (-250, -430, 130, -120), lambda: head(False)); save_part('head_open', (-250, -430, 130, -120), lambda: head(True))
	eye = full
	save_part('pupil', (-20, -20, 20, 20), lambda: (oval(0, 0, 9.5, 12, P(INK)), oval(-3.4, -5, 3.6, 3.6, P((255, 255, 255)))))
	save_part('sit', (-160, -280, 260, 60), lambda: perched(False))
	save_part('fly', (-130, -280, 310, -30), lambda: flying_body())
	save_part('wing_near', (-140, -400, 340, 120), lambda: near_wing()); save_part('wing_far', (-320, -320, 160, 120), lambda: far_wing())
	save_part('claws', (-40, -80, 90, 0), lambda: [claws(x, -52) for x in (14, 48)])
	save_part('feather', (-10, -20, 80, 20), lambda: feather(0, 0, 0, 60, 18))
	save_part('shadow', (-160, -430, 320, -20), shadow)
	save_part('snag', (-250, -120, 300, 300), snag)
	print()
def shadow():   # одно пятно: размывает и качает его уже вода
	c.saveLayer(None, skia.Paint(ColorFilter=skia.ColorFilters.Blend(skia.ColorBLACK, skia.BlendMode.kSrcIn)))
	c.save(); c.translate(34, -196); near_wing(); c.restore(); flying_body(); head(False); c.restore()
def near_wing(): wing(7, 280, 46, -86, -14, F, F_D); shape(smooth([(-34, 6), (-28, -34), (4, -50), (36, -28), (40, 6), (4, 24)]), F, lambda: c.drawPath(smooth([(-20, -22), (4, -38), (26, -20)], False), P(F_L, 255, 6)))
def far_wing(): c.save(); c.rotate(-34); wing(6, 250, 42, -92, -40, F_D, F_FAR); c.restore()

if __name__ == '__main__':
	OUT = os.path.join(ROOT, 'Assets', 'Enemy', 'Crow'); os.makedirs(OUT, exist_ok=True)
	game()
	hero = os.path.join(ROOT, 'Assets', 'Player', 'Peasant'); parts(hero)
