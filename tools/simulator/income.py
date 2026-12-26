# Сколько золота и костей набирается на втором уровне: робот (bot.gd) играет несколько партий разом, без окон.
#   python3 tools/simulator/income.py [дней=4] [проходов=3] [план=guard] [игроки=strong,medium] [враги=0,1] [числа="SIEGE_DIAMONDS:2;SIEGE_DIAMONDS:8"]   guard — держится лавки, full — ломает терем
import json, os, subprocess, sys, tempfile, time
HERE = os.path.dirname(os.path.abspath(__file__)); CHECK = os.path.join(HERE, '..', 'check', 'check.py')
C = {'__file__': os.path.abspath(CHECK), '__name__': 'check'}
with open(CHECK, encoding='utf-8') as f: exec(f.read().rsplit('\nmain()', 1)[0], C)
opt = dict(a.split('=') for a in sys.argv[1:]); days = int(opt.get('дней', 4)); runs = int(opt.get('проходов', 3)); plan = opt.get('план', 'guard')
who_all, rich_all = opt.get('игроки', 'strong,medium').split(','), opt.get('враги', '0,1').split(',')   # thrower — отбивается шарами
sets = opt.get('числа', '').split(';')   # сравнить несколько наборов чисел из balance.gd
base = os.path.join(tempfile.gettempdir(), 'mushroomer_check'); copy, out = os.path.join(base, 'project_income'), os.path.join(base, 'income')
os.makedirs(out, exist_ok=True); godot = C['find_godot'](None); C['copy_project'](copy)
for n in ('bot', 'rules', 'monkey'):
	with open(os.path.join(HERE, n + '.gd'), encoding='utf-8') as f, open(os.path.join(copy, n + '.gd'), 'w', encoding='utf-8', newline='\n') as t: t.write(f.read())
with open(os.path.join(copy, 'bot.tscn'), 'w', encoding='utf-8', newline='\n') as f: f.write('[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://bot.gd" id="1"]\n\n[node name="Bot" type="Node"]\nscript = ExtResource("1")\n')
if C['wait']({'import': C['start']([godot, '--headless', '--path', copy, '--import'], 'import', out)}, 240): sys.exit('Импорт не закончился')
jobs = {}; free = max(2, (os.cpu_count() or 4) // 6)
for who in who_all:
	for rich, (v, numbers) in ((r, s) for r in rich_all for s in enumerate(sets)):
		for n in range(1, runs + 1): jobs[f'{who}_{rich}_{v}_{n}'] = ['--headless', '--fixed-fps', '60', '--path', copy, 'res://bot.tscn', '--', 'profile=' + who, 'plan=' + plan, f'seed={n}', 'swamp=' + rich, 'start_day=1', f'days={days}', 'minutes=40', 'level=1', 'set=' + numbers]
live, queue, end = {}, list(jobs), time.time() + 540
while queue or live:
	while queue and len(live) < free: n = queue.pop(0); live[n] = C['start']([godot] + jobs[n], n, out)
	for n in [n for n, j in live.items() if j.poll() is not None]: del live[n]
	for n in [n for n in live if any('Parse Error' in l for l in C['read'](out, n + '.err'))]: [j.kill() for j in live.values()]; sys.exit('Робот не запустился: ' + os.path.join(out, n + '.err'))   # иначе не кончится никогда
	if time.time() > end: [j.kill() for j in live.values()]; print('НЕ УСПЕЛИ:', *live, *queue); break
	time.sleep(.3)
got = {}
for n in jobs:
	line = [l for l in C['read'](out, n + '.log') if l.startswith('RESULT ')]
	if line: got[n] = json.loads(line[0][7:])
	else: print('нет результата:', n, C['read'](out, n + '.err')[:3])
for who in who_all:
	title = {'strong': 'Сильный игрок', 'medium': 'Средний игрок', 'thrower': 'Отбивается шарами'}.get(who, who)
	for rich, (v, numbers) in ((r, s) for r in rich_all for s in enumerate(sets)):
		games = [g for n, g in got.items() if n.startswith(f'{who}_{rich}_{v}_')]
		print(f'\n{title}, ' + ('щедрые враги' if rich == '1' else 'как было') + (f' [{numbers}]' if numbers else '') + ': ' + '; '.join(f"{g['result']} (день {max(map(int, g['income']))}, {g['time'] / 60:.0f} мин)" for g in games))
		for d in range(1, days + 1):
			row = [g['income'][str(d)] for g in games if str(d) in g['income']]
			if row: print(f'  день {d}: ' + ', '.join(f'{t} ' + '/'.join(str(int(r[k])) for r in row) for k, t in (('gold', 'золото'), ('bones', 'кости'), ('diamond', 'алмазы'), ('red', 'красные'), ('kills', 'убито'), ('spent_gold', 'потрачено золота'), ('for_diamonds', 'из них на алмазы'))))
		print('  бросков: ' + '/'.join(str(g['balls']) for g in games) + ', покупки: ' + ' | '.join(str(g['buys']) for g in games) + ', к концу: ' + ' | '.join(str(g['upgrades']) for g in games))
