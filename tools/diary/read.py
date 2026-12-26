# Дневники игры (Globals/diary.gd) — коротко и по-русски: где гибнет герой, когда падает лавка, на что уходит золото.
#   python3 tools/diary/read.py [файлы или папка]   — без имён берёт дневники живой игры на этом компьютере
#   … последние=5  — только свежие;  … вместе=1  — одним итогом, без списка партий
import collections, glob, json, os, sys
HOMES = ['~/Library/Application Support/Godot/app_userdata/Mushroomer/diary', '~/AppData/Roaming/Godot/app_userdata/Mushroomer/diary',
	'~/.local/share/godot/app_userdata/Mushroomer/diary']
WHO = {'skeleton': 'скелет', 'mushroom': 'гриб', 'skeleton_king': 'Король', 'limping_king': 'хромой Король', 'yaga': 'Баба-яга', 'flask': 'склянка Яги',
	'kikimora': 'кикимора', 'crow': 'ворона', 'shop_crow': 'ворона у лавки', 'spider': 'паучок', 'bomb': 'бомба', 'other': 'прочее'}
SCENES = {'game': 'лес', 'swamp': 'болото'}

def load(path):
	lines = []
	with open(path, encoding='utf-8') as f:
		for line in f:
			try: lines.append(json.loads(line))
			except ValueError: pass   # игру закрыли на полуслове
	return lines

def study(lines):
	"""Одна партия: что в ней случилось"""
	start = lines[0]; last = lines[-1]
	game = {'scene': start['scene'], 'level': start['level'], 'date': start['date'], 'loaded': start['loaded'], 'from_day': start['day'], 'day': last['day'],
		'time': last['t'], 'cheats': set(), 'deaths': [], 'hurt': collections.Counter(), 'spent': collections.Counter(), 'buys': collections.Counter(),
		'gold': collections.Counter(), 'shop_low': {}, 'done': {}, 'end': 'вышел', 'sieges': 0, 'numbers': start.get('numbers', {})}
	gold = blue = None; paid = 0
	for l in lines:
		day, e = l['day'], l['e']
		if e == 'hurt':
			game['hurt'][l['who']] += l['lost']
			if l['died']:
				game['deaths'].append((day, l['night'], l['who'], l['x'], l['lives'], l['t']))
				if l['hp'] <= 0: game['end'] = 'герой погиб'
		elif e == 'buy':
			game['buys'][l['id']] += 1
			paid += l['price'].get('gold', 0)
			game['spent'][l['id']] += l['price'].get('gold', 0)
		elif e == 'shop_destroyed':
			game['end'] = 'лавка разрушена'; game['away'] = l['away']
		elif e == 'now':
			if l['what'] in ('immortal', 'strong_shop') and l['is']: game['cheats'].add(l['what'])
			if l['what'] == 'sieges': game['sieges'] = l['is']
			if l['what'] == 'chase' and l['is']: game['end'] = 'прошёл уровень'
			if l['what'] == 'yaga' and l['is'] == 2: game['end'] = 'прошёл уровень'
			if l['what'] == 'boss' and l['is'] == 2 and start['scene'] == 'game': game['end'] = 'прошёл уровень'
			if l['what'] == 'boss' and l['is']: game.setdefault('boss', []).append((l['is'], day))
		elif e == 'so':
			if gold is not None: game['gold'][day] += l['gold'] - gold + paid
			gold, paid = l['gold'], 0
			if l['shop_max']: game['shop_low'][day] = min(game['shop_low'].get(day, 1.0), l['shop'] / l['shop_max'])
			game['done'] = l['done']
	return game

def times(day, night): return f"день {day}, {'ночь' if night else 'светло'}"

def one(g):
	head = f"{g['date'].replace('T', ' ')[:16]}  {SCENES.get(g['scene'], g['scene'])}, сложность {g['level']}, дни {g['from_day']}–{g['day']}, {g['time'] / 60:.0f} мин: {g['end']}"
	if g['end'] == 'лавка разрушена': head += f" (герой был в {g['away']} точках от неё)"
	if g['cheats']: head += '  [поддавки: ' + ', '.join(sorted(g['cheats'])) + ']'
	print(head)
	for day, night, who, x, lives, t in g['deaths']: print(f"    жизнь потеряна: {times(day, night)}, {WHO.get(who, who)}, место {x}, осталось {lives}")
	print('    лавка опускалась до: ' + ', '.join(f'{d}-й {v:.0%}' for d, v in sorted(g['shop_low'].items())))
	print('    золото за день: ' + ', '.join(f'{d}-й {v}' for d, v in sorted(g['gold'].items())) + '; потрачено: ' + (', '.join(f'{k} {v}' for k, v in g['spent'].most_common() if v) or 'ничего'))
	print('    сделано: ' + ', '.join(f'{k} {v}' for k, v in sorted(g['done'].items())))

def total(games):
	n = len(games)
	print(f'\nВСЕГО партий: {n}. ' + ', '.join(f'{k} — {v}' for k, v in collections.Counter(g['end'] for g in games).most_common()))
	deaths = [d for g in games for d in g['deaths']]
	if deaths:
		print(f'Жизней потеряно на партию: {len(deaths) / n:.1f}. От кого: ' + ', '.join(f'{WHO.get(k, k)} {v / len(deaths):.0%}' for k, v in collections.Counter(d[2] for d in deaths).most_common())
			+ f"; ночью {sum(d[1] for d in deaths) / len(deaths):.0%}")
		print('По дням: ' + ', '.join(f'{k}-й {v}' for k, v in sorted(collections.Counter(d[0] for d in deaths).items())))
	lost = [g for g in games if g['end'] == 'лавка разрушена']
	if lost: print('Лавка пала в дни: ' + ', '.join(f'{k}-й {v}' for k, v in sorted(collections.Counter(g['day'] for g in lost).items())) + f"; героя рядом не было: {sum(g['away'] > 700 for g in lost)} из {len(lost)}")
	near, alone = (sum(g['done'].get(k, 0) for g in games) for k in ('shop_lost', 'shop_lost_alone'))
	if near + alone: print(f'Урон лавке, пока героя рядом нет: {alone / (near + alone):.0%}')
	spent = sum((g['spent'] for g in games), collections.Counter())
	if spent: print('Золото уходит на: ' + ', '.join(f'{k} {v / sum(spent.values()):.0%}' for k, v in spent.most_common() if v))
	by_day = collections.defaultdict(list)
	for g in games:
		for d, v in g['gold'].items(): by_day[d].append(v)
	if by_day: print('Золота за день (середина): ' + ', '.join(f'{d}-й {sorted(v)[len(v) // 2]}' for d, v in sorted(by_day.items())))

def main():
	opt = dict(a.split('=', 1) for a in sys.argv[1:] if '=' in a); given = [a for a in sys.argv[1:] if '=' not in a]
	files = []
	for place in given or [os.path.expanduser(h) for h in HOMES]: files += sorted(glob.glob(os.path.join(place, '*.jsonl'))) if os.path.isdir(place) else [p for p in [place] if os.path.isfile(p)]
	files = files[-int(opt.get('последние', 100000)):]
	games = [study(l) for l in map(load, files) if l and l[0]['e'] == 'start' and l[-1]['t'] > 20]
	if not games: sys.exit('Дневников пока нет')
	if not opt.get('вместе'):
		for g in games: one(g)
	fair = [g for g in games if not g['cheats']]
	if fair: total(fair)

if __name__ == '__main__': main()
