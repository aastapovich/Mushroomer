# Три робота с разными привычками проходят игру целиком, без окон, и ведут тот же дневник, что и живая игра (Globals/diary.gd).
# Домосед не отходит от лавки, ломатель бегает к дому монстров, третий играет, как автор: днём палкой, ночью шарами.
# Уровни идут отдельно: на болото герой всё равно приходит с одинаковым запасом.
#   python3 tools/simulator/three.py [проходов=4] [уровни=game,swamp] [роботы=home,raider,thrower] [сложность=1] [минут=100] [разом=6] [числа="SIEGE_DIAMONDS:8"]
#   … итог=1 — не играть, а посчитать по тому, что уже сыграно (можно, пока партии ещё идут)
# Партия на всю игру — это минут десять-двадцать. Запускать, когда компьютер свободен: каждая занимает 2–3 ядра.
import collections, glob, json, os, sys, tempfile, time
HERE = os.path.dirname(os.path.abspath(__file__)); CHECK = os.path.join(HERE, '..', 'check', 'check.py')
C = {'__file__': os.path.abspath(CHECK), '__name__': 'check'}
with open(CHECK, encoding='utf-8') as f: exec(f.read().rsplit('\nmain()', 1)[0], C)
sys.path.insert(0, os.path.join(HERE, '..', 'diary')); import read as diary
WHO = {'home': ('Домосед', 'home'), 'raider': ('Ломатель', 'full'), 'thrower': ('Как автор', 'full')}
SWAMP = {'game': 'лес', 'swamp': 'болото'}
opt = dict(a.split('=', 1) for a in sys.argv[1:]); runs = int(opt.get('проходов', 4)); minutes = opt.get('минут', '100')
scenes, who = opt.get('уровни', 'game,swamp').split(','), opt.get('роботы', 'home,raider,thrower').split(',')
free = min(int(opt.get('разом', 6)), max(2, (os.cpu_count() or 4) // 6))
base = os.path.join(tempfile.gettempdir(), 'mushroomer_check'); copy, out = os.path.join(base, 'project_three'), os.path.join(base, 'three')
os.makedirs(out, exist_ok=True)
if opt.get('итог') != '1':
	godot = C['find_godot'](None); C['copy_project'](copy)
	for name in os.listdir(out):   # итоги прошлого раза: они только наши
		if name.endswith(('.log', '.err', '.jsonl')): os.remove(os.path.join(out, name))
	for n in ('bot', 'rules', 'monkey'):
		with open(os.path.join(HERE, n + '.gd'), encoding='utf-8') as f, open(os.path.join(copy, n + '.gd'), 'w', encoding='utf-8', newline='\n') as t: t.write(f.read())
	with open(os.path.join(copy, 'bot.tscn'), 'w', encoding='utf-8', newline='\n') as f: f.write('[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://bot.gd" id="1"]\n\n[node name="Bot" type="Node"]\nscript = ExtResource("1")\n')
	if C['wait']({'import': C['start']([godot, '--headless', '--path', copy, '--import'], 'import', out)}, 240): sys.exit('Импорт не закончился')
	jobs = {}
	for seed in range(1, runs + 1):   # по кругу: если прервать, у всех роботов партий поровну
		for scene in scenes:
			for w in who:
				n = f'{scene}_{w}_{seed}'
				jobs[n] = ['--headless', '--fixed-fps', '60', '--path', copy, 'res://bot.tscn', '--', 'profile=' + w, 'plan=' + WHO[w][1], f'seed={seed}', 'start_day=1', 'days=30',
					'minutes=' + minutes, 'level=' + opt.get('сложность', '1'), 'set=' + opt.get('числа', ''), 'diary=' + os.path.join(out, n + '.jsonl')] + (['swamp=1'] if scene == 'swamp' else [])
	live, queue = {}, list(jobs)
	while queue or live:
		while queue and len(live) < free: n = queue.pop(0); live[n] = C['start']([godot] + jobs[n], n, out)
		for n in [n for n in live if any('Parse Error' in l for l in C['read'](out, n + '.err'))]:
			[j.kill() for j in live.values()]; sys.exit('Робот не запустился: ' + os.path.join(out, n + '.err'))
		for n in [n for n, j in live.items() if j.poll() is not None]: del live[n]
		time.sleep(.5)
for scene in scenes:
	for w in who:
		games = [diary.study(l) for l in map(diary.load, sorted(glob.glob(os.path.join(out, f'{scene}_{w}_*.jsonl')))) if l and l[-1]['e'] == 'end']
		if not games: continue
		print(f"\n════ {SWAMP[scene]}: {WHO[w][0]} ════"); diary.total(games)
		print('Партии: ' + '; '.join(f"{g['end']}, {g['day']}-й день, {g['time'] / 60:.0f} мин" for g in games))
broken = collections.Counter(); errors = collections.Counter()   # заодно: что игра сделала не по правилам
for path in glob.glob(os.path.join(out, '*.log')):
	for l in open(path, encoding='utf-8', errors='ignore'):
		if l.startswith('RESULT '): broken.update(json.loads(l[7:]).get('broken', {}).keys())
for path in glob.glob(os.path.join(out, '*.err')):
	if 'import' not in path: errors.update(l.strip()[:150] for l in open(path, encoding='utf-8', errors='ignore') if 'SCRIPT ERROR' in l)
for title, found in (('Не по правилам', broken), ('Ошибки', errors)):
	if found: print(f'\n{title}: ' + '; '.join(f'{k} — {v}' for k, v in found.most_common()))
