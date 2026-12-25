# Части кикиморы для игры → Assets/Enemy/Kikimora. Рисунок — из kikimora_design.py, макушку top.png рисует swamp_generator.py.
# Запуск:  python3 tools/kikimora/kikimora_generator.py   Печатает углы частей: они продублированы в Mobs/kikimora_rig.gd
import os
HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'kikimora_design.py'), encoding='utf-8') as f: exec(f.read().split('# ── кадр ──')[0])
OUT = os.path.join(ROOT, 'Assets', 'Enemy', 'Kikimora'); SIZE = .8   # точек картинки на единицу рисунка
import numpy as np
spots = {}
def save(name, px):
	al = px[:, :, 3]; ys, xs = al.any(1).nonzero()[0], al.any(0).nonzero()[0]; x0, y0, x1, y1 = xs[0] - 1, ys[0] - 1, xs[-1] + 2, ys[-1] + 2
	skia.Image.fromarray(np.ascontiguousarray(px[y0:y1, x0:x1]), colorType=skia.kRGBA_8888_ColorType).save(os.path.join(OUT, name + '.png'), skia.kPNG); spots[name] = (x0 / SIZE - 60, y0 / SIZE - 60)
def part(name, draw):
	global c
	s = skia.Surface(int(660 * SIZE), int(760 * SIZE)); c = s.getCanvas(); c.clear(0); c.scale(SIZE, SIZE); c.translate(60, 60); draw()
	px = s.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType); save(name, px); return px
for n in ('back_hair', 'far_leg', 'far_arm', 'near_leg', 'body', 'near_arm', 'prize'): part(n, globals()[n])
part('belt', lambda: belt(1))
px = part('head', head).copy()
# глаза горят и ночью: жёлтое из головы — отдельной картинкой, поверх
v = px.astype(int); px[~((v[:, :, 3] > 250) & (v[:, :, 0] > 195) & (v[:, :, 1] > 205) & (v[:, :, 2] < 152))] = 0; px[int(260 * SIZE) + int(60 * SIZE):] = 0; px[:int(195 * SIZE) + int(60 * SIZE)] = 0; save('eyes', px)
print('const SPOTS := {' + ', '.join('"%s": Vector2(%.1f, %.1f)' % (n, *p) for n, p in spots.items()) + '}')
