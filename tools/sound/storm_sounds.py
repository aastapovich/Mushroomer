# Гроза и папоротник на болоте. Гром и дождь режет из готовых записей, цветок и клад считает формулами. Пишет в Assets/Sound/Звуки.
# Записи (Freesound.org, все CC0) лежат в Doc/Исходники/Звуки_CC0/гроза. Перегнать в wav 32000 Гц, моно, с этими именами:
#   thunder_loganzsound.wav  freesound.org/s/840628   thunder_csengeri.wav  freesound.org/s/434359
#   far_fission9.wav  freesound.org/s/581125   clap_fission9.wav  freesound.org/s/534023   rain_borgory.wav  freesound.org/s/678435
# Запуск:  python3 tools/sound/storm_sounds.py ПАПКА_С_ЗАПИСЯМИ
import numpy as np, wave, os, sys
SR = 32000; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'Assets', 'Sound', 'Звуки'); R = np.random.default_rng(3)

def load(name, a, b):
	with wave.open(os.path.join(sys.argv[1], name + '.wav')) as w:
		assert w.getframerate() == SR and w.getnchannels() == 1
		w.setpos(int(a * SR)); return np.frombuffer(w.readframes(int((b - a) * SR)), '<i2') / 32768

def band(x, lo, hi):
	f = np.fft.rfftfreq(len(x), 1 / SR)
	return np.fft.irfft(np.fft.rfft(x) / np.sqrt((1 + (lo / np.maximum(f, 1)) ** 12) * (1 + (f / hi) ** 8)), len(x))

def edges(x, a, b):
	i, j = int(a * SR), int(b * SR); x = x.copy()
	x[:i] *= np.linspace(0, 1, i) ** 2; x[-j:] *= np.linspace(1, 0, j) ** 2
	return x

def level(x, w): n = int(w * SR); return np.sqrt(np.convolve(x ** 2, np.ones(n) / n, 'same') + 1e-12)

def save(name, x, loud, soft=True):
	x = x * 10 ** (loud / 20) / level(x, .05).max()
	if soft: x = np.tanh(x * 1.1) / 1.1          # треск не режет ухо
	x *= min(1, .94 / abs(x).max())
	with wave.open(os.path.join(OUT, name + '.wav'), 'w') as o:
		o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((x * 32767).astype('<i2').tobytes())
	print(name, round(len(x) / SR, 2), 'с, пик', round(abs(x).max(), 2), 'уровни', [round(10 * np.log10((q ** 2).mean() + 1e-9)) for q in np.array_split(x, 12)])

# Начинать точно с удара: молния и гром вместе
def from_hit(x, before=.015):
	i = np.argmax(np.abs(x) > .25 * np.abs(x).max()); return x[max(0, i - int(before * SR)):]

# Удар рядом: сухой треск, потом раскат. Низов добавлено — «бум» под ногами
def close(x, long):
	x = band(from_hit(x), 35, 9000)[:int(long * SR)]; t = np.arange(len(x)) / SR
	boom = np.sin(2 * np.pi * (34 * t + 9 * (1 - np.exp(-t * 9)))) * np.exp(-t * 3.2) * np.minimum(1, t / .004)
	return edges(x / level(x, .05).max() + .55 * boom, .003, long * .55)
save('Гром_1', close(load('thunder_loganzsound', 0, 8), 5.0), -9)
save('Гром_2', close(load('thunder_csengeri', 1.8, 9.5), 5.5), -9)
# Далёкие раскаты: одни низы, нарастают и катятся
save('Гром_дальний_1', edges(band(load('far_fission9', 3.2, 9.6), 30, 900), .6, 2.5), -15)
save('Гром_дальний_2', edges(band(load('clap_fission9', .3, 6.4), 30, 700), .5, 2.5), -15)
# Дождь: 24 секунды по кругу, конец перетекает в начало
x = band(load('rain_borgory', 11, 39), 90, 11000); n, m = 24 * SR, 3 * SR
x = x / np.maximum(level(x, 4.0), level(x, 4.0).max() * .5); k = np.linspace(0, 1, m); y = x[m:m + n].copy(); y[-m:] = y[-m:] * np.sqrt(1 - k) + x[:m] * np.sqrt(k)
save('Дождь', y, -20, False)

# Цветок раскрылся: вздох воздуха и пять стеклянных нот вверх
def bell(f, t0, long, a):
	t = np.arange(int(5 * SR)) / SR - t0; e = np.where(t > 0, np.exp(-np.maximum(t, 0) / long) * np.minimum(1, np.maximum(t, 0) / .006), 0)
	return a * e * (np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-np.maximum(t, 0) * 5) + .3 * np.sin(2 * np.pi * f * 1.004 * t))
def air(long, lo, hi): return band(R.standard_normal(int(long * SR)), lo, hi)
t = np.arange(int(5 * SR)) / SR
breath = air(5, 300, 2400); breath *= np.exp(-((t - .35) / .28) ** 2) / level(breath, .05).max()
x = .5 * breath + sum(bell(f, .28 + i * .13, 1.1, .42 - i * .04) for i, f in enumerate((523.3, 622.3, 784, 932.3, 1244.5)))
save('Папоротник_расцвёл', edges(x[:int(4 * SR)], .01, 1.2), -13, False)
# Погас: те же ноты вниз, тише
x = sum(bell(f, .02 + i * .16, .7, .4) for i, f in enumerate((932.3, 784, 622.3, 466.2))) + .4 * np.roll(breath, int(.35 * SR))
save('Папоротник_погас', edges(x[:int(3 * SR)], .01, 1.0), -17, False)
# Клад выходит из земли: земля ворчит, потом звон
rumble = air(5, 28, 120); rumble *= np.minimum(1, t / .25) * np.exp(-np.maximum(t - .7, 0) * 3) / level(rumble, .05).max()
clay = sum(np.exp(-np.maximum(t - q, 0) * 60) * (t > q) * np.sin(2 * np.pi * 310 * t) * .3 for q in (.25, .5, .72))
x = .8 * rumble + clay + sum(bell(f, .85 + i * .07, .6, .3) for i, f in enumerate((784, 987.8, 1174.7, 1568, 1975.5)))
save('Клад', edges(x[:int(3 * SR)], .01, .9), -12)
