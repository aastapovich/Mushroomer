# Эскиз кикиморы: крупно и в игре рядом с Лукьяном. Один неподвижный кадр, в игру не входит.
# Запуск:  python3 tools/kikimora/kikimora_design.py [герой.png скелет.png]  → tools/kikimora/kikimora_design.png
import os
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..', '..')
with open(os.path.join(ROOT, 'tools', 'forest', 'swamp_design.py'), encoding='utf-8') as f: exec(f.read().split('# ── небо и луна ──')[0])
HERE = os.path.dirname(os.path.abspath(__file__))
INK = (14, 17, 16); LINE = 6
SKIN, SKIN_D, SKIN_L = (124, 146, 98), (78, 100, 74), (164, 182, 122)
HAIR, HAIR_D, HAIR_L = (56, 88, 52), (32, 56, 40), (104, 138, 70)
RAG, RAG_D, RAG_L = (112, 92, 64), (70, 58, 46), (144, 122, 84)

def shape(p, t, shade=None, light=None):   # заливка, тень и свет внутри, чёрный контур
	c.drawPath(p, P(t)); c.save(); c.clipPath(p, doAntiAlias=True)
	if shade: shade()
	if light: light()
	c.restore(); c.drawPath(p, P(INK, 255, LINE))
def limb(pts, w0, w1, t, dark, light):   # рука или нога: сужается, узловатый сустав
	n = 120; m = []
	for i in range(n + 1):
		k = i / n; a, b, d = pts; q = lambda j: (1 - k) ** 2 * a[j] + 2 * k * (1 - k) * b[j] + k * k * d[j]
		m.append((q(0), q(1), (w0 + (w1 - w0) * k) * (1 + .38 * math.exp(-((k - .5) / .09) ** 2)) / 2))
	for ink in (LINE, 0):
		for x, y, r in m: c.drawCircle(x, y, r + ink * .75, P(INK if ink else t))
	for x, y, r in m: c.drawCircle(x + r * .42, y + r * .4, r * .5, P(dark))
	for x, y, r in m[10:-14]: c.drawCircle(x - r * .5, y - r * .45, r * .17, P(light))
WEED = []   # точки вдоль прядей: сюда ляжет ряска
def strand(pts, w, t, ink=True):   # прядь тины: сходит на нет
	n = 70; s = smooth(pts, False); g = skia.PathMeasure(s, False); L = g.getLength(); dots = []
	for i in range(n * 3 + 1): k = i / (n * 3); q, _ = g.getPosTan(L * k); dots.append((q.x(), q.y(), w * (1 - k ** 1.7 * .93) / 2))
	if ink: [c.drawCircle(x, y, r + LINE * .55, P(INK)) for x, y, r in dots]
	[c.drawCircle(x, y, r, P(t)) for x, y, r in dots]
	[c.drawCircle(x - r * .4, y, r * .16, P(mix(t, HAIR_L, .55))) for x, y, r in dots[12:150]]; WEED.extend(dots[20:150:9])
def hand(x, y, a, spread, L, t, dark, curl=0):   # длинные пальцы с перепонкой и когтями
	tips = []
	for i in range(4):
		b = math.radians(a + (i - 1.5) * spread); mid = (x + math.cos(b) * L * .55, y + math.sin(b) * L * .55); e = math.radians(a + (i - 1.5) * spread * .6 + curl); tips.append((mid, (mid[0] + math.cos(e) * L * .5, mid[1] + math.sin(e) * L * .5), e))
	web = skia.Path(); web.moveTo(x, y); [web.lineTo(m[0], m[1]) for m, _, _ in tips]; web.close(); c.drawPath(web, P(INK, 255, LINE)); c.drawPath(web, P(dark))
	for ink in (True, False):
		for m, e, g in tips:
			w = 11 + (LINE * 1.4 if ink else 0); c.drawLine(x, y, *m, P(INK if ink else t, 255, w)); c.drawLine(*m, *e, P(INK if ink else t, 255, w - 2))
			q = skia.Path(); s = 6 if ink else 3.4; l = 19 if ink else 14; q.addPoly([(e[0] - math.sin(g) * s, e[1] + math.cos(g) * s), (e[0] + math.cos(g) * l, e[1] + math.sin(g) * l), (e[0] + math.sin(g) * s, e[1] - math.cos(g) * s)], True); c.drawPath(q, P(INK if ink else (214, 206, 164)))
	c.drawCircle(x, y, 12 + LINE * .6, P(INK)); c.drawCircle(x, y, 12, P(t))
def foot(x, y, t, dark):   # лягушачья лапа
	p = skia.Path(); p.moveTo(x + 14, y - 16); p.quadTo(x - 20, y - 24, x - 66, y - 6); p.quadTo(x - 76, y + 4, x - 62, y + 5); p.quadTo(x - 52, y, x - 46, y + 7); p.quadTo(x - 36, y + 1, x - 28, y + 8); p.quadTo(x - 14, y + 3, x + 16, y + 8); p.quadTo(x + 28, y - 4, x + 14, y - 16); p.close()
	shape(p, t, lambda: c.drawRect(skia.Rect.MakeLTRB(x - 90, y - 2, x + 40, y + 12), P(dark)))
	for dx in (-44, -26): c.drawLine(x + dx, y + 2, x + dx + 16, y - 9, P(INK, 200, 2.5))
def coin(x, y, r):
	c.drawCircle(x, y, r + LINE * .7, P(INK)); c.drawCircle(x, y, r, P((214, 142, 34))); c.drawCircle(x - 1.5, y - 1.5, r * .8, P((250, 200, 74))); c.drawCircle(x - 1, y - 1, r * .52, P((214, 142, 34), 255, 3)); c.drawCircle(x - r * .4, y - r * .45, r * .16, P((255, 246, 200)))

def weed(r):   # ряска — только на волосах
	for x, y, w in WEED:
		if r.random() < .42: x += r.uniform(-.5, .5) * w; oval(x, y, r.uniform(3.2, 5.5), r.uniform(2.4, 3.8), P(mix((96, 136, 58), (150, 178, 84), r.random())))
	WEED.clear()

# ── части: каждую игра двигает отдельно. Смотрит влево, земля на y = 640 ──
def back_hair():   # волосы за спиной, до колен
	WEED.clear()
	for i, (x, y, dx) in enumerate(((404, 560, 30), (436, 590, 46), (466, 548, 60), (374, 590, 10), (482, 486, 66), (448, 520, 44))): strand([(268, 190), (366 + dx, 236 + i * 6), (396 + dx, 400), (x + dx * .4, y)], 48, (HAIR_D, HAIR, HAIR_D, HAIR, HAIR_D, HAIR)[i])
	weed(random.Random(9))
def far_leg():
	limb([(356, 480), (268, 540), (322, 616)], 27, 19, SKIN_D, (56, 76, 60), SKIN); foot(322, 632, SKIN_D, (56, 76, 60))
def far_arm():   # тянется вперёд
	limb([(286, 372), (252, 470), (152, 402)], 23, 16, SKIN_D, (56, 76, 60), SKIN); hand(146, 398, 205, 24, 54, SKIN_D, (56, 76, 60), 22)
def near_leg():
	limb([(388, 490), (322, 560), (398, 616)], 30, 21, SKIN, SKIN_D, SKIN_L); foot(398, 634, SKIN, SKIN_D)
def body():   # мешковина на горбу, подол рваный
	r = random.Random(5)
	p = skia.Path(); p.moveTo(250, 338); p.cubicTo(300, 268, 420, 270, 444, 372); p.cubicTo(462, 440, 452, 480, 458, 528)
	for x, y in ((440, 512), (428, 548), (410, 520), (392, 556), (374, 522), (352, 550), (338, 516), (314, 544), (302, 508), (280, 524)): p.lineTo(x, y)
	p.cubicTo(270, 450, 246, 410, 250, 338); p.close()
	def dark(): q = skia.Path(); q.addPoly([(400, 270), (520, 260), (520, 600), (360, 600), (404, 440)], True); c.drawPath(q, P(RAG_D))
	def lit():
		for i in range(26): x = r.uniform(255, 440); y = r.uniform(330, 520); c.drawLine(x, y, x + r.uniform(-3, 3), y + r.uniform(12, 30), P(r.choice((RAG_L, RAG_D)), 190, 2))
		for i in range(60): x = r.uniform(300, 450); y = 300 + abs(r.gauss(0, 26)); oval(x, y, r.uniform(4, 9), r.uniform(3, 5), P(mix((58, 90, 48), (116, 146, 72), r.random())))   # мох на горбу
	shape(p, RAG, dark, lit)
	q = skia.Path(); q.addPoly([(322, 420), (362, 414), (368, 456), (328, 462)], True); shape(q, (92, 96, 84)); [c.drawLine(x, 408, x + 3, 421, P((190, 180, 140), 255, 3)) for x in (330, 344, 358)]   # заплата
	c.drawPath(smooth([(256, 466), (330, 486), (400, 484), (456, 468)], False), P(INK, 255, 20)); c.drawPath(smooth([(256, 466), (330, 486), (400, 484), (456, 468)], False), P((158, 132, 84), 255, 9))   # верёвка
def belt(i): x = (296, 326, 356)[i]; c.drawLine(x, 480, x + 1, 494, P(INK, 255, 4)); coin(x + 1, 505 + (i % 2) * 7, 12)   # краденые монеты
def head():
	r = random.Random(7)
	# голова: ухо, лицо, нос
	ear = smooth([(312, 246), (356, 186), (414, 160), (392, 218), (338, 274)]); shape(ear, SKIN, lambda: c.drawPath(smooth([(330, 246), (362, 204), (396, 178), (380, 214), (344, 256)]), P((92, 78, 64))))
	face = smooth([(150, 236), (160, 176), (220, 146), (290, 156), (328, 214), (318, 286), (270, 338), (208, 352), (164, 334), (150, 292)])
	def fs(): c.drawPath(smooth([(270, 130), (350, 170), (350, 330), (230, 380), (180, 350), (262, 318), (292, 250)]), P(SKIN_D))
	def fl(): [oval(x, y, q, q * .8, P(SKIN_D, 210)) for x, y, q in ((262, 296, 5), (278, 280, 3.5), (250, 282, 3), (180, 318, 3))]
	shape(face, SKIN, fs, fl)
	m = smooth([(150, 298), (184, 312), (232, 306), (272, 278), (262, 314), (222, 336), (178, 334)]); shape(m, (44, 22, 26), lambda: oval(214, 336, 30, 12, P((150, 66, 66))))   # ухмылка
	for x, y, h in ((176, 308, 13), (206, 310, 17), (244, 296, 13)): t = skia.Path(); t.addPoly([(x - 7, y - 2), (x + 7, y - 3), (x + 1, y + h)], True); c.drawPath(t, P(INK, 255, 4)); c.drawPath(t, P((224, 214, 168)))
	for x, y, q in ((176, 232, 27), (238, 226, 33)):   # глаза светятся
		c.drawCircle(x, y, q + LINE * .7, P(INK)); c.drawCircle(x, y, q, P((214, 216, 84))); c.drawCircle(x - 2, y - 2, q * .82, P((244, 244, 142))); oval(x - q * .3, y + 2, q * .2, q * .5, P(INK)); c.drawCircle(x - q * .46, y - q * .4, q * .17, P((255, 255, 240)))
	for x, y, q, k in ((176, 232, 27, 9), (238, 226, 33, -13)):
		c.save(); e = skia.Path(); e.addCircle(x, y, q); c.clipPath(e, doAntiAlias=True); lid = skia.Path(); lid.addPoly([(x - q - 4, y - q - 9), (x + q + 4, y - q - 9), (x + q + 4, y - q * .36 + k * .7), (x - q - 4, y - q * .36 - k * .7)], True); c.drawPath(lid, P(SKIN_D)); c.drawLine(x - q - 4, y - q * .36 - k * .7, x + q + 4, y - q * .36 + k * .7, P(INK, 255, 5)); c.restore()
	nose = skia.Path(); nose.moveTo(196, 236); nose.cubicTo(160, 236, 120, 258, 84, 312); nose.cubicTo(78, 330, 98, 332, 108, 318); nose.cubicTo(140, 300, 176, 306, 206, 284); nose.cubicTo(222, 266, 214, 240, 196, 236); nose.close()
	shape(nose, SKIN, lambda: c.drawPath(smooth([(80, 330), (130, 290), (190, 276), (226, 250), (226, 310), (120, 340)]), P(SKIN_D)), lambda: c.drawPath(smooth([(180, 246), (140, 262), (108, 296)], False), P(SKIN_L, 255, 6)))
	c.drawCircle(134, 264, 9 + 4, P(INK)); c.drawCircle(134, 264, 9, P((146, 116, 84))); c.drawLine(131, 256, 126, 242, P(INK, 255, 2.5))   # бородавка
	# чёлка тиной: дальние пряди, потом ближние
	top = (258, 134)
	for i, pts in enumerate((((236, 140), (160, 150), (142, 196), (150, 236)), ((262, 136), (330, 160), (344, 260), (318, 372)), ((262, 134), (346, 150), (376, 270), (356, 410)), ((250, 138), (196, 146), (166, 180), (150, 214)), ((256, 136), (238, 160), (212, 176), (204, 200)), ((264, 136), (284, 160), (280, 186), (268, 206)), ((268, 134), (314, 156), (322, 220), (300, 300)))):
		strand(pts, (34, 40, 44, 34, 32, 34, 38)[i], (HAIR_D, HAIR_D, HAIR, HAIR, HAIR, HAIR, HAIR)[i])
	cap = skia.Path(); cap.moveTo(168, 186); cap.cubicTo(176, 122, 214, 96, 258, 98); cap.cubicTo(312, 98, 346, 132, 354, 196)
	for x1, y1, x2, y2 in ((338, 176, 324, 168), (316, 196, 300, 162), (286, 182, 270, 158), (256, 178, 240, 158), (222, 184, 206, 164), (190, 196, 184, 172)): cap.quadTo(x1 + 8, y1 - 12, x1, y1); cap.quadTo(x2 + 6, y2 + 6, x2, y2)
	cap.close(); shape(cap, HAIR, lambda: c.drawPath(smooth([(290, 90), (370, 130), (366, 210), (318, 160)]), P(HAIR_D)))
	c.save(); c.clipPath(cap, doAntiAlias=True)
	for i in range(13): x = 176 + 14 * i; q = skia.Path(); q.moveTo(258, 100); q.quadTo((258 + x) / 2 + (x - 258) * .35, 112, x, 180); c.drawPath(q, P(HAIR_L if i % 2 else HAIR_D, 170, 3))
	c.restore()
	WEED.extend((r.uniform(196, 320), r.uniform(112, 140), 6) for _ in range(16))
	weed(r)
	# камышинка и кувшинка в волосах
	c.drawLine(300, 122, 356, 40, P(INK, 255, 10)); c.drawLine(300, 122, 356, 40, P((104, 122, 66), 255, 4)); c.save(); c.translate(356, 40); c.rotate(34); k = skia.RRect.MakeRectXY(skia.Rect.MakeLTRB(-9, -34, 9, 8), 9, 9); c.drawRRect(k, P(INK, 255, LINE * 1.6)); c.drawRRect(k, P((104, 66, 42))); c.drawLine(-3, -26, -3, 0, P((156, 108, 70), 255, 3)); c.restore()
	for i in (0, 6, 1, 5, 2, 4, 3):
		b = math.pi * (i + .5) / 7; x, y = 222 - math.cos(b) * 34, 116 - math.sin(b) * 34; c.save(); c.translate((222 + x) / 2, (116 + y) / 2); c.rotate(math.degrees(math.atan2(y - 116, x - 222))); oval(0, 0, 21, 10, P(INK)); oval(0, 0, 17.5, 6.8, P((236, 204, 218) if i % 2 else (250, 234, 240))); c.restore()
	c.drawCircle(222, 116, 11, P(INK)); c.drawCircle(222, 115, 7.5, P((246, 204, 92)))
def near_arm(): limb([(366, 372), (376, 494), (244, 450)], 28, 18, SKIN, SKIN_D, SKIN_L); hand(238, 448, 196, 21, 44, SKIN, SKIN_D, -14)
def prize(): coin(188, 430, 25)   # монета в лапе
def kikimora(): back_hair(); far_leg(); far_arm(); near_leg(); body(); [belt(i) for i in range(3)]; head(); prize(); near_arm()

# ── кадр ──
FW, FH = 1920, 1080
out = skia.Surface(FW, FH); c = out.getCanvas()
def scene():   # болото из игры, 1280×720
	A = os.path.join(ROOT, 'Assets', 'World', 'Swamp')
	for n, x in (('00', 0), ('01', -300), ('02', -420), ('03', -500), ('05', -200), ('06', -900), ('08', -640), ('09', -350)): c.drawImage(skia.Image.open(os.path.join(A, f'layer_{n}.png')), x, -247)
	c.drawRect(skia.Rect.MakeWH(1280, 720), P((4, 14, 22), 105))
def figure(path, x, h, flip=False):
	im = skia.Image.open(path); px = im.toarray()[:, :, 3]; ys = px.any(1).nonzero()[0]; xs = px.any(0).nonzero()[0]; s = h / (ys[-1] - ys[0]); w = (xs[-1] - xs[0]) * s
	c.save(); c.translate(x, 653); c.scale(-1 if flip else 1, 1); c.drawImageRect(im, skia.Rect.MakeLTRB(xs[0], ys[0], xs[-1] + 1, ys[-1] + 1), skia.Rect.MakeXYWH(-w / 2, -h, w, h), SM); c.restore()
def small_kik(x, y, h, flip=False): c.save(); c.translate(x, y); k = h / 600; c.scale(-k if flip else k, k); c.translate(-300, -640); kikimora(); c.restore()
c.save(); c.scale(1.5, 1.5); scene()
# справа — в игре: из воды и на тропе
c.save(); c.clipRect(skia.Rect.MakeLTRB(0, 0, 1280, 606)); small_kik(1120, 668, 122); c.restore()
for q, a in ((52, 150), (76, 90), (102, 50)): c.drawOval(skia.Rect.MakeLTRB(1106 - q, 606 - q * .14, 1106 + q, 606 + q * .14), P((160, 206, 180), a, 1.8))
if len(sys.argv) > 2: figure(sys.argv[1], 700, 112); figure(sys.argv[2], 1215, 106)
small_kik(860, 653, 122)
c.restore()
# слева — крупно
c.drawRect(skia.Rect.MakeWH(900, FH), skia.Paint(Shader=skia.GradientShader.MakeLinear([(640, 0), (900, 0)], [col((8, 24, 28), 235), col((8, 24, 28), 0)])))
glow(400, 470, 460, (60, 120, 90), 90); c.save(); c.translate(-10, 60); c.scale(1.42, 1.42); oval(330, 646, 170, 12, P((2, 8, 10), 170, blur=6)); kikimora(); c.restore()
c.drawRect(skia.Rect.MakeWH(FW, FH), skia.Paint(Shader=skia.GradientShader.MakeRadial((FW / 2, FH * .5), 1150, [col((0, 0, 0), 0), col((0, 0, 0), 0), col((2, 10, 14), 190)], [0, .55, 1])))
out.makeImageSnapshot().save(os.path.join(HERE, 'kikimora_design.png'), skia.kPNG); print('Готово: tools/kikimora/kikimora_design.png')
