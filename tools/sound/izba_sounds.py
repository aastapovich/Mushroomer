# Звуки заставки «Изба». Шмыганье носом и рукав рождаются здесь, печь, муха, дверь и шаги — готовые записи. Пишет прямо в Assets/Sound/Звуки.
# Запуск:  python3 -m pip install numpy && python3 tools/sound/izba_sounds.py
import numpy as np, os
HERE=os.path.dirname(os.path.abspath(__file__))
code=open(os.path.join(HERE,'shop_creak.py'),encoding='utf-8').read(); __file__=os.path.join(HERE,'shop_creak.py')
exec(code.split('c1=swell(')[0]); R=np.random.default_rng(12)       # кисти те же: noise, band, mix, swell, thud, creak, save
def tap(lo,hi,d,sec=.05): x=band(noise(sec),lo,hi); return x/abs(x).max()*np.exp(-T(sec)/d)
def hill(sec,*pts): return np.interp(np.linspace(0,1,int(sec*SR)),*zip(*pts))
# Шмыгнул: короткий вдох носом, внутри мокрое дрожание, в конце резко обрывается
def sniff(d,up):
    x=noise(d); s=band(x,700,1500)*.8+band(x,1900,3100)*1.1+band(x,4200,7500)*.45; q=T(d)
    wet=1-.45*(np.sin(2*np.pi*(31*q+9*q*q))>.2)*hill(d,(0,.2),(.5,1),(1,.6)); wet=np.convolve(wet,np.ones(180)/180,'same')
    return s/s.std()*wet*hill(d,(0,0),(.12,.35),(.6,.8*up),(.9,up),(.97,.5),(1,0))
save('Шмыг_носом',mix(.95,(0,.8,sniff(.24,.8)),(.46,1,sniff(.36,1.1))),-15)
# Рукав: шорох холста туда-обратно
def rub(d,lo,hi): x=band(noise(d),lo,hi); g=np.interp(np.arange(len(x)),np.arange(0,len(x)+900,450),R.uniform(.45,1,len(np.arange(0,len(x)+900,450)))); return swell(x/x.std()*g,d*.35,d*.45)
save('Рукав',mix(.95,(0,.7,rub(.3,350,2600)),(.27,1,rub(.3,450,3400)),(.56,.8,rub(.34,300,2400))),-19)

# Огонь, муха, дверь и шаги — чужие записи CC0 (кто и откуда — в КАК ЗАМЕНИТЬ ЗВУК.txt). Здесь их только режем и ровняем.
# Сами записи лежат в Doc/Исходники/Звуки_CC0, в git их нет. Читает их afconvert, он есть только на Mac.
# Нет папки — готовые звуки остаются как были
import subprocess, tempfile, wave
SRC=os.path.join(HERE,'..','..','Doc','Исходники','Звуки_CC0')
def load(name):
    with tempfile.TemporaryDirectory() as d:
        o=os.path.join(d,'x.wav'); subprocess.run(['afconvert','-f','WAVE','-d','LEI16@%d'%SR,'-c','1',os.path.join(SRC,name),o],check=True)
        with wave.open(o) as w: return np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768
def limit(x,top):           # резкие щелчки прижимает, тихое не трогает
    n=int(.004*SR); e=np.abs(x); e=np.max([np.roll(e,k) for k in range(-n,n+1,8)],0); g=np.minimum(1,top/np.maximum(e,1e-6)); return np.clip(x*np.convolve(g,np.ones(n)/n,'same'),-top,top)
def calm(x):                # муха стукнулась о стекло: всплески громче соседей прижимает к их уровню
    n=int(.005*SR); m=len(x)//n; e=np.sqrt((x[:m*n].reshape(m,n)**2).mean(1))+1e-7; near=np.median(np.lib.stride_tricks.sliding_window_view(np.pad(e,25,mode='edge'),51),1)
    g=np.minimum(1,1.35*near/e); g=np.minimum(g,np.minimum(np.roll(g,1),np.roll(g,-1))); return x*np.interp(np.arange(len(x)),(np.arange(m)+.5)*n,g)
def place(name,x,rms,top,side):     # по кругу и сбоку: side от -1 (слева) до 1 (справа)
    x=limit(x*10**(rms/20)/x.std(),top); a=(side+1)*np.pi/4; y=np.stack((x*np.cos(a),x*np.sin(a)),1)*2**.5*.8
    with wave.open(os.path.join(OUT,name+'.wav'),'w') as o: o.setnchannels(2); o.setsampwidth(2); o.setframerate(SR); o.writeframes((np.clip(y,-1,1)*32767).astype('<i2').tobytes())
    print(name,round(len(x)/SR,2),'с, слева/справа',np.round(20*np.log10(y.std(0)),1),'дБ, стык',round(float(abs(y[0]-y[-1]).max()),3))
# Кусок записи мухи может начинаться с неё вдалеке, почти с тишины. Взлетать ей — когда её снова слышно (на 10 дБ тише обычного)
def heard_again(x,sits):
    n=int(.05*SR); lvl=20*np.log10(np.sqrt(np.convolve(x*x,np.ones(n)/n,'same'))+1e-9); usual=np.median(lvl[lvl>lvl.max()-45])
    return [(a,round(next((i/SR for i in range(int(b*SR),len(x),n//5) if lvl[i]>usual-10),b),2)) for a,b in sits]
if os.path.isdir(SRC):
    # печь: 24 секунды по кругу, конец плавно переходит в начало. Стоит слева
    i,n,m=int(3*SR),int(24*SR),int(SR); f=band(load('печь_PagDev.wav'),70,14000); fire=f[i:i+n].copy(); q=np.linspace(0,1,m); fire[:m]=fire[:m]*np.sqrt(q)+f[i+n:i+n+m]*np.sqrt(1-q)
    place('Печь_треск',fire,-25,.5,-.35)
    # муха: вьётся справа. Где она и так молчала, молчит подольше — садится на кувшин
    f=calm(band(load('муха_Kinoton.mp3'),170,9000)); bits=[(5.85,17.25),(17.45,22.05),(23.2,30.0)]; rest=(1.3,1.2,1.); fly=[]; at=0.; sits=[]
    for (a,b),r in zip(bits,rest):
        x=swell(f[int(a*SR):int(b*SR)].copy(),.15,.25); at+=len(x)/SR; fly+=[x,np.zeros(int(r*SR))]; sits.append((round(at-.15,2),round(at+r,2))); at+=r
    fly=np.concatenate(fly); place('Муха',fly,-25,.45,.6); print('const FLY_SITS :=',[list(v) for v in heard_again(fly,sits)])
    # Дверь_открылась здесь не делается: долгий скрип петель — звук автора (23.12.2026), его не перезаписывать
    save('Дверь_закрылась',swell(band(load('дверь_закрылась_qubodup.flac'),35,12000),.005,.1),-13)
    # встал и пошёл к двери: два шага, второй чуть тише (автор попросил шагов поменьше; четыре — вариант 1)
    steps=[band(load('шаг_%d_TinyWorlds.wav'%k),45,9000) for k in(1,3)]; steps=[x/abs(x).max()*v for x,v in zip(steps,(1,.93))]
    save('Шаги_изба',mix(.8,*[(at,1,x) for at,x in zip((0,.44),steps)]),-14)
    # на дворе залаяла собака: три гавка, тишину по краям срезаем
    x=load('dog_bark1.mp3'); save('Собака',swell(x[int(.08*SR):int(1.62*SR)].copy(),.01,.12),-13)
