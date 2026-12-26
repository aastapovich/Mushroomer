# Филин для ночи и гуси, что летят клином над домом Лукьяна. Режет готовые записи и пишет в Assets/Sound/Звуки.
# Записи (Freesound.org, все CC0) лежат в Doc/Исходники/Звуки_CC0/лес. Перегнать в wav 32000 Гц, моно, с этими именами:
#   owl_barkenov.wav  freesound.org/s/471507   owl_greither.wav  freesound.org/s/115608   geese_epicwizard.wav  freesound.org/s/425488
# Запуск:  python3 tools/sound/owl_geese.py ПАПКА_С_ЗАПИСЯМИ
import numpy as np, wave, os, sys
SR = 32000; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'Assets', 'Sound', 'Звуки'); R = np.random.default_rng(5)

def load(name, a, b):
	with wave.open(os.path.join(sys.argv[1], name + '.wav')) as w:
		assert w.getframerate() == SR and w.getnchannels() == 1
		w.setpos(int(a * SR))
		return np.frombuffer(w.readframes(int((b - a) * SR)), '<i2') / 32768

def band(x, lo, hi):
	f = np.fft.rfftfreq(len(x), 1 / SR)
	return np.fft.irfft(np.fft.rfft(x) / np.sqrt((1 + (lo / np.maximum(f, 1)) ** 12) * (1 + (f / hi) ** 8)), len(x))

def edges(x, a, b):
	i, j = int(a * SR), int(b * SR); x = x.copy()
	x[:i] *= np.linspace(0, 1, i) ** 2; x[-j:] *= np.linspace(1, 0, j) ** 2
	return x

# Громкость кусочками по w секунд
def level(x, w): n = int(w * SR); return np.sqrt(np.convolve(x ** 2, np.ones(n) / n, 'same') + 1e-12)

# Отзвук ночного леса: филин сидит далеко
def far(x, wet):
	t = np.arange(int(1.6 * SR)) / SR
	h = band(R.standard_normal(len(t)) * np.exp(-t / .35) * np.minimum(1, t / .03), 250, 1500); n = len(x) + len(h)
	echo = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(h, n), n); dry = np.concatenate([x, np.zeros(len(h))])
	return dry + wet * echo * np.sqrt((dry ** 2).sum() / (echo ** 2).sum())

def save(name, x, loud):
	x = x * 10 ** (loud / 20) / level(x, .05).max(); x *= min(1, .94 / abs(x).max())
	with wave.open(os.path.join(OUT, name + '.wav'), 'w') as o:
		o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((x * 32767).astype('<i2').tobytes())
	print(name, round(len(x) / SR, 2), 'с, пик', round(abs(x).max(), 2), 'уровни', [round(10 * np.log10((q ** 2).mean() + 1e-9)) for q in np.array_split(x, 12)])

# «У-гу» — два раза чуть по-разному, и другой филин: «ху-хуу… ху»
save('Филин_1', edges(far(edges(band(load('owl_barkenov', 10.55, 11.9), 230, 1900), .1, .4), .45), .02, .6), -17)
save('Филин_2', edges(far(edges(band(load('owl_barkenov', 88.0, 89.4), 230, 1900), .1, .4), .45), .02, .6), -17)
save('Филин_3', edges(far(edges(band(load('owl_greither', 6.72, 8.2), 380, 900), .1, .12), .5), .02, .6), -17)
# Гуси: гул низов убран, затихание выровнено — ближе и дальше стая становится уже в сценке
x = band(load('geese_epicwizard', 0, 22), 330, 9000)
save('Гуси', edges(x * np.minimum(1 / level(x, 3.0), 6 / level(x, 3.0).max()), .8, 1.5), -17)
