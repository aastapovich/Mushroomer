# Деревянные звуки грибника: палка и плетёная корзина. По 6 вариантов каждого на склад рядом
# с папкой игры, ../Assets/Mushroomer_звуки_запас/<Палка|Корзина>. Запуск:  python3 -m pip install numpy && python3 tools/sound/wood_generator.py
import numpy as np, wave, os
SR=44100; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..','Assets','Mushroomer_звуки_запас')
R=None
def T(sec): return np.arange(int(sec*SR))/SR
def noise(sec): return R.standard_normal(int(sec*SR))
def band(x,lo,hi):          # полоса частот с мягкими краями
    f=np.fft.rfftfreq(len(x),1/SR); g=1/(1+(lo/np.maximum(f,1))**6)/(1+(f/hi)**6); return np.fft.irfft(np.fft.rfft(x)*np.sqrt(g),len(x))
def mix(size,*parts):       # части: (когда, громкость, звук)
    o=np.zeros(int(size*SR))
    for at,vol,x in parts:
        i=int(at*SR); x=x[:max(0,len(o)-i)]; o[i:i+len(x)]+=vol*x
    return o
# Стук по дереву: брусок звенит на нескольких нестройных тонах, высокие гаснут первыми
def knock(f0,ring=.05,bright=.6,sec=.3):
    t=T(sec); o=np.zeros(len(t))
    for k,(m,a) in enumerate(((1,1),(2.76,.75),(5.4,.5),(8.9,.28))):
        f=f0*m*R.uniform(.97,1.03)
        if f<9000: o+=a*bright**k*np.sin(2*np.pi*f*t+R.uniform(0,.6))*np.exp(-t/(ring/(1+.9*k)))
    return o*(1-np.exp(-t/.0004))
def click(lo,hi,d,sec=.06): t=T(sec); x=band(noise(sec),lo,hi); return x/abs(x).max()*np.exp(-t/d)
def thud(f0,d,sec=.3): t=T(sec); return np.sin(2*np.pi*f0*(t+.012*(1-np.exp(-t/.02))))*np.exp(-t/d)*(1-np.exp(-t/.001))
# Скрип: сухие волокна цепляются и срываются, каждый срыв коротко звенит
def creak(sec,r0,r1,tones,jit=.25):
    x=np.zeros(int(sec*SR)); p=0.
    while p<sec:
        x[int(p*SR)]=R.uniform(.4,1); p+=1/(r0+(r1-r0)*p/sec)*R.uniform(1-jit,1+jit)
    t=T(.03); h=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t/.0045) for f,a in tones)+.25*band(noise(.03),1500,6000)*np.exp(-t/.002)
    return np.convolve(x,h)[:len(x)]
def swell(x,a,b): n=len(x); e=np.ones(n); i=int(a*SR); j=int(b*SR); e[:i]=np.linspace(0,1,i)**1.5; e[-j:]*=np.linspace(1,0,j)**1.5; return x*e

def hit(i):                 # палкой по врагу: глухое тело + сухой деревянный «ток»
    f=[430,360,520,300,610,400][i]
    return mix(.3,(0,.9,thud([150,125,165,110,180,135][i],.035)),(0,.8,knock(f,[.035,.045,.028,.055,.025,.06][i],.65)),(0,.5,click(1200,5200,.004)),
        *([(.028,.35,knock(f*1.5,.02,.5))] if i in(1,4) else []),*([(.0+.018*k,.16,click(2500,8000,.003)) for k in range(1,4)] if i in(3,5) else []))
def draw(i):                # палку вынимают из-за пояса: шорох по ткани и лёгкий стук
    d=[.2,.24,.17,.28,.22,.19][i]; n=noise(d); g=np.interp(np.arange(len(n)),np.arange(0,len(n)+700,350),R.uniform(.25,1,len(np.arange(0,len(n)+700,350))))
    return mix(d+.16,(0,.4,swell(band(n,500+90*i,3000+250*i)*g,.05,.07)/2.5),(d-.02,.7,knock([520,450,600,390,560,680][i],.03,.5,.18)))
def basket(i):              # удар в корзину: хруст прутьев, глухой бок и скрип
    parts=[(0,.8,thud([190,165,210,150,230,175][i],.04)),(0,.45,knock([330,290,370,260,400,310][i],.03,.6)),(0,.4,click(900,4500,.006))]
    parts+=[(abs(R.normal(0,.03))+.002*k,R.uniform(.12,.34),knock(R.uniform(800,2300),.009,.5,.06)) for k in range(7+i)]
    c=[.22,.28,.16,.32,.2,.26][i]
    return mix(.14+c,*parts,(.09,.3,swell(creak(c,70+8*i,34+3*i,((720+40*i,1),(1350,.6),(2250,.35))),.04,.12)))
def windup(i):              # размах: прутья поскрипывают под тяжестью
    d=[.4,.45,.36,.48,.42,.38][i]; x=creak(d,[42,36,50,32,46,40][i],[75,62,88,58,80,70][i],((620+45*i,1),(1180+60*i,.6),(2050,.35)),.22)
    return swell(x,d*.4,.12)
def toss(i):                # бросок: вжух, стук пустой корзины и перестук прутьев
    d=.3; t=T(d); o=np.zeros(len(t)); c=[.1,.11,.09,.12,.1,.085][i]
    for lo,hi,at,w in((250,700,c-.03,.05),(600,1600,c,.045),(1300,3200,c+.025,.04)): n=band(noise(d),lo,hi); o+=n/abs(n).max()*np.exp(-((t-at)/w)**2)
    parts=[(.1+R.uniform(0,.13),R.uniform(.1,.25),knock(R.uniform(700,1900),.011,.5,.07)) for _ in range(6+i)]
    return mix(.42,(0,.75,o),(.085,.6,thud([170,150,190,140,205,160][i],.045)),(.085,.35,knock([340,300,380,270,420,320][i],.03,.55)),*parts)
def save(folder,name,f,loud):
    global R
    os.makedirs(os.path.join(OUT,folder),exist_ok=True)
    for i in range(6):
        R=np.random.default_rng(100*len(name)+i); x=f(i); n=int(.004*SR); x[-n:]*=np.linspace(1,0,n)
        w=int(.05*SR); x*=10**(loud/20)/np.sqrt(np.convolve(x*x,np.ones(w)/w,'same').max()); x=np.tanh(x*1.05)/np.tanh(1.05) if abs(x).max()>.9 else x
        x*=min(1,.94/abs(x).max())
        with wave.open(os.path.join(OUT,folder,f'{name}_вар{i+1}.wav'),'w') as o: o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((x*32767).astype('<i2').tobytes())
save('Палка','Палка_попадание',hit,-12); save('Палка','Палка_достаёт',draw,-17); save('Корзина','Корзина',basket,-13)
save('Корзина','Корзина_замах',windup,-19); save('Корзина','Корзина_бросок',toss,-14)
