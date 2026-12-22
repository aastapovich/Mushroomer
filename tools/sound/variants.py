# Варианты звуков для админской панели: из библиотеки автора в Assets/Sound/Варианты.
#   python3 tools/sound/variants.py "/путь/к/Assets/sound/Sound"
# Громкость каждого варианта подогнана под звук, который сейчас в игре: выбираешь другой, и децибелы те же.
# Берёт только файлы «Имя_варN.wav»: у них записаны авторы (CC0). Повторы звука из игры пропускает.
import glob, hashlib, os, re, shutil, sys, unicodedata, wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GAME = os.path.join(ROOT, 'Assets/Sound/Звуки')
OUT = os.path.join(ROOT, 'Assets/Sound/Варианты')
MUSIC = os.path.join(ROOT, 'tools/sound/candidates/files')
# В библиотеке ещё старые имена, до палки и корзины
NAMES = {'Меч_взмах': ['Палка_взмах_1', 'Палка_взмах_2', 'Палка_взмах_3'], 'Меч_попадание': ['Палка_попадание'],
	'Меч_достаёт': ['Палка_достаёт'], 'Щит': ['Корзина']}
# Громкость ogg измерена в Godot: Python их не читает
OGG = {'Магический_шар': -34.5, 'Удар_по_лавке': -14.8}
# Музыка и лес — как есть, те, что не вошли в игру
LONG = {'Музыка_день_вар1.ogg': 'mday_1.ogg', 'Музыка_день_вар2.ogg': 'mday_2.ogg',
	'Музыка_ночная_осада_вар1.mp3': 'mnight_1.mp3', 'Музыка_ночная_осада_вар2.mp3': 'mnight_2.mp3',
	'Музыка_Король_вар2.mp3': 'mking_2.mp3', 'Ночной_лес_вар1.mp3': 'night_1.mp3', 'Ночной_лес_вар3.wav': 'night_3.wav'}
CLOSE = 1.5     # такую разницу (дБ) не слышно: файл копируется без изменений

def samples(path):
	with wave.open(path) as w:
		size, channels, rate, raw = w.getsampwidth(), w.getnchannels(), w.getframerate(), w.readframes(w.getnframes())
	if size == 3:
		b = np.frombuffer(raw, np.uint8).reshape(-1, 3).astype(np.int32)
		data = ((b[:, 0] << 8 | b[:, 1] << 16 | b[:, 2] << 24) >> 8) / 8388608.0
	else:
		data = np.frombuffer(raw, '<i2') / 32768.0
	return data.reshape(-1, channels).mean(axis=1), rate

# Самая громкая десятая доля секунды, дБ
def loud(data, rate):
	n = int(rate * 0.1)
	power = np.concatenate([[0.0], np.cumsum(data ** 2)])
	at = np.arange(0, max(len(data) - n, 1), n // 4)
	return 10 * np.log10(max(np.max(power[np.minimum(at + n, len(data))] - power[at]) / n, 1e-9))

def md5(path):
	with open(path, 'rb') as f:
		return hashlib.md5(f.read()).hexdigest()

def main():
	os.makedirs(OUT, exist_ok=True)
	count = same = 0
	for path in sorted(glob.glob(os.path.join(sys.argv[1], '*', '*_вар*.wav'))):
		file = unicodedata.normalize('NFC', os.path.basename(path))
		found = re.fullmatch(r'(.+)_вар(\d+)\.wav', file)
		if not found or file.startswith('._'):
			continue
		for name in NAMES.get(found[1], [found[1]]):
			now = os.path.join(GAME, name + '.wav')
			if os.path.exists(now) and md5(now) == md5(path):
				same += 1
				continue
			data, rate = samples(path)
			want = loud(*samples(now)) if os.path.exists(now) else OGG[name]
			gain = min(want - loud(data, rate), -0.3 - 20 * np.log10(np.max(np.abs(data))))
			out = os.path.join(OUT, '%s_вар%s.wav' % (name, found[2]))
			if abs(gain) < CLOSE:
				shutil.copyfile(path, out)
			else:
				with wave.open(out, 'wb') as w:
					w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate)
					w.writeframes((np.clip(data * 10 ** (gain / 20), -1, 1) * 32767).round().astype('<i2').tobytes())
				if abs(want - loud(data * 10 ** (gain / 20), rate)) > 3:
					print('тише, чем в игре:', os.path.basename(out), round(want - loud(data, rate) - gain, 1), 'дБ')
			count += 1
	for out, file in LONG.items():
		shutil.copyfile(os.path.join(MUSIC, file), os.path.join(OUT, out))
	print('вариантов', count, 'музыка и лес', len(LONG), 'уже в игре', same)

main()
