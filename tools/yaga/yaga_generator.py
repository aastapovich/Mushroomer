# Части Бабы-яги для игры → Assets/Enemy/Yaga. Рисунок — из yaga_design.py.
# Запуск:  python3 tools/yaga/yaga_generator.py   Печатает углы частей: они продублированы в Mobs/yaga_rig.gd
import os
HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'yaga_design.py'), encoding='utf-8') as f: exec(f.read().split('# ── кадр ──')[0])
OUT = os.path.join(ROOT, 'Assets', 'Enemy', 'Yaga'); os.makedirs(OUT, exist_ok=True)
PAD, spots = 200, {}
def part(name, draw):
	global c
	s = skia.Surface(1000, 1000); c = s.getCanvas(); c.clear(0); c.translate(PAD, PAD); draw()
	px = s.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType); al = px[:, :, 3]; ys, xs = al.any(1).nonzero()[0], al.any(0).nonzero()[0]; x0, y0, x1, y1 = xs[0] - 1, ys[0] - 1, xs[-1] + 2, ys[-1] + 2
	skia.Image.fromarray(px[y0:y1, x0:x1].copy(), colorType=skia.kRGBA_8888_ColorType).save(os.path.join(OUT, name + '.png'), skia.kPNG); spots[name] = (x0 - PAD, y0 - PAD)
def sleeve(a, b, w0, w1, t, dark, light):   # половина рукава: плечо или предплечье
	m = [(a[0] + (b[0] - a[0]) * i / 60, a[1] + (b[1] - a[1]) * i / 60, (w0 + (w1 - w0) * i / 60) / 2) for i in range(61)]
	for x, y, r in m: c.drawCircle(x, y, r + LINE * .75, P(INK))
	for x, y, r in m: c.drawCircle(x, y, r, P(t))
	for x, y, r in m: c.drawCircle(x + r * .4, y + r * .4, r * .5, P(dark))
	for x, y, r in m[6:-6]: c.drawCircle(x - r * .5, y - r * .45, r * .17, P(light))
S1, E1, H1 = (356, 284), (363, 370), on(.53)      # ближняя рука: плечо, локоть, кисть
S2, E2, H2 = (276, 286), (250, 356), on(.2)       # дальняя
def near_fore(): sleeve(E1, H1, 24, 18, PLUM, PLUM_D, PLUM_L); x, y = H1; line([(x + 15, y - 17), (x + 21, y + 4)], 7, (184, 142, 62))
def dress():   # подол и передник, когда стоит на земле
	p = skia.Path(); p.moveTo(398, 346); p.cubicTo(350, 330, 300, 332, 268, 350); p.cubicTo(254, 390, 246, 420, 238, 446)
	for x, y in ((254, 438), (268, 456), (286, 440), (304, 460), (324, 444), (344, 462), (364, 444), (384, 460), (404, 440), (422, 450)): p.lineTo(x, y)
	p.cubicTo(416, 410, 408, 372, 398, 346); p.close()
	shape(p, PLUM_D, lambda: c.drawPath(smooth([(372, 330), (440, 330), (440, 480), (380, 470)]), P((44, 32, 52))), lambda: [c.drawPath(smooth([(x + 6, 350), (x, 390), (x - 6, 450)], False), P(PLUM, 255, 3.4)) for x in (262, 352, 376)])
	a = skia.Path(); a.moveTo(280, 344); a.lineTo(338, 342); a.lineTo(338, 432); a.lineTo(322, 442); a.lineTo(306, 430); a.lineTo(290, 442); a.lineTo(272, 430); a.close()
	shape(a, (196, 184, 152), lambda: c.drawRect(skia.Rect.MakeLTRB(320, 330, 344, 450), P((158, 146, 124))), lambda: [c.drawLine(266, y, 344, y, P(RED, 255, 3.4)) for y in (412, 420)])
	q = skia.Path(); q.addPoly([(290, 366), (316, 363), (319, 390), (293, 393)], True); shape(q, (184, 142, 62)); [c.drawLine(x, 358, x + 2, 368, P(BONE, 255, 2.4)) for x in (297, 305, 313)]
def leg2():   # вторая нога — живая, в полосатом чулке
	line([(218, 404), (199, 494)], 17, (196, 184, 152)); [c.drawLine(218 - 19 * k - 8, 404 + 90 * k - 1, 218 - 19 * k + 8, 404 + 90 * k + 3, P(RED_D, 255, 6)) for k in (.15, .35, .55, .75, .95)]
	b = skia.Path(); b.moveTo(180, 488); b.lineTo(217, 496); b.lineTo(210, 540); b.quadTo(206, 556, 184, 552); b.lineTo(146, 545); b.quadTo(128, 536, 140, 523); b.quadTo(158, 515, 172, 519); b.close(); shape(b, (88, 90, 96), lambda: c.drawPath(smooth([(140, 540), (182, 542), (208, 512), (216, 560), (140, 560)]), P((64, 66, 74)))); line([(180, 490), (216, 499)], 6, GREY_D)
def lamps():   # светится и ночью: зелья и глаза черепа
	potions(); x, y = 334, 552
	for d in (-9.6, 9.6): glow(x + d, y - 3.2, 26, (255, 150, 60), 150); c.drawCircle(x + d, y - 3.2, 4.5, P((255, 168, 60))); c.drawCircle(x + d, y - 3.2, 2, P((255, 240, 180)))
for n, d in (('mortar_back', mortar_back), ('hair', hair), ('leg2', leg2), ('torso', lambda: (neck(), body())), ('mortar', lambda: (mortar(), skull())), ('lamps', lamps), ('leg', leg), ('dress', dress), ('skirt', skirt), ('head', head),
	('far_upper', lambda: sleeve(S2, E2, 26, 20, PLUM_D, (44, 32, 52), PLUM)), ('far_fore', lambda: sleeve(E2, H2, 20, 15, PLUM_D, (44, 32, 52), PLUM)), ('broom', broom), ('far_fist', lambda: fist(.2, SKIN_D, (106, 80, 78), SKIN)),
	('near_upper', lambda: sleeve(S1, E1, 30, 24, PLUM, PLUM_D, PLUM_L)), ('near_fore', near_fore), ('near_fist', lambda: fist(.53, SKIN, SKIN_D, SKIN_L))): part(n, d)
print('const SPOTS := {' + ', '.join('"%s": Vector2(%d, %d)' % (n, *p) for n, p in spots.items()) + '}'); print('кисти', H1, H2)
for n, t in (('poison', POISON), ('sleep', SLEEP), ('fire', FIRE)):   # склянки в полёте: середина картинки — середина склянки
	s = skia.Surface(140, 140); c = s.getCanvas(); c.clear(0); flask(70, 48, 1, t); s.makeImageSnapshot().save(os.path.join(OUT, 'flask_%s.png' % n), skia.kPNG)
s = skia.Surface(260, 260); c = s.getCanvas(); c.clear(0); c.saveLayer(None, skia.Paint(ColorFilter=skia.ColorFilters.Blend(col((255, 255, 255)), skia.BlendMode.kSrcIn))); c.scale(.4, .4); c.translate(0, -20)   # тень на луне
flask = lambda *a: None; glow = lambda *a: None; yaga(); c.restore(); s.makeImageSnapshot().save(os.path.join(OUT, 'shadow.png'), skia.kPNG)
