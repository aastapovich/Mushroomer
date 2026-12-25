# Эскиз хромого Короля скелетов с бадиком вместо меча (придумал автор): крупно и в игре рядом с Лукьяном. Один неподвижный кадр, в игру не входит.
# Запуск:  python3 tools/kinghouse/limping_king_design.py [герой.png скелет.png]  → tools/kinghouse/limping_king_design.png
import os
HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'king_house_design.py'), encoding='utf-8') as f: exec(f.read().split("if __name__ == '__main__'")[0])
Bn, Bl, Bd = 0xa9ae98, 0xd3d6c0, 0x6d7566      # кость, свет, тень
WOOD, IRON = (0x5a3d26, 0x8a6240, 0x33210f), 0x7d8790
LINE = 5.4

def shape(a, col, *v, t=0., shade=None, ink=LINE):   # заливка с тенью внутри и толстым контуром
	q = a.path(v, True, t); a.c.drawPath(q, a.p(INK, ink * 2)); a.c.drawPath(q, a.p(col))
	if shade: inside(a, q); shade(); a.c.restore()
	return q
def tube(a, col, w, *v, t=.17, hi=None, lo=None):
	a.line(INK, w + LINE * 2, *v, t=t); a.line(col, w, *v, t=t)
	if lo: a.line(lo, w * .34, *[c + (w * .3 if i % 2 == 0 else w * .1) for i, c in enumerate(v)], t=t)
	if hi: a.line(hi, w * .22, *[c - (w * .24 if i % 2 == 0 else 0) for i, c in enumerate(v)], t=t)
def bone(a, x, y, x2, y2, w=12, dark=False):    # кость с головками на концах
	k = .74 if dark else 1; c = lambda v: mixc(v, 0x0c1210, 0 if not dark else .34); L = math.hypot(x2 - x, y2 - y); nx, ny = -(y2 - y) / L, (x2 - x) / L; ends = [(px + nx * s * w * .42, py + ny * s * w * .42) for px, py in ((x, y), (x2, y2)) for s in (-1, 1)]
	for ink in (LINE, 0):
		a.line(INK if ink else c(Bn), w * .86 + ink * 2, x, y, x2, y2, t=0)
		for e in ends: a.dot(INK if ink else c(Bn), *e, w * .62 + ink)
	a.line(c(Bl), w * .24, x + nx * -w * .16, y + ny * -w * .16, x2 + nx * -w * .16, y2 + ny * -w * .16, t=0); a.line(c(Bd), w * .2, x + nx * w * .28, y + ny * w * .28, x2 + nx * w * .28, y2 + ny * w * .28, t=0)
def wrap(a, x, y, x2, y2, w, n, tail=True):     # бинт поперёк кости
	dx, dy = x2 - x, y2 - y; L = math.hypot(dx, dy); ux, uy = dx / L, dy / L
	for i in range(n):
		k = (i + .5) / n * L; px, py = x + ux * k, y + uy * k; s = L / n * .56; o = 3 if i % 2 else -3
		shape(a, RAG[i % 2], px - uy * w + ux * (o - s), py + ux * w + uy * (o - s), px + uy * w - ux * (o + s), py - ux * w - uy * (o + s), px + uy * w + ux * (s - o), py - ux * w + uy * (s - o), px - uy * w + ux * (s + o), py + ux * w + uy * (s + o), ink=2.6)
		a.line(RAG[2], 1.6, px - uy * w * .8 + ux * s * .6, py + ux * w * .8 + uy * s * .6, px + uy * w * .7 + ux * s * .3, py - ux * w * .7 + uy * s * .3, a=210, t=0)
	if tail: shape(a, RAG[0], x2 - uy * w, y2 + ux * w, x2 - uy * w - 16, y2 + ux * w + 14, x2 - uy * w - 12, y2 + ux * w + 34, x2 - uy * w - 24, y2 + ux * w + 28, x2 - uy * w - 27, y2 + ux * w + 8, x2 - uy * w - 6, y2 + ux * w - 8, ink=2.6, t=.1)

def cape(a):
	def folds():
		for v in ((-60, -300, -96, -190, -118, -40), (-34, -300, -58, -180, -66, -30), (-8, -296, -22, -180, -18, -36)): a.line(CLOTH[2], 15, *v, a=190)
		for v in ((-74, -290, -112, -180, -140, -60), (-46, -296, -78, -180, -92, -40), (-20, -296, -40, -180, -42, -40)): a.line(CLOTH[1], 5, *v, a=200)
	shape(a, CLOTH[0], -78, -312, -20, -326, 34, -306, 26, -200, 18, -58, 2, -84, -16, -34, -40, -74, -62, -22, -84, -68, -112, -30, -124, -74, -158, -46, -140, -150, -108, -240, shade=folds)
	# заплатки
	for x, y, d, col in ((-92, -120, -14, 0x3d5a3c), (-30, -150, 9, 0x6a5430)):
		with turned(a, x, y, d):
			shape(a, col, x - 17, y - 16, x + 17, y - 15, x + 16, y + 17, x - 18, y + 15, ink=2.6); [a.line(0xc9c2a8, 2, x + sx * 18 - 4, y + q, x + sx * 18 + 4, y + q + 1, t=0) for sx in (-1, 1) for q in (-9, 0, 9)]
def fur(a):                                     # облезлый мех на плечах
	for x, y, r in ((-76, -302, 17), (-54, -314, 19), (-28, -320, 19), (0, -318, 18), (26, -308, 16)): a.dot(INK, x, y, r + LINE)
	for x, y, r in ((-76, -302, 17), (-54, -314, 19), (-28, -320, 19), (0, -318, 18), (26, -308, 16)): a.dot(0xa8a08a, x, y, r); a.dot(0xcfc8b0, x - 4, y - 5, r * .52); a.dot(0x2a2620, x + 5, y + 5, 2.4, 3.4)

def torso(a):
	tube(a, Bn, 13, -20, -178, -26, -220, -16, -300, lo=Bd)                                                   # хребет сутулый
	for i in range(7): a.line(INK, 2.4, -31 + i * 1.6, -186 - i * 16, -14 + i * 1.6, -186 - i * 16, t=0)
	light(a, 0x30d080, 200, -2, -252, 62)                                                                     # душа теплится зелёным
	a.dot(0xb8ffd0, -2, -252, 9, a=230)
	for i, w in enumerate((44, 52, 54, 48, 38)):                                                             # рёбра, одно сломано
		y = -292 + i * 19
		if i == 3: tube(a, Bn, 8, -20, y, 6, y - 3, 14, y + 6, lo=Bd); tube(a, Bn, 8, 30, y + 26, 38, y + 14, t=0); tube(a, Bn, 8, -20, y, -44, y - 2, -52, y + 12, lo=Bd); continue
		tube(a, Bn, 8.6, -20, y, 10, y - 6, w * .8, y + 5, w * .5, y + 19, hi=Bl, lo=Bd); tube(a, mixc(Bn, 0, .2), 8, -22, y, -44, y - 3, -20 - w * .72, y + 9, -20 - w * .5, y + 18)
	# таз и пояс
	shape(a, Bn, -56, -186, -30, -192, 8, -190, 30, -180, 24, -158, 2, -146, -18, -152, -42, -148, -56, -164, t=.12, shade=lambda: (a.poly(Bd, -56, -160, 30, -160, 30, -140, -56, -140, a=190), a.line(Bl, 5, -48, -182, -28, -187, 6, -185, a=200)))
	shape(a, 0x33231a, -60, -170, 34, -168, 30, -120, 16, -138, 4, -104, -10, -132, -24, -100, -36, -130, -52, -108, shade=lambda: [a.line(0x4d3728, 4, x, -168, x - 3, -110, t=0) for x in (-46, -18, 12)])
	tube(a, 0x54391f, 13, -60, -170, -12, -165, 34, -169, hi=0x7c5934); shape(a, GOLD[1], -24, -178, 2, -178, 2, -154, -24, -154, ink=3); a.dot(0x2f7a4a, -11, -166, 6, ink=2)

def skull_king(a):                              # щека подвязана, корона набекрень и забинтована
	with turned(a, 34, -352, 7):
		def shade(): a.poly(Bd, -20, -300, -14, -346, 6, -330, 40, -318, 92, -322, 92, -300, a=200, t=.1); a.dot(Bl, 22, -396, 34, 17, a=210)
		shape(a, Bn, -18, -366, -8, -398, 22, -414, 58, -408, 80, -382, 84, -350, 82, -330, 66, -322, 40, -320, 12, -326, -10, -340, t=.17, shade=shade)
		def jawshade(): a.poly(Bd, 20, -302, 82, -302, 80, -284, 20, -284, a=200)
		shape(a, Bn, 24, -322, 78, -324, 80, -306, 70, -292, 42, -290, 26, -304, t=.14, shade=jawshade)
		# зубы: пары сверху и снизу, одного нет
		shape(a, INK, 32, -330, 82, -332, 81, -314, 34, -312, ink=1)
		for i, x in enumerate((37, 46, 55, 64, 73)):
			if i != 2: a.poly(Bl, x, -330.5 - i * .3, x + 7.4, -331 - i * .3, x + 6.8, -322.5, x + .6, -322)
			if i != 3: a.poly(Bn, x + .6, -320.4, x + 6.8, -320.8, x + 7, -314.6, x, -314)
		a.poly(INK, 68, -346, 75, -334, 63, -335)
		a.dot(INK, 44, -362, 15, 16); a.dot(INK, 74, -362, 9, 14)                                              # глазницы
		light(a, 0xff3a10, 255, 46, -361, 32); a.dot(0xff6a28, 46, -361, 6.4); a.dot(0xffe0a0, 47, -362, 2.8)  # один глаз горит,
		light(a, 0xff3a10, 80, 74, -360, 12); a.dot(0x9a3014, 74, -360, 3)                                     # другой еле тлеет
		a.line(INK, 6, 26, -386, 44, -378, 62, -374, t=.1); a.line(INK, 3, 4, -404, 12, -390, 6, -380, 14, -368, t=0)
		# повязка через щёку, узел на макушке
		tube(a, RAG[0], 13, 40, -286, 14, -300, -4, -344, 4, -396, 22, -418); a.line(RAG[2], 2, 32, -290, 11, -304, -7, -344, 0, -392, a=220); a.line(RAG[1], 3, 44, -291, 19, -304, 1, -342, 8, -390, a=230)
		crown_king(a)
def crown_king(a):
	with turned(a, 30, -404, -13):
		def tarnish(): a.poly(GOLD[2], 44, -400, 92, -400, 92, -480, 60, -480, a=120); [a.dot(a.r.choice((0x3c5a3a, 0x42300f)), a.R(-20, 86), a.R(-470, -396), a.R(1.5, 5), a.R(1.4, 3.6), a=120) for _ in range(26)]
		shape(a, 0xb98f34, -22, -398, -36, -452, -10, -432, -2, -478, 18, -438, 34, -488, 50, -438, 62, -452, 68, -440, 76, -458, 86, -398, shade=tarnish)
		a.line(0xf0cf72, 4, -28, -442, -18, -404, t=0); a.line(0xf0cf72, 4, -1, -466, 6, -434, t=0); a.line(0xf0cf72, 4, 33, -476, 27, -438, t=0)
		shape(a, 0xcfa440, -24, -406, 30, -400, 88, -406, 86, -386, 30, -380, -22, -386, t=.05); a.line(0xf3dc8c, 3, -20, -402, 30, -396, 84, -402)
		for x, col in ((0, 0x2f7a4a), (62, None)): a.dot(col or 0x1a120a, x, -393, 7, 6, ink=2.4); col and a.dot(0x9adcb0, x - 2, -395, 2.2)
		a.dot(0xa01c28, 30, -391, 10, 9, ink=3); a.dot(0xf0909a, 27, -394, 3)
		wrap(a, 28, -456, 38, -424, 13, 3, False)                                                             # зубец перевязан

def good_leg(a): bone(a, 8, -152, 40, -88, 15); bone(a, 40, -84, 26, -20, 14); (sneaker if SHOES else foot)(a, 26, -12)
def foot(a, x, y): shape(a, Bn, x - 14, y - 10, x + 8, y - 12, x + 30, y - 2, x + 48, y + 6, x + 46, y + 14, x - 14, y + 14, t=.08, shade=lambda: (a.poly(Bd, x - 14, y + 6, x + 50, y + 6, x + 50, y + 16, x - 14, y + 16, a=190), a.line(Bl, 3, x - 6, y - 5, x + 8, y - 6, x + 30, y + 3, a=220)))
# Старые китайские кеды (придумал автор): синяя ткань, белый резиновый нос. На нашивке корона, чужих знаков быть не должно
def sneaker(a, x, y, torn=False):
	BLUE, DARK, LIGHT, RUBBER = 0x2c4f86, 0x1c3359, 0x4a72ab, 0xece6d2
	def cloth():
		a.poly(DARK, x - 26, y - 56, x - 10, y - 56, x - 12, y - 14, x - 6, y + 12, x - 26, y + 12, t=.1)                         # тень на пятке
		a.line(LIGHT, 3, x + 2, y - 48, x + 1, y - 22, x + 10, y - 6, a=150)
		for v in ((x - 18, y - 48, x - 16, y - 6), (x + 22, y - 2, x + 25, y + 8)): a.line(0xb9c4d2, 1.4, *v, a=170, t=0)       # строчка
		for q in ((x + 12, y + 3, 6, 2.6), (x - 10, y + 2, 4, 2)): a.dot(0x4a4a2c, *q, a=150)                                    # болотная грязь
	shape(a, BLUE, x - 21, y - 52, x - 2, y - 49, x + 16, y - 53, x + 19, y - 30, x + 32, y - 13, x + 46, y - 7, x + 56, y + 2, x + 57, y + 11, x - 21, y + 11, t=.07, shade=cloth)
	shape(a, RUBBER, x + 35, y + 9, x + 34, y - 4, x + 42, y - 9, x + 53, y - 3, x + 58, y + 9, ink=2.8, t=.14)                    # резиновый нос
	shape(a, RUBBER, x - 24, y + 7, x + 59, y + 7, x + 60, y + 14, x + 53, y + 19, x - 20, y + 19, x - 25, y + 14, ink=3.6, t=.06)   # подошва
	a.line(0xb3262a, 2.4, x - 21, y + 12.5, x + 56, y + 12.5, t=0)
	for i in range(4):                          # шнурки от щиколотки к носу
		px, py = x + 12 + (0, 1, 6, 14)[i], y - 45 + i * 10.5; a.line(INK, 5.4, px - 3, py, px + 7, py + 3, t=0); a.line(RUBBER, 2.8, px - 3, py, px + 7, py + 3, t=0)
	for v in ((x + 15, y - 46, x + 28, y - 57, x + 34, y - 45, x + 19, y - 43), (x + 17, y - 44, x + 28, y - 38, x + 27, y - 28)): a.line(INK, 5.2, *v, t=.2); a.line(RUBBER, 2.6, *v, t=.2)   # развязался
	a.dot(RUBBER, x - 3, y - 32, 11, 11, ink=2.6); a.poly(GOLD[1], x - 9, y - 27, x - 10.5, y - 37, x - 6, y - 33, x - 3, y - 40, x, y - 33, x + 4.5, y - 37, x + 3, y - 27, ink=1.4)   # нашивка
	if torn:                                    # нос прохудился: торчат костяшки пальцев
		shape(a, 0x1a120e, x + 39, y - 7, x + 51, y - 3, x + 58, y + 7, x + 41, y + 7, ink=2.4, t=.1)
		for q in (45, 52): a.dot(Bn, x + q, y + 2 + (q - 45) * .3, 4.6, 4.2, ink=2); a.dot(Bl, x + q - 1, y + .6 + (q - 45) * .3, 1.8)
SHOES = True
def bad_leg(a):                                 # больная нога прямая, в лубке из досок
	bone(a, -40, -152, -58, -84, 15); bone(a, -58, -80, -66, -18, 14); sneaker(a, -66, -10, True) if SHOES else foot(a, -66, -10)
	for s in (-1, 1): shape(a, WOOD[0], -58 + s * 17 - 6, -122, -58 + s * 17 + 6, -124, -68 + s * 17 + 6, -22, -68 + s * 17 - 6, -20, ink=3.4, shade=lambda: a.line(WOOD[1], 3, -60 + s * 17, -120, -70 + s * 17, -26, t=0))
	wrap(a, -58, -112, -61, -88, 27, 3, False); wrap(a, -65, -56, -68, -30, 27, 3)
def stick(a):                                   # бадик: суковатая палка с костяным набалдашником. И опора, и оружие
	v = (112, 2, 117, -52, 107, -104, 114, -158, 106, -214); tube(a, WOOD[0], 19, *v, t=.2, hi=WOOD[1], lo=WOOD[2])
	for x, y, s in ((119, -60, 1), (104, -110, -1), (117, -160, 1)): shape(a, WOOD[0], x + s * 4, y - 10, x + s * 17, y - 15, x + s * 19, y - 5, x + s * 5, y + 9, ink=4, t=.12); a.dot(WOOD[1], x + s * 14, y - 10, 4, 3.4); a.dot(WOOD[2], x + s * 14, y - 10, 1.8)
	for x, y in ((112, -28), (111, -132)):
		shape(a, IRON, x - 14, y - 7, x + 14, y - 9, x + 14, y + 7, x - 14, y + 9, ink=3); a.line(0xb4bec6, 2.4, x - 11, y - 3, x + 11, y - 5, t=0); [a.dot(0x2b3036, x + q, y + 1, 2.2) for q in (-7, 7)]
	shape(a, IRON, 101, -6, 124, -6, 121, 12, 113, 18, 104, 12, ink=3.4, t=.08, shade=lambda: a.line(0xb4bec6, 3, 107, -3, 108, 9, t=0))
	with turned(a, 104, -232, 10):              # набалдашник — череп ворона с клювом: за него и держится
		shape(a, Bn, 82, -226, 80, -246, 94, -260, 114, -258, 126, -246, 158, -236, 164, -226, 150, -228, 126, -224, 116, -214, 92, -214, t=.13, shade=lambda: (a.poly(Bd, 80, -224, 170, -228, 170, -210, 80, -210, a=190), a.line(Bl, 4, 92, -250, 104, -254, 116, -250)))
		a.dot(INK, 112, -241, 6.6, 6.2); light(a, 0x30d080, 200, 112, -241, 14); a.dot(0xb8ffd0, 112, -241, 2.2); a.line(INK, 2.4, 126, -232, 146, -231, t=0)
def arm_far(a): bone(a, -46, -292, -92, -240, 12, True); bone(a, -94, -236, -60, -196, 11, True); a.dot(INK, -56, -190, 16); a.dot(mixc(Bn, 0, .3), -56, -190, 11)   # держится за ноющий бок
def arm_near(a):                                # ближняя рука опирается на бадик
	bone(a, 8, -296, 56, -254, 13); bone(a, 60, -252, 92, -250, 12)
	shape(a, Bn, 84, -266, 100, -272, 116, -266, 119, -250, 108, -240, 88, -243, t=.15); [a.line(INK, 3, 95 + i * 8, -268, 96 + i * 8, -246, t=0) for i in range(3)]

def king(box):
	M['K'] = 2.2; M['W'], M['H'] = box; M['FW'], M['FH'] = int(box[0] * 2.2), int(box[1] * 2.2); a = Art(5); a.c.translate(0, box[1] / 2 - 34)
	cape(a); arm_far(a); bad_leg(a); good_leg(a); torso(a); fur(a); skull_king(a); stick(a); arm_near(a); return a.s.makeImageSnapshot()

def king_scene():
	with open(os.path.join(TOOLS, 'forest', 'border_design.py'), encoding='utf-8') as f: code = f.read()
	head, tail = code.split('# ── лавка и фигуры ──'); fig = 'def figure(' + tail.split('def figure(')[1].split('\nif len(')[0]
	B = {'__file__': os.path.join(TOOLS, 'forest', 'border_design.py'), '__name__': 'forest'}; exec(head.replace('W = 1920; PATH = 646; EDGE = 1010', 'W = 1280; PATH = 646; EDGE = 2600') + fig, B); c = B['c']; SM = B['SM']
	hut = house(); K = king((420, 560))
	c.drawRect(skia.Rect.MakeWH(1280, 720), skia.Paint(BlendMode=skia.BlendMode.kMultiply, Color=skia.Color(199, 209, 214)))
	c.drawImageRect(hut, skia.Rect.MakeXYWH(1010 - 380 * 1.18, 652 - 540 * 1.18, 760 * 1.18, 620 * 1.18), SM, skia.Paint(ColorFilter=skia.ColorFilters.Matrix([.62, 0, 0, 0, .02, 0, .7, 0, 0, .04, 0, 0, .7, 0, .05, 0, 0, 0, 1, 0])))
	def put(x, y, k): B['oval'](x, y + 2, 120 * k, 8 * k + 2, B['P']((6, 12, 12), 170, blur=4)); c.drawImageRect(K, skia.Rect.MakeXYWH(x - 210 * k, y - 526 * k, 420 * k, 560 * k), SM)
	put(240, 640, 1.16); put(900, 652, .40); len(sys.argv) > 2 and (B['figure'](sys.argv[1], 700, 112), B['figure'](sys.argv[2], 1090, 106, True))
	c.drawRect(skia.Rect.MakeWH(1280, 720), skia.Paint(Shader=skia.GradientShader.MakeRadial((600, 370), 860, [skia.Color(0, 0, 0, 0), skia.Color(0, 0, 0, 0), skia.Color(2, 12, 16, 200)], [0, .55, 1])))
	B['surf'].makeImageSnapshot().save(os.path.join(HERE, 'limping_king_design.png'), skia.kPNG); print('Готово: tools/kinghouse/limping_king_design.png')
if __name__ == '__main__': king_scene()
