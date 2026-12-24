# Обложка для YouTube из кадра настоящей игры: Король встаёт в столбах света, Лукьян против войска.
#   python3 tools/trailer/cover.py              — снять серию (план cover в director.gd) и собрать обложку из кадра 21
#   python3 tools/trailer/cover.py --frame 14   — другой кадр той же серии, без пересъёмки (номера — на листе кадров)
#   python3 tools/trailer/cover.py --lang en    — английская надпись (вычитывает помощник автора)
# Нужны Godot, skia-python, numpy, Pillow. Снимается копия проекта во временной папке.
# Готовое — в папке mushroomer_trailer/cover во временной папке; в Builds/YouTube кладёт автор (или Claude по просьбе).
import argparse, glob, os, subprocess, sys, tempfile
import numpy as np, skia
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
# копия проекта и поиск Godot — как у съёмки трейлера (всё до запуска съёмки)
with open(os.path.join(HERE, 'trailer.py'), encoding='utf-8') as f:
	exec(f.read().split('def run(')[0])
SIZE = '1440x810'   # экран Mac ниже 1080: окно больше экрана урезается
TEXTS = {'ru': ['ГРИБНИК', 'ПРОТИВ СКЕЛЕТОВ'], 'en': ['MUSHROOM PICKER', 'VS SKELETONS']}

def col(r, g, b, a=255): return skia.Color(int(r), int(g), int(b), int(a))

def shoot(godot, out):
	copy = os.path.join(os.path.dirname(out), 'project')
	copy_project(copy)
	for old in glob.glob(os.path.join(out, 'cover_*.png')):
		os.remove(old)
	print('импорт…')
	subprocess.run([godot, '--headless', '--path', copy, '--import'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
	env = dict(os.environ)
	home = os.path.join(out, 'save')
	os.makedirs(home, exist_ok=True)
	env['APPDATA' if os.name == 'nt' else 'HOME'] = home
	print('съёмка…')
	subprocess.run([godot, '--path', copy, '--windowed', '--resolution', SIZE, '--fixed-fps', '60', '--audio-driver', 'Dummy',
		'res://director.tscn', '--', 'shot=cover', 'seed=2', 'lang=ru', 'out=' + out.replace('\\', '/')],
		stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env=env)
	frames = sorted(glob.glob(os.path.join(out, 'cover_*.png')))
	w, h, cols = 288, 162, 5
	sheet = Image.new('RGB', (cols * w, (len(frames) + cols - 1) // cols * h))
	draw = ImageDraw.Draw(sheet)
	for i, path in enumerate(frames):
		x, y = i % cols * w, i // cols * h
		sheet.paste(Image.open(path).convert('RGB').resize((w, h)), (x, y))
		draw.text((x + 4, y + 2), str(i), fill=(255, 255, 0))
	sheet.save(os.path.join(out, 'кадры.jpg'), quality=85)
	print('Лист кадров:', os.path.join(out, 'кадры.jpg'))

# Кадр светлее и сочнее, края темнее: на маленьком значке фигуры читаются
def grade(im):
	w0, h0 = im.size
	x, cw = round(w0 * .076), round(w0 * .924)   # Лукьян слева, Король и войско справа
	im = im.convert('RGB').crop((x, 0, x + cw, round(cw * 9 / 16))).resize((1280, 720), Image.LANCZOS)
	a = np.asarray(im).astype(np.float32) / 255
	a = (a ** .68 - .5) * 1.2 + .5
	g = a.mean(axis=2, keepdims=True)
	a = g + (a - g) * 1.25
	yy, xx = np.mgrid[0:720, 0:1280]
	d = np.sqrt(((xx - 640) / 640) ** 2 + ((yy - 360) / 360) ** 2)
	a *= np.clip(1 - (d - .55) * .55, .35, 1)[..., None]
	return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))

# Надпись шрифтом заголовков игры: тень, тёмный край, заливка сверху вниз
def text(c, s, x, y, size, align='left', fill=((255, 232, 150), (232, 136, 40)), edge=(52, 22, 8)):
	font = skia.Font(skia.Typeface.MakeFromFile(os.path.join(ROOT, 'UI', 'Wood', 'fonts', 'RuslanDisplay-Regular.ttf')), size)
	blob = skia.TextBlob.MakeFromString(s, font)
	if align == 'right':
		x -= font.measureText(s)
	shadow = skia.Paint(AntiAlias=True, Color=col(0, 0, 0, 200))
	shadow.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, size * .08))
	c.drawTextBlob(blob, x + size * .04, y + size * .07, shadow)
	c.drawTextBlob(blob, x, y, skia.Paint(AntiAlias=True, Color=col(*edge), Style=skia.Paint.kStroke_Style,
		StrokeWidth=size * .16, StrokeJoin=skia.Paint.kRound_Join))
	paint = skia.Paint(AntiAlias=True)
	paint.setShader(skia.GradientShader.MakeLinear([skia.Point(0, y - size * .8), skia.Point(0, y)], [col(*fill[0]), col(*fill[1])]))
	c.drawTextBlob(blob, x, y, paint)

def compose(frame, lang, path):
	im = grade(Image.open(frame)).convert('RGBA')
	surf = skia.Surface(1280, 720)
	c = surf.getCanvas()
	c.drawImage(skia.Image.frombytes(np.asarray(im).tobytes(), skia.ISize(1280, 720), skia.kRGBA_8888_ColorType), 0, 0)
	big, small = TEXTS[lang]
	text(c, big, 40, 118, 112)
	text(c, small, 44, 200, 64, fill=((240, 250, 255), (170, 200, 225)), edge=(14, 20, 34))
	text(c, 'MUSHROOMER', 1240, 690, 46, align='right')
	surf.makeImageSnapshot().save(path, skia.kPNG)

def main():
	if hasattr(sys.stdout, 'reconfigure'):
		sys.stdout.reconfigure(encoding='utf-8', errors='replace')
	args = argparse.ArgumentParser()
	args.add_argument('--frame', type=int, help='номер кадра с листа; без него — снять серию заново и взять 21-й')
	args.add_argument('--lang', default='ru', choices=list(TEXTS))
	args.add_argument('--godot')
	args = args.parse_args()
	out = os.path.join(tempfile.gettempdir(), 'mushroomer_trailer', 'cover')
	os.makedirs(out, exist_ok=True)
	if args.frame is None:
		shoot(find_godot(args.godot), out)
	frame = os.path.join(out, 'cover_%02d.png' % (21 if args.frame is None else args.frame))
	if not os.path.exists(frame):
		sys.exit('Нет кадра %s: сначала снять серию (без --frame)' % frame)
	path = os.path.join(out, 'обложка_%s.png' % args.lang)
	compose(frame, args.lang, path)
	print('Обложка:', path)

main()
