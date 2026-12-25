# Баба-яга: смех и разбитая склянка. Пишет прямо в Assets/Sound/Звуки. Запуск:  python3 tools/sound/yaga_sounds.py
import os
HERE=os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(HERE,'shop_creak.py'),encoding='utf-8').read().split('\nc1=')[0])
# «Хе»: скрипучий голос (дрожащая пила) через две полости рта, в начале выдох
def he(f0,f1,sec,open_=1.):
    t=T(sec); f=np.linspace(f0,f1,len(t))*(1+.03*np.sin(2*np.pi*34*t)+.012*np.cumsum(R.standard_normal(len(t)))/np.sqrt(len(t))); ph=np.cumsum(f)/SR
    x=(ph%1)*2-1+.25*noise(sec); v=band(x,620*open_,980*open_)+.8*band(x,1700,2300)+.35*band(x,2900,3700); v/=abs(v).max()
    h=band(noise(sec),1200,5200); h/=abs(h).max(); e=np.minimum(t/.035,1)*np.exp(-np.maximum(t-.07,0)/(sec*.4)); return v*e+.35*h*np.exp(-t/.03)
parts=[(.0,1,he(430,520,.2)),(.2,.95,he(500,440,.16)),(.36,.95,he(480,410,.16)),(.52,.9,he(455,385,.16)),(.68,.85,he(430,360,.17)),(.86,.8,he(400,290,.42,.9))]
save('Яга_смех',mix(1.35,*parts),-14)
# Склянка: хлопок, звон осколков и шипение зелья
def ting(f,d): t=T(d*5); return (np.sin(2*np.pi*f*t)+.5*np.sin(2*np.pi*f*2.76*t))*np.exp(-t/d)
crash=band(noise(.12),2500,11000)*np.exp(-T(.12)/.018); fizz=swell(band(noise(.7),2500,8000),.05,.5)*np.exp(-T(.7)/.25)
save('Яга_склянка',mix(.95,(0,1.2,crash/abs(crash).max()),(0,.5,thud(150,.03,.15)),(.12,.12,fizz/abs(fizz).max()),*[(R.uniform(0,.22),R.uniform(.12,.4),ting(R.uniform(2200,5600),R.uniform(.015,.05))) for _ in range(11)]),-15)
