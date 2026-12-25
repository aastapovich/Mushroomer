# Живые звуки болота: лягушки, сова, пузыри в трясине. Режет готовые записи и пишет в Assets/Sound/Звуки.
# Записи (Freesound.org, все CC0) сами в проект не входят: скачать и перегнать в wav 32000 Гц с этими именами:
#   frogs_gtjuks.wav  freesound.org/s/348160   owl_molkom.wav  freesound.org/s/864872   owl_female.wav  freesound.org/s/735744
#   bub_loop1.wav     freesound.org/s/96122    bub_loop2.wav   freesound.org/s/96123
# Запуск:  python3 tools/sound/swamp_nature.py ПАПКА_С_ЗАПИСЯМИ
import numpy as np, wave, os, sys
SR=32000; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Assets','Sound','Звуки'); R=np.random.default_rng(7)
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
    print(name,round(len(x)/SR,2),'с, пик',round(abs(x).max(),2),'уровни',[round(10*np.log10((q**2).mean()+1e-9)) for q in np.array_split(x,12)])
# Сова ухает далеко в лесу: верха съел воздух, вдогонку слабый отзвук от стволов
def far(x,top):
    x=band(x.mean(1)[:,None],200,top); t=np.arange(int(1.1*SR))/SR; h=R.standard_normal(len(t))*np.exp(-t/.28)*np.minimum(1,t/.03); n=len(x)+len(h)
    echo=np.fft.irfft(np.fft.rfft(x[:,0],n)*np.fft.rfft(h,n),n); dry=np.concatenate([x[:,0],np.zeros(len(h))])
    return edges((dry+.4*echo*np.sqrt((dry**2).sum()/(echo**2).sum()))[:,None],.02,.4)
# Лягушки: хор то нарастает, то стихает. Тихие места чуть подняты, гул низов убран, конец перетекает в начало
x=band(load('frogs_gtjuks',110,176),260,14000); step=SR//2
level=np.sqrt(np.array([(x[i:i+step]**2).mean() for i in range(0,len(x),step)])); level=np.convolve(np.pad(level,4,'edge'),np.ones(9)/9,'valid')
x*=(np.interp(np.arange(len(x)),(np.arange(len(level))+.5)*step,level)**-.5)[:,None]
n=4*SR; k=np.linspace(0,np.pi/2,n)[:,None]; body=x[n:].copy(); body[-n:]=body[-n:]*np.cos(k)+x[:n]*np.sin(k); save('Болото_лягушки',body,-24,True)
save('Сова_1',far(load('owl_molkom',1.5,9.3),2600),-15)
save('Сова_2',far(load('owl_molkom',6.1,9.3),2600),-15)
save('Сова_3',far(load('owl_female',2.45,5.9),4200),-16)
for i,(name,a,b) in enumerate((('bub_loop2',1.37,1.95),('bub_loop2',2.74,3.2),('bub_loop2',4.91,5.45),('bub_loop1',2.76,4.3))): save('Болото_бульк_%d'%(i+1),edges(band(load(name,a,b),200,9000).mean(1)[:,None],.01,.08),-16)
