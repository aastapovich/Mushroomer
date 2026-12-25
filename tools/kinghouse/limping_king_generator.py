# Части хромого Короля для игры → Assets/Enemy/LimpingKing. Рисунок — из limping_king_design.py.
# Запуск:  python3 tools/kinghouse/limping_king_generator.py   Печатает углы частей: они продублированы в Mobs/limping_king_rig.gd
import os
HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'limping_king_design.py'), encoding='utf-8') as f: exec(f.read().split("\nif __name__ == '__main__'")[0])
import numpy as np
OUT = os.path.join(HERE, '..', '..', 'Assets', 'Enemy', 'LimpingKing'); os.makedirs(OUT, exist_ok=True)
BOX = (640, 640); FOOT = 600                    # одна точка картинки на единицу рисунка: в игре они в 2,5 раза мельче
M['K'] = 1; M['W'], M['H'] = BOX; M['FW'], M['FH'] = BOX
spots = {}
def part(name, draw):
	a = Art(5); a.c.translate(0, FOOT - BOX[1] / 2); draw(a)
	px = a.s.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType); al = px[:, :, 3]; ys, xs = al.any(1).nonzero()[0], al.any(0).nonzero()[0]; x0, y0, x1, y1 = xs[0] - 1, ys[0] - 1, xs[-1] + 2, ys[-1] + 2
	skia.Image.fromarray(np.ascontiguousarray(px[y0:y1, x0:x1]), colorType=skia.kRGBA_8888_ColorType).save(os.path.join(OUT, name + '.png'), skia.kPNG); spots[name] = (x0 - BOX[0] / 2, y0 - FOOT)
real_crown = crown_king
def crown(a):
	with turned(a, 34, -352, 7): real_crown(a)
def skull_bare(a): globals()['crown_king'] = lambda a: None; skull_king(a); globals()['crown_king'] = real_crown
def eyes(a):                                    # горят и ночью: отдельной картинкой поверх черепа
	with turned(a, 34, -352, 7):
		light(a, 0xff3a10, 255, 46, -361, 32); a.dot(0xff6a28, 46, -361, 6.4); a.dot(0xffe0a0, 47, -362, 2.8); light(a, 0xff3a10, 80, 74, -360, 12); a.dot(0x9a3014, 74, -360, 3)
def far_fore(a): bone(a, -94, -236, -60, -196, 11, True); a.dot(INK, -56, -190, 16); a.dot(mixc(Bn, 0, .3), -56, -190, 11)
def near_fore(a):
	bone(a, 60, -252, 92, -250, 12)
	shape(a, Bn, 84, -266, 100, -272, 116, -266, 119, -250, 108, -240, 88, -243, t=.15); [a.line(INK, 3, 95 + i * 8, -268, 96 + i * 8, -246, t=0) for i in range(3)]
for n, d in (('cape', cape), ('far_upper', lambda a: bone(a, -46, -292, -92, -240, 12, True)), ('far_fore', far_fore), ('bad_leg', bad_leg), ('thigh', lambda a: bone(a, 8, -152, 40, -88, 15)), ('shin', lambda a: bone(a, 40, -84, 26, -20, 14)), ('shoe', lambda a: sneaker(a, 26, -12)), ('torso', lambda a: (torso(a), fur(a))), ('skull', skull_bare), ('eyes', eyes), ('crown', crown), ('stick', stick), ('near_upper', lambda a: bone(a, 8, -296, 56, -254, 13)), ('near_fore', near_fore)): part(n, d)
print('const SPOTS := {' + ', '.join('"%s": Vector2(%d, %d)' % (n, *p) for n, p in spots.items()) + '}')
