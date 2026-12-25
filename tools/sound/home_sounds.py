# Звуки двора для сценки «Дом Лукьяна»: петух, испуганная птица, стройка и молоточки вдоль забора.
# Записи (Freesound.org, все CC0) сами в проект не входят: скачать и перегнать в wav 32000 Гц с этими именами:
#   cock_farm.wav  freesound.org/s/717897 (TRP)   hens.wav  freesound.org/s/346961 (evsecrets)   ham_caps.wav  freesound.org/s/204946 (CapsLok)
# Запуск:  python3 tools/sound/home_sounds.py ПАПКА_С_ЗАПИСЯМИ
import numpy as np, wave, os, sys
SR=32000; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Assets','Sound','Звуки'); R=np.random.default_rng(5)
def load(name,a,b):
    with wave.open(os.path.join(sys.argv[1],name+'.wav')) as w:
        assert w.getframerate()==SR; w.setpos(int(a*SR)); x=np.frombuffer(w.readframes(int((b-a)*SR)),'<i2').reshape(-1,w.getnchannels())
    return x.mean(1)/32768
def band(x,lo,hi):
    f=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(np.fft.rfft(x)*np.sqrt(1/(1+(lo/np.maximum(f,1))**8)/(1+(f/hi)**8)),len(x))
def edges(x,a,b): i=int(a*SR); j=int(b*SR); x=x.copy(); x[:i]*=np.linspace(0,1,i)**2; x[-j:]*=np.linspace(1,0,j)**2; return x
def save(name,x,loud):
    w=int(.05*SR); x=x*10**(loud/20)/np.sqrt(np.convolve(x**2,np.ones(w)/w,'same').max()); x=x*min(1,.94/abs(x).max())
    with wave.open(os.path.join(OUT,name+'.wav'),'w') as o: o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((x*32767).astype('<i2').tobytes())
    print(name,round(len(x)/SR,2),'с, пик',round(abs(x).max(),2),'уровни',[round(10*np.log10((q**2).mean()+1e-9)) for q in np.array_split(x,12)])
save('Петух',edges(band(load('cock_farm',3.93,6.55),380,11000),.02,.5),-15)
save('Петух_взлетел',edges(band(load('hens',2.2,3.95),300,12000),.02,.25),-15)
HITS=[load('ham_caps',a-.02,a+.3) for a in (.5,.75,1.3,1.65,2.0,5.05,5.35,7.05,7.4,8.25,8.55,8.95,9.3)]
def hit(pitch):   # один удар, чуть выше или ниже
    h=HITS[R.integers(len(HITS))]; h=h/abs(h).max(); n=int(len(h)/pitch); return edges(np.interp(np.arange(n)*pitch,np.arange(len(h)),h),.002,.06)
def work(length,men,swell):   # men: [сколько секунд между ударами, тон, громкость]
    x=np.zeros(int((length+.5)*SR))
    for gap,pitch,loud in men:
        t=R.uniform(.02,gap)
        while t<length:
            for k in range(R.integers(2,6)):
                if t>=length: break
                h=hit(pitch*R.uniform(.95,1.05))*loud*R.uniform(.7,1)*swell(t/length); i=int(t*SR); x[i:i+len(h)]+=h[:len(x)-i]; t+=gap*R.uniform(.9,1.1)
            t+=gap*R.uniform(.4,1.6)
    return edges(x,.01,.2)
save('Стройка',work(2.9,((.17,1.,1.),(.23,.78,1.),(.13,1.3,.6),(.31,.6,.9)),lambda k:min(1,.5+k*2)*min(1,(1-k)*4+.2)),-14)
save('Молоточки',work(4.6,((.12,1.45,1.),(.19,1.15,.8)),lambda k:min(1,(1-k)*5+.3)),-17)
