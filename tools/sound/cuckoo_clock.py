# Часы с кукушкой: «ку-ку» (две деревянные дудочки с мехами) и тиканье. Пишет прямо в Assets/Sound/Звуки.
# Запуск:  python3 tools/sound/cuckoo_clock.py
import os
HERE=os.path.dirname(os.path.abspath(__file__)); CODE=open(os.path.join(HERE,'shop_creak.py'),encoding='utf-8').read()
exec(CODE.split('# Скрип бревна')[0]+'def save'+CODE.split('def save')[1].split('\nc1=')[0])
def pipe(f,sec):    # дудочка: чистый тон, чуть обертонов и шипение воздуха
    t=T(sec); p=2*np.pi*np.cumsum(f*(1-.03*np.exp(-t/.018)))/SR
    return swell(np.sin(p)+.16*np.sin(2*p)+.1*np.sin(3*p)+.35*band(noise(sec),f*.8,f*2.4)*(.25+np.exp(-t/.03)),.025,.09)
def knock(f,d,sec=.06): t=T(sec); return np.sin(2*np.pi*f*t)*np.exp(-t/d)*(1-np.exp(-t/.0006))
save('Кукушка',mix(1.0,(0,.25,knock(520,.012)),(.06,1,pipe(740,.24)),(.4,.95,pipe(587,.36)),(.88,.2,knock(420,.014))),-15)
save('Часы_тик',mix(.12,(0,1,knock(1500,.006)),(.004,.7,knock(640,.012)),(0,.3,band(noise(.02),2500,8000)*np.exp(-T(.02)/.003))),-24)
