# Лазер: одна запись TAD (CC0) режется на две. «Лазер_заряд» — последние мгновения перед взрывом, «Лазер» — сам взрыв со звенящим хвостом.
# Разрезано, чтобы взрыв всегда попадал на удар шара о землю. Запуск:  python3 -m pip install numpy && python3 tools/sound/laser.py
import numpy as np, os, wave
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'..','..','Assets','Sound','Звуки')
CHARGE=.84      # от нажатия до удара: 0,67 с растёт шар (анимация Atack3) + FALL_TIME в magic_laser.gd
SHIFT=.02       # насколько заряд сдвинут к взрыву (сек), чтобы между ними не было дырочки. Больше — ближе к взрыву
LOUDER=2.0      # заряд в записи тихий, приподнимаем
with wave.open(os.path.join(HERE,'..','..','Doc','Исходники','Звуки_CC0','лазер_TAD.wav')) as w: SR=w.getframerate(); x=np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768
calm=abs(x[int(1.5*SR):int(1.95*SR)]).max(); late=int(1.95*SR)
boom=late+int(np.argmax(abs(x[late:])>calm*1.3))-int(.001*SR)      # взрыв начинается там, где впервые стало громче заряда: ни капли его в заряд
def save(name,y,a,b,late=0):
    i,j=int(a*SR),int(b*SR); y=y.copy(); y[:i]*=np.linspace(0,1,i)**1.5; y[-j:]*=np.linspace(1,0,j); y=np.concatenate((np.zeros(int(late*SR)),y))
    with wave.open(os.path.join(OUT,name+'.wav'),'w') as o: o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((np.clip(y,-1,1)*32767).astype('<i2').tobytes())
    print(name,round(len(y)/SR,2),'с, пик',round(float(abs(y).max()),2))
print('взрыв на',round(boom/SR,3),'с'); save('Лазер_заряд',x[boom-int(CHARGE*SR):boom]*LOUDER,.18,.025,SHIFT); save('Лазер',x[boom:],.0005,.3)
