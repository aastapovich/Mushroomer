# Гриб подмигнул: тихий стеклянный блеск. Рождается здесь, пишется прямо в Assets/Sound/Звуки.
# Запуск:  python3 tools/sound/wink_sound.py
import numpy as np, os
HERE=os.path.dirname(os.path.abspath(__file__))
code=open(os.path.join(HERE,'shop_creak.py'),encoding='utf-8').read(); __file__=os.path.join(HERE,'shop_creak.py')
exec(code.split('c1=swell(')[0])
z=np.arange(int(.9*SR))/SR; x=np.zeros(len(z))
for at,f,v in((0,1568,.6),(.07,2349,1.)):      # две нотки вверх, у каждой свои призвуки
    q=z-at; on=q>0; x+=on*v*sum(k*np.sin(2*np.pi*f*m*q)*np.exp(-np.maximum(q,0)*d) for m,k,d in((1,1,7),(2.76,.35,14),(5.4,.12,26)))*np.minimum(np.maximum(q,0)/.004,1)
save('Гриб_подмигнул',x*np.minimum(1,(z[-1]-z)/.1),-18)
