# Лес в сценках: лёгкий шум ветра по кругу и отдельные птичьи трели. Режет готовые записи и пишет в Assets/Sound/Звуки.
# Записи (Freesound.org, все CC0) лежат в Doc/Исходники/Звуки_CC0/лес, перегнать в wav 32000 Гц с этими именами:
#   wind_kinoton.wav  freesound.org/s/352436   chaffinch_julien.wav  freesound.org/s/725328   blackbird_richwise.wav  freesound.org/s/811988
# Запуск:  python3 tools/sound/forest_birds.py ПАПКА_С_ЗАПИСЯМИ
import numpy as np, wave, os, sys
SR=32000; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Assets','Sound','Звуки'); R=np.random.default_rng(11)
def load(name,a,b):
    with wave.open(os.path.join(sys.argv[1],name+'.wav')) as w:
        assert w.getframerate()==SR; w.setpos(int(a*SR)); x=np.frombuffer(w.readframes(int((b-a)*SR)),'<i2').reshape(-1,w.getnchannels())
    return x/32768
def band(x,lo,hi):
    f=np.fft.rfftfreq(len(x),1/SR); g=1/(1+(lo/np.maximum(f,1))**8)/(1+(f/hi)**8); return np.fft.irfft(np.fft.rfft(x,axis=0)*np.sqrt(g)[:,None],len(x),axis=0)
def edges(x,a,b): i=int(a*SR); j=int(b*SR); x=x.copy(); x[:i]*=np.linspace(0,1,i)[:,None]**2; x[-j:]*=np.linspace(1,0,j)[:,None]**2; return x
def save(name,x,loud,rms=False):
    if rms: now=np.sqrt((x**2).mean())
    else: w=int(.05*SR); now=np.sqrt(np.convolve((x**2).mean(1),np.ones(w)/w,'same').max())
    x=x*10**(loud/20)/now; x=x*min(1,.94/abs(x).max())
    with wave.open(os.path.join(OUT,name+'.wav'),'w') as o: o.setnchannels(x.shape[1]); o.setsampwidth(2); o.setframerate(SR); o.writeframes((x*32767).astype('<i2').tobytes())
    print(name,round(len(x)/SR,2),'с, пик',round(abs(x).max(),2),'уровни',[round(10*np.log10((q**2).mean()+1e-9)) for q in np.array_split(x,10)])
# Ветер: гул низов убран, верха подняты — это листва. Порывы медленно гуляют, конец перетекает в начало
x=band(load('wind_kinoton',27,53),170,9000); f=np.fft.rfftfreq(len(x),1/SR); x=np.fft.irfft(np.fft.rfft(x,axis=0)*(np.clip(f/600,.35,3.2)**.8)[:,None],len(x),axis=0)
n=3*SR; k=np.linspace(0,np.pi/2,n)[:,None]; body=x[n:].copy(); body[-n:]=body[-n:]*np.cos(k)+x[:n]*np.sin(k)
t=np.arange(len(body))/len(body)*2*np.pi; body*=(1+.28*np.sin(t*2+1)+.17*np.sin(t*5))[:,None]; save('Лес_шум',body,-27,True)
# Птица на дереве поодаль: шум записи срезан, вдогонку короткий отзвук леса
def bird(name,a,b,lo):
    x=band(load(name,a,b).mean(1)[:,None],lo,10000)[:,0]; t=np.arange(int(.9*SR))/SR; h=R.standard_normal(len(t))*np.exp(-t/.2)*np.minimum(1,t/.02); n=len(x)+len(h)
    echo=np.fft.irfft(np.fft.rfft(x,n)*np.fft.rfft(h,n),n); dry=np.concatenate([x,np.zeros(len(h))]); return edges((dry+.3*echo*np.sqrt((dry**2).sum()/(echo**2).sum()))[:,None],.12,.5)
for i,(name,a,b,lo) in enumerate((('chaffinch_julien',19.2,22.15,1700),('chaffinch_julien',27.95,30.9,1700),('blackbird_richwise',4.4,8.3,1000),('blackbird_richwise',33.0,35.9,1000),('blackbird_richwise',26.9,29.0,1000))): save('Птица_%d'%(i+1),bird(name,a,b,lo),-17)
