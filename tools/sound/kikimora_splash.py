# Всплеск: кикимора выныривает и ныряет. Пишет прямо в Assets/Sound/Звуки. Запуск:  python3 tools/sound/kikimora_splash.py
import os
HERE=os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(HERE,'shop_creak.py'),encoding='utf-8').read().split('# Скрип бревна')[0]+'def save'+open(os.path.join(HERE,'shop_creak.py'),encoding='utf-8').read().split('def save')[1].split('\nc1=')[0])
def drop(f0,f1,sec): t=T(sec); f=f0+(f1-f0)*(t/sec); return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/(sec*.35))*(1-np.exp(-t/.002))
body=band(noise(.7),180,2600)*np.exp(-T(.7)/.13)*(1-np.exp(-T(.7)/.008)); hiss=band(noise(.8),1800,7000)*np.exp(-T(.8)/.2)*(1-np.exp(-T(.8)/.03))
drops=[(R.uniform(.12,.62),R.uniform(.12,.3),drop(R.uniform(500,900),R.uniform(1000,1900),R.uniform(.04,.09))) for _ in range(9)]
save('Кикимора_плеск',mix(.9,(0,1,body),(.02,.25,hiss),(0,1.1,drop(170,75,.25)),*drops),-13)
