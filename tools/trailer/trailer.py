# Снимает планы трейлера в настоящей игре (запись кино Godot) и делает из них mp4.
#   py tools/trailer/trailer.py                  — план house (можно и кнопкой «Запустить» в VS Code)
#   py tools/trailer/trailer.py fight king       — несколько планов разом, по-русски
#   py tools/trailer/trailer.py all --lang en    — все планы
# Нужны Godot и  pip install imageio-ffmpeg  (в нём свой ffmpeg, ставить в систему не надо).
# Снимается копия проекта во временной папке: сам проект и сохранения игрока не трогаются.
# Кадры пишутся ровно 60 в секунду, даже если компьютер не успевает: снимать можно медленно.
import argparse, os, re, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SIZE = '1920x1080'
SHOTS = ['open', 'intro', 'fight', 'grow', 'siege', 'house', 'king', 'end']  # то же в director.gd; ещё titles — титры картинками
QUALITY = 0.95  # сжатие кадров при записи; 1.0 — без потерь, но файл огромный

def find_godot(given):
	import glob
	if given:
		return os.path.expanduser(given)
	for place in ['~/OneDrive/Desktop/Godot_v4*_win64.exe', '~/Desktop/Godot_v4*_win64.exe', '~/Downloads/Godot_v4*_win64.exe',
			'/Applications/Godot*.app/Contents/MacOS/Godot', '~/Applications/Godot*.app/Contents/MacOS/Godot']:
		for path in sorted(glob.glob(os.path.expanduser(place)), reverse=True):
			return path
	return shutil.which('godot') or sys.exit('Godot не найден, укажи --godot путь')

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
		text = re.sub(r'config/name="[^"]*"', 'config/name="MushroomerTrailer"', f.read())
	# кино пишется размером окна: задаём его здесь, одной --resolution мало
	w, h = SIZE.split('x')
	text = text.replace('window/stretch/mode=', 'window/size/window_width_override=%s\nwindow/size/window_height_override=%s\n'
		'window/stretch/mode=' % (w, h))
	text += '\n[editor]\n\nmovie_writer/mjpeg_quality=%s\n' % QUALITY
	with open(settings, 'w', encoding='utf-8', newline='\n') as f:
		f.write(text)
	shutil.copy2(os.path.join(HERE, 'director.gd'), copy)
	with open(os.path.join(copy, 'director.tscn'), 'w', encoding='utf-8', newline='\n') as f:
		f.write('[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://director.gd" id="1"]\n\n'
			'[node name="Director" type="Node"]\nscript = ExtResource("1")\n')

def run(command, log, env=None):
	with open(log, 'wb') as out:
		return subprocess.run(command, stdout=out, stderr=subprocess.STDOUT, env=env).returncode

def main():
	if hasattr(sys.stdout, 'reconfigure'):
		sys.stdout.reconfigure(encoding='utf-8', errors='replace')
	args = argparse.ArgumentParser()
	args.add_argument('shot', nargs='*', default=['house'], help='какие планы снять: %s или all (без имени — house)' % ' '.join(SHOTS))
	args.add_argument('--lang', default='ru')
	args.add_argument('--seed', default='1', help='другой номер — другой дубль: бомбы и враги ведут себя иначе')
	args.add_argument('--godot')
	args = args.parse_args()
	import imageio_ffmpeg
	ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
	godot = find_godot(args.godot)
	base = os.path.join(tempfile.gettempdir(), 'mushroomer_trailer')
	copy, out = os.path.join(base, 'project'), os.path.join(base, 'shots')
	os.makedirs(out, exist_ok=True)
	copy_project(copy)
	print('импорт…')
	run([godot, '--headless', '--path', copy, '--import'], os.path.join(out, 'import.log'))
	shots = SHOTS if args.shot == ['all'] else args.shot
	if 'titles' in shots:  # титры — картинки, не кино
		shots.remove('titles')
		run([godot, '--path', copy, '--windowed', '--resolution', '960x540', 'res://director.tscn', '--', 'shot=titles',
			'lang=' + args.lang, 'out=' + out.replace('\\', '/')], os.path.join(out, 'titles_%s.log' % args.lang))
		print('Титры:', os.path.join(out, 't*_%s.png' % args.lang))
	jobs = {}
	for shot in shots:  # все планы снимаются разом, каждый в своём окне
		name = '%s_%s' % (shot, args.lang)
		env = dict(os.environ)
		home = os.path.join(out, 'save_' + name)  # свои сохранения и настройки
		os.makedirs(home, exist_ok=True)
		env['APPDATA' if os.name == 'nt' else 'HOME'] = home
		print('съёмка', name, '…')
		log = open(os.path.join(out, name + '.log'), 'wb')
		jobs[name] = (subprocess.Popen([godot, '--path', copy, '--windowed', '--resolution', SIZE, '--fixed-fps', '60',
			'--write-movie', os.path.join(out, name + '.avi'), 'res://director.tscn', '--',
			'shot=' + shot, 'lang=' + args.lang, 'seed=' + args.seed], stdout=log, stderr=subprocess.STDOUT, env=env), log)
	for name, (job, log) in jobs.items():
		job.wait()
		log.close()
		with open(os.path.join(out, name + '.log'), encoding='utf-8', errors='replace') as f:
			for line in f:
				if re.search(r'SCRIPT ERROR|Parse Error|ERROR:', line) and 'resources still in use' not in line:
					print('  %s: %s' % (name, line.rstrip()))
		mp4 = os.path.join(out, name + '.mp4')
		run([ffmpeg, '-y', '-i', os.path.join(out, name + '.avi'), '-vf', 'scale=in_range=pc:out_range=tv,format=yuv420p',
			'-color_range', 'tv', '-c:v', 'libx264', '-preset', 'slow', '-crf', '16',
			'-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', mp4], os.path.join(out, name + '_ffmpeg.log'))
		# лист с кадрами — посмотреть план, не открывая видео. Заставка длинная: кадр в секунду
		every = '1' if name.startswith('intro') else '2'
		run([ffmpeg, '-y', '-i', mp4, '-vf', 'fps=%s,scale=480:-1,tile=6x10' % every, '-frames:v', '1',
			os.path.join(out, name + '_sheet.png')], os.path.join(out, name + '_sheet.log'))
		print('Готово:', mp4)

main()
