# Круговой удар: клинок шуршит в воздухе. Всё считается формулами, записей не нужно.
# Воздух — шум, у которого высота поднимается, пока клинок летит к нам, и падает, когда уходит за спину.
# Главный — в Assets/Sound/Звуки, ещё два на выбор — в Варианты (в админской панели это «Круговой удар»).
# Запуск:  python3 tools/sound/round_sound.py
import numpy as np, os, wave
SR = 44100; HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'Assets', 'Sound'); R = np.random.default_rng(11)

# Шум через узкое окно, которое ездит по высоте: по кусочкам, внахлёст
def sweep(long, centre, width):
	n, w = int(long * SR), 1024; noise = R.standard_normal(n + 2 * w); out = np.zeros(n + 2 * w); win = np.hanning(w); f = np.fft.rfftfreq(w, 1 / SR)
	for i in range(0, n + w, w // 4):
		c = centre(min(i / n, 1)); shape = np.exp(-(np.log2(np.maximum(f, 20) / c) / width) ** 2)
		out[i:i + w] += np.fft.irfft(np.fft.rfft(noise[i:i + w] * win) * shape, w) * win
	return out[w // 2:w // 2 + n]

def bump(k, at, before, after): return np.exp(-((k - at) / np.where(k < at, before, after)) ** 2)

def save(folder, name, x):
	n = len(x); x = x / abs(x).max(); x[:120] *= np.linspace(0, 1, 120); x[-2000:] *= np.linspace(1, 0, 2000) ** 2
	x = np.tanh(x * 1.3); x *= .8 / abs(x).max()
	with wave.open(os.path.join(HERE, folder, name + '.wav'), 'w') as o:
		o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((x * 32767).astype('<i2').tobytes())
	F = np.abs(np.fft.rfft(x)) ** 2; q = np.fft.rfftfreq(n, 1 / SR)
	print(name, round(n / SR, 2), 'с, середина', int((F * q).sum() / F.sum()), 'Гц, громкость по ходу', [round(20 * np.log10(p.std() + 1e-6)) for p in np.array_split(x, 10)])

def ring(long, flutter, low, high, width, rustle, second):
	n = int(long * SR); k = np.arange(n) / n; t = np.arange(n) / SR
	pitch = lambda s: low + (high - low) * np.exp(-((s - .3) / .22) ** 2) + (high - low) * .55 * second * np.exp(-((s - .62) / .14) ** 2)
	loud = bump(k, .3, .16, .2) + .6 * second * bump(k, .62, .1, .17)          # прошёл перед нами, потом за спиной
	air = sweep(long, pitch, width); air /= air.std()
	hiss = sweep(long, lambda s: pitch(s) * 2.4, .5); hiss /= hiss.std()       # шорох: он и делает звук «клинком»
	shiver = 1 + flutter * np.sin(2 * np.pi * (38 * t + 30 * t ** 2)) * R.uniform(.9, 1.1)   # лезвие дрожит
	return (air + rustle * hiss * shiver) * loud
save('Варианты', 'Палка_круговой_вар3', ring(.46, .55, 700, 3000, .55, .75, 1))   # был в игре первым: два взмаха, ярче
save('Звуки', 'Палка_круговой', ring(.4, .3, 500, 2000, .6, .4, 0))    # выбрал автор: мягче и ниже, один взмах
save('Варианты', 'Палка_круговой_вар2', ring(.52, .8, 1100, 4600, .4, 1.1, 1))   # тоньше и острее, как рапира
