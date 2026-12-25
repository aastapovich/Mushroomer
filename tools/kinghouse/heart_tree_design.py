# Дерево с сердцем у терема Короля — по подобию дерева автора с первого уровня (Assets/World/Props/Коряга.png): изогнутый ствол,
# живая кора без обводки, облака листвы. Автор одобрил 25.12.2026; в игру рисует king_house_generator.py.
# Запуск:  python3 tools/kinghouse/heart_tree_design.py [герой.png скелет.png]  → tools/kinghouse/heart_tree_design.png
import os
HERE = os.path.dirname(os.path.abspath(__file__))
if 'crown' not in globals():                    # генератор уже прочитал дом сам
	with open(os.path.join(HERE, 'king_house_design.py'), encoding='utf-8') as f: exec(f.read().split("\nif __name__ == '__main__'")[0])
DARK, MID, PALE = 0x15110d, 0x3a2f25, 0x7d6a50            # кора: тень, середина, свет
LEAVES = (0x8f8a2c, 0x747a2a, 0xa89a38, 0x566426, 0x9a6a2c)

def smooth_line(pts, step=2.0):                 # точки (x, y, толщина) → частая плавная линия
	out = []
	for i in range(len(pts) - 1):
		p = [pts[max(0, min(len(pts) - 1, j))] for j in (i - 1, i, i + 1, i + 2)]; n = max(2, int(math.dist(p[1][:2], p[2][:2]) / step))
		for k in range(n):
			t = k / n; out.append(tuple(.5 * (2 * p[1][c] + (p[2][c] - p[0][c]) * t + (2 * p[0][c] - 5 * p[1][c] + 4 * p[2][c] - p[3][c]) * t * t + (3 * p[1][c] - p[0][c] - 3 * p[2][c] + p[3][c]) * t ** 3) for c in (0, 1, 2)))
	return out + [pts[-1]]
def limb(a, pts, light_up=1.):                  # сук или ствол: тёмное тело и волокна коры вдоль изгиба
	L = smooth_line(pts); r = a.r; nx = []; wob = [r.uniform(0, 6.3) for _ in range(4)]
	for i in range(len(L)):
		u, v = L[max(0, i - 2)], L[min(len(L) - 1, i + 2)]; d = math.dist(u[:2], v[:2]) or 1; nx.append((-(v[1] - u[1]) / d, (v[0] - u[0]) / d))
	at = lambda i, o: (L[i][0] + nx[i][0] * L[i][2] / 2 * o, L[i][1] + nx[i][1] * L[i][2] / 2 * o)
	edge = lambda i, s: s * (1 + .09 * math.sin(i * .16 + wob[0] + s) + .06 * math.sin(i * .41 + wob[1] * s))
	side = [at(i, edge(i, 1)) for i in range(len(L))] + [at(i, edge(i, -1)) for i in range(len(L) - 1, -1, -1)]
	q = a.path([c for p in side for c in p], True); a.c.drawPath(q, a.p(DARK)); a.c.drawCircle(L[-1][0], L[-1][1], L[-1][2] / 2, a.p(DARK)); inside(a, q)
	for _ in range(int(sum(p[2] for p in L) / 13)):
		i = r.randrange(len(L)); o = r.uniform(-1, 1); n = r.randint(6, 26); j = min(len(L) - 1, i + n)
		if j - i < 3: continue
		lit = max(0, -(nx[i][0] * o * .55 + nx[i][1] * o * .85) * .9 + .25) * light_up; lit = min(1, lit * r.uniform(.25, 1.15)); col = mixc(DARK, MID, min(1, lit * 1.9)) if lit < .52 else mixc(MID, PALE, (lit - .52) * 1.7)
		if r.random() < .16: col = 0x0a0806
		v = [c for k in range(i, j, 2) for c in at(k, o + .05 * math.sin(k * .3 + wob[2]))]
		if len(v) >= 4: a.line(col, r.uniform(.7, 1.2 + L[i][2] * .035), *v, a=r.randint(90, 210), t=.17)
	a.c.restore(); return L
def twigs(a, L, n, size, deep=1):                # кривые веточки с развилками
	r = a.r; tips = []
	for k in range(n):
		i = min(len(L) - 1, int(len(L) * (.35 + .65 * (k + 1) / n))); x, y, w = L[i]; p = L[max(0, i - 5)]; ang = math.atan2(y - p[1], x - p[0]) + (r.choice((-1, 1)) * r.uniform(.5, 1.1) if k < n - 1 else r.uniform(-.3, .3)); l = size * r.uniform(.6, 1.1); pts = [(x, y, max(2.4, w * .62))]
		for s in range(4): ang += r.uniform(-.5, .5) - .1; x += math.cos(ang) * l / 4; y += math.sin(ang) * l / 4; pts.append((x, y, max(1.1, pts[0][2] * (1 - (s + 1) / 4.6))))
		T = limb(a, pts); tips.append((x, y))
		if deep: tips += twigs(a, T, 2, size * .62, deep - 1)
	return tips
def cloud(a, x, y, rx, ry, n):                   # облако листвы: мелкие мазки, гуще к середине
	r = a.r
	for _ in range(n):
		k = min(1.5, abs(r.gauss(0, .55))); g = r.uniform(0, 6.283); u, v = x + math.cos(g) * rx * k, y + math.sin(g) * ry * k; s = r.uniform(1.1, 2.5) if r.random() < .82 else r.uniform(2.5, 4.4); col = mixc(r.choice(LEAVES), 0x1c2412, min(.7, max(0, .28 + (v - y) / ry * .35 + r.uniform(-.2, .2))))
		with turned(a, u, v, r.uniform(-70, 70)): a.poly(col, u - s, v, u - s * .2, v - s * .55, u + s, v - s * .1, u + s * .1, v + s * .5, t=.15, a=r.randint(150, 245))

TRUNK = ((8, 9, 236), (8, 0, 176), (8, -14, 116), (7, -36, 82), (4, -64, 68), (0, -92, 62), (-14, -122, 58), (-32, -154, 52), (-36, -186, 45), (-18, -222, 38), (4, -252, 33), (24, -284, 27))
def roots(a):                                   # расползаются по кочке
	for v in (((-24, -26, 20), (-52, -8, 15), (-84, 2, 9), (-112, 7, 4)), ((34, -28, 22), (58, -12, 16), (92, 0, 10), (126, 7, 4)), ((4, -20, 16), (12, -4, 13), (34, 6, 6))): limb(a, v)
def ground(a):                                  # мох, опавшие листья, трава
	r = a.r
	for _ in range(130): x = 8 + r.gauss(0, 46); y = 8 - abs(r.gauss(0, 9)) - max(0, 30 - abs(x - 8) * .6) * r.random(); a.dot(mixc(0x3f5426, 0x1c2a14, r.random()), x, y, r.uniform(1.2, 3), r.uniform(.8, 1.8), a=210)
	for _ in range(70): a.dot(mixc(r.choice(LEAVES), 0x1c2412, .3), 8 + r.gauss(0, 64), 7 + r.uniform(-3, 4), r.uniform(1.4, 2.6), r.uniform(.8, 1.4), a=220)
	for _ in range(80): x = r.uniform(-112, 124); y = r.uniform(4, 13); a.line(r.choice((0x2a4630, 0x3c5a36, 0x55683c)), 1.2, x, y, x + r.uniform(-3, 3), y - r.uniform(4, 12))

def tree(open_heart=True):
	a = Art(21); a.c.translate(0, 230); r = a.r
	back = [((-16, -178, 26), (-52, -186, 20), (-84, -183, 13), (-108, -204, 8)), ((36, -284, 26), (62, -296, 22), (104, -300, 17), (138, -290, 12), (162, -302, 8), (184, -314, 4))]
	front = [((-28, -152, 34), (-64, -140, 26), (-96, -146, 18), (-120, -160, 12), (-132, -186, 7)), ((4, -226, 26), (38, -224, 19), (64, -242, 14), (74, -266, 7)), ((62, -240, 12), (84, -222, 9), (98, -196, 5)),
		((14, -270, 26), (-6, -300, 22), (-34, -314, 18), (-68, -316, 15), (-84, -334, 13), (-72, -356, 10), (-78, -390, 5)), ((28, -282, 28), (42, -312, 22), (30, -344, 17), (42, -372, 11), (60, -392, 5)), ((40, -316, 15), (72, -334, 12), (102, -350, 8), (134, -354, 4))]
	clouds = [(108, -350, 76, 48, 1500), (30, -380, 72, 36, 1300), (-98, -366, 72, 46, 1400), (168, -312, 38, 38, 650), (92, -206, 48, 48, 1000), (-112, -212, 50, 42, 950), (-138, -150, 48, 44, 950), (-26, -352, 40, 30, 450)]
	for x, y, rx, ry, n in clouds: cloud(a, x, y, rx, ry, n // 3)                                             # листва позади веток
	tips = []
	for b in back: tips += twigs(a, limb(a, b, .75), 4, 38)
	limb(a, TRUNK)
	for b in front: tips += twigs(a, limb(a, b), 4 if len(b) > 3 else 3, 36)
	roots(a)
	# дупло — узкая щель с наплывом коры: сердце бьётся в глубине
	for k, col in ((1.32, DARK), (1.2, MID), (1.1, DARK), (1, 0x050705)): a.c.drawPath(a.path([(v * k if i % 2 == 0 else -86 + (v + 86) * k) for i, v in enumerate((-7, -80, -11, -96, -3, -112, 7, -104, 11, -88, 8, -70, 0, -60, -6, -68))], True, .16), a.p(col))
	if open_heart:
		light(a, 0x30e070, 170, 0, -86, 60); h = a.path([v * .8 if i % 2 == 0 else -86 + (v + 84) * .8 for i, v in enumerate((0, -68, -14, -84, -13, -97, -5, -100, 0, -93, 5, -100, 13, -97, 14, -84))], True, .13); a.c.drawPath(h, a.p(0x0c4a26, 3)); a.c.drawPath(h, a.p(0x35d86a)); a.dot(0xd0ffd8, -5, -92, 2.4, 1.9)
	for x, y in r.sample(tips, min(len(tips), 16)):                                                          # болотный лишайник бородками
		for i in range(4): u = x + r.uniform(-5, 5); a.line(r.choice((0x5c7a58, 0x44604a, 0x6c8460)), 1, u, y, u + r.uniform(-2, 2), y + r.uniform(8, 24), a=170)
	for x, y, rx, ry, n in clouds: cloud(a, x, y, rx, ry, n * 2 // 3)
	a.line(0x2c322c, 3, -52, -12, -56, -24, -50, -36); a.poly(0x3a423a, -66, -35, -50, -44, -34, -35, -50, -32, t=.12)                   # гриб-трутовик у корня, как у автора
	ground(a)
	return a.s.makeImageSnapshot()

if __name__ == '__main__':
	keep = os.path.join(HERE, 'king_house_design.png'); old = open(keep, 'rb').read(); scene(); os.replace(keep, os.path.join(HERE, 'heart_tree_design.png')); open(keep, 'wb').write(old)
	print('Готово: tools/kinghouse/heart_tree_design.png')
