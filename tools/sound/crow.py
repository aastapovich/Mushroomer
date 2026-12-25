# Ворона Бабы-яги: каркает перед нападением и вскрикивает, когда по ней попали. Режет готовые записи и пишет в Assets/Sound/Звуки.
# Записи (Freesound.org, обе CC0) лежат в Doc/Исходники/Звуки_CC0/болото. Перегнать в wav 32000 Гц, моно, с этими именами:
#   straget.wav     freesound.org/s/404687  (серая ворона)      egomassive.wav  freesound.org/s/536732
# Запуск:  python3 tools/sound/crow.py ПАПКА_С_ЗАПИСЯМИ
import numpy as np, wave, os, sys
SR = 32000; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'Assets', 'Sound', 'Звуки')
def cut(name, a, b):
	with wave.open(os.path.join(sys.argv[1], name + '.wav')) as w:
		assert w.getframerate() == SR and w.getnchannels() == 1
		w.setpos(int(a * SR)); return np.frombuffer(w.readframes(int((b - a) * SR)), '<i2') / 32768
def save(name, x, loud=-14):
	f = np.fft.rfftfreq(len(x), 1 / SR); x = np.fft.irfft(np.fft.rfft(x) * np.sqrt(1 / (1 + (300 / np.maximum(f, 1)) ** 8)), len(x))   # гул ветра долой
	i, j = int(.012 * SR), int(.09 * SR); x[:i] *= np.linspace(0, 1, i); x[-j:] *= np.linspace(1, 0, j) ** 2
	n = int(.05 * SR); x = x * 10 ** (loud / 20) / np.sqrt(np.convolve(x ** 2, np.ones(n) / n, 'same').max()); x *= min(1, .94 / abs(x).max())
	with wave.open(os.path.join(OUT, name + '.wav'), 'w') as o: o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((x * 32767).astype('<i2').tobytes())
	print(name, round(len(x) / SR, 2), 'с, пик', round(abs(x).max(), 2))
save('Ворона_1', cut('straget', 4.13, 5.48))
save('Ворона_2', cut('straget', 26.83, 28.25))
save('Ворона_ранена', cut('egomassive', .06, .95))
