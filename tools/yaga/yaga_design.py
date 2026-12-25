# Эскиз Бабы-яги в ступе: крупно и в игре над болотом. Один неподвижный кадр, в игру не входит.
# Запуск:  python3 tools/yaga/yaga_design.py [герой.png]  → tools/yaga/yaga_design.png
import os
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..', '..')
__file__ = os.path.join(ROOT, 'tools', 'kikimora', 'kikimora_design.py')   # кисти у них общие
with open(__file__, encoding='utf-8') as f: exec(f.read().split('# ── части:')[0])
HERE = os.path.join(ROOT, 'tools', 'yaga')
SKIN, SKIN_D, SKIN_L = (198, 166, 132), (146, 112, 98), (228, 202, 164)
RED, RED_D, RED_L = (172, 46, 44), (112, 28, 40), (214, 88, 62)
PLUM, PLUM_D, PLUM_L = (92, 66, 96), (60, 42, 68), (124, 94, 124)
WOOD, WOOD_D, WOOD_L = (126, 90, 60), (80, 56, 44), (166, 126, 82)
GREY, GREY_D, GREY_L = (168, 168, 164), (116, 118, 122), (212, 212, 204)
BONE, BONE_D = (226, 218, 188), (168, 156, 128)
IRON, IRON_D, IRON_L = (92, 96, 104), (56, 58, 68), (150, 156, 162)
POISON, SLEEP, FIRE = (118, 216, 84), (160, 104, 220), (240, 140, 52)

def line(pts, w, t): q = smooth(pts, False) if len(pts) > 2 else skia.Path().moveTo(*pts[0]).lineTo(*pts[1]); c.drawPath(q, P(INK, 255, w + LINE * 1.5)); c.drawPath(q, P(t, 255, w))
def lock(pts, w, t):   # прядь седых волос: сходит на нет
	n = 260; g = skia.PathMeasure(smooth(pts, False), False); L = g.getLength(); dots = [(g.getPosTan(L * i / n)[0], w * (1 - (i / n) ** 1.6 * .92) / 2) for i in range(n + 1)]
	[c.drawCircle(q.x(), q.y(), r + LINE * .5, P(INK)) for q, r in dots]; [c.drawCircle(q.x(), q.y(), r, P(t)) for q, r in dots]; [c.drawCircle(q.x() - r * .3, q.y() - r * .3, r * .25, P(GREY_L)) for q, r in dots[20:190]]
def flask(x, y, k, t, ang=0):   # склянка: пробка, горлышко, зелье светится
	c.save(); c.translate(x, y); c.rotate(ang); c.scale(k, k); glow(0, 34, 62, t, 90)
	c.drawRoundRect(skia.Rect.MakeLTRB(-8, -16, 8, 2), 3, 3, P(INK, 255, LINE)); c.drawRoundRect(skia.Rect.MakeLTRB(-8, -16, 8, 2), 3, 3, P((150, 108, 70)))
	p = skia.Path(); p.moveTo(-9, 0); p.lineTo(-8, 14); p.cubicTo(-34, 22, -34, 60, 0, 60); p.cubicTo(34, 60, 34, 22, 8, 14); p.lineTo(9, 0); p.close()
	shape(p, mix(t, (30, 40, 50), .72), None, lambda: (c.drawRect(skia.Rect.MakeLTRB(-40, 30, 40, 70), P(t)), oval(0, 30, 24, 4, P(mix(t, (255, 255, 255), .45))), [c.drawCircle(a, b, q, P(mix(t, (255, 255, 255), .5))) for a, b, q in ((-8, 44, 3), (6, 50, 2.4), (10, 39, 2))]))
	c.drawPath(smooth([(-17, 28), (-20, 38), (-15, 48)], False), P((255, 255, 255), 190, 3)); c.restore()

# ── части: смотрит влево, низ ступы на y = 640. Поза — по образцу автора: сидит на высокой ступе, правит помелом ──
LINE = 5
GRIP, TAIL = (126, 270), (424, 506)   # черенок помела
def on(k): return (GRIP[0] + (TAIL[0] - GRIP[0]) * k, GRIP[1] + (TAIL[1] - GRIP[1]) * k)
def broom():
	line([GRIP, TAIL], 10, WOOD); c.drawLine(GRIP[0] + 2, GRIP[1] - 2, TAIL[0] + 2, TAIL[1] - 2, P(WOOD_L, 255, 3))
	r = random.Random(4); c.save(); c.translate(*TAIL); c.rotate(math.degrees(math.atan2(TAIL[1] - GRIP[1], TAIL[0] - GRIP[0])) + 6)
	p = skia.Path(); p.moveTo(-6, -11); p.cubicTo(24, -17, 62, -44, 128, -50); end = [(118, -38), (142, -33), (126, -20), (152, -14), (132, -3), (156, 6), (132, 14), (148, 26), (124, 30), (134, 44), (112, 42)]; [p.lineTo(*e) for e in end]; p.cubicTo(66, 38, 24, 17, -6, 11); p.close()
	def twigs():
		for i in range(19): k = (i - 9) / 9; c.drawPath(smooth([(0, k * 8), (50, k * 24), (142, k * 45 + r.uniform(-3, 3))], False), P(((104, 74, 46), (188, 148, 88), (120, 88, 54))[i % 3], 255, 2.6))
	shape(p, (154, 116, 68), lambda: c.drawPath(smooth([(-10, 4), (60, 12), (160, 12), (160, 60), (60, 50), (-10, 20)]), P((122, 88, 54))), twigs)
	for x in (4, 16): c.drawLine(x, -13 - x * .25, x, 13 + x * .25, P(INK, 255, 11)); c.drawLine(x, -12 - x * .25, x, 12 + x * .25, P((196, 60, 50), 255, 5.5))
	c.restore()
def fist(k, t, dark, light, back=False):   # кулак на черенке: четыре пальца, большой сверху
	x, y = on(k); a = math.atan2(TAIL[1] - GRIP[1], TAIL[0] - GRIP[0]); c.save(); c.translate(x, y); c.rotate(math.degrees(a))
	for ink in (1, 0):
		for i in range(4): q = -15 + i * 10; c.drawLine(q, -9, q - 1, 8 - abs(i - 1.5), P(INK if ink else t, 255, 9.5 + ink * LINE * 1.6))
	for i in range(4): q = -15 + i * 10; c.drawLine(q + 2.5, 0, q + 2, 7 - abs(i - 1.5), P(dark, 255, 2.6)); c.drawLine(q - 1, 9.5 - abs(i - 1.5), q - 1.5, 12 - abs(i - 1.5), P((236, 220, 170), 255, 4))
	for i in range(3): q = -10 + i * 10; c.drawLine(q, -8, q - 1, 7, P(INK, 255, 2.2))
	c.restore()
def mortar_back(): oval(330, 404, 95 + LINE * .7, 19 + LINE * .7, P(INK)); oval(330, 404, 95, 19, P((40, 28, 28)))
def mortar():   # высокая ступа из дощечек, три обруча
	r = random.Random(6); half = lambda y: 95 - (y - 404) / 236 * 29; bow = lambda y: 19 - (y - 404) / 236 * 5
	def ring(y0, y1, grow=0):
		p = skia.Path(); a, b = half(y0) + grow, half(y1) + grow; p.moveTo(330 - a, y0); p.quadTo(330, y0 + bow(y0) * 2, 330 + a, y0); p.lineTo(330 + b, y1); p.quadTo(330, y1 + bow(y1) * 2, 330 - b, y1); p.close(); return p
	def staves():
		N = 9
		for i in range(N):
			a0, a1 = -math.pi / 2 + math.pi * i / N, -math.pi / 2 + math.pi * (i + 1) / N; q = skia.Path(); q.addPoly([(330 + math.sin(a0) * half(400), 390), (330 + math.sin(a1) * half(400), 390), (330 + math.sin(a1) * half(650), 670), (330 + math.sin(a0) * half(650), 670)], True)
			c.drawPath(q, P(mix(mix(WOOD_L, WOOD, min(1, i / 4)), WOOD_D, max(0, (i - 4) / 4) * .9 + r.uniform(0, .16))))
			for j in range(3): k = r.uniform(a0 + .06, a1 - .06); y = r.uniform(430, 600); c.drawLine(330 + math.sin(k) * half(y), y, 330 + math.sin(k) * half(y + 34), y + r.uniform(16, 36), P(WOOD_D, 150, 1.8))
		for i in range(1, N): a = -math.pi / 2 + math.pi * i / N; c.drawLine(330 + math.sin(a) * half(400), 400, 330 + math.sin(a) * half(650), 660, P(INK, 225, 2.6))
		for i in range(60): a = r.uniform(-1.5, 1.5); oval(330 + math.sin(a) * 66, 640 + 12 * math.cos(a) - abs(r.gauss(0, 8)), r.uniform(3, 6), r.uniform(2, 3.4), P(mix((58, 88, 48), (122, 150, 74), r.random())))
	shape(ring(404, 634), WOOD, None, staves)
	shape(ring(402, 416, 5), WOOD_L, lambda: c.drawRect(skia.Rect.MakeLTRB(378, 390, 450, 470), P(WOOD)))
	for y in (448, 588):
		shape(ring(y, y + 15, 2), IRON, lambda: (c.drawRect(skia.Rect.MakeLTRB(368, y - 10, 450, y + 60), P(IRON_D)), c.drawPath(smooth([(330 - half(y), y + 4), (330, y + bow(y) + 5), (330 + half(y), y + 4)], False), P(IRON_L, 150, 2.4))))
		for a in (-1.0, 0, 1.0): c.drawCircle(330 + math.sin(a) * half(y), y + 7 + bow(y) * math.cos(a), 3.4, P(IRON_L))
def skull():   # череп на ступе светит вперёд
	x, y = 334, 552; glow(x, y, 80, (255, 150, 60), 110); c.save(); c.translate(x, y); c.scale(.8, .8); x = y = 0
	p = smooth([(-32, -6), (-26, -32), (0, -41), (26, -32), (32, -6), (22, 12), (16, 30), (-16, 30), (-22, 12)]); shape(p, BONE, lambda: c.drawRect(skia.Rect.MakeLTRB(12, -60, 50, 50), P(BONE_D)))
	for d in (-12, 12): oval(d, -5, 9.5, 10.5, P(INK)); c.drawCircle(d, -4, 5.6, P((255, 168, 60))); c.drawCircle(d, -4, 2.4, P((255, 240, 180)))
	n = skia.Path(); n.addPoly([(0, 6), (-4.5, 14), (4.5, 14)], True); c.drawPath(n, P(INK)); [c.drawLine(d, 20, d, 29, P(INK, 255, 2.4)) for d in (-8, 0, 8)]; c.restore()
def potions(): [(line([(x, y - 18), (x, y - 6)], 2.4, (190, 160, 104)), flask(x, y, .46, t, a)) for x, y, t, a in ((262, 483, SLEEP, 7), (292, 488, FIRE, -4))]
def leg():   # костяная нога в старом валенке, свисает через край
	for ink in (LINE * .75, 0):
		t = INK if ink else BONE; c.drawLine(218, 404, 198, 494, P(t, 255, 10 + ink * 2))
		for x, y, q in ((212, 400, 8.5), (225, 403, 8.5), (193, 492, 7), (204, 494, 7)): c.drawCircle(x, y, q + ink, P(t))
	c.drawLine(221, 414, 205, 486, P(BONE_D, 255, 3))
	b = skia.Path(); b.moveTo(180, 488); b.lineTo(217, 496); b.lineTo(210, 540); b.quadTo(206, 556, 184, 552); b.lineTo(146, 545); b.quadTo(128, 536, 140, 523); b.quadTo(158, 515, 172, 519); b.close()
	shape(b, GREY_D, lambda: c.drawPath(smooth([(140, 540), (182, 542), (208, 512), (216, 560), (140, 560)]), P((84, 86, 92))), lambda: [c.drawCircle(a, d, 1.4, P(GREY, 200)) for a, d in ((186, 506), (195, 518), (182, 526), (166, 530), (198, 532))])
	q = skia.Path(); q.addPoly([(147, 526), (163, 523), (165, 537), (149, 538)], True); shape(q, RED); line([(180, 490), (216, 499)], 6, GREY)
def skirt():   # юбка на колене и передник с заплатой, край рваный
	p = skia.Path(); p.moveTo(396, 350); p.cubicTo(340, 330, 264, 336, 218, 362); p.cubicTo(196, 376, 192, 398, 200, 414)
	for x, y in ((212, 404), (224, 420), (238, 406), (254, 424), (270, 410), (288, 428), (306, 414), (324, 432), (342, 416), (362, 430), (380, 414), (404, 420)): p.lineTo(x, y)
	p.cubicTo(416, 396, 412, 366, 396, 350); p.close()
	shape(p, PLUM_D, lambda: c.drawRect(skia.Rect.MakeLTRB(372, 320, 430, 440), P((44, 32, 52))), lambda: [c.drawPath(smooth([(x + 26, 344), (x + 6, 372), (x, 420)], False), P(PLUM, 255, 3.4)) for x in (222, 250, 344, 368)])
	a = skia.Path(); a.moveTo(262, 344); a.quadTo(300, 334, 334, 342); a.lineTo(330, 436); a.lineTo(314, 446); a.lineTo(300, 434); a.lineTo(284, 446); a.lineTo(268, 432); a.close()
	shape(a, (196, 184, 152), lambda: c.drawRect(skia.Rect.MakeLTRB(314, 330, 340, 450), P((158, 146, 124))), lambda: [c.drawLine(262, y, 340, y + 2, P(RED, 255, 3.4)) for y in (416, 424)])
	q = skia.Path(); q.addPoly([(278, 366), (306, 362), (310, 390), (282, 394)], True); shape(q, (184, 142, 62)); [c.drawLine(x, 358, x + 2, 368, P(BONE, 255, 2.4)) for x in (285, 294, 302)]
def body():   # сутулая спина, душегрейка, шаль
	p = smooth([(258, 262), (302, 226), (356, 232), (396, 286), (406, 350), (392, 382), (280, 380), (268, 336), (250, 296)])
	shape(p, PLUM, lambda: c.drawPath(smooth([(366, 220), (430, 260), (430, 400), (350, 396), (368, 330)]), P(PLUM_D)), lambda: c.drawPath(smooth([(266, 280), (276, 320), (284, 372)], False), P(PLUM_L, 255, 4)))
	[(c.drawCircle(x, y, 6, P(INK)), c.drawCircle(x, y, 3.8, P((226, 178, 74)))) for x, y in ((278, 306), (284, 330))]
	s = skia.Path(); s.moveTo(254, 268); s.cubicTo(290, 212, 372, 206, 412, 292); [s.lineTo(*e) for e in ((410, 328), (396, 308), (386, 334), (370, 306), (356, 328), (340, 298), (324, 316), (310, 288), (292, 304), (280, 280), (262, 290))]; s.close()
	shape(s, (112, 122, 92), lambda: c.drawPath(smooth([(366, 200), (440, 260), (424, 350), (380, 340), (384, 280)]), P((78, 86, 70))), lambda: [c.drawPath(smooth(q, False), P((152, 160, 118), 220, 2.4)) for q in (((268, 272), (320, 246), (392, 290)), ((276, 284), (324, 264), (394, 306)))])
def near_arm(): x, y = on(.53); limb([(356, 284), (398, 402), (x + 18, y - 4)], 30, 19, PLUM, PLUM_D, PLUM_L); line([(x + 24, y - 14), (x + 27, y + 8)], 7, (184, 142, 62)); fist(.53, SKIN, SKIN_D, SKIN_L)
def hair():   # седые космы летят назад
	for i, (dx, dy, bend, w) in enumerate(((104, 150, 20, 24), (60, 132, 16, 24), (184, 100, 2, 20), (120, 96, 6, 22), (176, 70, -4, 22), (96, 134, 14, 24), (206, 32, -12, 20), (150, 112, 0, 24), (190, -8, -16, 18), (134, 52, -8, 24), (168, 8, -14, 22), (76, 116, 14, 22))):
		x, y = 272, 160 + (i % 3) * 14; lock([(x, y), (x + dx * .4, y + dy * .2 - 10 + bend), (x + dx * .75, y + dy * .75 + bend), (x + dx, y + dy * .95 - bend)], w, (GREY_D, GREY, GREY_D, GREY)[i % 4])
def head():   # сухое лицо, длинный острый нос, хитрая усмешка
	c.save(); c.translate(238, 182); c.rotate(-3); c.scale(1.08, 1.08)
	ear = smooth([(40, -14), (56, -26), (66, -12), (58, 10), (44, 14)]); 
	face = smooth([(-54, -30), (-48, -62), (-8, -78), (42, -66), (60, -20), (54, 26), (26, 56), (-10, 78), (-40, 94), (-62, 94), (-66, 80), (-50, 66), (-52, 46), (-58, 12)])
	def fs(): c.drawPath(smooth([(34, -80), (80, -40), (70, 50), (0, 100), (-60, 104), (-60, 90), (-14, 68), (22, 36), (36, -10)]), P(SKIN_D)); oval(14, 20, 15, 8, P((206, 116, 98), 110)); c.drawPath(smooth([(0, 28), (10, 40), (8, 54)], False), P(SKIN_D, 255, 3))
	shape(face, SKIN, fs, lambda: [c.drawPath(smooth(q, False), P(SKIN_D, 230, 2.4)) for q in (((-20, 8), (-6, 12), (10, 6)), ((-16, 14), (-4, 17), (8, 13)))])
	shape(ear, SKIN, lambda: c.drawPath(smooth([(50, -14), (60, -14), (56, 4), (48, 6)]), P(SKIN_D))); c.drawCircle(52, 24, 9, P(INK, 255, 7)); c.drawCircle(52, 24, 9, P((236, 186, 76), 255, 3.4))   # серьга
	c.drawPath(smooth([(-58, 52), (-34, 57), (-8, 50), (12, 32)], False), P(INK, 255, 4.4)); c.drawPath(smooth([(8, 28), (15, 31), (18, 37)], False), P(INK, 255, 3))
	t = skia.Path(); t.addPoly([(-30, 55), (-19, 53), (-23, 68)], True); c.drawPath(t, P(INK, 255, 4)); c.drawPath(t, P((240, 222, 150)))   # единственный зуб
	for x, y, q in ((-41, -14, 10.5), (-6, -14, 15)):
		c.drawCircle(x, y, q + LINE * .6, P(INK)); c.drawCircle(x, y, q, P((242, 238, 216))); c.drawCircle(x - q * .3, y + 1, q * .56, P((230, 132, 38))); c.drawCircle(x - q * .34, y + 1, q * .27, P(INK)); c.drawCircle(x - q * .5, y - q * .24, q * .16, P((255, 255, 250)))
		c.save(); e = skia.Path(); e.addCircle(x, y, q); c.clipPath(e, doAntiAlias=True); lid = skia.Path(); lid.addPoly([(x - 20, y - 20), (x + 20, y - 20), (x + 20, y - q * .62), (x - 20, y - q * .2)], True); c.drawPath(lid, P(SKIN_D)); c.drawLine(x - 20, y - q * .2, x + 20, y - q * .62, P(INK, 255, 3.6)); c.restore()
	nose = skia.Path(); nose.moveTo(-30, -18); nose.cubicTo(-48, -30, -66, -20, -84, 0); nose.cubicTo(-104, 20, -118, 36, -124, 56); nose.quadTo(-124, 64, -116, 60); nose.cubicTo(-98, 42, -80, 36, -58, 34); nose.cubicTo(-34, 32, -22, 8, -30, -18); nose.close()
	shape(nose, SKIN, lambda: c.drawPath(smooth([(-126, 66), (-92, 26), (-60, 18), (-24, 0), (-24, 40), (-70, 46)]), P(SKIN_D)), lambda: c.drawPath(smooth([(-46, -16), (-70, -4), (-96, 24)], False), P(SKIN_L, 255, 4.5)))
	c.drawPath(smooth([(-48, 26), (-40, 20), (-42, 12)], False), P(INK, 255, 2.8)); c.drawCircle(-78, 2, 6.6, P(INK)); c.drawCircle(-78, 2, 4, P((150, 98, 80)))   # ноздря, бородавка
	for pts in (((-58, -32), (-46, -34), (-32, -24)), ((-22, -24), (0, -40), (24, -34))): line(pts, 6.5, GREY)
	# косынка узлом назад, концы летят
	for q in ([(56, -44), (92, -70), (132, -66), (118, -52), (128, -36), (92, -40)], [(56, -38), (88, -26), (112, 0), (94, 0), (84, 14), (66, -10)]): shape(smooth(q), RED_D)
	k = skia.Path(); k.moveTo(-62, -40); k.cubicTo(-62, -84, -30, -110, 8, -108); k.cubicTo(48, -106, 70, -76, 66, -34); k.cubicTo(40, -58, -20, -64, -62, -40); k.close()
	def flowers():
		for x, y, q in ((-36, -72, 7), (-6, -86, 8), (26, -78, 8), (48, -58, 7), (12, -102, 5), (-22, -98, 4.5), (46, -88, 5)):
			for i in range(5): a = i * math.tau / 5 + x; c.drawCircle(x + math.cos(a) * q * .62, y + math.sin(a) * q * .62, q * .42, P((240, 200, 100)))
			c.drawCircle(x, y, q * .34, P((252, 242, 216)))
	shape(k, RED, lambda: c.drawPath(smooth([(24, -116), (90, -90), (80, -20), (50, -40), (44, -76)]), P(RED_D)), lambda: (c.drawPath(smooth([(-54, -62), (-34, -88), (-4, -100)], False), P(RED_L, 255, 4)), flowers()))
	c.drawCircle(62, -40, 9 + LINE * .6, P(INK)); c.drawCircle(62, -40, 8.5, P(RED)); c.drawCircle(60, -43, 2.6, P(RED_L))
	for q, w, t in ((((-46, -52), (-60, -42), (-64, -24)), 8, GREY), (((36, -52), (46, -30), (42, 2)), 9, GREY)): lock(q, w, t)
	c.restore()
def neck(): limb([(318, 262), (296, 250), (262, 214)], 40, 34, SKIN_D, (120, 90, 82), SKIN_D)
def yaga(): mortar_back(); hair(); neck(); body(); mortar(); potions(); skull(); leg(); skirt(); head(); far_arm(); near_arm()
def far_arm(): far_sleeve(); broom(); fist(.2, SKIN_D, (106, 80, 78), SKIN)
def far_sleeve(): limb([(276, 286), (222, 356), (on(.2)[0] + 14, on(.2)[1] + 14)], 24, 15, PLUM_D, (44, 32, 52), PLUM)

# ── кадр ──
FW, FH = 1920, 1080
out = skia.Surface(FW, FH); c = out.getCanvas()
def scene():   # болото из игры, 1280×720
	A = os.path.join(ROOT, 'Assets', 'World', 'Swamp')
	for n, x in (('00', 0), ('01', -300), ('02', -420), ('03', -500), ('05', -200), ('06', -900), ('08', -640), ('09', -350)): c.drawImage(skia.Image.open(os.path.join(A, f'layer_{n}.png')), x, -247)
	c.drawRect(skia.Rect.MakeWH(1280, 720), P((4, 14, 22), 105))
def figure(path, x, h):
	im = skia.Image.open(path); px = im.toarray()[:, :, 3]; ys = px.any(1).nonzero()[0]; xs = px.any(0).nonzero()[0]; s = h / (ys[-1] - ys[0]); w = (xs[-1] - xs[0]) * s
	c.drawImageRect(im, skia.Rect.MakeLTRB(xs[0], ys[0], xs[-1] + 1, ys[-1] + 1), skia.Rect.MakeXYWH(x - w / 2, 667 - h, w, h), SM)
def small(x, y, h, ang=0): c.save(); c.translate(x, y); c.rotate(ang); k = h / 600; c.scale(k, k); c.translate(-330, -640); yaga(); c.restore()
c.save(); c.scale(1.5, 1.5); scene()
c.drawCircle(1130, 120, 62, P((226, 232, 214))); glow(1130, 120, 190, (120, 150, 140), 120)   # тень в ступе на луне
c.saveLayer(None, skia.Paint(ColorFilter=skia.ColorFilters.Blend(col((16, 26, 34)), skia.BlendMode.kSrcIn))); small(1128, 150, 66, -8); c.restore()
small(960, 424, 215, -7)
for i in range(9): k = i / 8; oval(866 - 42 * k + 6 * math.sin(i), 410 + 132 * k, 2 + 2.4 * k, 2 + 2.4 * k, P(POISON, 50 + 130 * k))
flask(822, 548, .42, POISON, 24)
for q, a in ((58, 70), (38, 120)): oval(812, 664, q, q * .14, P(POISON, a, 1.8))   # сюда упадёт
if len(sys.argv) > 1: figure(sys.argv[1], 730, 114)
c.restore()
c.drawRect(skia.Rect.MakeWH(980, FH), skia.Paint(Shader=skia.GradientShader.MakeLinear([(700, 0), (980, 0)], [col((8, 24, 28), 238), col((8, 24, 28), 0)])))
glow(440, 520, 520, (70, 90, 120), 90); c.save(); c.translate(-70, 50); c.scale(1.46, 1.46); yaga(); c.restore()
c.drawRect(skia.Rect.MakeWH(FW, FH), skia.Paint(Shader=skia.GradientShader.MakeRadial((FW / 2, FH * .5), 1150, [col((0, 0, 0), 0), col((0, 0, 0), 0), col((2, 10, 14), 190)], [0, .55, 1])))
out.makeImageSnapshot().save(os.path.join(HERE, 'yaga_design.png'), skia.kPNG); print('Готово: tools/yaga/yaga_design.png')
