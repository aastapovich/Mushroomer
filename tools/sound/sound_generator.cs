// Генератор звуков Mushroomer: всё считается формулами, чужих записей нет.
// Запуск: generate.ps1 рядом. Синтаксис C# 5 — его понимает PowerShell из Windows.
using System;
using System.Collections.Generic;
using System.IO;

public static class SoundGenerator
{
    public const int Rate = 44100;
    static Random rnd = new Random(7);

    // ── Кирпичики ──────────────────────────────────────────────────────────

    static double[] New(double seconds) { return new double[(int)(seconds * Rate)]; }
    static double Noise() { return rnd.NextDouble() * 2 - 1; }
    static double Range(double a, double b) { return a + (b - a) * rnd.NextDouble(); }
    static double Smooth(double a, double b, double x)
    {
        double k = Math.Max(0, Math.Min(1, (x - a) / (b - a)));
        return k * k * (3 - 2 * k);
    }
    static double Bell(double t, double center, double width) { double k = (t - center) / width; return Math.Exp(-k * k); }

    // Фильтр, частоту которого можно менять на ходу
    class Filter
    {
        double low, band;
        public double Low, Band, High;
        public void Run(double x, double freq, double q)
        {
            double f = 2 * Math.Sin(Math.PI * Math.Min(freq, Rate / 6.5) / Rate);
            double damp = 1 / q;
            for (int i = 0; i < 2; i++)   // двойной шаг: устойчивее на высоких частотах
            {
                double g = f / 2;
                low += g * band;
                double high = x - low - damp * band;
                band += g * high;
                High = high;
            }
            Low = low; Band = band * damp;
        }
    }

    // Удар по твёрдому предмету: сумма затухающих призвуков {частота, громкость, время затухания}
    static void Strike(double[] to, double at, double gain, double pitch, double[][] modes)
    {
        int start = (int)(at * Rate);
        foreach (double[] m in modes)
        {
            double phase = Range(0, 0.6), w = 2 * Math.PI * m[0] * pitch / Rate;
            int n = (int)(m[2] * 7 * Rate);
            for (int i = 0; i < n && start + i < to.Length; i++)
            {
                double t = (double)i / Rate;
                double attack = Math.Min(1, t / 0.0008);
                to[start + i] += gain * m[1] * attack * Math.Exp(-t / m[2]) * Math.Sin(phase + w * i);
            }
        }
    }

    // Щелчок или шлепок: короткий шум через полосовой фильтр
    static void Burst(double[] to, double at, double gain, double freq, double q, double decay)
    {
        Filter f = new Filter();
        int start = (int)(at * Rate), n = (int)(decay * 8 * Rate);
        for (int i = 0; i < n && start + i < to.Length; i++)
        {
            double t = (double)i / Rate;
            f.Run(Noise(), freq, q);
            to[start + i] += gain * f.Band * Math.Min(1, t / 0.0005) * Math.Exp(-t / decay);
        }
    }

    // Низкий толчок: тон, падающий по высоте
    static void Thump(double[] to, double at, double gain, double from, double till, double decay)
    {
        int start = (int)(at * Rate), n = (int)(decay * 7 * Rate);
        double phase = 0;
        for (int i = 0; i < n && start + i < to.Length; i++)
        {
            double t = (double)i / Rate;
            phase += 2 * Math.PI * (till + (from - till) * Math.Exp(-t / (decay * 0.35))) / Rate;
            to[start + i] += gain * Math.Min(1, t / 0.002) * Math.Exp(-t / decay) * Math.Sin(phase);
        }
    }

    // Отзвук: четыре гребёнки с приглушением верхов и два рассеивателя
    static double[] Reverb(double[] x, double wet, double decay, double tail, int spread)
    {
        // Сам звук к концу гасим, иначе на его обрыве слышен щелчок
        int soft = (int)(Math.Min(0.15, (double)x.Length / Rate / 4) * Rate);
        if (tail > 0) for (int i = 0; i < soft; i++) x[x.Length - 1 - i] *= Smooth(0, 1, (double)i / soft);
        double[] y = new double[x.Length + (int)(tail * Rate)];
        int[] combs = { 1557 + spread, 1617 + spread, 1491 + spread, 1422 + spread };
        double[] sum = new double[y.Length];
        foreach (int size in combs)
        {
            double[] buf = new double[size]; double damp = 0; int k = 0;
            for (int i = 0; i < y.Length; i++)
            {
                double output = buf[k];
                damp = output * 0.65 + damp * 0.35;
                buf[k] = (i < x.Length ? x[i] : 0) + damp * decay;
                sum[i] += output * 0.25;
                if (++k == size) k = 0;
            }
        }
        foreach (int size in new int[] { 556 + spread, 225 + spread })
        {
            double[] buf = new double[size]; int k = 0;
            for (int i = 0; i < sum.Length; i++)
            {
                double b = buf[k], output = b - 0.5 * sum[i];
                buf[k] = sum[i] + 0.5 * output;
                sum[i] = output;
                if (++k == size) k = 0;
            }
        }
        for (int i = 0; i < y.Length; i++) y[i] = (i < x.Length ? x[i] : 0) + wet * sum[i];
        return y;
    }

    // Срезать гул ниже слышимого, мягко ограничить, выровнять громкость, убрать щелчки по краям
    static double[] Finish(double[] x, double peak, double drive)
    {
        double prevIn = 0, prevOut = 0, max = 1e-9;
        for (int i = 0; i < x.Length; i++)
        {
            double o = x[i] - prevIn + 0.996 * prevOut;
            prevIn = x[i]; prevOut = o; x[i] = o;
            max = Math.Max(max, Math.Abs(o));
        }
        double top = 1e-9;
        for (int i = 0; i < x.Length; i++)
        {
            x[i] = Math.Tanh(x[i] / max * drive);
            top = Math.Max(top, Math.Abs(x[i]));
        }
        int fadeIn = 40, fadeOut = Math.Min(x.Length / 5, (int)(0.05 * Rate));
        for (int i = 0; i < x.Length; i++)
        {
            x[i] *= peak / top;
            if (i < fadeIn) x[i] *= (double)i / fadeIn;
            if (i >= x.Length - fadeOut) x[i] *= (double)(x.Length - 1 - i) / fadeOut;
        }
        return x;
    }

    // ── Звуки ──────────────────────────────────────────────────────────────

    // Взмах: воздух рассекается, тон шума поднимается и падает
    public static double[] Swing()
    {
        double[] x = New(0.34);
        Filter body = new Filter(), edge = new Filter();
        for (int i = 0; i < x.Length; i++)
        {
            double t = (double)i / Rate, n = Noise();
            double sweep = Bell(t, 0.13, 0.075);
            body.Run(n, 380 + 1900 * sweep, 2.2);
            edge.Run(n, 2500 + 3200 * sweep, 3.0);
            x[i] = body.Band * 1.6 * Bell(t, 0.125, 0.07) + edge.Band * 0.55 * Bell(t, 0.14, 0.04);
        }
        return Finish(x, 0.6, 1.2);
    }

    // Попадание: глухой толчок, хруст и короткий звон клинка
    public static double[] Hit()
    {
        double[] x = New(0.42);
        Thump(x, 0, 1.0, 210, 62, 0.07);
        Burst(x, 0, 2.6, 1500, 1.2, 0.016);
        Burst(x, 0.004, 1.3, 3800, 1.5, 0.009);
        Burst(x, 0.018, 1.2, 900, 2.0, 0.02);
        Strike(x, 0.001, 0.16, 1, new double[][] { new double[] {1870, 1, .09}, new double[] {2793, .8, .08},
            new double[] {4127, .6, .06}, new double[] {5630, .4, .045}, new double[] {7340, .25, .03} });
        return Finish(x, 0.8, 1.9);
    }

    // Щит: дерево внутри, железный обод снаружи
    public static double[] Shield()
    {
        double[] x = New(0.7);
        Thump(x, 0, 0.7, 190, 95, 0.06);
        Burst(x, 0, 1.6, 2200, 1.0, 0.007);
        Strike(x, 0, 0.5, 1, new double[][] { new double[] {183, 1, .07}, new double[] {312, .8, .06}, new double[] {468, .6, .05}, new double[] {704, .4, .035} });
        Strike(x, 0.001, 0.26, 1, new double[][] { new double[] {921, 1, .2}, new double[] {1437, .9, .17}, new double[] {1449, .5, .18},
            new double[] {2218, .7, .13}, new double[] {3184, .45, .09}, new double[] {4430, .3, .06}, new double[] {5890, .15, .04} });
        return Finish(Reverb(x, 0.12, 0.6, 0.2, 0), 0.75, 1.5);
    }

    static void Bone(double[] to, double at, double gain, double pitch)
    {
        Strike(to, at, gain, pitch, new double[][] { new double[] {880, 1, .016}, new double[] {1395, .8, .012}, new double[] {2260, .55, .009}, new double[] {3470, .3, .006} });
        Burst(to, at, gain * 0.7, 2600 * pitch, 1.5, 0.003);
    }

    // Гибель скелета: кости рассыпаются, а зелёная душа с выдохом улетает
    public static double[] SkeletonDeath()
    {
        double[] x = New(1.35);
        Bone(x, 0, 1.0, 0.7); Bone(x, 0.012, 0.8, 1.1);
        double at = 0.09;
        for (int i = 0; i < 17; i++)
        {
            double fall = 1 - i / 22.0;
            Bone(x, at, fall * Range(0.35, 0.8), Range(0.65, 1.7));
            if (rnd.NextDouble() < 0.4) Bone(x, at + Range(0.008, 0.02), fall * 0.35, Range(1.0, 1.9));
            at += Range(0.028, 0.075) * (i > 11 ? 0.6 : 1);
        }
        // Череп подпрыгивает всё чаще
        double gap = 0.13; double hop = 0.62;
        for (int i = 0; i < 6; i++) { Bone(x, hop, 0.6 * Math.Pow(0.72, i), 0.6); hop += gap; gap *= 0.68; }
        Filter breath = new Filter(); double phase = 0;
        for (int i = 0; i < x.Length; i++)
        {
            double t = (double)i / Rate, env = Smooth(0.1, 0.4, t) * (1 - Smooth(0.7, 1.35, t));
            breath.Run(Noise(), 950 - 500 * t, 5);
            phase += 2 * Math.PI * (330 - 120 * t + 9 * Math.Sin(2 * Math.PI * 5.5 * t)) / Rate;
            x[i] += env * (breath.Band * 1.3 + 0.07 * Math.Sin(phase) + 0.035 * Math.Sin(phase * 1.506));
        }
        return Finish(Reverb(x, 0.22, 0.72, 0.4, 0), 0.7, 1.4);
    }

    // Монета: два быстрых касания, звонко, но не резко
    public static double[] Coin()
    {
        double[] x = New(0.6);
        double[][] ring = { new double[] {2093, .55, .11}, new double[] {3136, 1, .13}, new double[] {3149, .5, .12},
            new double[] {5210, .45, .07}, new double[] {7480, .22, .04}, new double[] {9700, .1, .025} };
        Strike(x, 0, 0.6, 1, ring);
        Strike(x, 0.065, 1.0, 1.26, ring);
        Burst(x, 0, 0.35, 6000, 1.2, 0.003);
        Burst(x, 0.065, 0.45, 6500, 1.2, 0.003);
        return Finish(Reverb(x, 0.1, 0.6, 0.15, 0), 0.5, 1.1);
    }

    // Магический шар: сила собирается, вылетает и рассыпается искрами
    public static double[] MagicBall()
    {
        double[] x = New(1.1);
        Filter air = new Filter(); double phase = 0;
        for (int i = 0; i < x.Length; i++)
        {
            double t = (double)i / Rate;
            double rise = Smooth(0, 0.22, t), fall = Math.Exp(-Math.Max(0, t - 0.24) / 0.16);
            double freq = t < 0.24 ? 190 + 560 * rise * rise : 300 + 450 * Math.Exp(-(t - 0.24) / 0.12);
            phase += 2 * Math.PI * freq * (1 + 0.012 * Math.Sin(2 * Math.PI * 17 * t)) / Rate;
            double tone = Math.Sin(phase + 1.6 * rise * Math.Sin(phase * 2.01)) + 0.4 * Math.Sin(phase * 1.498);
            air.Run(Noise(), 500 + 3200 * rise * fall, 2);
            x[i] = rise * fall * (0.38 * tone + 0.9 * air.Band);
        }
        Thump(x, 0.23, 0.9, 240, 70, 0.09);
        double[] scale = { 1, 1.125, 1.333, 1.5, 1.778, 2, 2.25, 2.667 };
        for (int i = 0; i < 16; i++)
        {
            double at = 0.26 + 0.6 * Math.Pow(rnd.NextDouble(), 1.4), f = 1320 * scale[rnd.Next(scale.Length)];
            Strike(x, at, 0.13 * (1.1 - at), 1, new double[][] { new double[] {f, 1, .07}, new double[] {f * 2.76, .35, .03} });
        }
        return Finish(Reverb(x, 0.35, 0.8, 0.7, 0), 0.7, 1.4);
    }

    // Удар по лавке: доски глухо ухают, сыплется мелочь
    public static double[] ShopHit()
    {
        double[] x = New(0.75);
        Thump(x, 0, 1.2, 130, 52, 0.11);
        Burst(x, 0, 2.2, 420, 1.0, 0.03);
        Burst(x, 0.002, 1.1, 1700, 1.2, 0.01);
        Strike(x, 0, 0.5, 1, new double[][] { new double[] {97, 1, .12}, new double[] {163, .9, .1}, new double[] {247, .7, .08},
            new double[] {392, .5, .05}, new double[] {561, .35, .035}, new double[] {838, .2, .02} });
        for (int i = 0; i < 7; i++)
            Strike(x, 0.07 + 0.4 * rnd.NextDouble(), Range(0.05, 0.14), Range(0.8, 1.5),
                new double[][] { new double[] {640, 1, .018}, new double[] {1130, .6, .012}, new double[] {1980, .3, .007} });
        return Finish(Reverb(x, 0.14, 0.6, 0.2, 0), 0.8, 1.7);
    }

    // Ночной лес, стерео: ветер, листва, сверчки и далёкая сова. Конец плавно переходит в начало
    public static double[][] NightForest(double seconds)
    {
        double cross = 4; int total = (int)((seconds + cross) * Rate), loop = (int)(seconds * Rate);
        double[][] ear = { new double[total], new double[total] };
        for (int c = 0; c < 2; c++)
        {
            Filter wind = new Filter(), leaves = new Filter(); double brown = 0, shift = c * 1.7;
            for (int i = 0; i < total; i++)
            {
                double t = (double)i / Rate, n = Noise();
                double gust = 0.55 + 0.25 * Math.Sin(t * 0.31 + shift) + 0.2 * Math.Sin(t * 0.83 + 1 + shift * 0.5);
                brown = brown * 0.985 + n * 0.12;
                wind.Run(brown, 170 + 420 * gust, 0.9);
                leaves.Run(n, 3300 + 900 * gust, 0.8);
                double flutter = 0.6 + 0.4 * Math.Sin(t * 7.3 + shift * 3) * Math.Sin(t * 2.9);
                ear[c][i] += wind.Low * 0.06 * gust + leaves.Band * 0.03 * gust * gust * flutter;
            }
        }
        // Сверчки: каждый стрекочет сериями и иногда замолкает
        double[][] crickets = { new double[] {4350, .55, .2, .030}, new double[] {4720, .71, .85, .018}, new double[] {3980, .93, .55, .012} };
        foreach (double[] cr in crickets)
        {
            double at = Range(0, 1);
            while (at < seconds + cross - 0.3)
            {
                bool silent = Math.Sin(at * 0.37 + cr[0]) > 0.72;
                if (!silent)
                    for (int pulse = 0; pulse < 4; pulse++)
                    {
                        int start = (int)((at + pulse * 0.031) * Rate), n = (int)(0.02 * Rate);
                        double gain = cr[3] * (0.7 + 0.1 * pulse);
                        for (int i = 0; i < n && start + i < total; i++)
                        {
                            double w = Math.Sin(Math.PI * i / n), v = gain * w * w * Math.Sin(2 * Math.PI * cr[0] * i / Rate);
                            ear[0][start + i] += v * Math.Sqrt(1 - cr[2]);
                            ear[1][start + i] += v * Math.Sqrt(cr[2]);
                        }
                    }
                at += cr[1] * Range(0.94, 1.08);
            }
        }
        // Сова: «ху... ху-ху-хууу» далеко справа, потом слева
        double[] owl = new double[total];
        double[] calls = { seconds * 0.28, seconds * 0.74 };
        double[][] notes = { new double[] {0, .28, 372}, new double[] {.62, .16, 378}, new double[] {.86, .16, 380}, new double[] {1.14, .5, 366} };
        for (int c = 0; c < calls.Length; c++)
        {
            double[] dry = new double[total];
            foreach (double[] note in notes)
            {
                int start = (int)((calls[c] + note[0]) * Rate), n = (int)(note[1] * Rate); double phase = 0;
                for (int i = 0; i < n && start + i < total; i++)
                {
                    double k = (double)i / n;
                    phase += 2 * Math.PI * (note[2] * (1 + 0.035 * Math.Sin(Math.PI * k)) - 10 * k) / Rate;
                    double env = Smooth(0, 0.25, k) * (1 - Smooth(0.6, 1, k));
                    dry[start + i] += env * (Math.Sin(phase) + 0.12 * Math.Sin(2 * phase) + 0.06 * Noise());
                }
            }
            double[] far = Reverb(dry, 1.1, 0.84, 0, c * 23);
            double right = c == 0 ? 0.8 : 0.25;
            for (int i = 0; i < total; i++)
            {
                ear[0][i] += far[i] * 0.05 * Math.Sqrt(1 - right);
                ear[1][i] += far[i] * 0.05 * Math.Sqrt(right);
            }
        }
        // Бесшовный круг: хвост записи накладывается на начало
        double[][] result = { new double[loop], new double[loop] };
        int fade = total - loop; double max = 1e-9;
        for (int c = 0; c < 2; c++)
            for (int i = 0; i < loop; i++)
            {
                double v = ear[c][i];
                if (i < fade)
                {
                    double k = (double)i / fade * Math.PI / 2;
                    v = v * Math.Sin(k) + ear[c][loop + i] * Math.Cos(k);
                }
                result[c][i] = v; max = Math.Max(max, Math.Abs(v));
            }
        for (int c = 0; c < 2; c++) for (int i = 0; i < loop; i++) result[c][i] *= 0.28 / max;
        return result;
    }

    // ── Файлы ──────────────────────────────────────────────────────────────

    public static void Save(string path, params double[][] channels)
    {
        int n = channels[0].Length, c = channels.Length;
        using (BinaryWriter w = new BinaryWriter(File.Create(path)))
        {
            w.Write(new char[] { 'R', 'I', 'F', 'F' }); w.Write(36 + n * c * 2); w.Write("WAVEfmt ".ToCharArray());
            w.Write(16); w.Write((short)1); w.Write((short)c); w.Write(Rate); w.Write(Rate * c * 2); w.Write((short)(c * 2)); w.Write((short)16);
            w.Write("data".ToCharArray()); w.Write(n * c * 2);
            for (int i = 0; i < n; i++) for (int k = 0; k < c; k++)
                w.Write((short)Math.Round(Math.Max(-1, Math.Min(1, channels[k][i])) * 32767));
        }
    }

    // Отчёт: длина, громкость, «яркость» (средняя частота) и скачок на стыке круга
    static string Report(string name, double[] x)
    {
        double peak = 0, sum = 0, crossings = 0, loud = 0, dc = 0;
        int window = Rate / 20;
        for (int i = 0; i < x.Length; i++)
        {
            peak = Math.Max(peak, Math.Abs(x[i])); sum += x[i] * x[i]; dc += x[i];
            if (i > 0 && (x[i] > 0) != (x[i - 1] > 0)) crossings++;
        }
        for (int s = 0; s + window < x.Length; s += window)
        {
            double e = 0; for (int i = s; i < s + window; i++) e += x[i] * x[i];
            loud = Math.Max(loud, Math.Sqrt(e / window));
        }
        return string.Format(System.Globalization.CultureInfo.InvariantCulture,
            "{0,-18} {1,5:0.00} s  peak {2,6:0.0} dB  loudest {3,6:0.0} dB  avg {4,6:0.0} dB  ~{5,5:0} Hz  dc {6:0.0000}  ends {7:0.000}/{8:0.000}",
            name, (double)x.Length / Rate, 20 * Math.Log10(peak), 20 * Math.Log10(loud + 1e-9), 10 * Math.Log10(sum / x.Length + 1e-12),
            crossings / 2 / ((double)x.Length / Rate), dc / x.Length, x[0], x[x.Length - 1]);
    }

    static void Put(double[][] to, double[] x, double at, double gain, double pan)
    {
        int start = (int)(at * Rate);
        for (int i = 0; i < x.Length && start + i < to[0].Length; i++)
        {
            to[0][start + i] += x[i] * gain * Math.Sqrt(1 - pan) * 1.2;
            to[1][start + i] += x[i] * gain * Math.Sqrt(pan) * 1.2;
        }
    }

    public static string[] Generate(string folder)
    {
        List<string> log = new List<string>();
        string[] names = { "1_взмах_меча", "2_попадание", "3_щит", "4_гибель_скелета", "5_монета", "6_магический_шар", "7_удар_по_лавке" };
        double[][] s = { Swing(), Hit(), Shield(), SkeletonDeath(), Coin(), MagicBall(), ShopHit() };
        for (int i = 0; i < s.Length; i++) { Save(Path.Combine(folder, names[i] + ".wav"), s[i]); log.Add(Report(names[i], s[i])); }
        double[][] night = NightForest(40);
        Save(Path.Combine(folder, "8_ночной_лес.wav"), night[0], night[1]);
        log.Add(Report("8_ночной_лес", night[0]));

        // Маленький ночной бой: как всё это звучит вместе
        double[][] mix = New2(19);
        for (int c = 0; c < 2; c++) for (int i = 0; i < mix[c].Length; i++)
            mix[c][i] = night[c][i + 6 * Rate] * 0.9;
        double[][] plan = {   // звук, секунда, громкость, слева-справа
            new double[] {0, 2.0, .55, .5}, new double[] {0, 3.0, .55, .55}, new double[] {1, 3.13, .7, .6}, new double[] {0, 3.6, .5, .55}, new double[] {1, 3.73, .7, .6},
            new double[] {3, 3.8, .7, .62}, new double[] {4, 5.2, .5, .58}, new double[] {4, 5.42, .45, .62}, new double[] {4, 5.8, .5, .55},
            new double[] {6, 7.0, .7, .3}, new double[] {2, 8.2, .7, .5}, new double[] {6, 8.8, .6, .3}, new double[] {0, 9.5, .55, .45}, new double[] {1, 9.63, .7, .4},
            new double[] {3, 9.75, .7, .38}, new double[] {5, 11.2, .75, .5}, new double[] {1, 11.75, .6, .68}, new double[] {3, 11.8, .6, .7}, new double[] {3, 12.0, .45, .8},
            new double[] {4, 13.6, .5, .65}, new double[] {4, 13.75, .45, .7}, new double[] {4, 14.1, .5, .72} };
        foreach (double[] e in plan) Put(mix, s[(int)e[0]], e[1], e[2], e[3]);
        for (int c = 0; c < 2; c++) for (int i = 0; i < mix[c].Length; i++)
        {
            double t = (double)i / Rate;
            mix[c][i] = Math.Tanh(mix[c][i]) * Smooth(0, 1, t) * (1 - Smooth(17, 19, t));
        }
        Save(Path.Combine(folder, "0_всё_вместе_ночной_бой.wav"), mix[0], mix[1]);
        log.Add(Report("0_всё_вместе", mix[0]));
        return log.ToArray();
    }

    static double[][] New2(double seconds) { return new double[][] { New(seconds), New(seconds) }; }
}
