# Экрана выбора уровня в игре больше нет (решил автор 25.12.2026), картинки из неё убраны. Генератор — на случай, если понадобятся.
# Картинки для выбора уровня: лавка в лесу и болото в деревянных рамах, цепи с замком.
# Запуск:  python3 tools/menu/levels_generator.py [куда]     (без «куда» — в UI/Wood/art; вдвое крупнее, чем на экране)
# Доски — из wood_generator.py, места собраны из слоёв игры: поменялся лес — картинки можно перерисовать.
import os, sys, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..', '..'); WORLD = os.path.join(ROOT, 'Assets', 'World')
TO = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(ROOT, 'UI', 'Wood', 'art')
with open(os.path.join(HERE, 'wood_generator.py'), encoding='utf-8') as f: exec(f.read().split('# ── детали ──')[0].replace('os.makedirs(OUT,exist_ok=True)', ''))
OUT = TO; os.makedirs(OUT, exist_ok=True)
W, H = 344, 204        # окошко картины на экране
SM = skia.SamplingOptions(skia.FilterMode.kLinear, skia.MipmapMode.kLinear)

def put(path, x, y, k=1., a=1., tint=(1, 1, 1), add=False):
    im = skia.Image.open(os.path.join(WORLD, path)); p = skia.Paint(AntiAlias=True)
    p.setColorFilter(skia.ColorFilters.Matrix([tint[0], 0, 0, 0, 0, 0, tint[1], 0, 0, 0, 0, 0, tint[2], 0, 0, 0, 0, 0, a, 0]))
    if add: p.setBlendMode(skia.BlendMode.kPlus)
    c.drawImageRect(im, skia.Rect.MakeXYWH(x, y, im.width() * k, im.height() * k), SM, p)
# Вид на место: x — левый край, ground — где земля, zoom — крупность
def look(x, bottom, zoom): c.scale(zoom, zoom); c.translate(-x, H / zoom - bottom)
def eyes(x, y, color, s=1.):
    for d in (-5, 5): glow(x + d * s, y, 9 * s, color, 150); c.drawOval(skia.Rect.MakeXYWH(x + d * s - 2.6 * s, y - 1.7 * s, 5.2 * s, 3.4 * s), P(col(*color)))
def edge():   # к краям темнее
    c.drawRect(skia.Rect.MakeWH(W, H), P(sh=rad(W / 2, H * .55, W * .66, [col(0, 0, 0, 0), col(0, 0, 0, 0), col(4, 8, 14, 190)], [0, .5, 1])))

def shop():
    c.save(); look(262, 706, .5)
    put('Forest/layer_00.png', 0, -247); put('Forest/moon.png', -20, 62, .9, .9, add=True)
    for n in (1, 2, 3): put(f'Forest/layer_{n:02}.png', 0, -247)
    put('Forest/layer_04.png', 0, -247, a=.75, add=True)
    for n in (5, 6): put(f'Forest/layer_{n:02}.png', 0, -247)
    put('Forest/layer_07.png', 0, -247, a=.4, add=True)
    for n in (8, 9): put(f'Forest/layer_{n:02}.png', 0, -247)
    k = .5; x, y = 616 - 600 * k, 672 - 1066 * k
    night = (.86, .9, 1)
    put('Shop/shop0_back.png', x, y, k, tint=night); put('Shop/shop0_inside.png', x, y, k)
    keeper = skia.Image.open(os.path.join(WORLD, 'Shop', 'keeper.png')); q = .215
    c.save(); c.clipRect(skia.Rect.MakeXYWH(x + 400 * k, y + 688 * k, 400 * k, 252 * k)); put('Shop/keeper.png', 616 - keeper.width() * q / 2, y + 940 * k - keeper.height() * q * 1.02, q); c.restore()
    put('Shop/shop0_front.png', x, y, k, tint=night); put('Shop/shop0_light.png', x, y, k, .8, add=True)
    put('Forest/layer_10.png', 0, -247)
    eyes(392, 628, (255, 70, 40), 1.5); eyes(850, 640, (255, 70, 40), 1.3); eyes(810, 604, (255, 70, 40), .9)
    c.restore(); edge()

def swamp():
    c.save(); look(640, 706, .52)
    put('Swamp/layer_00.png', 640, -247); put('Forest/moon.png', 420, 40, .8, .7, add=True)
    for n in (1, 2, 3, 5): put(f'Swamp/layer_{n:02}.png', 0, -247)
    put('Forest/layer_04.png', 560, -247, a=.4, tint=(.7, 1, .9), add=True)
    for n in (6, 8, 9): put(f'Swamp/layer_{n:02}.png', 0, -247)
    for x, y, r in ((800, 470, 46), (1040, 420, 34), (1190, 520, 52), (930, 560, 30)): glow(x, y, r, (90, 235, 205), 210); c.drawCircle(x, y, r * .11, P(col(225, 255, 245)))
    eyes(985, 612, (170, 255, 90), 1.6); eyes(1150, 628, (170, 255, 90), 1.1)
    r = random.Random(3)
    for _ in range(26): glow(r.uniform(700, 1270), r.uniform(380, 640), r.uniform(5, 9), (190, 255, 130), 130)
    c.restore(); edge()

# Рама: четыре доски внахлёст, стойки поверх
def framed(draw, light, seed):
    c.save(); c.translate(26, 24); c.drawRect(skia.Rect.MakeXYWH(-6, 0, W + 18, H + 14), P(col(0, 0, 0, 150), blur=9))
    c.save(); c.clipRect(skia.Rect.MakeWH(W, H)); draw(); c.restore()
    c.drawRect(skia.Rect.MakeWH(W, H), P(col(0, 0, 0, 130), w=12, blur=5))
    for s, x in ((1, -6), (2, W + 6)): plank(x, H / 2, H + 30, 25, 90, seed + s, light, moss=False)
    plank(W / 2, -5, W + 48, 27, -.4, seed + 3, light, moss=True); plank(W / 2, H + 5, W + 48, 27, .5, seed + 4, light, moss=False)
    c.restore()

def chain(x0, y0, x1, y1, sag=10):   # звенья через одно: плашмя и ребром
    n = max(3, int(math.hypot(x1 - x0, y1 - y0) / 10.5)); pts = [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n + sag * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for turn in (1, 0):
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            if i % 2 != turn: continue
            c.save(); c.translate((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); c.rotate(math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])))
            link = skia.RRect.MakeRectXY(skia.Rect.MakeLTRB(-8.5, -5, 8.5, 5) if turn else skia.Rect.MakeLTRB(-8, -1.4, 8, 1.4), 5, 5)
            for color, w in ((INK, 6.4), (col(112, 116, 124), 3.6), (col(182, 188, 198), 1.1)): c.drawRRect(link, P(color, w=w))
            c.restore()
def lock(x, y, s):
    c.save(); c.translate(x, y); c.scale(s, s); arc = skia.Path(); arc.moveTo(-13, 4); arc.lineTo(-13, -12); arc.arcTo(skia.Rect.MakeLTRB(-13, -27, 13, -1), 180, 180, False); arc.lineTo(13, 4)
    for color, w in ((INK, 12), (col(126, 130, 138), 7.4), (col(206, 212, 220), 1.8)): c.drawPath(arc, P(color, w=w))
    b = skia.RRect.MakeRectXY(skia.Rect.MakeLTRB(-23, 0, 23, 37), 8, 8); c.drawRRect(b, P(INK, w=6)); c.drawRRect(b, P(sh=lin(-23, 0, 23, 37, [col(244, 196, 92), col(196, 132, 44), col(120, 72, 24)])))
    c.drawRRect(skia.RRect.MakeRectXY(skia.Rect.MakeLTRB(-18.5, 4.5, 18.5, 32.5), 5, 5), P(col(255, 232, 160, 120), w=1.6))
    for q, z in ((6.4, 0), ): c.drawCircle(0, 15, q, P(INK))
    key = skia.Path(); key.moveTo(-3, 17); key.lineTo(3, 17); key.lineTo(5, 28); key.lineTo(-5, 28); key.close(); c.drawPath(key, P(INK)); c.restore()
def locked(): chain(24, 26, W + 28, H + 20); chain(W + 28, 26, 24, H + 20); lock((W + 52) / 2, (H + 48) / 2 + 6, 1.15)

for i, draw in enumerate((shop, swamp)):
    for lit in (0, 1): part(f'place_{i}' + ('_lit' if lit else ''), W + 52, H + 48, lambda: framed(draw, .6 * lit, 120 + i * 10))
part('place_lock', W + 52, H + 48, locked)
