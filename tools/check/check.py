# Проверки игры со снимками. Работает на Mac и в Windows, кроме Python и Godot ничего не нужно.
#   python3 tools/check/check.py lang    — английский: всё ли переведено, снимки экранов (langcheck.gd)
#   python3 tools/check/check.py shots   — как картинка ложится на разные экраны (shots.gd)
#   python3 tools/check/check.py izba    — заставка «Изба»: три экрана, два языка, Esc и пробел (izbacheck.gd)
#   python3 tools/check/check.py admin   — админская панель: пределы, два файла, числа в игре, вкладка «Проверка» (admincheck.gd)
#   python3 tools/check/check.py finale  — конец первого уровня: лавка уходит, монеты, край карты; бомба при подкате (finalecheck.gd)
#   python3 tools/check/check.py swamp   — второй уровень: граница леса и болота, монеты, ночь (swampcheck.gd)
#   python3 tools/check/check.py kikimora — кикимора: крадёт с тропы, держит за ноги, лезет в карман, дерётся ночью (kikimoracheck.gd)
#   python3 tools/check/check.py yaga    — Баба-яга: склянки, налёт, падение ступы, бой пешком, тень и шалость (yagacheck.gd)
#   python3 tools/check/check.py king    — хромой Король: ход, удар бадиком, колено, выход из терема (kingcheck.gd)
#   python3 tools/check/check.py home    — возвращение домой: лес, двор, новый дом и забор, стол, кнопки (homecheck.gd)
#   python3 tools/check/check.py morning — утренние грибы: экран, что даёт каждый, сытая избушка ночью, сохранение (morningcheck.gd)
#   python3 tools/check/check.py crow    — ворона: уносит шляпу, корзина, палка, удары по коряге, новая шляпа утром, тень Яги (crowcheck.gd)
#   python3 tools/check/check.py nights  — особенные ночи болота: папоротник, гроза, туман, расписание и сохранение (nightscheck.gd)
#   python3 tools/check/check.py places  — как начинаются уровни: «Игра», «Загрузить», «Начало болота» (placescheck.gd)
# Если Godot не нашёлся: добавить  --godot "/путь/к/Godot.app/Contents/MacOS/Godot"
# Проверяется копия проекта во временной папке: сам проект и сохранения игрока не трогаются.
# Около минуты, на экране открываются несколько окон игры. Снимки и журналы — в папке, которую скрипт напишет в конце.
import argparse, glob, os, re, shutil, subprocess, sys, tempfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HERE = os.path.dirname(os.path.abspath(__file__))
PLACES = ['/Applications/Godot*.app/Contents/MacOS/Godot', '~/Applications/Godot*.app/Contents/MacOS/Godot',
	'~/Downloads/Godot*.app/Contents/MacOS/Godot', '~/Desktop/Godot*.app/Contents/MacOS/Godot',
	'~/Desktop/Godot_v4*_win64.exe', '~/OneDrive/Desktop/Godot_v4*_win64.exe', '~/Downloads/Godot_v4*_win64.exe']
LANG = ['check', 'menu', 'play', 'story', 'trade']
SCREENS = [('4x3', '1024x768', ''), ('16x10', '1440x900', ''), ('16x9', '1920x1080', ''), ('21x9', '2560x1080', ''),
	('32x9', '2560x720', ''), ('full', '1280x720', 'full'), ('max', '1280x720', 'max')]
IZBA = [('ru16x9', '1280x720', ['lang=ru']), ('en4x3', '1024x768', ['lang=en']), ('ru32x9', '2048x576', ['lang=ru']),
	('esc', '960x540', ['lang=ru', 'esc=10.4']), ('space', '960x540', ['lang=en', 'space']), ('forest', '1280x720', ['lang=ru', 'forest'])]
ADMIN = [('16x9', '1280x720'), ('4x3', '1024x768'), ('32x9', '2560x720')]
FINALE = [('ru16x9', '1280x720'), ('en4x3', '1024x768'), ('ru32x9', '2560x720'), ('esc', '960x540')]
SWAMP = [('ru16x9', '1280x720'), ('en4x3', '1024x768'), ('ru32x9', '2560x720')]
KIKIMORA = [('coins', '1280x720'), ('legs', '1280x720'), ('pocket', '1280x720'), ('claws', '1280x720'), ('raid', '1280x720'), ('raid4x3', '1024x768')]
KING = [('moves', '1280x720'), ('fight', '1280x720'), ('exit', '1280x720')]
YAGA = [('air', '1280x720'), ('ground', '1280x720'), ('days', '1280x720'), ('whistle', '1280x720')]
PLACES_SCREENS = [('flow', '1280x720')]
SAVE = [('morning', '960x540'), ('king', '960x540'), ('whistle', '960x540'), ('yaga', '960x540'), ('screen', '1280x720'), ('leave', '1024x768')]
MORNING = [('look16x9', '1280x720'), ('look4x3', '1024x768'), ('look32x9', '2560x720'), ('eat', '960x540'), ('kick', '1280x720'), ('angry', '1280x720'), ('keep', '960x540')]
MIMIC = [('foe', '1280x720'), ('hurt', '1280x720'), ('joy', '1280x720'), ('bored', '960x540'), ('menu', '1280x720')]
COMBO = [('lesson', '1280x720'), ('series', '1280x720'), ('round', '1280x720'), ('look_en4x3', '1024x768'), ('look_ru32x9', '2560x720'),
	('menu_ru', '1280x720'), ('menu_en4x3', '1024x768'), ('menu_ru32x9', '2560x720')]
CROW = [('steal', '1280x720'), ('guard', '1280x720'), ('days', '1280x720'), ('look4x3', '1024x768'), ('look32x9', '2560x720'),
	('shop', '1280x720'), ('shop4x3', '1024x768'), ('shop32x9', '2560x720')]
NIGHTS = [('fern', '1280x720'), ('fernrun', '1280x720'), ('weather', '1280x720'), ('forest', '1280x720'), ('storm', '1280x720'), ('fog', '1280x720'), ('days', '1280x720'), ('storm32x9', '2560x720'), ('fog4x3', '1024x768')]
RISE = [('forest', '1280x720'), ('swamp', '1280x720'), ('death', '1280x720')]
HOME = [('first', '1280x720'), ('first4x3', '1024x768'), ('first32x9', '2560x720'), ('first_esc', '960x540'), ('ru16x9', '1280x720'), ('4x3', '1024x768'), ('esc', '960x540'), ('leave', '1280x720'), ('leave4x3', '1024x768'), ('leave32x9', '2560x720'), ('leave_esc', '960x540')]
NOISE = re.compile(r'shader cache|resources still|ObjectDB instances')
LIMIT = 90  # секунд на все окна

def find_godot(given):
	if given:
		return os.path.expanduser(given)
	for place in PLACES:
		for path in sorted(glob.glob(os.path.expanduser(place)), reverse=True):
			return path
	found = shutil.which('godot') or shutil.which('godot4')
	if not found:
		sys.exit('Godot не найден. Укажи путь: --godot "/Applications/Godot.app/Contents/MacOS/Godot"')
	return found

# Свежая копия без лишнего. Папку .godot оставляем: со второго раза импорт быстрый
def copy_project(copy):
	os.makedirs(copy, exist_ok=True)
	for name in os.listdir(copy):
		if name != '.godot':
			path = os.path.join(copy, name)
			shutil.rmtree(path) if os.path.isdir(path) else os.remove(path)
	for name in os.listdir(ROOT):
		if name in ('.git', '.godot', '.vscode', 'tools', 'Builds', 'Doc'):
			continue
		path = os.path.join(ROOT, name)
		if os.path.isdir(path):
			shutil.copytree(path, os.path.join(copy, name))
		else:
			shutil.copy2(path, copy)
	settings = os.path.join(copy, 'project.godot')
	with open(settings, encoding='utf-8') as f:
		text = re.sub(r'config/name="[^"]*"', 'config/name="MushroomerCheck"', f.read())
	with open(settings, 'w', encoding='utf-8', newline='\n') as f:
		f.write(text)

def add_scene(copy, script):
	shutil.copy2(os.path.join(HERE, script + '.gd'), copy)
	with open(os.path.join(copy, script + '.tscn'), 'w', encoding='utf-8', newline='\n') as f:
		f.write('[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://%s.gd" id="1"]\n\n'
			'[node name="Check" type="Node"]\nscript = ExtResource("1")\n' % script)

# У каждого окна свои сохранения и настройки
# На Mac окно Godot само лезет вперёд и мешает тому, кто играет. Прокладка quiet_mac.m делает его невидимым
def quiet(out):
	lib = os.path.join(out, 'quiet_%d.dylib' % os.getpid())
	if not os.path.exists(lib):
		done = shutil.which('clang') and subprocess.run(['clang', '-dynamiclib', '-fobjc-arc', '-framework', 'Cocoa', '-o', lib, os.path.join(HERE, 'quiet_mac.m')], capture_output=True).returncode == 0
		if not done:
			sys.exit('Не собралась прокладка quiet_mac.m: без неё окна вылезут поверх игры. Поставить инструменты: xcode-select --install')
	return lib

def start(command, name, out):
	env, home = dict(os.environ), os.path.join(out, 'save_' + name)
	if sys.platform == 'darwin' and '--headless' not in command:
		env['DYLD_INSERT_LIBRARIES'] = quiet(out)
	os.makedirs(home, exist_ok=True)
	env['APPDATA' if os.name == 'nt' else 'HOME'] = home
	with open(os.path.join(out, name + '.log'), 'wb') as log, open(os.path.join(out, name + '.err'), 'wb') as err:
		return subprocess.Popen(command, stdout=log, stderr=err, env=env)

# Сама проверка сломалась (ошибка в её скрипте) — окно уже не закроется, ждать его незачем
def broken(out, name):
	return bool(re.search(r'res://\w*(check|shots)\.gd', ''.join(l for l in read(out, name + '.err') if 'SCRIPT ERROR' not in l)))

def wait(jobs, seconds, out=None):
	end, late, left = time.time() + seconds, [], dict(jobs)
	while left:
		for name, job in list(left.items()):
			if job.poll() is not None:
				del left[name]
			elif time.time() > end or (out and broken(out, name)):
				job.kill()
				late.append(name)
				del left[name]
		time.sleep(0.2)
	return late

def read(out, name):
	with open(os.path.join(out, name), encoding='utf-8', errors='replace') as f:
		return f.read().splitlines()

def main():
	if hasattr(sys.stdout, 'reconfigure'):
		sys.stdout.reconfigure(encoding='utf-8', errors='replace')
	args = argparse.ArgumentParser()
	args.add_argument('what', choices=['lang', 'shots', 'izba', 'admin', 'swamp', 'finale', 'kikimora', 'king', 'yaga', 'home', 'places', 'save', 'morning', 'crow', 'mimic', 'combo', 'nights', 'rise'])
	args.add_argument('--godot')
	args.add_argument('--only', help='одно окно или несколько через запятую, например esc,ru16x9')
	args = args.parse_args()
	godot = find_godot(args.godot)
	base = os.path.join(tempfile.gettempdir(), 'mushroomer_check')
	copy, out = os.path.join(base, 'project_' + args.what), os.path.join(base, args.what)  # копии разные: можно запускать обе сразу
	shutil.rmtree(out, ignore_errors=True)
	os.makedirs(out)
	script = {'lang': 'langcheck', 'shots': 'shots', 'izba': 'izbacheck', 'admin': 'admincheck', 'swamp': 'swampcheck', 'finale': 'finalecheck', 'kikimora': 'kikimoracheck', 'king': 'kingcheck', 'yaga': 'yagacheck', 'home': 'homecheck', 'places': 'placescheck', 'save': 'savecheck', 'morning': 'morningcheck', 'crow': 'crowcheck', 'mimic': 'mimiccheck', 'combo': 'combocheck', 'nights': 'nightscheck', 'rise': 'risecheck'}[args.what]
	copy_project(copy)
	add_scene(copy, script)
	if wait({'import': start([godot, '--headless', '--path', copy, '--import'], 'import', out)}, 240):
		sys.exit('Импорт не закончился за 4 минуты: ' + os.path.join(out, 'import.err'))
	common = [godot, '--audio-driver', 'Dummy', '--windowed', '--max-fps', '60', '--path', copy]
	if args.only:
		for windows in (SCREENS, IZBA, ADMIN, SWAMP, FINALE, KIKIMORA, KING, YAGA, HOME, PLACES_SCREENS, SAVE, MORNING, CROW, MIMIC, COMBO, NIGHTS, RISE):
			windows[:] = [w for w in windows if w[0] in args.only.split(',')]
		LANG[:] = [w for w in LANG if w in args.only.split(',')]
	folder, jobs = 'out=' + out.replace('\\', '/'), {}
	if args.what == 'lang':
		for mode in LANG:
			jobs[mode] = start(common + ['--resolution', '1280x720', 'res://langcheck.tscn', '--', folder, 'mode=' + mode], mode, out)
	elif args.what == 'izba':
		for name, size, extra in IZBA:
			jobs[name] = start(common + ['--resolution', size, 'res://izbacheck.tscn', '--', folder, 'name=' + name] + extra, name, out)
	elif args.what == 'admin':
		for name, size in ADMIN:
			jobs[name] = start(common + ['--resolution', size, 'res://admincheck.tscn', '--', folder, 'name=' + name], name, out)
	elif args.what in ('swamp', 'finale', 'kikimora', 'king', 'yaga', 'home', 'places', 'save', 'morning', 'crow', 'mimic', 'combo', 'nights', 'rise'):
		for name, size in {'swamp': SWAMP, 'finale': FINALE, 'kikimora': KIKIMORA, 'king': KING, 'yaga': YAGA, 'home': HOME, 'places': PLACES_SCREENS, 'save': SAVE, 'morning': MORNING, 'crow': CROW, 'mimic': MIMIC, 'combo': COMBO, 'nights': NIGHTS, 'rise': RISE}[args.what]:
			jobs[name] = start(common + ['--resolution', size, 'res://%s.tscn' % script, '--', folder, 'name=' + name], name, out)
	else:
		for name, size, extra in SCREENS:
			tail = [folder, 'name=' + name] + ([extra] if extra else [])
			jobs[name] = start(common + ['--resolution', size, 'res://shots.tscn', '--'] + tail, name, out)
	if not jobs:
		sys.exit('Нет такого окна: %s' % args.only)
	late = wait(jobs, LIMIT, out)
	failed = bool(late)
	for name in jobs:
		print('===', name, '— НЕ УСПЕЛ' if name in late else '')
		lines = read(out, name + '.log')
		for line in lines:
			if re.match(r'(NOKEY|UNUSED|MARKS|CYR|LOOKUP|RU LEAK|RUSSIAN|WIDE|DONE|FAIL|texts=)', line) or ' изба ' in line or ' window=' in line:
				print('  ' + line)
		if args.what != 'shots' and not any(re.match(r'DONE \w+ bad=0$', line) for line in lines):
			failed = True
		if args.what == 'shots' and sum(' window=' in line for line in lines) != 5:
			failed = True
		for line in read(out, name + '.err'):
			if re.search(r'SCRIPT ERROR|Parse Error|ERROR:', line) and not NOISE.search(line):
				print('  ' + line)
				failed = True
	print('\nСнимки и журналы:', out)
	print('ЕСТЬ ЗАМЕЧАНИЯ' if failed else 'ВСЁ В ПОРЯДКЕ')
	sys.exit(1 if failed else 0)

main()
