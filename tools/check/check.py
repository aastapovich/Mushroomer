# Проверки игры со снимками. Работает на Mac и в Windows, кроме Python и Godot ничего не нужно.
#   python3 tools/check/check.py lang    — английский: всё ли переведено, снимки экранов (langcheck.gd)
#   python3 tools/check/check.py shots   — как картинка ложится на разные экраны (shots.gd)
#   python3 tools/check/check.py izba    — заставка «Изба»: три экрана, два языка, Esc и пробел (izbacheck.gd)
#   python3 tools/check/check.py admin   — админская панель: пределы, два файла, числа в игре, вкладка «Проверка» (admincheck.gd)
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
	('esc', '960x540', ['lang=ru', 'esc=10.4']), ('space', '960x540', ['lang=en', 'space'])]
ADMIN = [('16x9', '1280x720'), ('4x3', '1024x768'), ('32x9', '2560x720')]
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
def start(command, name, out):
	env, home = dict(os.environ), os.path.join(out, 'save_' + name)
	os.makedirs(home, exist_ok=True)
	env['APPDATA' if os.name == 'nt' else 'HOME'] = home
	with open(os.path.join(out, name + '.log'), 'wb') as log, open(os.path.join(out, name + '.err'), 'wb') as err:
		return subprocess.Popen(command, stdout=log, stderr=err, env=env)

def wait(jobs, seconds):
	end, late = time.time() + seconds, []
	for name, job in jobs.items():
		try:
			job.wait(max(1, end - time.time()))
		except subprocess.TimeoutExpired:
			job.kill()
			late.append(name)
	return late

def read(out, name):
	with open(os.path.join(out, name), encoding='utf-8', errors='replace') as f:
		return f.read().splitlines()

def main():
	if hasattr(sys.stdout, 'reconfigure'):
		sys.stdout.reconfigure(encoding='utf-8', errors='replace')
	args = argparse.ArgumentParser()
	args.add_argument('what', choices=['lang', 'shots', 'izba', 'admin'])
	args.add_argument('--godot')
	args = args.parse_args()
	godot = find_godot(args.godot)
	base = os.path.join(tempfile.gettempdir(), 'mushroomer_check')
	copy, out = os.path.join(base, 'project_' + args.what), os.path.join(base, args.what)  # копии разные: можно запускать обе сразу
	shutil.rmtree(out, ignore_errors=True)
	os.makedirs(out)
	script = {'lang': 'langcheck', 'shots': 'shots', 'izba': 'izbacheck', 'admin': 'admincheck'}[args.what]
	copy_project(copy)
	add_scene(copy, script)
	if wait({'import': start([godot, '--headless', '--path', copy, '--import'], 'import', out)}, 240):
		sys.exit('Импорт не закончился за 4 минуты: ' + os.path.join(out, 'import.err'))
	common = [godot, '--audio-driver', 'Dummy', '--windowed', '--path', copy]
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
	else:
		for name, size, extra in SCREENS:
			tail = [folder, 'name=' + name] + ([extra] if extra else [])
			jobs[name] = start(common + ['--resolution', size, 'res://shots.tscn', '--'] + tail, name, out)
	late = wait(jobs, LIMIT)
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
