# Два звука к сценке с мухой: палец стукнул по столу и Лукьян дунул. Рождаются здесь, пишутся прямо в Assets/Sound/Звуки.
# Запуск:  python3 tools/sound/izba_fly_sounds.py
import numpy as np, os
HERE=os.path.dirname(os.path.abspath(__file__))
code=open(os.path.join(HERE,'shop_creak.py'),encoding='utf-8').read(); __file__=os.path.join(HERE,'shop_creak.py')
exec(code.split('c1=swell(')[0]); R=np.random.default_rng(2)        # кисти те же: noise, band, mix, swell, save
z=np.arange(int(.06*SR))/SR; save('Палец_стук',(np.sin(z*2*np.pi*210)*.8+R.normal(0,.25,len(z)))*np.exp(-z*95),-20)
z=np.arange(int(.42*SR))/SR; y=np.convolve(R.normal(0,1,len(z)),np.ones(9)/9,'same')*np.minimum(z/.02,1)*np.exp(-z*8); save('Дунул',y*(1+.35*np.sin(z*2*np.pi*31)),-15)
