# Монтаж трейлера из снятых планов: куски, титры, музыка. Сначала снять: py tools/trailer/trailer.py all --lang ru
#   py tools/trailer/cut.py            — русский ролик
#   py tools/trailer/cut.py --lang en  — английский
# Готовый ролик: %TEMP%/mushroomer_trailer/Mushroomer_trailer_<язык>.mp4
import argparse, os, subprocess, sys, tempfile

FPS = 60
# Куски по порядку: план, с какой секунды, сколько секунд, титр, когда титр появляется и уходит (от начала куска),
# затемнение в начале и в конце куска
CUTS = [
	('open',  0.3, 6.0, 't1', 1.0, 5.4, 0.0, 0.0),
	('intro', 2.8, 4.0, None, 0, 0,     0.3, 0.0),   # изба: «А не сходить ли мне по грибы?»
	('intro', 22.0, 5.0, None, 0, 0,    0.0, 0.0),   # чёрный экран: «Лукьян мечтал о грибах… Грибы мечтали о Лукьяне»
	('intro', 28.0, 2.0, None, 0, 0,    0.0, 0.0),   # идёт лесом на закате
	('intro', 39.0, 5.0, None, 0, 0,    0.0, 0.4),   # зелёный дым, «уфф»
	('fight', 4.0, 6.5, 't3', 0.2, 3.6, 0.0, 0.0),
	('grow',  0.4, 5.0, 't4', 0.2, 4.4, 0.0, 0.0),
	('siege', 4.5, 6.5, 't5', 0.1, 2.9, 0.0, 0.0),
	('house', 2.0, 11.0, 't6', 3.7, 6.9, 0.0, 0.3),
	('king',  1.0, 11.0, 't7', 0.3, 3.3, 0.0, 0.5),
	('end',   0.0, 6.8, None, 0, 0,     0.0, 0.0),   # заставка сама темнеет в начале и в конце
]
# Музыка: с какого куска (номер в CUTS, с нуля), файл, с какой секунды файла, громкость (как в игре: Globals/sounds.gd)
MUSIC = [
	(5, 'Музыка_ночная_осада.wav', 16.0, -10.0),
	(9, 'Музыка_Король.wav', 0.0, -15.0),
]
MUSIC_UP = 6.0    # музыка в ролике громче, чем в игре: она тут главная
SOUND_DB = -2.0   # звуки игры
FADE_T = 0.3      # титр проявляется и тает
DROP = 50         # доска титра опускается сверху на столько точек

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))

def run(ffmpeg, args):
	result = subprocess.run([ffmpeg, '-hide_banner', '-loglevel', 'error', '-y'] + args)
	if result.returncode:
		sys.exit('ffmpeg упал на: ' + ' '.join(args[-1:]))

def piece(ffmpeg, shots, work, lang, i, cut):
	shot, start, length, title, t_in, t_out, fade_in, fade_out = cut
	out = os.path.join(work, 'piece_%02d.mov' % i)  # звук без сжатия: сожмём один раз, в конце
	src = os.path.join(shots, '%s_%s.mp4' % (shot, lang))
	if not os.path.exists(src):
		sys.exit('нет плана %s — сними: py tools/trailer/trailer.py %s --lang %s' % (src, shot, lang))
	video = '[0:v]setpts=PTS-STARTPTS'
	if fade_in:
		video += ',fade=in:st=0:d=%s' % fade_in
	if fade_out:
		video += ',fade=out:st=%s:d=%s' % (length - fade_out, fade_out)
	inputs = ['-ss', str(start), '-t', str(length), '-i', src]
	if title:
		inputs += ['-loop', '1', '-framerate', str(FPS), '-t', str(length), '-i', os.path.join(shots, '%s_%s.png' % (title, lang))]
		graph = (video + '[bg];[1:v]format=rgba,fade=in:st=%s:d=%s:alpha=1,fade=out:st=%s:d=%s:alpha=1[tt];'
			% (t_in, FADE_T, t_out - FADE_T, FADE_T))
		# доска опускается и чуть пружинит
		y = "-%d*pow(max(0\\,1-(t-%s)/0.45)\\,3)" % (DROP, t_in)
		graph += "[bg][tt]overlay=x=0:y='%s':enable='between(t\\,%s\\,%s)'[v]" % (y, t_in, t_out)
	else:
		graph = video + '[v]'
	audio = '[0:a]asetpts=PTS-STARTPTS,afade=in:st=0:d=%s,afade=out:st=%s:d=%s[a]' % (
		max(fade_in, 0.05), length - max(fade_out, 0.08), max(fade_out, 0.08))
	run(ffmpeg, inputs + ['-filter_complex', graph + ';' + audio, '-map', '[v]', '-map', '[a]', '-r', str(FPS),
		'-c:v', 'libx264', '-preset', 'medium', '-crf', '14', '-pix_fmt', 'yuv420p', '-color_range', 'tv',
		'-c:a', 'pcm_s16le', '-ar', '48000', '-ac', '2', out])
	return out

def main():
	if hasattr(sys.stdout, 'reconfigure'):
		sys.stdout.reconfigure(encoding='utf-8', errors='replace')
	args = argparse.ArgumentParser()
	args.add_argument('--lang', default='ru')
	args = args.parse_args()
	import imageio_ffmpeg
	ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
	base = os.path.join(tempfile.gettempdir(), 'mushroomer_trailer')
	shots = os.path.join(base, 'shots')
	work = os.path.join(base, 'cut_' + args.lang)
	os.makedirs(work, exist_ok=True)
	parts = []
	for i, cut in enumerate(CUTS):
		print('кусок', i + 1, cut[0])
		parts.append(piece(ffmpeg, shots, work, args.lang, i, cut))
	# склейка встык
	listing = os.path.join(work, 'list.txt')
	with open(listing, 'w', encoding='utf-8') as f:
		for part in parts:
			f.write("file '%s'\n" % part.replace('\\', '/'))
	joined = os.path.join(work, 'joined.mov')
	run(ffmpeg, ['-f', 'concat', '-safe', '0', '-i', listing, '-c', 'copy', joined])
	# музыка по кускам: каждая звучит до следующей, переход — короткий наплыв
	starts = [0.0]
	for cut in CUTS:
		starts.append(starts[-1] + cut[2])
	total = starts[-1]
	inputs = ['-i', joined]
	graph = ['[0:a]volume=%sdB[snd]' % SOUND_DB]
	mixed = ['[snd]']
	for n, (at, name, offset, db) in enumerate(MUSIC):
		begin = starts[at]
		end = starts[MUSIC[n + 1][0]] if n + 1 < len(MUSIC) else total
		length = end - begin
		inputs += ['-ss', str(offset), '-t', str(length + 0.6), '-i', os.path.join(ROOT, 'Assets', 'Sound', 'Музыка', name)]
		last = n + 1 == len(MUSIC)
		tail = 2.5 if last else 0.6
		graph.append('[%d:a]aresample=48000,volume=%sdB,afade=in:st=0:d=0.4,afade=out:st=%s:d=%s,adelay=%d|%d[m%d]'
			% (n + 1, db + MUSIC_UP, length + 0.6 - tail if not last else length - tail, tail, begin * 1000, begin * 1000, n))
		mixed.append('[m%d]' % n)
	graph.append('%samix=inputs=%d:duration=first:normalize=0,loudnorm=I=-14:TP=-1.5:LRA=11[mix]' % (''.join(mixed), len(mixed)))
	out = os.path.join(base, 'Mushroomer_trailer_%s.mp4' % args.lang)
	run(ffmpeg, inputs + ['-filter_complex', ';'.join(graph), '-map', '0:v', '-map', '[mix]',
		'-c:v', 'libx264', '-preset', 'slow', '-crf', '16', '-pix_fmt', 'yuv420p', '-color_range', 'tv',
		'-c:a', 'aac', '-b:a', '256k', '-ar', '48000', '-movflags', '+faststart', '-t', str(total), out])
	run(ffmpeg, ['-i', out, '-vf', 'fps=1,scale=480:-1,tile=6x12', '-frames:v', '1', os.path.join(base, 'trailer_%s_sheet.png' % args.lang)])
	print('Готово: %s (%.1f с)' % (out, total))

main()
