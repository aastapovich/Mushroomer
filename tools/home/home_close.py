# Лес на рассвете за спиной Лукьяна в крупном плане (UI/Story/home_shot.gd): тот же, что в сценке у дома, только размыт.
# Берёт картинки и места из home_scene.gd. Запуск: python3 tools/home/home_close.py
import os, re, ast, skia
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'); os.chdir(ROOT)
code=open('UI/Story/home_scene.gd',encoding='utf-8').read()
def const(name): return ast.literal_eval(re.search(r'const '+name+r' := (.*?[\]}])\n(?=const|\n|#)',code,re.S).group(1))
SPOTS,TREES=const('SPOTS'),const('TREES'); W,H,Z,LEFT,TOP=917,272,.486,-1420,62
s=skia.Surface(W,H); c=s.getCanvas(); pic=lambda p: skia.Image.open(p); soft=skia.SamplingOptions(skia.FilterMode.kLinear,skia.MipmapMode.kLinear)
c.scale(Z,Z); c.translate(-LEFT,-TOP)
def put(name,wide=0,dx=0):
    i=pic('Assets/Story/Home/%s.png'%name); x,y,k=SPOTS[name]; c.drawImageRect(i,skia.Rect.MakeXYWH(LEFT-50 if wide else x+dx,y,wide or i.width()/k,i.height()/k),soft)
put('sky',2100); put('hill_0'); put('hill_1'); put('hill_2')
for n in (0,1): put('meadow_%d'%n)
for x,ground,kind,tall in TREES[::2]:
    i=pic('Assets/World/Props/Чаща/сосна_%d.png'%kind); z=tall/i.height(); light=1-(130-(ground-574)*2)/255*.86
    c.drawImageRect(i,skia.Rect.MakeXYWH(x-i.width()*z/2,ground-tall,i.width()*z,tall),soft,skia.Paint(ColorFilter=skia.ColorFilters.Matrix([light,0,0,0,0, 0,light*1.03,0,0,0, 0,0,light*1.02,0,0, 0,0,0,1,0])))
o=skia.Surface(W,H); o.getCanvas().drawImage(s.makeImageSnapshot(),0,0,skia.SamplingOptions(),skia.Paint(ImageFilter=skia.ImageFilters.Blur(4.5,4.5,skia.TileMode.kClamp)))
o.makeImageSnapshot().save('Assets/Story/Home/back_close.png',skia.kPNG)
