# Звук молнии героя (W): плотный треск искр под три вспышки молнии (0, 0,075, 0,14 с), потом остывает редкими щелчками.
# Похож на «короткое замыкание», но весь посчитан формулами — чужих записей нет. Пишет прямо в Assets/Sound/Звуки.
# Запуск:  python3 -m pip install numpy && python3 tools/sound/lightning_sound.py
import numpy as np, os
HERE = os.path.dirname(os.path.abspath(__file__))
code = open(os.path.join(HERE, 'shop_creak.py'), encoding='utf-8').read(); __file__ = os.path.join(HERE, 'shop_creak.py')
exec(code.split('c1=swell(')[0]); R = np.random.default_rng(5)   # кисти те же: noise, band, mix, swell, save

FLASHES = [(0.0, 1.0), (0.075, 0.75), (0.14, 0.85)]   # как FLASHES в hero_lightning.gd: начало вспышки и сила
LENGTH = 0.72                                         # вся молния вместе с остыванием
TONE = 2 ** (-2 / 12)                                 # на два полутона ниже: так попросил автор

# Вспышки погромче, после третьей — остывание: тише и тише
def shape(sec):
	t = T(sec); g = np.full(len(t), 0.7)
	for at, power in FLASHES:
		g += power * 0.6 * np.exp(-np.maximum(t - at, 0) / 0.03) * (t >= at)
	cool = np.clip((t - 0.19) / (sec - 0.19), 0, 1)
	return g * (1 - cool) ** 1.4

# Искры: короткие щелчки, сколько в секунду — по кривой rate
def clicks(sec, rate, lo, hi):
	x = np.zeros(int(sec * SR)); p = 0.0
	while p < sec:
		x[int(p * SR)] = R.uniform(-1, 1); p += R.exponential(1 / np.interp(p / sec, np.linspace(0, 1, len(rate)), rate))
	pulse = band(noise(0.006), lo, hi) * np.exp(-T(0.006) / 0.0012)
	return np.convolve(x, pulse)[:len(x)]

burst = clicks(LENGTH, (420, 380, 300, 120, 30), 2500 * TONE, 14000 * TONE) * 1.4 \
	+ band(noise(LENGTH), 1800 * TONE, 9000 * TONE) * 0.25 + band(noise(LENGTH), 300 * TONE, 1800 * TONE) * 0.12
burst *= shape(LENGTH)
snaps = np.zeros(int(LENGTH * SR))
for at in (0.42, 0.47, 0.55, 0.66):                   # остывание: отдельные щелчки, всё тише
	s = band(noise(0.03), 600 * TONE, 12000 * TONE) * np.exp(-T(0.03) / 0.004)
	i = int(at * SR); snaps[i:i + len(s)] += s[:len(snaps) - i] * (1.2 - at)
save('Молния', swell(burst + snaps * 0.9, 0.002, 0.04), -12)
