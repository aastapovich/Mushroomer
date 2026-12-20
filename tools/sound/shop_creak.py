# Звуки курьих ножек: лавка скрипит всем срубом и тяжело ступает. Пишет прямо в Assets/Sound/Звуки.
# Запуск:  python3 -m pip install numpy && python3 tools/sound/shop_creak.py
import numpy as np, wave, os
SR=44100; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Assets','Sound','Звуки')
R=np.random.default_rng(31)
def T(sec): return np.arange(int(sec*SR))/SR
def noise(sec): return R.standard_normal(int(sec*SR))
def band(x,lo,hi):
    f=np.fft.rfftfreq(len(x),1/SR); g=1/(1+(lo/np.maximum(f,1))**6)/(1+(f/hi)**6); return np.fft.irfft(np.fft.rfft(x)*np.sqrt(g),len(x))
def mix(size,*parts):
    o=np.zeros(int(size*SR))
    for at,vol,x in parts:
        i=int(at*SR); x=x[:max(0,len(o)-i)]; o[i:i+len(x)]+=vol*x
    return o
def swell(x,a,b): n=len(x); e=np.ones(n); i=int(a*SR); j=int(b*SR); e[:i]=np.linspace(0,1,i)**1.5; e[-j:]*=np.linspace(1,0,j)**1.5; return x*e
def thud(f0,d,sec=.5): t=T(sec); return np.sin(2*np.pi*f0*(t+.012*(1-np.exp(-t/.02))))*np.exp(-t/d)*(1-np.exp(-t/.001))
# Скрип бревна: волокна цепляются и срываются всё чаще, потом реже. Тоны ниже, чем у корзины
def creak(sec,rates,tones,jit=.2):
    x=np.zeros(int(sec*SR)); p=0.
    while p<sec:
        x[int(p*SR)]=R.uniform(.5,1); p+=1/np.interp(p/sec,np.linspace(0,1,len(rates)),rates)*R.uniform(1-jit,1+jit)
    t=T(.06); h=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t/.012) for f,a in tones)+.15*band(noise(.06),900,4000)*np.exp(-t/.004)
    return np.convolve(x,h)[:len(x)]
def save(name,x,loud):
    n=int(.01*SR); x[-n:]*=np.linspace(1,0,n)
    w=int(.05*SR); x*=10**(loud/20)/np.sqrt(np.convolve(x*x,np.ones(w)/w,'same').max()); x*=min(1,.94/abs(x).max())
    with wave.open(os.path.join(OUT,name+'.wav'),'w') as o: o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((x*32767).astype('<i2').tobytes())
    print(name, round(len(x)/SR,2),'с')
c1=swell(creak(1.1,(14,34,46,22),((150,1),(330,.7),(610,.4),(1150,.2))),.12,.25)
c2=swell(creak(.6,(26,18,30),((190,1),(420,.6),(880,.3))),.06,.2)
save('Лавка_скрип',mix(1.9,(0,.9,c1),(1.15,.6,c2),(1.7,.5,thud(70,.08,.2))),-14)
step=mix(.6,(0,1,thud(58,.09)),(0,.45,thud(96,.05)),(.01,.35,swell(band(noise(.25),200,1400),.005,.2)),(.05,.25,swell(creak(.18,(40,25),((260,1),(540,.5))),.02,.1)))
save('Лавка_шаг',step,-11)
