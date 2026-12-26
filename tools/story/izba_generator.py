# Заставка «Изба»: Лукьян за столом, печь, окно в лес. Пишет части в Assets/Story/Izba и целый кадр в izba_design.png. Запуск:
#   python3 -m pip install skia-python  &&  python3 tools/story/izba_generator.py
# 1 единица = 1 пиксель игры, рисуется вдвое крупнее. Кадр 1280×720, сверху и снизу по 86 закроют чёрные полосы.
# Свет окна и печи запечён в части. Места частей печатаются в конце: они продублированы в UI/Story/izba.gd
# Краски, кисти, палка и корзина берутся из генератора героя: это те же самые вещи.
import skia, math, random, os
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.join(HERE,'..','..'); BAR=86
OUT=os.path.join(ROOT,'Assets','Story','Izba'); os.makedirs(OUT,exist_ok=True)
HERO=open(os.path.join(HERE,'..','hero','peasant_generator.py'),encoding='utf-8').read()
hero={'__file__':os.path.join(HERE,'..','hero','peasant_generator.py')}
exec(HERO.split('# ── голова')[0].replace('K=8','K=24'),hero); hero['Part'].save=lambda s: None
def thing(mark):        # вещь героя крупно: кусок его генератора от «# ── mark» до следующего заголовка
    exec(HERO.split('# ── '+mark)[1].split('# ── ')[0].split('# свет вокруг')[0]
         .split('\n',1)[1].replace(EMPTY,'k.O(C(0x3a2412),-7.4,7.6,0,5.6,7.4,7.6,0,9.4,ink=1.4)'),hero)
EMPTY=next(l for l in HERO.split('\n') if l.startswith('cap(-3.6'))      # грибы в корзине: он за ними ещё не ходил
thing('палка-ковырялка'); thing('корзина')
image=lambda name: hero[name].s.makeImageSnapshot()
Base=hero['Part']; C=hero['C']; hero['K']=2
for n in 'INK LINEN LINEN_D LINEN_L RED RED_D SKIN SKIN_D NOSE HAIR HAIR_D HAIR_L'.split(): globals()[n]=hero[n]
FONT=skia.Typeface.MakeFromFile(os.path.join(ROOT,'UI','Wood','fonts','Kurale-Regular.ttf'))
W,H=1280,720

class Art(Base):
    def __init__(s,seed=1,box=(0,0,W,H),k=2): hero['K']=k; super().__init__('izba',box[2]-box[0],box[3]-box[1],-box[0],-box[1]); s.box=box; s.r=random.Random(seed); s.R=s.r.uniform
    def at(s,x,y,k=1,turn=0): s.c.save(); s.c.translate(x,y); s.c.rotate(turn); s.c.scale(k,k)
    def grad(s,q,a,b,cols,pos=None): s.c.drawPath(q,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([a,b],cols,pos)))
    def glow(s,rgb,al,x,y,rx,ry=None,add=True):
        s.c.save(); s.c.translate(x,y); s.c.scale(1,(ry or rx)/rx)
        q=skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((0,0),rx,[C(rgb,al),C(rgb,int(al*.4)),C(rgb,0)],[0,.45,1]))
        if add: q.setBlendMode(skia.BlendMode.kScreen)
        s.c.drawCircle(0,0,rx,q); s.c.restore()
    def rect(s,col,x0,y0,x1,y1): s.c.drawRect(skia.Rect.MakeLTRB(x0,y0,x1,y1),s.p(col))
    def slab(s,col,x0,y0,x1,y1,rad,ink=7):    # полка, карниз, доска с круглыми краями
        q=skia.Path(); q.addRoundRect(skia.Rect.MakeLTRB(x0,y0,x1,y1),rad,rad); s.c.drawPath(q,s.p(INK,ink*2-3)); s.c.drawPath(q,s.p(col)); return q
    def put(s,img,x,y,k,px,py,turn=0):      # картинка героя: точка (px,py) его единиц ложится в (x,y)
        s.at(x,y,k,turn); s.c.drawImageRect(img,skia.Rect.MakeXYWH(-px*8,-py*8,img.width()/3,img.height()/3),skia.SamplingOptions(skia.CubicResampler.Mitchell())); s.c.restore()

# ── стены: сруб, пакля между брёвнами, угол справа ──
def walls(a,wide=False):
    a.rect(C(0x1c100a),-700,-80,1980,800); y=20; k=0
    while y<680:
        for x0,x1,body,hi,lo in((-10,1190,0x6b4226,0x8f5d36,0x3f2515),(1190,1300,0x4a2c1a,0x643f26,0x2b190f),*(((-701,-6,0x6b4226,0x8f5d36,0x3f2515),(1291,1990,0x4a2c1a,0x643f26,0x2b190f)) if wide else ())):
            b0,b1=(-700 if wide and x0<0 else x0),(1990 if wide and x1>1190 else x1)
            if b0==x0 or x0==-10 or x0==1190: a.c.drawRoundRect(skia.Rect.MakeLTRB(b0,y,b1,y+43),15,15,a.p(C(body))); a.L(C(lo,190),11,b0,y+37,b1,y+37); a.L(C(hi,150),6,b0,y+9,b1,y+9)
            for _ in range(int((x1-x0)/75)):
                x=a.R(x0+10,x1-60); q=a.R(14,32); a.L(C(lo,130),1.6,x,y+q,x+a.R(20,45),y+q+a.R(-2,2),x+a.R(60,120),y+q+a.R(-1,1))
            for _ in range(int((x1-x0)/330)):
                x,q=a.R(x0+30,x1-30),y+a.R(16,28); a.D(C(lo,190),x,q,8,5); a.D(C(hi,170),x,q,4.5,2.6)
        a.L(C(0x7d7240,150),3.4,*[c for x in range(-10,1300,26) for c in(x,y+45+a.R(-1.4,1.4))]); y+=47; k+=1
        if wide: [a.L(C(0x7d7240,150),3.4,*[c for x in range(x0,x1,26) for c in(x,y-2+a.R(-1.4,1.4))]) for x0,x1 in((-700,30),(1270,1990))]
    if wide: sides(a)
    a.L(INK,7,1190,0,1190,700); a.L(C(0x2b190f,170),16,1200,0,1200,700)

# то, что видно только на широких экранах: слева полка с посудой, справа дверь; внизу пол (4:3)
def sides(a):
    a.glow(0x000000,120,-300,300,170,60,add=False)
    for y,xs in((300,(-420,-350,-270,-190)),(430,(-400,-300,-205))):
        for i,x in enumerate(xs):
            col=(0xb5613a,0xa8703f,0x9c4f2b,0xd2a35a)[(i+y//100)%4]
            if (i+y//130)%2: q=a.O(C(col),x-22,y-58,x+22,y-58,x+32,y-34,x+20,y-9,x-20,y-9,x-32,y-34,ink=6); a.clip(q); a.L(C(0xf0e6d0,190),4,x-40,y-34,x+40,y-34); a.L(C(0xffffff,60),6,x-20,y-50,x-24,y-24); a.end()
            else: q=a.O(C(col),x-34,y-38,x+34,y-38,x+24,y-12,x,y-9,x-24,y-12,ink=6); a.clip(q); a.L(C(0xffffff,60),5,x-26,y-32,x-16,y-16); a.end()
        a.slab(C(0x8a5a34),-480,y-9,-140,y+9,6,5); a.L(C(0xb98352),3,-472,y-4,-148,y-4)
    q=a.path((1400,150,1640,150,1640,700,1400,700),True,False); a.c.drawPath(q,a.p(INK,44)); a.c.drawPath(q,a.p(C(0x6e4526),34)); a.c.drawPath(q,a.p(C(0x5a381f))); a.clip(q)
    [a.L(C(0x24140b),4,x,140,x,710) for x in(1448,1496,1544,1592)]; [a.L(C(0x7d5130,140),4,x,160,x,700) for x in(1408,1456,1504,1552,1600)]; a.end()
    for y in(250,560): a.L(INK,20,1400,y,1560,y); a.L(C(0x55565c),11,1400,y,1560,y)
    a.c.drawCircle(1606,420,17,a.p(INK,15)); a.c.drawCircle(1606,420,17,a.p(C(0x8a8a92),6))

def floor(a):
    a.rect(C(0x3a2314),-700,700,1980,800); a.L(INK,7,-700,700,1980,700); [a.L(C(0x24140b),4,x,703,640+(x-640)*1.35,800) for x in range(-900,2200,74)]; a.L(C(0x5a381f,150),5,-700,708,1980,708)

def beamtop(a):         # потолок и матица
    a.rect(C(0x2a180e),-700,-80,1980,64); [a.L(C(0x150b06),4,x,-80,x+(x-640)*.12,64) for x in range(-756,2000,92)]
    a.L(INK,48,-720,72,2000,72); a.L(C(0x553320),40,-720,72,2000,72); a.L(C(0x7a4d2e),7,-720,59,2000,59); a.L(C(0x321c10),9,-720,86,2000,86)

# ── русская печь ──
TONGUES=((162,74,22),(196,112,26),(232,92,25),(258,56,18)); FLAME=((0xf0521a,1),(0xff9a28,.72),(0xffe07a,.42))
def tongue(a,x,h,w,col,k): hh,ww=h*k,w*k; a.F(C(col,235),x-ww,438,x-ww*.9,438-hh*.4,x-ww*.1,438-hh*.62,x+ww*.15,438-hh,x+ww*.55,438-hh*.55,x+ww,438-hh*.25,x+ww*.8,440)
def flames(a): [tongue(a,*v,col,k) for col,k in FLAME for v in TONGUES]
LOOSE=False             # True — без мелочей, которые подпрыгивают отдельно (izba2_generator.py)
def pot(a):             # чугунок на шестке
    q=a.O(C(0x2b2a2e),306,398,352,398,360,420,350,444,340,452,318,452,308,444,298,420,ink=6); a.clip(q); a.L(C(0x65656e),6,308,408,304,424,312,440); a.L(C(0xff8a3a,120),5,300,412,299,430); a.end()
    a.O(C(0x3c3b41),300,390,358,390,361,398,357,405,301,405,297,398,ink=5)
def stove(a,fire=True):
    white,shade,line=C(0xe9dfcb),C(0xb9a88d),C(0x8d7a62)
    q=a.O(white,96,-90,316,-90,318,30,320,150,322,176,92,176,96,150,94,30,ink=9); a.clip(q); a.rect(shade,276,-90,330,180); a.end()                 # труба
    q=a.path((38,172,372,172,392,186,392,720,22,720,22,186),True,False); a.c.drawPath(q,a.p(INK,9)); a.c.drawPath(q,a.p(white)); a.clip(q)
    a.rect(shade,346,170,400,720); a.F(C(0xffffff,90),30,190,60,186,52,460,30,470); a.rect(shade,22,205,392,213)
    for v in((60,250,74,268,70,290),(330,560,318,580,326,604),(338,236,326,250),(52,520,66,534,62,556)): a.L(line,2,*v)
    a.end(); a.slab(white,10,160,404,192,11); a.L(shade,6,16,186,398,186)                               # карниз
    # роспись: веточка с ягодами над устьем
    a.L(C(0x5f7a3a),3.2,122,246,160,234,207,240,254,234,292,246)
    for x,y in((140,238),(176,233),(238,233),(274,238)):
        a.F(C(0x5f7a3a),x,y,x+9,y-12,x+20,y-11,x+11,y-2); a.D(RED,x-4,y+9,5.4,5.4)
    [a.D(RED,207+math.cos(t)*9,233+math.sin(t)*9,6.4,6.4) for t in(i*math.tau/5-1.57 for i in range(5))]; a.D(C(0xf2c14e),207,233,5,5)
    # устье с огнём
    arch=(108,452,108,352,124,304,160,276,207,266,254,276,290,304,306,352,306,452)
    q=a.O(C(0xa65a3a),92,452,92,346,110,290,152,256,207,246,262,256,304,290,322,346,322,452,ink=6)
    a.clip(q); [a.L(C(0x5b2c1c),2.4,207+math.cos(t)*96,356+math.sin(t)*88,207+math.cos(t)*122,356+math.sin(t)*116) for t in(math.pi+i*math.pi/11 for i in range(12))]
    [a.L(C(0x5b2c1c),2.4,x,y,x+18,y) for x in(91,306) for y in(384,412,438)]; a.end()
    q=a.O(C(0x1a0a06),*arch,ink=5); a.clip(q); a.glow(0xff5a14,235,207,440,128,120); a.glow(0xffa030,200,207,446,84,70)
    for x,y,t in((168,446,-8),(214,450,6),(246,444,-14)): a.at(x,y,1,t); a.L(INK,19,-34,0,34,0); a.L(C(0x5a3219),14,-34,0,34,0); a.L(C(0xff8a2a),2.6,-28,-5,26,-5); a.c.restore()
    if fire: flames(a)
    a.end()
    # шесток, чугунок и дрова под печью. Поленница лежит на полу подпечья (его низ выгнут до ~716), а не висит
    a.slab(C(0xd8cbb2),58,450,358,479,10,5.5); a.L(shade,5,66,473,350,473)
    if not LOOSE: pot(a)
    q=a.O(C(0x140a06),120,700,120,556,150,524,207,514,264,524,294,556,294,700,ink=6); a.clip(q)
    for i,(x,y) in enumerate(((148,692),(186,696),(226,692),(266,696),(168,662),(207,660),(246,664),(188,632),(228,634))): a.D(INK,x,y,21,19); a.D(C(0xa87443),x,y,17,15.4); a.D(C(0xd9a868),x,y,12.6,11.2); a.D(C(0xa87443),x,y,7,6); a.D(C(0xd9a868),x,y,3.6,3)
    a.end()

# ── окно: утро, опушка ──
def window(a):
    a.at(8,26)
    x0,y0,x1,y1=962,196,1138,400
    q=a.path((x0,y0,x1,y0,x1,y1,x0,y1),True,False); a.grad(q,(0,y0),(0,y1),[C(0x86b4cf),C(0xf3d6a2),C(0xffc27a)],[0,.62,1]); a.clip(q)
    a.glow(0xffe9a8,255,1076,322,96); a.D(C(0xfff6d2),1076,322,21,21)
    for col,base,hs,step in((0x8a9a7c,352,34,20),(0x4c6a4a,372,62,27),(0x24402f,404,92,36)):
        x=x0-8
        while x<x1+12:
            h=hs*a.R(.7,1.15); w=step*.75
            for t in range(3): a.G(C(col),x-w*(1-t*.24),base-h*.27*t,x,base-h*(.52+.24*t),x+w*(1-t*.24),base-h*.27*t)
            a.rect(C(col),x-w,base-2,x+w,y1+4); x+=step*a.R(.75,1.1)
    a.F(C(0x587236),950,392,1010,380,1080,386,1150,378,1150,410,950,410); a.end()
    for v in((x0,y0,x1,y0),(x0,y1,x1,y1),(x0,y0,x0,y1),(x1,y0,x1,y1)): a.L(INK,30,*v)
    for v in((x0,y0,x1,y0),(x0,y1,x1,y1),(x0,y0,x0,y1),(x1,y0,x1,y1)): a.L(C(0x9a673c),21,*v)
    a.L(C(0xc99258),4,x0-6,y0-6,x1+6,y0-6); a.L(C(0xc99258),4,x0-6,y0,x0-6,y1)
    for v in((1050,y0+12,1050,y1-12),(x0+12,276,x1-12,276)): a.L(INK,14,*v); a.L(C(0x9a673c),8,*v)
    a.slab(C(0xa87345),930,406,1170,430,8,5.5); a.L(C(0xd9a266),4,938,411,1162,411)           # подоконник
    # занавески с вышивкой
    for s,x in((1,940),(-1,1160)):
        q=a.O(LINEN,x,176,x+s*84,176,x+s*70,232,x+s*40,286,x+s*20,330,x+s*4,336,ink=6); a.clip(q)
        [a.L(LINEN_D,3,x+s*o,180,x+s*(o*.62),310) for o in(18,38,58)]; a.L(RED,6,x+s*90,190,x+s*76,232,x+s*46,286,x+s*24,326); a.end()
    a.L(INK,13,922,176,1178,176); a.L(C(0x7a4c2a),7,922,176,1178,176); [a.D(INK,x,176,10,10) or a.D(C(0xa87345),x,176,6.4,6.4) for x in(920,1180)]; a.c.restore()

# ── часы с кукушкой: висят между печью и Лукьяном. Который час — номер уровня, стрелки отдельно ──
DIAL=(466,230)
def leaf(a,x,y,turn,k=1): a.at(x,y,k,turn); q=a.O(C(0x6f8a3e),0,0,9,-9,22,-9,32,0,22,8,9,8,ink=4); a.L(C(0x4b6129),2.2,4,0,26,0); a.c.restore()
def clock(a):
    x,y=DIAL; wood,dark,hi=C(0x8a4f2a),C(0x5b3019),C(0xc07f48)
    a.glow(0x000000,150,x+6,y+4,92,120,add=False)
    # цепочки с шишками-гирями; маятник качает игра
    for dx,end in((-27,338),(27,366)):
        a.L(INK,5,x+dx,270,x+dx,end); [a.D(C(0xc9a24a),x+dx,t,1.9,2.6) for t in range(274,end,7)]
        q=a.O(C(0x7a5230),x+dx-8,end,x+dx+8,end,x+dx+11,end+14,x+dx+6,end+32,x+dx,end+38,x+dx-6,end+32,x+dx-11,end+14,ink=5); a.clip(q)
        [a.L(C(0x4a2e18),2.4,x+dx-13,end+t,x+dx,end+t+7,x+dx+13,end+t) for t in(4,12,20,28)]; a.L(C(0xb98352),2.4,x+dx-6,end+6,x+dx-6,end+22); a.end()
    # домик
    q=a.path((x-47,150,x+47,150,x+47,284,x-47,284),True,False); a.c.drawPath(q,a.p(INK,13)); a.c.drawPath(q,a.p(wood)); a.clip(q)
    a.rect(dark,x+33,140,x+50,280); [a.L(dark,2,x+o,150,x+o,280) for o in(-30,-12,8,24)]; a.L(hi,4,x-43,166,x-43,272); a.end()
    a.G(wood,x-50,162,x,112,x+50,162)
    a.slab(dark,x-56,279,x+56,292,5,5.5); a.L(hi,3,x-51,283,x+51,283)
    # крыша с коньком
    for s in(-1,1): a.L(INK,27,x+s*2,108,x+s*64,168)
    for s in(-1,1): a.L(C(0x6d3c20) if s>0 else C(0x9c5f34),17,x+s*2,108,x+s*64,168)
    a.L(hi,3.6,x-4,103,x-62,160); [a.L(dark,2.4,x+s*t,106+t*.97-7,x+s*t+s*-7,106+t*.97+5) for s in(-1,1) for t in(16,30,44,58)]
    # окошко кукушки; дверцы и её саму двигает игра
    q=a.O(C(0x1c0d07),x-14,178,x-14,152,x-9,141,x,137,x+9,141,x+14,152,x+14,178,ink=5)
    # листья по бокам
    leaf(a,x-44,182,152); leaf(a,x-46,262,205,.9); leaf(a,x+44,182,28); leaf(a,x+46,262,-25,.9)
    # циферблат
    a.D(INK,x,y,49,49); a.D(C(0xb8772f),x,y,45,45); a.D(C(0xf5e9cc),x,y,40.5,40.5); a.D(C(0xfff8e4),x-2,y-2,35,35)
    f=skia.Font(FONT,15); f.setEdging(skia.Font.Edging.kAntiAlias); f.setEmbolden(True)
    for n in range(1,13): t=n*math.tau/12; w=f.measureText(str(n)); a.c.drawString(str(n),x+math.sin(t)*32.5-w/2,y-math.cos(t)*32.5+5,f,a.p(C(0x2a1810)))
def pendulum(a): x=DIAL[0]; a.L(INK,8,x,298,x,330); a.L(C(0xc9a24a),3.4,x,299.5,x,330); a.D(INK,x,338,16.5,16.5); a.D(C(0xd9a93a),x,338,12.5,12.5); a.D(C(0xf6d676),x-3,335,6,5)
def doors_open(a):
    x=DIAL[0]; dark=C(0x5b3019)
    for s in(-1,1): a.O(C(0xa8683a),x+s*15,146,x+s*28,152,x+s*28,180,x+s*15,177,ink=4); a.L(dark,2,x+s*21,154,x+s*21,174)
def doors_shut(a):
    x=DIAL[0]; dark=C(0x5b3019); q=a.O(C(0xa8683a),x-14,178,x-14,152,x-9,141,x,137,x+9,141,x+14,152,x+14,178,ink=5); a.L(INK,2.6,x,140,x,177); [a.L(dark,2,x+s*7.5,152,x+s*7.5,172) for s in(-1,1)]; [a.D(C(0xe0b04a),x+s*3.4,161,1.7,1.7) for s in(-1,1)]
def cuckoo(a):
    x=DIAL[0]
    q=a.O(C(0x8797a6),x-12,150,x-6,142,x+4,142,x+11,150,x+13,164,x+8,176,x-7,176,x-12,164,ink=5); a.clip(q); a.F(C(0xe8e4d6),x-14,160,x+4,162,x+4,182,x-14,182); [a.L(C(0x5e6b78),2,x-12,t,x+3,t+1) for t in(166,171)]; a.F(C(0x5e6b78),x+5,156,x+18,160,x+14,180,x+4,174); a.end()
    a.G(INK,x-9,149,x-29,156,x-9,162); a.G(C(0xf0a63a),x-11,152,x-23,156,x-11,159); a.D(INK,x-3,151,3.4,3.6); a.D(C(0xffffff),x-4,150,1.2,1.2)
# стрелки глядят вверх, поворачивает их игра
def hand_minute(a): a.L(INK,3.6,0,5,0,-23)
def hand_hour(a):       # часовая красная: по ней виден номер уровня
    for col,w in((INK,4.6),(C(0xd2382c),0)): q=a.path((-1.9,3,-1.7,-8,-5.4,-9,0,-20,5.4,-9,1.7,-8,1.9,3),True,False); a.c.drawPath(q,a.p(col,w) if w else a.p(col))
    a.D(INK,0,0,5.6,5.6); a.D(C(0xd9a93a),0,0,3,3)
def hands(a,hour): a.at(*DIAL); hand_minute(a); a.c.restore(); a.at(*DIAL,1,hour*30); hand_hour(a); a.c.restore()

# ── вещи: часы, палка в углу, корзина на лавке ──
def basket(a): a.put(image('k'),1066,418,.98,12,3)
def things(a):
    clock(a)
    # лавка вдоль стены
    a.L(INK,30,930,566,1156,566); a.L(C(0x7d5130),21,930,566,1156,566); a.L(C(0xab7647),5,930,559,1156,559)
    for x in(966,1122): a.L(INK,30,x,584,x,700); a.L(C(0x5f3b22),20,x,584,x,700)
    a.glow(0x000000,130,1068,556,92,18,add=False)
    if not LOOSE: basket(a)
    a.glow(0x000000,110,1222,470,42,200,add=False); a.put(image('w'),1206,582,1.72,7,7,-84)

# ── стол, кувшин, кружка ──
def table(a):
    q=a.path((250,516,1000,516,1046,572,204,572),True,False); a.c.drawPath(q,a.p(INK,8)); a.c.drawPath(q,a.p(C(0x9c6a3e))); a.clip(q)
    a.F(C(0xc08a55,200),250,512,1010,512,1020,530,236,530)
    for y in(533,550): a.L(C(0x5f3b22),2.6,180,y,1060,y)
    for _ in range(26): x,y=a.R(230,980),a.R(520,562); a.L(C(0x6e4627,150),1.6,x,y,x+a.R(20,60),y+a.R(-1,1))
    a.end()
    a.L(INK,34,204,580,1046,580); a.L(C(0x7a4d2c),25,204,580,1046,580); a.L(C(0xb07a49),4.6,204,571,1046,571); a.L(C(0x4b2c18),6,204,589,1046,589)
    for x in(270,980): a.L(INK,46,x,612,x,700); a.L(C(0x5f3b22),36,x,612,x,700); a.L(C(0x85562f),7,x-10,612,x-10,700)
    a.L(INK,26,290,618,960,618); a.L(C(0x4b2c18),18,290,618,960,618)

def jug(a,x,y):
    a.glow(0x000000,150,x+4,y,62,13,add=False)
    a.L(INK,17,x+36,y-116,x+70,y-108,x+70,y-66,x+42,y-52); a.L(C(0x9c4f2b),9,x+36,y-116,x+70,y-108,x+70,y-66,x+42,y-52)
    q=a.O(C(0xb5613a),x-27,y-140,x+27,y-140,x+25,y-112,x+46,y-82,x+50,y-48,x+34,y-8,x+24,y,x-24,y,x-34,y-8,x-50,y-48,x-46,y-82,x-25,y-112,ink=8); a.clip(q)
    a.F(C(0x7d3a20),x+24,y-150,x+60,y-90,x+60,y+10,x+14,y+6,x+30,y-50); a.L(C(0xe79a6c),7,x-31,y-78,x-35,y-52,x-29,y-28)
    a.L(LINEN,4.4,x-60,y-74,x-20,y-68,x+20,y-68,x+60,y-74); a.L(LINEN,4.4,x-60,y-40,x-20,y-34,x+20,y-34,x+60,y-40)
    a.L(LINEN,3.4,*[c for i in range(13) for c in(x-54+i*9,y-(59 if i%2 else 48)+3)]); a.end()
    a.O(C(0xb5613a),x-32,y-146,x+30,y-146,x+34,y-139,x+30,y-131,x-32,y-131,x-40,y-141,ink=7); a.D(C(0x3a180c),x-2,y-141,25,3.6); a.L(C(0xe79a6c),3,x-28,y-134,x+4,y-133)

def mug(a,x,y):
    a.glow(0x000000,140,x,y,44,10,add=False)
    a.L(INK,15,x+26,y-50,x+50,y-46,x+50,y-20,x+26,y-15); a.L(C(0x8a5c34),7.6,x+26,y-50,x+50,y-46,x+50,y-20,x+26,y-15)
    q=a.O(C(0xa8703f),x-28,y-64,x+28,y-64,x+31,y-4,x+26,y,x-26,y,x-31,y-4,ink=7); a.clip(q)
    [a.L(C(0x6b4323),2.4,x+o,y-64,x+o*1.1,y) for o in(-16,-3,10,21)]; a.rect(C(0x5a5a62),x-40,y-53,x+40,y-46); a.rect(C(0x5a5a62),x-40,y-16,x+40,y-9); a.L(C(0xd9a266),4,x-22,y-42,x-23,y-20); a.end()
    a.O(C(0xf6ead0),x-29,y-64,x-20,y-75,x-7,y-72,x+5,y-79,x+18,y-73,x+29,y-66,x+20,y-58,x-20,y-58,ink=6); a.D(C(0xffffff),x-6,y-69,6,2.6)

# ── Лукьян по пояс. Начало координат — переносица ──
def body(a):
    q=a.O(LINEN,-40,92,40,92,96,112,142,146,150,262,-150,262,-142,146,-96,112,ink=9); a.clip(q)
    a.F(LINEN_D,-160,120,-108,132,-98,270,-160,270); [a.L(LINEN_D,4,*v) for v in((-78,150,-66,196,-72,240),(84,152,74,200,82,244),(-30,206,-22,250),(50,214,44,252))]
    a.L(RED,22,38,96,42,214); [a.D(LINEN_L,41,y,4,4) for y in(150,172,194)]; [a.L(RED_D,2.4,31,y,52,y) for y in(161,183,205)]; a.end()

def arm(a,shoulder,elbow,wrist,hand):
    v=(*shoulder,*elbow); a.L(INK,69,*v); a.L(INK,63,*elbow,*wrist); a.L(LINEN,60,*v); a.L(LINEN,54,*elbow,*wrist)
    sx=1 if elbow[0]>0 else -1; a.L(LINEN_D,6,shoulder[0]-sx*4,shoulder[1]+34,elbow[0]-sx*16,elbow[1]-20); a.L(LINEN_D,5,elbow[0]-sx*10,elbow[1]-4,elbow[0]-sx*34,elbow[1]+8)
    dx,dy=wrist[0]-elbow[0],wrist[1]-elbow[1]; n=math.hypot(dx,dy); a.at(*wrist,1,math.degrees(math.atan2(dy,dx)))
    hand(a); q=a.O(LINEN,-26,-30,6,-32,9,0,6,32,-26,30,ink=8); a.F(LINEN,-40,-26,-18,-26,-18,26,-40,26); a.clip(q); a.L(RED,11,-1,-36,-1,36); a.L(RED,3,-14,-36,-14,36)
    [a.G(LINEN_L,-1,y-4.6,3.4,y,-1,y+4.6,-5.4,y) for y in(-20,-7,7,20)]; a.end(); a.c.restore()

def palm(a):            # ладонь лежит на столе
    a.O(SKIN,0,-19,26,-23,44,-17,62,-12,70,-3,68,8,58,15,40,19,16,20,0,16,ink=7.5)
    [a.L(SKIN_D,2.8,*v) for v in((44,-8,64,-3),(42,2,66,5),(40,10,58,12))]; a.O(SKIN,14,-20,24,-34,38,-36,44,-29,36,-20,28,-10,ink=5.5); a.F(SKIN,12,-18,30,-21,32,-6,14,-4)
def grip(a):            # держит кружку: пальцы поверх
    a.O(SKIN,0,-18,22,-24,40,-20,46,-2,40,20,18,24,0,18,ink=7.5)
    for y in(-17,-5,7,18): a.O(SKIN,24,y-6,50,y-7,57,y,50,y+6,24,y+6,ink=5)
    a.F(SKIN,6,-14,30,-19,34,0,30,18,6,15)

def strands(a,col,w,*vs): [a.L(col,w,*v) for v in vs]
def head(a):
    # волосы сзади, как у игрового Лукьяна, но залысины и «мысок» надо лбом
    q=a.O(HAIR,-64,-96,-84,-60,-92,-10,-94,40,-86,78,-60,92,60,90,82,76,88,38,86,-10,80,-60,62,-96,ink=9); a.clip(q)
    a.F(HAIR_D,-100,-20,-84,10,-76,60,-60,100,-110,100); a.F(HAIR_D,100,0,80,30,72,100,110,100); strands(a,HAIR_D,3,(-82,-50,-86,10,-80,70),(-74,-20,-76,30,-70,80),(80,-40,82,20,76,70)); strands(a,HAIR_L,3,(-88,-34,-90,14),(76,-56,80,-10)); a.end()
    for s,x,w in((-1,-78,1),(1,78,.8)):                                                        # уши
        a.O(SKIN,x-s*8*w,-20,x+s*8*w,-24,x+s*15*w,-8,x+s*10*w,12,x,24,x-s*8*w,18,ink=7); a.L(SKIN_D,3,x+s*7*w,-12,x+s*3*w,-2,x+s*6*w,8)
    q=a.O(SKIN,-74,20,-77,-30,-70,-76,-46,-108,2,-120,46,-108,70,-76,77,-30,74,20,62,70,0,90,-62,70,ink=8); a.clip(q)
    a.F(C(0xb5785a,120),-90,-90,-64,-70,-62,-10,-58,60,-90,70); a.F(C(0xffd9b4,150),14,-92,50,-86,62,-56,44,-52,20,-62)
    a.D(C(0xd9705a,95),-46,24,23,15); a.D(C(0xd9705a,95),56,24,20,15); [a.L(C(0xb5785a,190),2.8,*v) for v in((-34,-66,-8,-70,14,-68),(30,-69,46,-67),(-26,-54,0,-57,32,-56))]; a.end()
    q=a.O(HAIR,-76,-38,-83,-74,-68,-108,-38,-130,4,-138,44,-130,70,-108,82,-74,76,-38,69,-58,58,-88,40,-102,26,-98,14,-78,7,-70,0,-78,-12,-98,-30,-103,-54,-88,-68,-58,ink=8); a.clip(q)
    a.F(HAIR_D,-90,-30,-86,-80,-66,-116,-60,-98,-74,-66,-72,-30); strands(a,HAIR_D,3,(-40,-122,-32,-108),(-18,-130,-12,-106),(4,-132,5,-90),(24,-129,20,-104),(46,-122,40,-108),(64,-104,60,-92),(74,-80,70,-62)); strands(a,HAIR_L,3.4,(-28,-126,-22,-112),(12,-132,12,-100),(35,-126,31,-110),(-56,-110,-48,-100)); a.end()
    [a.L(SKIN_D,3,x+s*(w+6),y,x+s*(w+16),y+d) for x,w,s in EYES for y,d in((-15,-6),(-8,0),(-1,5))]
    # борода
    q=a.O(HAIR,-79,8,-68,18,-54,40,-30,50,6,46,40,50,62,40,72,18,79,8,82,50,72,92,52,126,30,146,8,154,-14,146,-38,128,-62,94,-80,50,ink=9); a.clip(q)
    a.F(HAIR_D,-90,0,-66,34,-52,84,-22,130,4,160,-60,160,-90,80)
    strands(a,HAIR_D,3.4,(-40,66,-34,96,-18,124),(-14,82,-10,112,0,136),(12,84,14,112,12,138),(36,76,34,104,24,128),(58,60,54,88,44,110),(-62,46,-54,72,-44,92))
    strands(a,HAIR_L,3.6,(-26,74,-20,100,-10,118),(24,82,24,106,19,124),(48,68,46,90,38,108),(68,42,66,66),(0,94,3,118)); a.end()

# глаза с прищуром: белок, зрачок и веко отдельно, чтобы мог глядеть по сторонам и моргать
EYES=((-31,18,-1),(40,16.5,1))
def whites(a): [a.O(C(0xfffdf6),x-w,-9,x-w*.55,-17,x,-19,x+w*.55,-17,x+w,-9,x+w*.5,-6,x,-5,x-w*.5,-6,ink=0.1) for x,w,s in EYES]
def pupil(a,i): x=EYES[i][0]; a.D(C(0x5a3a1e),x+4.5,-13,8.8,9); a.D(INK,x+5,-13,5.2,5.8); a.D(C(0xffffff),x+8.4,-15.6,2.7,2.7)
def rims(a):
    for x,w,s in EYES:
        a.c.drawPath(a.path((x-w,-9,x-w*.55,-17,x,-19,x+w*.55,-17,x+w,-9,x+w*.5,-6,x,-5,x-w*.5,-6),True),a.p(INK,2.2))
        a.F(C(0xd29c74),x-w,-12,x-w*.6,-23,x,-26,x+w*.6,-23,x+w,-12,x+w*.5,-18,x,-20,x-w*.5,-18); a.L(INK,5,x-w-1,-8,x-w*.55,-17.5,x,-20,x+w*.55,-17.5,x+w+1,-8)
        a.L(INK,2.4,x-w,-8,x-w*.5,-4.6,x,-3.8,x+w*.5,-4.6,x+w,-8)
        a.L(SKIN_D,2.6,x-w*.9,-17,x-w*.4,-25,x,-27,x+w*.5,-25,x+w*.9,-17); a.L(SKIN_D,3.2,x-w*.8,1,x-w*.2,5,x+w*.4,5,x+w*.85,0)
def blink(a):           # закрытые глаза, дужками вниз
    for x,w,s in EYES: a.F(C(0xd9a47c),x-w-2,-9,x-w*.6,-23,x,-26,x+w*.6,-23,x+w+2,-9,x+w*.5,-1,x,0,x-w*.5,-1); a.L(INK,5,x-w-1,-11,x-w*.5,-5.4,x,-4,x+w*.5,-5.4,x+w+1,-11); a.L(SKIN_D,2.6,x-w*.7,-20,x,-24,x+w*.7,-20)
def brow(a,i):
    a.O(HAIR_D,*((-58,-34,-46,-46,-26,-47,-9,-38,-11,-31,-28,-37,-46,-36),(20,-38,34,-48,52,-47,64,-36,60,-31,48,-38,32,-37))[i],ink=4.5)
    strands(a,HAIR,2.6,*(((-46,-40,-38,-43),(-30,-42,-20,-41)),((32,-42,40,-44),(48,-43,56,-39)))[i])
def smile(a):           # улыбка про себя
    q=a.O(C(0x6a231c),-31,53,-14,60,9,63,31,59,49,50,44,63,28,72,9,75,-10,73,-25,65,ink=5); a.clip(q); a.F(C(0xd57a66),-30,66,9,68,48,62,44,84,-30,84); a.end()
    a.L(HAIR_D,3.4,-6,84,10,87,25,83)
def grin(a):            # решился: улыбка во весь рот
    q=a.O(C(0x5a1c18),-34,50,-12,56,9,58,32,55,53,46,48,64,32,79,10,85,-12,80,-28,67,ink=5); a.clip(q); a.D(C(0xd9705a),12,84,21,10); a.F(LINEN_L,-34,46,54,42,44,59,10,66,-22,62); a.end()
    a.L(HAIR_D,3.4,-6,94,10,97,25,93)
def moustache(a):
    q=a.O(HAIR_L,8,34,24,29,44,36,58,43,72,36,71,50,56,62,36,61,18,54,8,48,-4,54,-22,62,-42,62,-58,50,-58,36,-45,43,-28,36,-10,29,ink=6); a.clip(q)
    strands(a,HAIR,3,(-2,40,-20,48,-40,54),(-6,47,-22,56),(18,40,36,48,54,54),(20,47,36,55)); strands(a,C(0xe6ad6c),2.6,(-8,35,-26,42),(24,35,40,41)); a.end()
def nose(a):
    q=a.O(NOSE,-1,-14,16,-14,24,4,37,14,38,28,28,37,8,40,-12,37,-22,28,-20,14,-8,4,ink=7); a.F(SKIN,-1,-26,17,-26,18,-8,8,-4,-2,-8); a.clip(q)
    a.F(C(0xb5684c,150),-26,14,-12,16,-4,34,10,44,-26,44); a.D(C(0xf7c9aa),17,14,8,6); a.end(); a.L(INK,3.4,-14,32,-7,29,-2,33); a.L(INK,3.4,20,33,26,29,31,31)
def face(a): head(a); whites(a); pupil(a,0); pupil(a,1); rims(a); brow(a,0); brow(a,1); smile(a); moustache(a); nose(a)

# рука, которой вытирает нос. Звенья лежат вправо от сустава, рукав тянет игра: плечо 93, предплечье 170
def wipe_upper(a): a.L(INK,69,0,0,93,0); a.L(LINEN,60,0,0,93,0); a.L(LINEN_D,6,10,20,40,23,74,17)
def wipe_elbow(a): a.D(LINEN,0,0,30,30)
def wipe_joint(a): a.D(INK,0,0,34.5,34.5)      # обводка локтя, лежит под рукавом
def wipe_fore(a):
    a.L(INK,63,0,0,140,0); a.L(LINEN,54,0,0,140,0); [a.L(LINEN_D,5,*v) for v in((20,16,60,20,110,17),(34,-6,58,2),(84,-14,104,-4))]
    a.at(150,0); q=a.O(LINEN,-26,-30,16,-32,20,0,16,32,-26,30,ink=8); a.F(LINEN,-46,-26,-18,-26,-18,26,-46,26); a.clip(q); a.L(RED,11,9,-36,9,36); a.L(RED,3,-5,-36,-5,36)
    [a.G(LINEN_L,9,y-4.6,13.4,y,9,y+4.6,4.6,y) for y in(-20,-7,7,20)]; a.end(); a.c.restore()
def wipe_hand(a):       # кисть расслаблена, пальцы поджаты — как на фото
    a.O(SKIN,-8,-17,14,-21,38,-20,52,-10,54,6,44,17,20,20,-8,17,ink=7.5)
    for x,y,k in((50,-9,0),(53,1,6),(50,11,10),(43,19,14)): a.O(SKIN,x-18,y-6,x-2,y-7,x+6,y-1,x+3,y+6,x-10,y+7,x-20,y+4,ink=4.6)
    a.F(SKIN,-6,-13,16,-16,34,-14,36,2,24,14,-6,13); a.O(SKIN,4,10,18,8,32,14,36,22,26,26,10,22,ink=5)

# ── облачко с мыслью ──
def cloud(a,x,y,w,h,lines=(),tail=()):
    n=15; pts=[(x+math.cos(t)*w*.46,y+math.sin(t)*h*.42) for t in(i*math.tau/n for i in range(n))]; r=[h*(.20+.05*((i*7)%3)) for i in range(n)]
    cream=C(0xfff8e6)
    for add,col in((5.5,INK),(0,cream)):
        [a.D(col,px,py,q*1.25+add,q+add) for (px,py),q in zip(pts,r)]; a.D(col,x,y,w*.5+add,h*.46+add); [a.D(col,tx,ty,q*1.15+add*.85,q+add*.85) for tx,ty,q in tail]
    f=skia.Font(FONT,28); f.setEdging(skia.Font.Edging.kAntiAlias)
    for i,t in enumerate(lines): a.c.drawString(t,x-f.measureText(t)/2,y+9+(i-(len(lines)-1)/2)*34,f,a.p(C(0x3a2413)))

def light(a):           # утро из окна, отсветы печи, темнота по углам
    q=a.path((960,210,1140,210,860,720,330,720),True,False)
    a.c.drawPath(q,skia.Paint(AntiAlias=True,BlendMode=skia.BlendMode.kScreen,MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,16),Shader=skia.GradientShader.MakeLinear([(1050,260),(600,690)],[C(0xffd098,120),C(0xffb870,0)])))
    a.glow(0xff8a30,80,214,420,330,260); a.glow(0xffc070,38,1050,300,250)
    a.c.drawRect(skia.Rect.MakeLTRB(-700,-80,1980,800),skia.Paint(Shader=skia.GradientShader.MakeRadial((640,360),800,[C(0x120805,0),C(0x120805,30),C(0x120805,190)],[0,.55,1])))

def still():
    a=Art(7); walls(a); beamtop(a); window(a); stove(a); things(a); pendulum(a); doors_open(a); cuckoo(a); hands(a,1)
    x,y=634,292; a.glow(0x000000,120,x-10,y+70,215,230,add=False)
    a.at(x,y); body(a); face(a); a.c.restore()
    table(a); a.glow(0x000000,110,x,540,230,20,add=False)
    jug(a,884,548); a.at(686,552); a.c.scale(-1,1); mug(a,0,0); a.c.restore()
    a.at(x,y); arm(a,(-116,152),(-172,226),(-88,240),palm); arm(a,(116,152),(174,226),(106,232),grip); a.c.restore()
    light(a)
    for _ in range(46): t=a.R(0,1); x=1050-t*420+a.R(-90,90)*(1+t*.6); a.D(C(0xffeebc,int(a.R(50,170))),x,300+t*250+a.R(-60,60),*[a.R(1,2.2)]*2)
    cloud(a,890,172,316,100,('А не сходить ли мне','по грибы? В лес...'),((748,224,10),(731,243,6)))
    for y0 in(0,H-BAR): a.rect(C(0),0,y0,W,y0+BAR)
    a.s.makeImageSnapshot().save(os.path.join(HERE,'izba_design.png'),skia.kPNG)

# ── части для игры ──
SPOTS={}
def part(name,draw,at=None,lit=True,seed=7,frame=(0,0,W,H)):      # at — сдвиг рисунка, без него координаты кадра
    a=Art(seed,frame); a.at(*(at or (0,0))); draw(a); a.c.restore(); im=a.s.makeImageSnapshot()
    if lit:             # тот же свет, что в комнате, но только в пределах самой части
        b=Art(seed,frame); b.rect(C(0x1c100a),*frame); b.c.save(); b.c.resetMatrix(); b.c.drawImage(im,0,0); b.c.restore(); light(b)
        b.c.resetMatrix(); q=skia.Paint(BlendMode=skia.BlendMode.kDstIn); b.c.drawImage(im,0,0,skia.SamplingOptions(),q); im=b.s.makeImageSnapshot()
    al=im.toarray()[:,:,3]; ys,xs=al.any(1).nonzero()[0],al.any(0).nonzero()[0]; x0,y0,x1,y1=max(0,int(xs[0])-2)//2*2,max(0,int(ys[0])-2)//2*2,int(xs[-1])+3,int(ys[-1])+3
    im.makeSubset(skia.IRect.MakeLTRB(x0,y0,min(x1,im.width()),min(y1,im.height()))).save(os.path.join(OUT,name+'.png'),skia.kPNG); SPOTS[name]=(x0//2+frame[0],y0//2+frame[1])

def room():             # всё неподвижное, шире и выше кадра: для экранов от 4:3 до 32:9. В полтора раза крупнее, а не вдвое: иначе не влезет в 4096
    a=Art(7,(-660,-60,1940,780),1.5); walls(a,True); beamtop(a); floor(a); window(a); stove(a,False); things(a); a.glow(0x000000,120,624,362,215,230,add=False); light(a)
    a.s.makeImageSnapshot().save(os.path.join(OUT,'room.png'),skia.kPNG)

def parts():
    # самого Лукьяна, руки и кружку рисует izba_alive.py parts, здесь — только комната
    room(); me=(634,292)
    for i,(col,k) in enumerate(FLAME): part('flame_%d'%i,lambda a: tongue(a,196,112,26,col,k))
    for n,f in(('pendulum',pendulum),('doors_open',doors_open),('doors_shut',doors_shut),('cuckoo',cuckoo)): part(n,f)
    part('hand_minute',hand_minute,DIAL); part('hand_hour',hand_hour,DIAL)
    part('table',lambda a: (table(a),a.glow(0x000000,110,634,540,230,20,add=False),jug(a,884,548)))
    part('cloud',lambda a: cloud(a,890,172,316,100),lit=False); part('bubble',lambda a: cloud(a,400,300,0,0,(),((400,300,10),)),lit=False)
    print('const SPOTS := {'+', '.join('"%s": Vector2(%d, %d)'%(n,*v) for n,v in SPOTS.items())+'}')

if __name__=='__main__': still(); parts()
