# Облака над лесом: два слоя, дальний и ближний. Запуск:
#   python3 -m pip install skia-python  &&  python3 tools/forest/clouds_generator.py [папка]
# Без папки рисует в Assets/World/Forest. Координаты — как у слоёв леса: рисунок выше кадра на 247 точек,
# луна на высоте 375. Ширина 2560 — вдвое шире кадра, чтобы повтор не бросался в глаза.
# Облако плоское, как силуэты леса: тело, светлая кромка сверху (от луны), тень снизу.
import skia, random, os, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'Assets', 'World', 'Forest')
W, H = 2560, 600

def C(rgb, a=255): return skia.Color((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255, a)
def fill(c, path, col): c.drawPath(path, skia.Paint(AntiAlias=True, Color=C(col)))
def moved(path, dx, dy): p = skia.Path(path); p.offset(dx, dy); return p
def minus(a, b): return skia.Op(a, b, skia.PathOp.kDifference_PathOp)

def union(a, b): return skia.Op(a, b, skia.PathOp.kUnion_PathOp)
def oval(x, y, rx, ry): p = skia.Path(); p.addOval(skia.Rect.MakeLTRB(x - rx, y - ry, x + rx, y + ry)); return p

# Горбы сверху, пологие наплывы снизу; в середине облако толще, к краям сходит на нет
def shape(r, cx, cy, w, h):
	path = oval(cx, cy - h * .22, w / 2, h * .26)
	n = max(3, int(w / h * 1.6))
	for i in range(n):
		t = (i + .5) / n * 2 - 1
		rad = h * (.22 + .45 * (1 - t * t)) * r.uniform(.8, 1.15)
		x = cx + t * (w / 2 - rad * .7)
		path = union(path, oval(x, cy - rad * .62, rad, rad))
	for i in range(n + 1):
		t = r.uniform(-.75, .75)
		rx = w * r.uniform(.1, .2) * (1 - abs(t) * .5)
		path = union(path, oval(cx + t * w / 2, cy - h * .12, rx, h * r.uniform(.12, .2)))
	return path

def cloud(c, r, cx, cy, w, h, tones):
	body, rim, under = tones
	p = shape(r, cx, cy, w, h)
	for k in (-1, 0, 1):  # трижды со сдвигом на ширину — слой повторяется бесшовно
		q = moved(p, k * W, 0)
		fill(c, q, body)
		fill(c, minus(q, moved(q, 0, h * .1)), rim)
		fill(c, minus(q, moved(q, 0, -h * .14)), under)

def layer(name, seed, count, ys, ws, hs, tones, alpha):
	r = random.Random(seed)
	surface = skia.Surface(W, H); c = surface.getCanvas(); c.clear(0)
	c.saveLayerAlpha(None, alpha)  # облака внутри слоя не просвечивают друг сквозь друга
	for i in range(count):
		cloud(c, r, (i + r.uniform(.15, .85)) * W / count, r.uniform(*ys), r.uniform(*ws), r.uniform(*hs), tones)
	c.restore()
	surface.makeImageSnapshot().save(os.path.join(OUT, name), skia.kPNG)

os.makedirs(OUT, exist_ok=True)
# тона: тело, кромка, тень. Ночной свет гасит почти всё, поэтому в рисунке они намного светлее, чем на экране
layer('clouds_far.png', 7, 9, (190, 320), (170, 360), (30, 50), (0x4a6276, 0x9fb6c4, 0x3a4b5b), 150)
layer('clouds_near.png', 11, 6, (270, 420), (300, 540), (62, 104), (0x5a7488, 0xdce9f0, 0x3a4c5c), 200)
print('Готово:', os.path.abspath(OUT))
