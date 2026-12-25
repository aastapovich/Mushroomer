# «Ого!» Лукьяна: голос автора (четыре попытки подряд в одной записи), опущенный до баритона — той же высоты, что вздохи героя.
# Четвёртая, самая протяжная, звучит в игре, остальные — варианты для админской панели.
# Запуск (только Mac, запись читает afconvert):  python3 tools/sound/hero_wow.py
import os
HERE0=os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(HERE0,'hero_sigh.py'),encoding='utf-8').read().split('# Надышался:')[0])
x=load('ого_автор.mp3'); x=clean(x,x[int(3.3*SR):int(3.85*SR)])
# LOW — во сколько раз ниже (и чуть тягучее). Высота вздохов 80–90 Гц, запись — 107–125
def baritone(x,low):
    y=np.interp(np.arange(int(len(x)/low))*low,np.arange(len(x)),x); return band(y,70,6500)+.55*band(y,80,260)
for name,a,b,low in (('Герой_ого',3.93,5.32,.83),('../Варианты/Герой_ого_вар1',.14,.98,.75),('../Варианты/Герой_ого_вар2',1.24,2.02,.83),('../Варианты/Герой_ого_вар3',2.04,3.12,.8)):
    save(name,swell(baritone(x[int(a*SR):int(b*SR)],low),.02,.1),-15)
