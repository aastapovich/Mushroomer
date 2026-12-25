# Дом Лукьяна: слои для сценки в игре (UI/Story/home_scene.gd). Рисует то же, что home_design.py, но по частям.
# Запуск:  python3 tools/home/home_generator.py [что рисовать, например rooster]  → Assets/Story/Home/*.png
# В конце печатает SPOTS (левый верхний угол и во сколько раз картинка крупнее) и деревья: их вписать в home_scene.gd.
import os, sys
ONLY=sys.argv[1:]; sys.argv=sys.argv[:1]; __file__=os.path.abspath(__file__)
SRC=os.path.join(os.path.dirname(__file__),'home_design.py'); __file__=SRC
exec(open(SRC,encoding='utf-8').read().split('# ── кадр целиком ──')[0])
OUT=os.path.join(ROOT,'Assets','Story','Home'); os.makedirs(OUT,exist_ok=True)
LEFT,RIGHT,WHOLE=-2600,2100,True; SPANS=[(-2600,-1500,100),(-1500,1580,0),(1580,2100,200)]
SPOTS={}
def layer(name,x,y,w,h,k,draw,trim=True,seed=7):
    if ONLY and not any(name.startswith(o) for o in ONLY): return
    a=Art(seed,w,h,-x,-y,k); draw(a); im=a.s.makeImageSnapshot()
    if trim:
        al=im.toarray()[:,:,3]; ys=(al>2).any(1).nonzero()[0]; xs=(al>2).any(0).nonzero()[0]; t=max(0,int(ys[0])-2),max(0,int(xs[0])-2)
        im=im.makeSubset(skia.IRect.MakeLTRB(t[1],t[0],min(im.width(),int(xs[-1])+3),min(im.height(),int(ys[-1])+3))); x+=t[1]/k; y+=t[0]/k
    im.save(os.path.join(OUT,name+'.png'),skia.kPNG); SPOTS[name]=(round(x,1),round(y,1),k); print(name,im.width(),im.height(),os.path.getsize(os.path.join(OUT,name+'.png'))//1024,'КБ')
# небо, солнце, облако
def heaven(a): a.c.drawPaint(skia.Paint(Dither=True,Shader=skia.GradientShader.MakeLinear([(0,-170),(0,H+20)],[C(c) for c in (0x2c4460,0x35506e,0x6f7f94,0xc79a94,0xf0b283,0xf8d196,0xf8d196)],[(170+v)/910 for v in (-170,0,158,274,360,418,740)])))
layer('sky',0,-170,8,910,1,heaven,False)
def sunny(a):
    a.glow(0xffe2a0,200,1010,392,360); a.dot(0xfff2cc,1010,388,38)
    for i in range(9):
        g=math.radians(-168+i*19); q=skia.Path(); q.moveTo(1010,388); [q.lineTo(1010+900*math.cos(g+d),388+900*math.sin(g+d)) for d in (-.045,.045)]; q.close()
        a.c.drawPath(q,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((1010,388),620,[C(0xffe8b4,46),C(0xffe8b4,0)]),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,7)))
layer('sun',370,-260,1280,1020,.75,sunny)
layer('cloud',-140,-50,280,110,1.5,lambda a: puffs(a,0,((0,0,1.),)))
# пригорки: чем дальше, тем меньше нужно ширины
for i,(x0,w,k) in enumerate(((-900,2880,1.2),(-1140,3110,1.2),(-1500,3470,1.15))): layer('hill_%d'%i,x0,320,w,(230,270,310)[i],k,lambda a: (HILLS[i](a,0),mist(a,*MISTS[i],x0,x0+w)),False)
# поляна с тропинкой — два куска
for i in (0,1): layer('meadow_%d'%i,LEFT+i*2350,535,2350,275,1.5,lambda a: (meadow(a,0,LEFT,RIGHT),path(a)),False)
# трава у комля сосны: шире ствола и ниже его среза, чтобы дерево не стояло как спиленное. Срез — на высоте 0
def tuft(a):
    a.c.drawOval(skia.Rect.MakeLTRB(-66,-9,66,9),skia.Paint(AntiAlias=True,Color=C(0x2f4a28,235),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,3.5)))
    for g,y in sorted(((a.R(-78,78),a.R(-5,10)) for _ in range(210)),key=lambda v: v[1]):
        far=abs(g)/78; y=y*(1-far*.75)+far*2; h=a.R(11,27)*(1-far*.45)*(1 if y<4 else .7); lean=a.R(-7,7)+g*.05; w=a.R(1.5,2.7)
        q=skia.Path(); q.moveTo(g-w,y); q.quadTo(g-w*.4+lean*.2,y-h*.6,g+lean,y-h); q.quadTo(g+w*.9+lean*.3,y-h*.5,g+w,y); q.close()
        a.c.drawPath(q,skia.Paint(AntiAlias=True,Color=C(a.r.choice((0x40602f,0x3a5a2b,0x56783a,0x56783a,0x6d8a44,0x7d9a4c)))))
for i in range(3): layer('tuft_%d'%i,-100,-50,200,80,1.5,tuft,seed=i+1)
# грибы отдельно: они стоят перед травой у сосен, только ножка чуть утонула
def mushroom(a,color):
    a.shroom(0,0,17,color,True)
    for g in (-12,-9,-6.5,-3.5,-1,2,4.5,7,10,13): a.line(a.r.choice((0x40602f,0x56783a,0x6d8a44)),1.7,g,4+a.R(-1,2),g+a.R(-3,3),-a.R(2,8),t=0)
for i,color in enumerate((0xb8322a,0xa5662e)): layer('shroom_%d'%i,-40,-50,80,70,3,lambda a: mushroom(a,color),seed=i+4)
# стволы у самой камеры размыты: им хватит малого размера
for i in range(4): layer('near_%d'%i,-260,-1060,520,1100,.5,lambda a: pine(a,i,0,0,1020,215,2.2))
# двор
layer('house_0',-230,-260,420,290,2,lambda a: (a.c.translate(0,-GY),hut(a,0))); layer('house_1',-250,-330,460,360,2,lambda a: (a.c.translate(0,-GY),hut2(a,0))); layer('house_2',-270,-400,540,430,2,lambda a: (a.c.translate(0,-GY),hut3(a,0)))
layer('hay',-100,-130,190,150,2,lambda a: hay(a,0,0)); layer('sunflowers',-40,-120,120,140,2,lambda a: sunflowers(a,0,0))
layer('well_0',-110,-170,220,200,2,lambda a: well(a,0,0)); layer('well_1',-110,-170,220,200,2,lambda a: well2(a,0,0)); layer('well_2',-110,-190,230,220,2,lambda a: well3(a,0,0))
for kind in (0,1,2):
    for part in range(5): layer('fence_%d_%d'%(kind,part),200,480,1080,250,1.5,lambda a: fence(a,part,kind,kind,0))
# петушок: стоит, кукарекает, летит (два взмаха)
def bird(a,pose):
    fly=pose>1; a.c.save(); a.c.scale(1.1,1.1); a.c.rotate(-14 if fly else 0)
    for d,c in((-2,0x1f4a44),(3,0x2c6a58),(8,0x173a3a),(12,0x3a7c5c)): v=(-13,-24,-26-d*.4,-44+d,-39+d*.3,-36+d*1.7,-42+d*.6,-19+d*1.5); a.line(INK,8.4,*v); a.line(c,5.2,*v)
    for s in(-3,4):
        if fly: a.line(INK,4,s,-12,s-7,-3); a.line(0xe0a030,2.2,s,-12,s-7,-3); a.line(0xe0a030,2,s-7,-3,s-13,-1)
        else: a.line(INK,4,s,-10,s+1,0); a.line(0xe0a030,2.2,s,-10,s+1,0); a.line(0xe0a030,2.2,s-4,0,s+6,0)
    if fly:   # дальнее крыло
        up=1 if pose==2 else -1; a.poly(0x4a1c14,2,-28,14,-28-30*up,26,-30-36*up,20,-26-14*up,12,-22,ink=2,t=.16)
    a.poly(0xa8421f,-17,-28,-8,-31,4,-30,12,-46,20,-52,24,-42,20,-24,12,-12,-3,-9,-14,-16,ink=2.2,t=.16)
    a.poly(0xe89a34,10,-48,20,-53,24,-42,21,-26,12,-22,8,-32,ink=1.4,t=.16); [a.line(0xf8c860,1.5,14+i*2.5,-46,11+i*3,-27) for i in range(4)]
    if fly: a.poly(0x6d2a1c,-10,-26,-18,-26-34*up,-4,-28-42*up,4,-26-30*up,8,-24,2,-17,ink=2,t=.16); [a.line(0xc9682c,1.6,-6+i*4,-25,-12+i*6,-26-(28-i*3)*up) for i in range(3)]
    else: a.poly(0x6d2a1c,-12,-26,4,-26,2,-15,-10,-14,ink=1.4,t=.18); a.line(0xc9682c,1.6,-9,-21,1,-20)
    a.dot(0xe89a34,21,-54,7,ink=2)
    if pose==0: a.poly(0xf4d060,26,-58,37,-53,26,-51,ink=1.5)
    else: a.poly(0xf4d060,25,-59,37,-65,29,-55,ink=1.5); a.poly(0xe0a830,26,-54,36,-55,27,-50,ink=1.5)
    a.poly(0xd23428,14,-59,12,-68,17,-64,19,-71,22,-64,27,-68,25,-59,ink=1.7,t=.1); a.poly(0xd23428,22,-49,27,-48,26,-41,22,-42,ink=1.4,t=.16); a.dot(0x1a120c,22,-56,1.7); a.dot(0xffffff,22.6,-56.6,.6); a.c.restore()
for i in range(4): layer('rooster_%d'%i,-70,-100,140,130,2,lambda a: bird(a,i))
# курочки: туловище, голова (вертится вокруг HEN_NECK) и ножка (вокруг HEN_LEG)
for i in (0,1): layer('hen_%d_body'%i,-40,-60,70,60,2,lambda a: hen_body(a,i)); layer('hen_%d_head'%i,-10,-70,60,60,2,lambda a: hen_head(a,i))
layer('hen_leg',-10,-20,24,26,2,hen_leg)
# пыль: белый круг красит игра, завиток, щепки, доска, звёздочка, перо
layer('puff',-32,-32,64,64,2,lambda a: a.dot(0xffffff,0,0,30),False); layer('puff_soft',-32,-32,64,64,1.5,lambda a: a.c.drawCircle(0,0,18,skia.Paint(AntiAlias=True,Color=C(0xffffff),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,5.5))),False)
def curl(a): q=skia.Path(); q.addArc(skia.Rect.MakeLTRB(-18,-18,18,18),205,125); a.c.drawPath(q,a.p(0x8f785e,2.2,190))
layer('curl',-32,-32,64,64,2,curl,False)
layer('plank',-26,-10,52,20,2,lambda a: a.beam(8,-17,0,17,0,wood=LOG,nails=True),False); layer('splinter',-20,-8,40,16,2,lambda a: a.beam(4.6,-13,0,13,0,wood=OLD),False)
layer('star',-16,-16,32,32,2,lambda a: a.poly(0xffd860,*[v for q in range(10) for v in(math.cos(q*.628)*(13 if q%2==0 else 5.5),math.sin(q*.628)*(13 if q%2==0 else 5.5))],ink=1.6),False)
layer('feather',-8,-12,16,24,3,lambda a: a.poly(0xffffff,0,-9,4,-2,1,9,-4,-1,ink=1.4,t=.16),False)
# гусь сбоку, летит вправо: крыло вверху, на полпути, вровень и внизу
def goose(a,up):
    body,far,tip=0x474a5c,0x6b6c7c,0x34374a
    wing=lambda c,dx,k: a.poly(c,6+dx,-1,2+dx,-12*up*k-1,-7+dx,-24*up*k,-15+dx,-29*up*k+2,-12+dx,-17*up*k+1,-9+dx,-6*up*k+1,-7+dx,1,t=.12)
    wing(far,4,.9)
    a.poly(body,-19,-2,-12,-3,-4,-5,5,-4.4,11,-2.6,17,-3.4,22,-4.6,25,-5,28,-4.2,31.5,-2.6,27.5,-2,24,-2,18,-.4,12,1.6,5,4,-4,4,-12,1,t=.15)
    a.poly(0xd9c3ae,-13,1.2,-4,1.8,5,2,10,1.4,4,4,-4,4,t=.16)
    wing(tip,0,1.)
for i,up in enumerate((1.,.45,-.12,-.7)): layer('goose_%d'%i,-40,-40,80,80,3,lambda a: goose(a,up),False)
# лес: сосны ставит сама игра
r=random.Random(21); T=[]
x=-1480
while x<240: T.append((r.uniform(574,606),x,r.randrange(4),r.uniform(430,640))); x+=r.uniform(34,64) if x<-250 else r.uniform(62,130)
x=-1520
while x>-2560: T.append((r.uniform(574,606),x,r.randrange(4),r.uniform(430,640))); x-=r.uniform(34,64)
x=1520
while x<2060: T.append((r.uniform(570,592),x,r.randrange(4),r.uniform(400,600))); x+=r.uniform(70,170)
print('const SPOTS := {'); [print('\t"%s": [%g, %g, %g],'%(n,*v)) for n,v in SPOTS.items()]; print('}')
if not ONLY: print('const TREES := ['+', '.join('[%d, %d, %d, %d]'%(x,y,i+1,h) for y,x,i,h in sorted(T))+']')
