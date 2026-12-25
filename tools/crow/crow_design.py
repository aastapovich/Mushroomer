# Эскиз вороны Бабы-яги: крупно на коряге и в игре, где вторая уносит шляпу Лукьяна. Один неподвижный кадр, в игру не входит.
# Рисует тем же, что и игровые части: crow_generator.py. Шляпа берётся из Assets/Player/Peasant
# Запуск:  python3 tools/crow/crow_design.py <снимок болота.png> <x героя на снимке>
import crow_generator as g
from crow_generator import *
back = skia.Image.open(sys.argv[1]); hat = skia.Image.open(os.path.join(ROOT, 'Assets', 'Player', 'Peasant', 'hat.png'))
W, H = 1920, 1080
out = skia.Surface(W, H); c = g.c = out.getCanvas()
bw, bh = back.width(), back.height(); k = H / bh; hero_x = float(sys.argv[2])
c.save(); c.translate(1010 - hero_x * k, 0); c.scale(k, k); c.drawImage(back, 0, 0, SM); c.restore()   # герой чуть правее середины
def put(draw, x, y, s, flip=False): c.save(); c.translate(x, y); c.scale(-s if flip else s, s); draw(); c.restore()
G = 962   # тропа
c.save(); c.clipRect(skia.Rect.MakeLTRB(0, 0, W, 905)); put(snag, 1560, 790, .42); c.restore()
for q, a in ((70, 120), (104, 70)): c.drawOval(skia.Rect.MakeLTRB(1612 - q, 905 - q * .12, 1612 + q, 905 + q * .12), P((150, 200, 180), a, 2.2))
put(perched, 1552, 792, .34)
put(lambda: flying(hat), 1228, 560, .38, True)
for i, (x, y) in enumerate(((1082, 742), (1120, 690), (1150, 634))): c.drawPath(smooth([(x, y), (x + 16, y - 26), (x + 26, y - 40)], False), P((230, 236, 230), 60 + i * 34, 4))   # след рывка
for x, y, a in ((1130, 600, 40), (1356, 610, 120), (1306, 660, 75)): put(lambda: feather(0, 0, a, 60, 18), x, y, .5)
# слева — крупно
shade = skia.Paint(Shader=skia.GradientShader.MakeLinear([(560, 0), (900, 0)], [col((9, 20, 24), 240), col((9, 20, 24), 0)])); c.drawRect(skia.Rect.MakeWH(900, H), shade)
c.drawCircle(400, 520, 330, P((70, 110, 120), 70, blur=120))
put(snag, 446, 800, 1.32); put(perched, 432, 804, 1.55)
c.drawRect(skia.Rect.MakeWH(W, H), skia.Paint(Shader=skia.GradientShader.MakeRadial((W / 2, H * .5), 1150, [col((0, 0, 0), 0), col((0, 0, 0), 0), col((2, 8, 10), 170)], [0, .6, 1])))
out.makeImageSnapshot().save(os.path.join(HERE, 'crow_design.png'), skia.kPNG); print('Готово: tools/crow/crow_design.png')
