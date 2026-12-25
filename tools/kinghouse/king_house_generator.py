# Части дома Короля для игры: Assets/World/Decor/KingHouse/*.png. Рисунок — из king_house_design.py.
# Запуск:  python3 tools/kinghouse/king_house_generator.py
# Единицы и начало координат — как в эскизе: ноль на земле посередине дома (у дерева — под стволом).
# Размеры, середины картинок и места окон продублированы в Building/terem_look.gd
import os
HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'king_house_design.py'), encoding='utf-8') as f: exec(f.read().split('def scene():')[0].replace('GAME = False', 'GAME = True'))
with open(os.path.join(HERE, 'heart_tree_design.py'), encoding='utf-8') as f: exec(f.read().split("\nif __name__ == '__main__'")[0])   # дерево с сердцем
OUT = os.path.join(HERE, '..', '..', 'Assets', 'World', 'Decor', 'KingHouse'); os.makedirs(OUT, exist_ok=True)
Z = 2.2; HOUSE = (520, 460, -30, -214); TREE = (480, 460, 0, -216)   # ширина, высота и середина картинки
_Art = Art
def canvas(box):                                # house() и tree() сдвигают начало сами: (-60, 230) и (0, 230)
	M['K'] = Z; M['W'], M['H'] = box[0], box[1]; M['FW'], M['FH'] = int(box[0] * Z), int(box[1] * Z)
	def make(seed):
		a = _Art(seed); a.c.translate(-box[2] + (60 if box is HOUSE else 0), -box[3] - 230); return a
	return make
def blank(box): a = canvas(box)(7); a.c.translate(-60 if box is HOUSE else 0, 230); return a
def save(im, name): im.save(os.path.join(OUT, name + '.png'), skia.kPNG); print(name, im.width(), im.height())
def tint(im, *k):                               # картинка, перекрашенная целиком
	s = skia.Surface(im.width(), im.height()); s.getCanvas().drawImage(im, 0, 0, skia.SamplingOptions(), skia.Paint(ColorFilter=skia.ColorFilters.Matrix(list(k)))); return s.makeImageSnapshot()

Art = canvas(HOUSE); picture = house(); save(picture, 'house')
save(tint(picture, *([0, 0, 0, 0, 1] * 3), 0, 0, 0, 1, 0), 'flash')

def lit(a, x, y, w, h): a.c.drawRect(skia.Rect.MakeLTRB(x - w, y - h - 4, x + w, y + 4), skia.Paint(Shader=skia.GradientShader.MakeRadial((x, y - h * .32), h * .85, [C(0xffd070), C(0xf0702a), C(0x7a1a10)], [0, .45, 1])))
a = blank(HOUSE); lit(a, -52, -52, 26, 52)
with turned(a, 0, -160, -4): lit(a, -58, -196, 21, 52); lit(a, 62, -196, 21, 52)
q = a.poly(0x060505, 16, FLOOR + 2, 16, -122, 78, -122, 78, FLOOR + 2); inside(a, q); light(a, 0xff4a18, 90, 47, -30, 60, 70); a.c.restore(); save(a.s.makeImageSnapshot(), 'inside')

# тень хромого Короля в окнах верхнего яруса: начало — под ним, на подоконнике. Идёт вправо
a = canvas((64, 80, 0, -34))(7); a.c.translate(0, 230); D = 0x2a0a06
a.poly(D, -18, 8, -15, -14, -6, -21, 8, -20, 15, -10, 17, 8, t=.12); a.line(D, 5, 21, 8, 22, -20, t=0); a.line(D, 7, 13, -21, 29, -22, t=0)
a.dot(D, 2, -30, 11.5, 10.5); a.poly(D, 2, -26, 13, -26, 12, -17, 4, -17); a.poly(D, -9, -36, -14, -55, -6, -46, -1, -60, 4, -47, 11, -57, 12, -38, t=0)
a.dot(0xff5a20, 6, -30, 2.2); a.dot(0xffd080, 6.4, -30.2, .9); save(a.s.makeImageSnapshot(), 'king_shadow')

Art = canvas(TREE); save(tree(False), 'tree')

def ruins():
	a = blank(HOUSE); fence(a); piles(a); r = random.Random(4)
	with turned(a, 138, -20, 16): a.poly(0x241f1c, 120, 0, 122, -96, 128, -110, 135, -98, 143, -118, 150, -92, 152, 0, ink=2); [a.poly((0x3d3a33, 0x49453c, 0x2f2d28)[(i + k) % 3], 123 + i * 9.4, -90 + k * 7.6, 131 + i * 9.4, -90 + k * 7.6, 131 + i * 9.4, -84 + k * 7.6, 123 + i * 9.4, -84 + k * 7.6) for i in range(3) for k in range(11)]
	a.poly(0x0a0b09, -110, FLOOR, 110, FLOOR, 104, -70, 60, -96, 20, -66, -40, -104, -84, -92, -106, -110); logs(a, 113, -108, FLOOR - 4, 13.6, 13, 7, 3)
	a.erase(-20, -130, 130, -130, 130, -72, 112, -66, 84, -84, 60, -58, 36, -50, 22, -74, 4, -88, -14, -80); a.erase(-130, -130, -60, -130, -72, -98, -96, -104, -104, -84, -130, -80)
	q = a.path((20, FLOOR, 18, -58, 30, -64, 42, -52, 56, -60, 70, -50, 78, -56, 76, FLOOR)); a.c.drawPath(q, a.p(INK, 6)); a.c.drawPath(q, a.p(0x060505)); inside(a, q); light(a, 0x40d870, 130, 47, -28, 50); a.c.restore()
	for v in ((-150, 4, -92, -86, -70, -150), (-20, 6, 10, -70, 6, -132), (150, 6, 112, -60, 96, -118), (-60, -30, 0, -96, 74, -128)): a.beam(9, *v, wood=LOG); a.butt(v[-2], v[-1], 6)
	a.c.save(); a.c.translate(-46, 222); a.c.rotate(13, 0, -290); a.c.scale(.94, .94); crown(a); a.c.restore()       # корона рухнула на развалины
	a.beam(14, -250, 6, -190, -8, -120, -4, wood=EDGE); a.line(INK, 24, -116, -20, -108, 8, t=0); a.line(RAG[0], 19, -116, -20, -108, 8, t=0)
	antlers(a, 150, -14); yard(a)
	for _ in range(70):                         # тлеет зелёным
		x = r.uniform(-150, 160); y = r.uniform(-110, 0); g = r.uniform(.6, 1.4); q = a.p(0x4ad06a, a=60); q.setBlendMode(skia.BlendMode.kSrcATop); a.c.drawCircle(x, y, g * 2.4, q); q = a.p(0x9af0a8, a=200); q.setBlendMode(skia.BlendMode.kSrcATop); a.c.drawCircle(x, y, g * .7, q)
	return tint(a.s.makeImageSnapshot(), .72, 0, 0, 0, 0, 0, .74, 0, 0, 0, 0, 0, .74, 0, 0, 0, 0, 0, 1, 0)
save(ruins(), 'ruins')

def stump():
	a = blank((270, 170, 0, -66)); limb(a, TRUNK[:7]); a.erase(-70, -160, 70, -160, 70, -74, 34, -66, 27, -92, 19, -70, 11, -112, 3, -78, -5, -98, -13, -70, -22, -104, -29, -76, -70, -84); roots(a)
	q = a.path((-9, -44, -4, -58, 5, -56, 10, -42, 5, -28, -6, -28), True, .16); a.c.drawPath(q, a.p(MID, 4)); a.c.drawPath(q, a.p(0x050705)); inside(a, q); light(a, 0x30e070, 150, 0, -40, 26); a.c.restore()
	limb(a, ((-122, 5, 13), (-96, -3, 11), (-72, -10, 7))); limb(a, ((74, 8, 12), (98, -1, 9), (120, -12, 5))); ground(a)
	return a.s.makeImageSnapshot()
save(stump(), 'stump')
