# Во сколько обходится одна ночь на болоте (мысль автора): робот отбивает только ночную атаку, золота 10 тысяч,
# бросает шары, бьёт молнией и лазером, чинит лавку. Без окон, партий много — случайность не мешает.
#   python3 tools/simulator/night_cost.py [ночи=2,4,6,8,10,12,14] [проходов=100] [уровень=1] [корзина=] [числа=DIAMOND_PER_BASKET:3] [удар=7,11,17] [сыта=1] [разом=6]
#   … и то же с итог=1 — не играть, а посчитать по тому, что уже сыграно (можно, пока партии ещё идут)
import json, os, sys, tempfile, time
HERE = os.path.dirname(os.path.abspath(__file__)); CHECK = os.path.join(HERE, '..', 'check', 'check.py')
C = {'__file__': os.path.abspath(CHECK), '__name__': 'check'}
with open(CHECK, encoding='utf-8') as f: exec(f.read().rsplit('\nmain()', 1)[0], C)
# Какая прокачка обычно бывает к этой ночи: за золото (палка, корзина, молния, магнит) и за кости (лавка, здоровье, подкат, дальность)
UPS = {1: (1, 1), 2: (1, 2), 3: (2, 2), 4: (2, 3), 5: (2, 3), 6: (2, 4), 7: (3, 4), 8: (3, 4), 9: (3, 5), 10: (3, 5), 11: (4, 5), 12: (4, 5), 13: (4, 5), 14: (4, 5)}
opt = dict(a.split('=') for a in sys.argv[1:])
nights = [int(n) for n in opt.get('ночи', '2,4,6,8,10,12,14').split(',')]
runs, level, basket, numbers = int(opt.get('проходов', 100)), opt.get('уровень', '1'), opt.get('корзина', ''), opt.get('числа', '')
base = os.path.join(tempfile.gettempdir(), 'mushroomer_check'); copy, out = os.path.join(base, 'project_night_cost'), os.path.join(base, 'night_cost')
os.makedirs(out, exist_ok=True); play = opt.get('итог') != '1'
if play: godot = C['find_godot'](None); C['copy_project'](copy)
for name in os.listdir(out) if play else []:   # итоги прошлого раза: они только наши
	if name.endswith(('.log', '.err')): os.remove(os.path.join(out, name))
for n in ('bot', 'rules', 'monkey') if play else []:
	with open(os.path.join(HERE, n + '.gd'), encoding='utf-8') as f, open(os.path.join(copy, n + '.gd'), 'w', encoding='utf-8', newline='\n') as t: t.write(f.read())
if play:
	with open(os.path.join(copy, 'bot.tscn'), 'w', encoding='utf-8', newline='\n') as f: f.write('[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://bot.gd" id="1"]\n\n[node name="Bot" type="Node"]\nscript = ExtResource("1")\n')
if play and C['wait']({'import': C['start']([godot, '--headless', '--path', copy, '--import'], 'import', out)}, 240): sys.exit('Импорт не закончился')
if play and 'удар' in opt:   # другой урон первого, второго и третьего удара — только в копии
	path = os.path.join(copy, 'Player', 'player.gd')
	with open(path, encoding='utf-8') as f: code = f.read()
	for state, was, hit in zip(('atack_state', 'atack_1_state', 'atack_2_state'), ('stick_damage', 'stick_damage * 2', 'stick_damage * 3'), opt['удар'].split(',')):
		old = f'func {state}():\n\tdamage_current = {was}\n'
		if code.count(old) != 1: sys.exit('Не нашёл урон в ' + state)
		code = code.replace(old, f'func {state}():\n\tdamage_current = {int(hit)}\n')
	with open(path, 'w', encoding='utf-8', newline='\n') as f: f.write(code)
jobs = {}
for seed in range(1, runs + 1):   # по кругу: если прервать, у всех ночей партий поровну
	for n in nights:
		gold, bone = UPS[n]
		jobs[f'{n}_{seed}'] = ['--headless', '--fixed-fps', '60', '--path', copy, 'res://bot.tscn', '--', 'profile=thrower', 'plan=guard', f'seed={seed}', 'swamp=1', f'start_day={n}', f'night={n}',
			f'gold_ups={gold}', f'bone_ups={bone}', 'basket=' + (basket or str(gold)), 'minutes=6', 'fed=' + opt.get('сыта', '0'), 'level=' + level, 'set=' + numbers]
live, queue, free, began = {}, list(jobs) if play else [], min(int(opt.get('разом', 6)), max(2, (os.cpu_count() or 4) // 6)), time.time()
while queue or live:
	while queue and len(live) < free: n = queue.pop(0); live[n] = C['start']([godot] + jobs[n], n, out)
	for n in [n for n in live if any('Parse Error' in l for l in C['read'](out, n + '.err'))]:
		[j.kill() for j in live.values()]; sys.exit('Робот не запустился: ' + os.path.join(out, n + '.err'))
	for n in [n for n, j in live.items() if j.poll() is not None]: del live[n]
	time.sleep(.2)
mid = lambda list_: sorted(list_)[len(list_) // 2] if list_ else 0
print(f'Уровень {level}, партий на ночь {runs}, {time.time() - began:.0f} с' + (f', числа {numbers}' if numbers else ''))
print('ночь | отбился | партий | золота ушло в отбитых (четверть партий меньше – середина – четверть больше) | во всех | бросков | подобрал алмазов | цена алмаза | костей на починку | лазер | молния | жизней потерял | награда за ночь и с врагов')
for n in nights:
	games = []
	for seed in range(1, runs + 1):
		if not os.path.exists(os.path.join(out, f'{n}_{seed}.log')): continue
		line = [l for l in C['read'](out, f'{n}_{seed}.log') if l.startswith('RESULT ')]
		if line: games.append(json.loads(line[0][7:]))
	if not games: print(n, 'нет итогов', C['read'](out, f'{n}_1.err')[:3]); continue
	day = lambda g, k: sum(d[k] for d in g['income'].values())
	bought = lambda g: g['buys'].get('diamond', 0)
	price = mid([round(day(g, 'for_diamonds') / bought(g)) for g in games if bought(g)])
	won = [g for g in games if g['result'] == 'отбился']
	cost = lambda g: (bought(g) - g['diamonds']) * price   # оставшиеся в кармане не в счёт
	net = sorted(cost(g) for g in won) or [0]
	print(f"{n:>4} | {len(won) * 100 // len(games):>3}% | {len(games)} | {net[len(net) // 4]} – {mid(net)} – {net[len(net) * 3 // 4]} | {mid([cost(g) for g in games])} | {mid([g['balls'] for g in games])} | {mid([day(g, 'diamond') - bought(g) for g in games])} | {price} | "
		f"{mid([day(g, 'spent_bones') for g in games])} | {mid([g['lasers'] for g in games])} | {mid([g.get('bolts', 0) for g in games])} | {mid([g['lives_lost'] for g in games])} | {mid([day(g, 'gold') for g in games])}")
	lost = {}
	for g in games:
		if g['result'] != 'отбился': lost[g['result']] = lost.get(g['result'], 0) + 1
	if lost: print('       не отбился:', lost)
