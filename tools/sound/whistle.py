# Костяной свисток: им свистит Лукьян («Свисток») и Баба-яга («Яга_свист»). Пишет прямо в Assets/Sound/Звуки.
# Запуск:  python3 tools/sound/whistle.py
import os
HERE=os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(HERE,'shop_creak.py'),encoding='utf-8').read().split('\nc1=')[0])
# Косточка: чистый тон с дыханием. notes — [время, высота], между ними свист скользит
def flute(sec,notes,shake,breath,attack=.03,release=.18):
    t=T(sec); f=np.interp(t,[a for a,_ in notes],[b for _,b in notes])*(1+shake*np.sin(2*np.pi*6.5*t)*np.minimum(t/.25,1)); ph=2*np.pi*np.cumsum(f)/SR
    x=np.sin(ph)+.16*np.sin(2*ph)+.07*np.sin(3*ph); n=noise(sec); air=band(n,900,5200); air/=abs(air).max()
    hiss=np.sin(ph)*band(n,20,260)/abs(band(n,20,260)).max()   # тон шероховатый: дырочки вырезаны ножом
    return swell(x+breath*air+.35*hiss,attack,release)
def woods(x,size,tail=.3,wet=.3):   # отзвук над водой
    h=noise(1.)*np.exp(-T(1.)/tail)*np.minimum(1,T(1.)/.04); y=np.convolve(x,h); y*=wet*np.sqrt((x**2).sum()/(y**2).sum()); return mix(size,(0,1,x),(0,1,y))
save('Свисток',woods(mix(.95,(0,.8,flute(.3,((0,1180),(.08,1420),(.3,1440)),.004,.28)),(.34,1,flute(.6,((0,1440),(.1,1900),(.35,1920),(.6,1500)),.012,.25))),1.7),-15)
save('Яга_свист',woods(mix(1.75,(0,.8,flute(.42,((0,1100),(.42,1310)),.02,.4)),(.44,.9,flute(.4,((0,1390),(.4,1170)),.025,.4)),(.86,1,flute(.85,((0,1040),(.3,1240),(.85,820)),.045,.45))),2.5,.4,.4),-14)
