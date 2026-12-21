# Вздохи героя в зелёном дыму: голос автора игры, шесть «оох» и «уфф» из одной записи. Пишет прямо в Assets/Sound/Звуки.
# Запуск (только Mac, запись читает afconvert):  python3 -m pip install numpy && python3 tools/sound/hero_sigh.py
import numpy as np, os, subprocess, tempfile, wave
HERE=os.path.dirname(os.path.abspath(__file__)); SRC=os.path.join(HERE,'..','..','Doc','Исходники','Звуки_CC0')
code=open(os.path.join(HERE,'shop_creak.py'),encoding='utf-8').read(); __file__=os.path.join(HERE,'shop_creak.py')
exec(code.split('c1=swell(')[0])       # кисти те же: band, swell, save
def load(name):
    with tempfile.TemporaryDirectory() as d:
        o=os.path.join(d,'x.wav'); subprocess.run(['afconvert','-f','WAVE','-d','LEI16@%d'%SR,'-c','1',os.path.join(SRC,name),o],check=True)
        with wave.open(o) as w: return np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768
# Шум комнаты: где в тишине было столько же, там приглушаем. quiet — кусок записи без голоса
def clean(x,quiet,N=1024):
    h=N//4; w=np.hanning(N+1)[:N]; cut=lambda s:np.array([np.fft.rfft(s[i:i+N]*w) for i in range(0,len(s)-N,h)])
    room=np.abs(cut(quiet)).mean(0)*1.7; o=np.zeros(len(x)); last=np.ones(len(room))
    for k,f in enumerate(cut(x)):
        last=.6*last+.4*np.clip(1-room/(np.abs(f)+1e-9),.12,1); o[k*h:k*h+N]+=np.fft.irfft(f*last)*w/1.5
    return o
# Надышался: голос ниже и тягучее, к концу сползает и плывёт. LOW — во сколько раз ниже и длиннее, SLIDE — насколько сползёт, SWIM — насколько плывёт
LOW,SLIDE,SWIM=.88,.10,.018
def woozy(x):
    n=int(len(x)/LOW*1.06); q=np.linspace(0,1,n); at=np.cumsum(LOW*(1-SLIDE*q*q)*(1+SWIM*q*np.sin(2*np.pi*4.5*np.arange(n)/SR))); y=np.interp(at,np.arange(len(x)),x,right=0.)
    d=int(.021*SR); two=np.interp(np.arange(n)*.994-d,np.arange(n),y,left=0.); return y+.3*two*q      # тихий двойник в тумане, к концу слышнее
x=load('вздохи_автор.mp3'); x=clean(x,x[int(9.05*SR):int(10.3*SR)])
# Где какой вздох (сек). Помягче: начало нарастает плавно, верх приглушён, конец тает
for n,(a,b) in enumerate([(.72,1.95),(3.0,4.2),(5.62,6.75),(7.82,8.95),(10.47,11.42),(12.72,14.15)],1):
    save('Герой_вздох_%d'%n,swell(band(woozy(x[int(a*SR):int(b*SR)]),75,6000),.09,.35),-20)
