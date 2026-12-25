# Дом Лукьяна: эскиз первой ступени на общем фоне. Один неподвижный кадр, в игру не входит.
# Фон у всех шести домов один: лес на пригорках. Меняются дом и изгородь.
# Сценка: рассвет, Лукьян выходит из леса по тропинке, монеты из корзины летят в крышу, дом в клубах пыли становится лучше.
# Запуск:  python3 tools/home/home_design.py [герой.png [3]]  (3 — только третий дом, home_design_3.png)  → home_design.png и home_design_2.png (дома), home_story.png и home_story_2.png (раскадровка)
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.join(HERE,'..','..')
__file__=os.path.join(ROOT,'tools','shop','shop_levels.py')      # кисти лавки: бревно, доска, мох, гриб
exec(open(__file__,encoding='utf-8').read().split('# Вывеска на каждом языке')[0])
W,H,GY=1280,720,600                                              # кадр игры и земля под домом
LEFT,RIGHT=-1500,W+300; SPANS=[(LEFT,RIGHT,0)]; WHOLE=False      # сколько мира рисовать; WHOLE — весь сразу, для слоёв игры (home_generator.py)
SM=skia.SamplingOptions(skia.CubicResampler.Mitchell())
HAY=[0x7d6a38,0x9a8348,0x4a3d22,0x64542a,0xb09a5a]
def fill(a,q,*stops,y0=0,y1=H):   # заливка сверху вниз
    a.c.drawPath(q,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([(0,y0),(0,y1)],[C(c) for _,c in stops],[k for k,_ in stops])))
def tint(a,im,x,y,h,col,flip=False,alpha=255):   # силуэт ели, низ в точке x,y
    k=h/im.height(); w=im.width()*k; a.c.save(); a.c.translate(x,y)
    if flip: a.c.scale(-1,1)
    a.c.drawImageRect(im,skia.Rect.MakeXYWH(-w/2,-h,w,h),SM,skia.Paint(ColorFilter=skia.ColorFilters.Blend(C(col,alpha),skia.BlendMode.kSrcIn))); a.c.restore()

# ── фон: рассвет, лесной массив, пригорки, поляна. cam — куда уехала камера: дальнее едет медленнее ──
DY=74; BAR=86; X=720                                             # кадр поднят: снизу и сверху полосы сценки
PINES=[skia.Image.open(os.path.join(ROOT,'Assets','World','Props','Чаща',f'pine{i}.png')) for i in (4,5,6,7)]     # силуэты автора
TRUNKS=[skia.Image.open(os.path.join(ROOT,'Assets','World','Props','Чаща',f'сосна_{i}.png')) for i in (1,2,3,4)]  # сосны из игры
def hill(x,base,waves): return base+sum(h*math.sin(x/w+s) for h,w,s in waves)
def ridge(a,sh,base,waves,top,low,wood,size,seed,step,crest=1.,slope=0):   # пригорок: лес по гребню и рощицы на склоне
    y=lambda x: hill(x,base,waves); a.c.save(); a.c.translate(-sh,0)
    for x,end,more in SPANS:
        r=random.Random(seed+more)
        while x<end:
            d=r.uniform(.6,1.15),r.random()<.5,r.choice(PINES)
            if (crest>=1 or math.sin(x/97+seed)+.5*math.sin(x/41)<crest) and (WHOLE or -150<x-sh<W+150): tint(a,d[2],x,max(y(x+q*size) for q in (-1.,-.5,0,.5,1.))+4,size*d[0],wood,d[1])
            x+=step*r.uniform(.55,1.4)
    q=skia.Path(); q.moveTo(LEFT,H+140); [q.lineTo(x,y(x)) for x in range(LEFT,RIGHT,10)]; q.lineTo(RIGHT,H+140); q.close(); fill(a,q,(0,top),(1,low),y0=base-40,y1=base+110)
    a.line(mixc(top,0xffe6b8,.45),1.6,*[v for x in range(LEFT,RIGHT,20) for v in (x,y(x)+1)],a=150)
    for _ in range(int(slope*2*(RIGHT-LEFT)/3080)):   # рощица
        gx=r.uniform(LEFT+100,RIGHT-300); gy=y(gx)+r.uniform(16,46)
        for z in sorted(r.uniform(-9,9) for _ in range(r.randrange(3,8))):
            h=size*r.uniform(.5,.85); tx=gx+r.uniform(-46,46); tint(a,r.choice(PINES),tx,gy+z,h,mixc(wood,top,.12),r.random()<.5)
            for _ in range(int(h*1.3)): gg=tx+r.uniform(-1.05,1.05)*h; a.line(mixc(mixc(top,low,min(1,max(0,(gy+z-base+40)/150))),wood,r.uniform(0,.25)),1.8,gg,gy+z+3,gg+r.uniform(-2,2),gy+z-r.uniform(1,h*.09),t=0)
    a.c.restore()
MEADOW=((14,260,1.2),(4,60,0))
def sky(a,cam=0):
    fill(a,skia.Path().addRect(skia.Rect.MakeWH(W,H+99)),(0,0x35506e),(.22,0x6f7f94),(.38,0xc79a94),(.5,0xf0b283),(.58,0xf8d196),(1,0xf8d196))
    sun=1010-cam*.04; a.glow(0xffe2a0,200,sun,392,360); a.dot(0xfff2cc,sun,388,38)
    for i in range(9):   # лучи
        g=math.radians(-168+i*19); q=skia.Path(); q.moveTo(sun,388); [q.lineTo(sun+900*math.cos(g+d),388+900*math.sin(g+d)) for d in (-.045,.045)]; q.close()
        a.c.drawPath(q,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((sun,388),620,[C(0xffe8b4,46),C(0xffe8b4,0)]),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,7)))
CLOUDS=((190,196,1.1),(600,172,.8),(1060,214,1.2),(400,262,.65),(860,280,.6))
def puffs(a,cam=0,L=CLOUDS):   # облака подсвечены снизу
    for x,y,s in L:
        for col,dy,al in ((0x7c86a0,0,150),(0xf2b79a,7,150),(0xffe2b4,12,120)):
            q=skia.Path(); [q.addOval(skia.Rect.MakeXYWH(x-cam*.03+dx*s-w*s/2,y+oy*s+dy,w*s,h*s*(1-dy/26))) for dx,oy,w,h in ((-70,8,90,22),(-25,-8,90,40),(35,-2,100,34),(85,10,80,20))]
            a.c.drawPath(q,skia.Paint(AntiAlias=True,Color=C(col,al),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,3.5)))
def mist(a,y0,k,x0=-50,x1=W+50):   # туман в низинах
    r=random.Random(int(y0))
    for _ in range(int((x1-x0)/153)): x=r.uniform(x0,x1); a.c.drawOval(skia.Rect.MakeXYWH(x-230,y0+r.uniform(-9,9),460,r.uniform(14,26)),skia.Paint(AntiAlias=True,Color=C(0xffe6cc,k),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,13)))
HILLS=[lambda a,sh: ridge(a,sh,404,((26,210,.4),(9,83,1)),0xa09a90,0xa09a90,0x82878a,48,1,11),
    lambda a,sh: ridge(a,sh,446,((30,150,2.6),(8,61,0)),0x93a26c,0x668060,0x547064,72,2,13,.55,7),
    lambda a,sh: ridge(a,sh,506,((34,205,5.0),(7,70,2)),0x7c9a48,0x4b6c3c,0x2f5142,112,5,21,.2,5)]
SLOW=(.12,.25,.45); MISTS=((432,70),(494,60),(556,46))
def background(a,cam=0):
    sky(a,cam); puffs(a,cam)
    for i in range(7): bx,by=520+i*17-abs(i-3)*2,318+abs(i-3)*7; a.line(0x3f4256,1.8,bx-7,by-3,bx-2,by-4,bx,by,bx+2,by-4,bx+7,by-3)   # птицы
    for h,k,m in zip(HILLS,SLOW,MISTS): h(a,cam*k); mist(a,*m)
    meadow(a,cam)
def meadow(a,cam=0,x0=None,x1=None):
    x0=cam-20 if x0 is None else x0; x1=cam+W+20 if x1 is None else x1
    a.c.save(); a.c.translate(-cam,0); y=lambda x: hill(x,566,MEADOW)
    q=skia.Path(); q.moveTo(LEFT,H+140); [q.lineTo(x,y(x)) for x in range(LEFT,RIGHT,10)]; q.lineTo(RIGHT,H+140); q.close(); fill(a,q,(0,0x86a04a),(.3,0x56783a),(1,0x24391f),y0=550,y1=H+60)
    a.line(0xdcd08a,1.8,*[v for x in range(LEFT,RIGHT,20) for v in (x,y(x)+1)],a=150); r=random.Random(11)
    for i in range(int((x1-x0)*3.18)):   # трава: дальняя мельче
        x=r.uniform(x0,x1); m=r.random()**.7; gy=572+m*170; h=5+m*13; a.line(r.choice((0x86a04e,0x5c7f3e,0x416234,0xa9b45c)),1+m,x,gy,x+r.uniform(-4,4),gy-h,a=150,t=0)
    for i in range(int((RIGHT-LEFT)*.029)):   # ромашки, колокольчики, кашка
        x=r.uniform(LEFT+100,RIGHT-300); m=r.random(); gy=590+m*120; c=r.choice((0xf4efe0,0x8f8fe0,0xe58fae,0xf2cf5a)); s=1.6+m*1.7
        if abs(gy-WAY)<24: continue
        a.line(0x4b6a36,1.3,x,gy+7,x,gy); [a.dot(c,x+math.cos(q*1.257)*s*1.25,gy+math.sin(q*1.257)*s*1.1,s*.8) for q in range(5)]; a.dot(0xe8b23c,x,gy,s*.65)
    a.c.restore()

# ── тропинка: приходит сбоку, из леса, и сворачивает к двери ──
WAY=628                                                          # по ней идёт Лукьян: здесь его подошвы
def path(a):
    q=a.path((LEFT,WAY-17,-1000,WAY-14,-500,WAY-18,0,WAY-15,400,WAY-16,600,WAY-17,680,GY+2,734,GY+2,742,WAY-6,700,WAY+12,560,WAY+17,200,WAY+15,-300,WAY+18,-900,WAY+15,LEFT,WAY+17),True,.12)
    a.c.drawPath(q,a.p(0x57452e,5,120)); a.c.drawPath(q,a.p(0x86694a)); a.c.save(); a.c.clipPath(q,True)
    for i in range(int((760-LEFT)*.4)): a.dot(a.r.choice((0xa08058,0x6b5236,0xb4966a,0x755c40)),a.R(LEFT,760),a.R(GY,WAY+20),a.R(2,10),a.R(1,2.6),a=170)
    a.c.restore()
    for i in range(int((640-LEFT)*.7)):
        x=a.R(LEFT,640); s=a.r.choice((-1,1)); y=WAY+s*16+a.R(-3,3); a.line(a.r.choice((0x7f9a48,0x56783a,0x40602f)),1.7,x,y+4,x+a.R(-5,5),y-a.R(3,10),t=0)

# ── изгородь из жердей по точкам: колья стоят, жерди лежат от кола к колу. s — рост в этом месте ──
def poles(a,x0,y0,x1,y1,n,s0=1.,s1=1.,sag=()):
    P=[]
    for i in range(n+1): k=i/n; P.append((x0+(x1-x0)*k+(a.R(-7,7) if 0<i<n else 0),y0+(y1-y0)*k,(s0+(s1-s0)*k),a.R(-8,8),a.R(46,60)))
    for h,w in ((38,4.4),(19,4.8)):
        for i in range(n):
            (ax,ay,s,_,_),(bx,by,e,_,_)=P[i],P[i+1]; d=20*e if i in sag and h==38 else 0; u=.12
            a.beam(w*(s+e)/2,ax-(bx-ax)*u,ay-(by-ay)*u-h*s+a.R(-4,4),(ax+bx)/2,(ay+by)/2-h*(s+e)/2+a.R(0,5)+d*.5,bx+(bx-ax)*u,by+(by-ay)*u-h*e+a.R(-4,4)+d,wood=OLD)
    for x,y,s,t,h in P:
        a.beam(5.8*s,x,y+4,x+t*.3+a.R(-2,2),y-h*s*.5,x+t,y-h*s,wood=OLD); a.dot(OLD[1],x+t,y-h*s-1,2.6*s,2*s,ink=1.1); [a.line(0xc4aa72,2*s,x+t*q-6*s,y-h*s*q-2,x+t*q+6*s,y-h*s*q+3) for q in (.4,.75)]
        for _ in range(12): g=x+a.R(-16,16); a.line(a.r.choice((0x7f9a48,0x56783a,0x40602f)),1.9,g,y+7,g+a.R(-4,4),y-a.R(3,14)*s,t=0)
YARD=dict(bl=(392,574),br=(1112,574),fl=(262,694),fr=(1214,694))   # углы двора: дальние и ближние
def side(a,left,u,v,n):   # кусок боковой стороны от доли u до v
    (p,q)=(YARD['bl'],YARD['fl']) if left else (YARD['br'],YARD['fr']); at=lambda k:(p[0]+(q[0]-p[0])*k,p[1]+(q[1]-p[1])*k); poles(a,*at(u),*at(v),n,.78+.27*u,.78+.27*v)

# ── первая ступень: лачуга ──
def hut(a,x):
    a.c.save(); a.c.translate(x,GY); a.dot(0x0c140c,6,2,168,13,a=120)
    # труба: горшок без дна вместо верхушки
    a.c.save(); a.c.rotate(5); a.poly(0x4b423c,50,-196,82,-194,84,-120,48,-120,ink=2)
    for k in range(6): [a.poly(mixc(0x77624f,0x4c4038,a.R(0,1)),52+i*15,-190+k*13,64+i*15,-191+k*13,65+i*15,-180+k*13,52+i*15,-179+k*13,ink=.8,t=.1) for i in range(2)]
    a.poly(0x8a4f30,54,-196,58,-222,53,-228,80,-228,75,-222,79,-196,ink=2,t=.08); a.line(0xb9744a,3,61,-222,59,-200,a=160); a.c.restore()
    # сруб покосился
    a.c.save(); a.c.skew(.055,0); L,Rr,E=-104,104,-104; a.poly(0x120b08,L,E-40,Rr,E-40,Rr,0,L,0)
    y=-8; k=0
    while y>E-20: q=(9 if k%2 else 2)+a.R(-2,3); a.beam(15,L-q,y+a.R(-1.5,1.5),0,y+a.R(-1.5,1.5),Rr+q,y+a.R(-1.5,1.5),wood=OLD); [(a.dot(OLD[1],s*(104+q),y,7,7.4,ink=1.6),a.dot(OLD[0],s*(104+q),y,4.4),a.dot(OLD[1],s*(104+q),y,1.7)) for s in(-1,1)]; y-=16.2; k+=1
    for i in range(70): xx=a.R(L,Rr); yy=-16.2*a.r.randrange(0,7); a.line(a.r.choice((0x6b7a3c,0x4a5c2c,0x86753f)),2,xx,yy,xx+a.R(5,14),yy+a.R(-1,1),a=190)   # мох в пазах
    # дверь: три доски, щели, верёвка вместо ручки
    a.poly(0x0d0806,-34,-92,20,-93,22,0,-34,0,ink=3); [a.plank(-32+i*18,16.5,-89+a.R(-2,3),-3,OLD,1.5) for i in range(3)]
    a.beam(6,-32,-70,18,-73,wood=OLD,nails=True); a.beam(6,-32,-20,19,-24,wood=OLD,nails=True); a.dot(INK,12,-46,4.6); a.dot(0xb79a62,12,-46,3.4); a.dot(0x3b2c20,12,-46,1.6)
    a.beam(7,-40,-97,26,-98,wood=OLD)
    # окошко светится, одно стекло заткнуто тряпкой, ставня висит на одной петле
    a.glow(0xffb050,120,64,-62,64); a.poly(0xffc562,46,-82,83,-83,83,-44,46,-43,ink=3); a.poly(0xffe3a0,49,-78,63,-79,63,-65,49,-64,a=190)
    a.poly(0x8a4038,66,-62,81,-64,83,-47,74,-44,66,-47,ink=1.4,t=.16); a.line(0xb8655a,1.6,70,-59,74,-50)
    a.beam(4,64.5,-82,64.5,-44,wood=OLD); a.beam(4,46,-63,83,-64,wood=OLD); a.beam(6,40,-86,89,-87,wood=OLD); a.beam(6,40,-40,90,-41,wood=OLD)
    a.c.save(); a.c.translate(92,-84); a.c.rotate(13); [a.plank(i*9,8.6,0,42,OLD,1) for i in range(2)]; a.beam(3.6,1,10,16,10,wood=OLD); a.c.restore()
    # заплатка и связка грибов сушится
    a.c.save(); a.c.translate(-72,-34); a.c.rotate(-7); a.poly(0x6b4a30,-21,-9,20,-8,21,9,-20,8,ink=1.6); [a.dot(0xa5a39d,q,t,1.5) for q in(-17,17) for t in(-4,4)]; a.c.restore()
    a.line(0xc9b48a,1.5,-98,-88,-70,-72,-42,-88); [a.shroom(-94+i*12,-76+13*math.sin((i+.6)/5*math.pi)-6,13,(0xa5662e,0x8c4f28)[i%2],False) for i in range(5)]
    a.c.restore()
    # подпорка
    a.beam(9,136,-2,108,-96,wood=OLD); a.beam(6,134,-36,112,-38,wood=OLD)
    # солома съехала, на ней мох и гриб
    P,E,Hh=-206,-108,142; q=a.path((-6,P,26,P+6,58,P+32,96,P+66,Hh-6,E-8,Hh+4,E+10,84,E+4,30,E+12,-20,E+6,-74,E+13,-Hh+2,E+16,-Hh-6,E+2,-108,P+66,-60,P+26),True,.1)
    a.c.drawPath(q,a.p(INK,5)); a.c.drawPath(q,a.p(HAY[2])); a.c.save(); a.c.clipPath(q,True)
    rows=[(yy,a.R(-150,150)) for yy in range(P-10,E+18,5) for _ in range(38)]
    for yy,xx in rows: s=1 if xx>0 else -1; a.line(a.r.choice(HAY),a.R(1.2,2.3),xx,yy+a.R(-3,3),xx+s*a.R(5,11),yy+a.R(14,24),a=215,t=0)
    for yy in (P+44,P+76): a.line(HAY[2],3,-150,yy+30,-60,yy+4,0,yy-8,60,yy+4,150,yy+32,a=150)   # слои соломы
    a.poly(0x120b08,-74,E-34,-52,E-46,-34,E-36,-40,E-24,-62,E-20,t=.14); a.line(OLD[0],3.4,-76,E-28,-34,E-34); [a.line(HAY[1],1.4,xx,E-46,xx+a.R(-3,3),E-31,t=0) for xx in range(-70,-34,5)]
    a.moss(-104,E-4,32,9,60); a.moss(98,E-20,26,10,44); a.moss(-8,P+16,22,7,26)
    a.c.drawPath(q,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([(0,P),(0,E+14)],[C(0,0),C(0,0),C(0,130)],[0,.6,1]))); a.c.restore()
    for i in range(46): xx=a.R(-Hh,Hh); a.line(a.r.choice(HAY[:2]),1.6,xx,E+8,xx+a.R(-3,3),E+a.R(15,23),t=0)   # бахрома
    a.beam(8,-46,P+22,-4,P-2,22,P+2,54,P+28,wood=OLD); a.beam(6,-14,P-16,8,P+16,wood=OLD); a.beam(6,20,P-12,4,P+18,wood=OLD); a.shroom(-88,E-44,20)
    # порог, поленница, кадка, грибы
    a.poly(0x57544c,-40,-5,26,-6,32,5,-46,6,ink=2,t=.1); a.line(0x7c786c,2,-34,-3,20,-4,a=170)
    for i,(xx,yy) in enumerate(((-160,-8),(-144,-8),(-128,-8),(-152,-21),(-136,-21),(-144,-34))): a.dot(LOG[1],xx,yy,8,ink=2); a.dot(LOG[0],xx,yy,5); a.dot(LOG[1],xx,yy,2)
    a.poly(0x4a3a2c,72,-28,104,-28,100,2,76,2,ink=2); a.dot(0x2f5058,88,-28,16,4.4,ink=2); a.line(0x7a7a78,2.6,73,-18,103,-18); a.line(0x7a7a78,2.6,75,-6,101,-6); [a.line(OLD[2],1.4,xx,-24,xx+(88-xx)*.12,0,t=0) for xx in (80,88,96)]
    a.shroom(-176,4,17); a.shroom(-188,6,11); a.shroom(122,5,14)
    for i in range(130): xx=a.R(-196,160); (abs(xx+7)>34) and a.line(a.r.choice((0x5b7a3c,0x40602f,0x7a9148,0x31492a)),1.9,xx,7,xx+a.R(-4,4),a.R(-13,-3),t=0)
    a.c.restore()

# ── двор: копёнка, колодец с воротом, петушок, подсолнухи ──
def hay(a,x,y):
    a.dot(0x16240f,x,y+2,66,8,a=130); a.beam(5,x+4,y-60,x+7,y-118,wood=OLD); q=a.path((x-60,y+3,x-55,y-34,x-34,y-78,x+4,y-100,x+40,y-76,x+58,y-32,x+61,y+3,x,y+9),True,.16)
    a.c.drawPath(q,a.p(INK,4.6)); a.c.drawPath(q,a.p(0xa8883e)); a.c.save(); a.c.clipPath(q,True)
    for i in range(620): u=a.R(-1,1); v=a.R(0,1); xx=x+u*62*(1-.6*v); yy=y+4-v*104; a.line(a.r.choice((0xc9a850,0xe0c26a,0x8a6c30,0xb39442,0x74592a)),a.R(1.2,2.2),xx,yy,xx+u*9+a.R(-4,4),yy+a.R(9,17),a=225,t=0)
    a.c.drawPath(q,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([(x+60,0),(x-60,0)],[C(0,0),C(0,0),C(0x20140a,110)],[0,.45,1]))); a.c.restore()
    for i in range(46): xx=x+a.R(-66,66); a.line(a.r.choice((0xc9a850,0x8a6c30,0xe0c26a)),1.6,xx,y+a.R(-3,8),xx+a.R(-10,10),y+a.R(0,9),t=0)
    a.beam(3.6,x-76,y+4,x-46,y-76,wood=OLD); [a.line(INK,4,x-46,y-76,x-46+d,y-88,x-42+d,y-102) for d in(-7,0,7)]; [a.line(0x8d9096,2,x-46,y-76,x-46+d,y-88,x-42+d,y-102) for d in(-7,0,7)]   # вилы
def well(a,x,y):   # сруб, ворот с верёвкой, железная ручка, двускатная крышка
    a.dot(0x16240f,x,y+4,66,9,a=130)
    for s in(-1,1): a.beam(8,x+s*37,y-8,x+s*37,y-104,wood=LOG)
    a.beam(15,x-41,y-66,x+41,y-66,wood=LOG); [a.line(0xd2b47a,2.6,x-15+i*5,y-73,x-13+i*5,y-59) for i in range(7)]; a.line(INK,3.6,x+4,y-60,x+4,y-42); a.line(0xd2b47a,2,x+4,y-60,x+4,y-42)
    a.poly(0x5b4330,x-9,y-38,x+17,y-38,x+14,y-14,x-6,y-14,ink=2); a.line(0x8f9298,2.4,x-8,y-31,x+16,y-31); a.line(INK,2.4,x-9,y-38,x+4,y-46,x+17,y-38,t=.2)
    for w,c in((7.5,INK),(3.6,0x8f9298)): a.line(c,w,x+41,y-66,x+53,y-66,x+53,y-45,x+66,y-45,t=0)   # крутилка
    a.line(INK,10,x+60,y-45,x+72,y-45); a.line(0xa8733f,6.4,x+60,y-45,x+72,y-45)
    a.poly(0x0d0a08,x-42,y-34,x+42,y-34,x+38,y-22,x-38,y-22)
    for i in range(3): yy=y-23+i*12; a.beam(11.5,x-50+(i%2)*4,yy,x+50-(i%2)*4,yy,wood=LOG); [(a.dot(LOG[1],x+s*(50-(i%2)*4),yy,5.4,5.8,ink=1.5),a.dot(LOG[0],x+s*(50-(i%2)*4),yy,3)) for s in(-1,1)]
    a.moss(x-24,y-27,18,3,22); q=a.path((x-60,y-98,x,y-134,x+60,y-98,x+56,y-90,x-56,y-90),True); a.c.drawPath(q,a.p(INK,5)); a.c.drawPath(q,a.p(LOG[2])); a.c.save(); a.c.clipPath(q,True)
    for i in range(-6,7): a.poly(mixc(LOG[0],LOG[2],a.R(0,.6)),x+i*4,y-138,x+i*4+3,y-138,x+i*11+9.6,y-88,x+i*11,y-88,ink=.8)
    a.moss(x-30,y-106,15,6,26); a.c.restore(); [a.beam(6,x,y-136,x+s*64,y-96,wood=LOG) for s in(-1,1)]
    a.poly(0x5b4330,x-78,y-20,x-54,y-20,x-57,y+5,x-75,y+5,ink=2); a.dot(0x5d8a94,x-66,y-20,12,3.4,ink=2); a.line(0x8f9298,2.2,x-77,y-11,x-55,y-11)
    for i in range(44): g=x+a.R(-84,62); a.line(a.r.choice((0x7f9a48,0x56783a,0x40602f)),1.9,g,y+11,g+a.R(-4,4),y+a.R(-7,3),t=0)
def rooster(a,x,y,k=1.):   # стоит на жерди и кукарекает на солнце
    a.c.save(); a.c.translate(x,y); a.c.scale(k,k)
    for d,c in((( -2),0x1f4a44),(3,0x2c6a58),(8,0x173a3a),(12,0x3a7c5c)): a.line(INK,8.4,-13,-24,-26-d*.4,-44+d,-39+d*.3,-36+d*1.7,-42+d*.6,-19+d*1.5); a.line(c,5.2,-13,-24,-26-d*.4,-44+d,-39+d*.3,-36+d*1.7,-42+d*.6,-19+d*1.5)   # хвост
    for s in(-3,4): a.line(INK,4,s,-10,s+1,0); a.line(0xe0a030,2.2,s,-10,s+1,0); a.line(0xe0a030,2.2,s-4,0,s+6,0)
    a.poly(0xa8421f,-17,-28,-8,-31,4,-30,12,-46,20,-52,24,-42,20,-24,12,-12,-3,-9,-14,-16,ink=2.2,t=.16)
    a.poly(0xe89a34,10,-48,20,-53,24,-42,21,-26,12,-22,8,-32,ink=1.4,t=.16); [a.line(0xf8c860,1.5,14+i*2.5,-46,11+i*3,-27) for i in range(4)]
    a.poly(0x6d2a1c,-12,-26,4,-26,2,-15,-10,-14,ink=1.4,t=.18); a.line(0xc9682c,1.6,-9,-21,1,-20)
    a.dot(0xe89a34,21,-54,7,ink=2); a.poly(0xf4d060,25,-59,37,-65,29,-55,ink=1.5); a.poly(0xe0a830,26,-54,36,-55,27,-50,ink=1.5)   # клюв раскрыт
    a.poly(0xd23428,14,-59,12,-68,17,-64,19,-71,22,-64,27,-68,25,-59,ink=1.7,t=.1); a.poly(0xd23428,22,-49,27,-48,26,-41,22,-42,ink=1.4,t=.16); a.dot(0x1a120c,22,-56,1.7); a.dot(0xffffff,22.6,-56.6,.6); a.c.restore()
# курочки по частям: голова клюёт, ножки шагают. Точки: ступни (0,0), шея HEN_NECK, ножка HEN_LEG
HEN_NECK,HEN_LEG=(9,-25),(0,-13); HENS=((0xf0e6d2,0xfffaf0,0xc9b592,0xd8c8a8),(0x6c6a70,0x8d8b92,0x45434a,0xe8e2d6))   # белая и рябая
def hen_body(a,kind):
    c,l,d,s=HENS[kind]
    for t in((-25,-47),(-29,-41),(-30,-34)): a.poly(d,-12,-20,-18,-32,*t,t[0]+7,t[1]+5,-6,-28,ink=2,t=.14)   # хвостик
    a.poly(c,-20,-28,-8,-31,4,-32,14,-32,18,-24,14,-14,3,-8,-9,-9,-18,-17,ink=2.2,t=.18); a.line(l,2.4,-10,-28,2,-29,11,-28)
    if kind: [a.dot(s,x,y,1.3,1) for x,y in((-13,-24),(-15,-19),(8,-26),(13,-22),(9,-17),(-4,-12),(4,-12),(12,-28),(-8,-28))]
    a.poly(d,-13,-25,4,-26,3,-16,-6,-13,-12,-17,ink=1.6,t=.18); [a.line(l,1.5,-9+i*4,-22+i,-7+i*4,-17+i*.6) for i in range(3)]
def hen_head(a,kind):
    c,l,d,s=HENS[kind]
    a.poly(0xd23428,13,-50,12,-56,16,-54,18,-59,20,-54,24,-55,22,-49,ink=1.5,t=.12)
    a.poly(c,2,-28,9,-41,13,-50,20,-52,24,-46,21,-38,18,-28,14,-20,6,-20,ink=2,t=.18); a.line(l,2,12,-44,8,-32)
    if kind: [a.dot(s,x,y,1.2,1) for x,y in((12,-36),(15,-30),(9,-28),(17,-38))]
    a.poly(0xf0b440,23,-48,32,-44,23,-43,ink=1.4,t=.08); a.poly(0xd23428,20,-43,24,-42,23,-36,19,-38,ink=1.3,t=.16); a.dot(0x1a120c,19.5,-47,1.6); a.dot(0xffffff,20,-47.6,.6)
def hen_leg(a): a.line(INK,3.8,0,-15,1,0); a.line(0xe0a030,2,0,-15,1,0); a.line(INK,3.6,-3,0,6,0); a.line(0xe0a030,1.9,-3,0,6,0)
def hen(a,x,y,kind,peck=0.,flip=False,k=1.05):
    a.dot(0x16240f,x,y,19,4,a=120); a.c.save(); a.c.translate(x,y); a.c.scale(-k if flip else k,k)
    for s in(-4,4): a.c.save(); a.c.translate(s,0); hen_leg(a); a.c.restore()
    a.c.rotate(13*peck,0,-13); a.c.save(); a.c.rotate(104*peck,*HEN_NECK); hen_head(a,kind); a.c.restore(); hen_body(a,kind); a.c.restore()
def sunflowers(a,x,y):
    for dx,h,s in((0,66,1.),(20,84,1.15),(38,58,.9)):
        a.line(INK,5.4,x+dx,y,x+dx+4,y-h); a.line(0x5c8238,3,x+dx,y,x+dx+4,y-h)
        for q,sd in((.35,-1),(.6,1)): a.poly(0x5c8238,x+dx+2,y-h*q,x+dx+sd*13,y-h*q-10,x+dx+sd*19,y-h*q-1,x+dx+sd*9,y-h*q+3,ink=1.3,t=.16)
        cx,cy=x+dx+6,y-h; [a.poly(0xf0b830,cx,cy,cx+math.cos(g-.24)*10*s,cy+math.sin(g-.24)*10*s,cx+math.cos(g)*16*s,cy+math.sin(g)*16*s,cx+math.cos(g+.24)*10*s,cy+math.sin(g+.24)*10*s,ink=1) for g in [i*math.tau/12 for i in range(12)]]; a.dot(0x5a3a20,cx,cy,7.4*s,ink=1.2); a.dot(0x7a5230,cx-1,cy-1,4*s)
# ── вторая ступень: крепкая изба ──
FRESH=(0x7a5030,0xa87848,0x4a2f1c)
def window(a,x,y,w,h,shut):   # окно с наличником и расписными ставнями
    a.glow(0xffb850,110,x,y,w*1.5)
    for s in(-1,1):
        q=x+s*(w/2+13); a.poly(shut,q-9,y-h/2-2,q+9,y-h/2-2,q+9,y+h/2+2,q-9,y+h/2+2,ink=2); a.line(mixc(shut,0,.35),1.5,q,y-h/2+2,q,y+h/2-2)
        for e in(-h/2+7,h/2-7): a.line(0xe6d2a4,1.8,q-6,y+e,q+6,y+e)
        a.poly(0xe6b84c,q,y-6,q+4.5,y,q,y+6,q-4.5,y,ink=1)
    a.poly(0xffc862,x-w/2,y-h/2,x+w/2,y-h/2,x+w/2,y+h/2,x-w/2,y+h/2,ink=3); a.poly(0xffe8b0,x-w/2+2,y-h/2+2,x+w/2-2,y-h/2+2,x+w/2-2,y,x-w/2+2,y+3,a=190)
    a.line(0xe9dcc0,5,x-w/2+3,y-h/2+2,x-w/2+5,y+h/2-9,x-w/2+2,y+h/2-4,a=220); a.line(0xe9dcc0,5,x+w/2-3,y-h/2+2,x+w/2-5,y+h/2-9,x+w/2-2,y+h/2-4,a=220)   # занавески
    a.beam(3.6,x,y-h/2,x,y+h/2,wood=FRESH); a.beam(3.6,x-w/2,y-1,x+w/2,y-1,wood=FRESH); a.beam(6,x-w/2-5,y+h/2+3,x+w/2+5,y+h/2+3,wood=FRESH); a.beam(7,x-w/2-7,y-h/2-4,x+w/2+7,y-h/2-4,wood=FRESH)
    a.poly(FRESH[0],x-w/2-6,y-h/2-7,x,y-h/2-19,x+w/2+6,y-h/2-7,ink=2); a.dot(0xe6b84c,x,y-h/2-11,2.4,ink=1)
def hut2(a,x):
    a.c.save(); a.c.translate(x,GY); a.dot(0x0c140c,4,2,186,13,a=120); L,E,P,Hh=136,-124,-246,178
    # труба из камня, прямая
    a.poly(0x35302c,70,-262,104,-262,104,-140,70,-140,ink=2.2)
    for k in range(9): [a.poly(mixc(0x8d8378,0x5c554e,a.R(0,1)),q,-259+k*13.4,min(q+w,103),-259+k*13.4,min(q+w,103),-248+k*13.4,q,-248+k*13.4,ink=.8,t=.08) for q,w in(((71,15),(88,15)) if k%2 else ((71,8),(81,14),(97,6)))]
    a.poly(0x8d8378,65,-270,109,-270,109,-260,65,-260,ink=2.2); a.line(0xb8ada0,2,68,-267,106,-267,a=180)
    # каменный низ и ровный сруб
    a.poly(0x2b2d2c,-L-8,-15,L+8,-15,L+11,3,-L-11,3,ink=2); q=-L-9
    while q<L+4: w=a.R(17,29); a.poly(mixc(0x82847c,0x5a5c58,a.R(0,1)),q+1,-13,min(q+w,L+9)-1,-14,min(q+w,L+9),1,q,1,ink=.9,t=.12); q+=w
    a.poly(0x120b08,-L,E-4,L,E-4,L,-14,-L,-14); y=-23; k=0
    while y>E-6: q=10 if k%2 else 3; a.beam(16,-L-q,y,L+q,y,wood=FRESH); [(a.dot(0xc79a62,s*(L+q),y,7.6,8,ink=1.7),a.dot(0xa87848,s*(L+q),y,5),a.dot(0xc79a62,s*(L+q),y,2)) for s in(-1,1)]; y-=17; k+=1
    for i in range(60): xx=a.R(-L,L); yy=-31.5-17*a.r.randrange(0,5); a.line(0xc8b47c,1.6,xx,yy,xx+a.R(5,13),yy+a.R(-.6,.6),a=150)   # свежая пакля в пазах
    # дверь: крепкая, на кованых петлях, над ней навесик
    a.poly(0x0d0806,-34,-104,20,-104,20,-14,-34,-14,ink=3); [a.plank(-32+i*17,16.4,-101,-15,FRESH,.4) for i in range(3)]
    for yy in(-86,-32): a.line(INK,7,-32,yy,4,yy); a.line(0x6e737a,4,-32,yy,4,yy); a.poly(0x6e737a,3,yy-4,11,yy,3,yy+4,ink=1); [a.dot(0xb4b8bc,xx,yy,1.2) for xx in(-27,-16,-5)]
    a.dot(INK,12,-57,5); a.dot(0x9ba0a6,12,-57,3.6); a.dot(INK,12,-55,1.8)
    a.beam(7,-38,-14,-38,-106,wood=FRESH); a.beam(7,24,-14,24,-106,wood=FRESH); a.beam(9,-46,-108,32,-108,wood=FRESH)
    window(a,82,-64,36,40,0x3f7480); window(a,-88,-64,30,36,0x3f7480)
    a.beam(8,-52,2,38,2,wood=FRESH); a.beam(8,-46,-7,32,-7,wood=FRESH)   # крылечко в две ступеньки
    # тесовая крыша
    q=a.path((0,P,64,P+46,122,P+87,Hh,E-2,Hh+5,E+12,0,E+9,-Hh-5,E+12,-Hh,E-2,-122,P+87,-64,P+46),True,.03); a.c.drawPath(q,a.p(INK,5)); a.c.drawPath(q,a.p(LOG[2])); a.c.save(); a.c.clipPath(q,True)
    for i in range(-14,15):
        xx=i*14.5; c=mixc(0x7d4f2c,0x5a361d,a.R(0,1)); a.poly(c,xx*.2,P-8,xx*.2+5,P-8,xx*1.04+15.4,E+16,xx*1.04,E+16,ink=1); a.line(0xb07c48,1.2,xx*.26+1,P,xx*1.04+3,E+12,a=120,t=0)
        for _ in range(2): v=a.R(.35,.95); a.dot(0x3a2212,xx*(.2+.84*v)+8*v,P+(E-P)*v,1.6,2.2)
    a.moss(-138,E-3,26,7,30); a.moss(134,E-10,18,7,18)
    a.c.drawPath(q,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([(0,P),(0,E+14)],[C(0,0),C(0,0),C(0,120)],[0,.6,1]))); a.c.restore()
    a.dot(FRESH[0],0,-176,19,ink=2.4); a.dot(FRESH[1],0,-176,19,a=80); a.dot(0xffc862,0,-176,13,ink=1.6); a.beam(3,0,-189,0,-163,wood=FRESH); a.beam(3,-13,-176,13,-176,wood=FRESH)
    [a.beam(12,s*-7,P-5,s*64,P+45,s*122,P+86,s*(Hh+6),E+2,wood=FRESH) for s in(-1,1)]; a.beam(10,-Hh+4,E+10,Hh-4,E+10,wood=FRESH)
    # конёк: простая деревянная лошадка. Мухомор на крыше прижился и подрос
    for hx,hy,g in((17,-38,20),(19,-27,35),(18,-15,45)): a.poly(FRESH[2],hx-9,P+hy-7,hx+7,P+hy-3,hx+9,P+hy+7,hx-9,P+hy+7,ink=1.8,t=.12)   # грива
    for dx in(4,-3): a.poly(FRESH[0],-4+dx,P-50,1+dx,P-64,8+dx,P-48,ink=2)
    a.poly(FRESH[0],-12,P+5,-9,P-10,-15,P-21,-24,P-19,-33,P-16,-38,P-21,-36,P-29,-22,P-41,-9,P-53,5,P-52,14,P-38,16,P-18,13,P+5,ink=2.4,t=.1)
    a.line(FRESH[1],2.4,2,P-47,9,P-34,10,P-14,8,P); a.dot(INK,-11,P-41,2.3); a.dot(INK,-32,P-25,1.5); a.line(INK,1.6,-34,P-20,-26,P-23); a.line(0xe6b84c,3,-23,P-39,-16,P-22); a.line(0xe6b84c,3,-18,P-33,4,P-40)   # уздечка
    a.shroom(-104,E-40,27); a.shroom(-120,E-30,15)
    # поленница под навесом, бочка под стоком, герань у двери
    for r_ in range(4): [(a.dot(0xc79a62,-196+i*15+(7 if r_%2 else 0),-7-r_*13,7.4,ink=1.8),a.dot(0xa87848,-196+i*15+(7 if r_%2 else 0),-7-r_*13,4.6),a.dot(0xc79a62,-196+i*15+(7 if r_%2 else 0),-7-r_*13,1.8)) for i in range(3)]
    [a.beam(5,q,2,q,-70,wood=FRESH) for q in(-208,-152)]; a.beam(8,-214,-64,-146,-78,wood=FRESH)
    q=a.path((116,-46,152,-46,157,-22,152,3,116,3,111,-22),True,.1); a.c.drawPath(q,a.p(INK,4.4)); a.c.drawPath(q,a.p(FRESH[0])); [a.line(FRESH[2],1.4,xx,-44,xx+(xx-134)*.1,-22,xx,2) for xx in(122,130,138,146)]
    for yy in(-37,-8): a.line(INK,5.4,113,yy,155,yy); a.line(0x7d8288,3.2,113,yy,155,yy)
    a.dot(0x5d8a94,134,-46,17,4.4,ink=2); a.dot(0xa8d0d4,129,-47,6,1.4)
    a.poly(0xa85a34,40,-14,58,-14,55,2,43,2,ink=1.8); [a.line(0x5c8238,2,49,-14,49+d,-27+abs(d)*.3,t=0) for d in(-9,-4,1,6,10)]; [a.dot(0xe0485a,49+d,-29+abs(d)*.4,3.4,ink=1) for d in(-9,-3,4,10)]
    a.shroom(-222,5,16); a.shroom(170,5,14)
    for i in range(130): xx=a.R(-226,186); (xx<-56 or xx>64) and a.line(a.r.choice((0x7f9a48,0x56783a,0x40602f)),1.9,xx,8,xx+a.R(-4,4),a.R(-9,0),t=0)
    a.c.restore()

def well2(a,x,y):   # второй колодец: ровный сруб на камнях, свежая тёсовая крыша, расписная доска, та же крутилка
    a.dot(0x16240f,x,y+5,70,9,a=130)
    for s in(-1,1): a.beam(9,x+s*38,y-8,x+s*38,y-104,wood=FRESH); a.beam(5,x+s*36,y-82,x+s*20,y-97,wood=FRESH)   # столбы с подкосами
    a.beam(15,x-42,y-66,x+42,y-66,wood=FRESH); [a.line(0xe2c88e,2.6,x-15+i*5,y-73,x-13+i*5,y-59) for i in range(7)]; a.line(INK,3.6,x+4,y-60,x+4,y-42); a.line(0xe2c88e,2,x+4,y-60,x+4,y-42)
    for s in(-1,1): a.line(INK,6,x+s*33,y-74,x+s*33,y-58); a.line(0x7d8288,3.4,x+s*33,y-74,x+s*33,y-58)   # обручи на вороте
    a.poly(FRESH[0],x-9,y-40,x+17,y-40,x+14,y-14,x-6,y-14,ink=2); [a.line(0xa9adb2,2.4,x-8+d,y-34+d*3,x+16-d,y-34+d*3) for d in(0,3)]; a.line(INK,2.4,x-9,y-40,x+4,y-48,x+17,y-40,t=.2)
    for w,c in((7.5,INK),(3.6,0xa9adb2)): a.line(c,w,x+42,y-66,x+54,y-66,x+54,y-45,x+66,y-45,t=0)   # крутилка
    a.line(INK,10,x+60,y-45,x+73,y-45); a.line(0xc4503a,6.4,x+60,y-45,x+73,y-45)
    a.poly(0x0d0a08,x-44,y-35,x+44,y-35,x+40,y-24,x-40,y-24)
    q=x-55   # камни под срубом
    while q<x+50: w=a.R(14,22); w=min(w,x+55-q); a.poly(mixc(0x8d8f86,0x62645f,a.R(0,1)),q,y-4,q+w-1,y-5,q+w-1,y+8,q,y+8,ink=1.4,t=.14); q+=w
    for i in range(3): yy=y-30+i*11.5; a.beam(11.5,x-50,yy,x+50,yy,wood=FRESH); [(a.dot(0xc79a62,x+s*(50+(i%2)*3),yy,5.8,6.2,ink=1.6),a.dot(0xa87848,x+s*(50+(i%2)*3),yy,3.6),a.dot(0xc79a62,x+s*(50+(i%2)*3),yy,1.4)) for s in(-1,1)]
    q=a.path((x-66,y-98,x,y-140,x+66,y-98,x+62,y-89,x-62,y-89),True); a.c.drawPath(q,a.p(INK,5)); a.c.drawPath(q,a.p(LOG[2])); a.c.save(); a.c.clipPath(q,True)
    for i in range(-6,7): a.poly(mixc(0x8d5b34,0x68401f,a.R(0,1)),x+i*4,y-144,x+i*4+3.6,y-144,x+i*11+10.6,y-86,x+i*11,y-86,ink=.9)
    a.c.restore(); [a.beam(7,x,y-142,x+s*70,y-97,wood=FRESH) for s in(-1,1)]; a.beam(7,x-60,y-90,x+60,y-90,wood=FRESH)
    a.poly(0x3f7480,x-22,y-109,x,y-124,x+22,y-109,x,y-101,ink=2); a.poly(0xe6b84c,x,y-119,x+6,y-111,x,y-104,x-6,y-111,ink=1)   # расписная вставка, как ставни
    a.poly(FRESH[1],x-5,y-141,x,y-158,x+5,y-141,ink=2); a.dot(0xe6b84c,x,y-159,4,ink=1.6)
    a.poly(FRESH[0],x-82,y-22,x-57,y-22,x-60,y+5,x-79,y+5,ink=2); a.dot(0x5d8a94,x-69.5,y-22,12.5,3.6,ink=2); a.dot(0xa8d0d4,x-73,y-23,4,1); [a.line(0xa9adb2,2.2,x-81+d*.6,y-22+d*6,x-58-d*.6,y-22+d*6) for d in(1.2,3.4)]; a.line(INK,2.4,x-82,y-22,x-69,y-38,x-57,y-22,t=.2)
    for i in range(44): g=x+a.R(-88,66); a.line(a.r.choice((0x7f9a48,0x56783a,0x40602f)),1.9,g,y+13,g+a.R(-4,4),y+a.R(-2,6),t=0)
    [a.line(0x5c8238,1.8,x+57+d,y+10,x+57+d*1.5,y-2-abs(d)*.3) for d in(-5,0,6)]; [(a.dot(0xf4efe0,x+57+d*1.5,y-4-abs(d)*.3,3.4,ink=.8),a.dot(0xe8b23c,x+57+d*1.5,y-4-abs(d)*.3,1.5)) for d in(-5,0,6)]

# ── вторая изгородь: ровные тёсаные столбики с шапочками, три жерди ──
def rails(a,x0,y0,x1,y1,n,s0=1.,s1=1.,sag=()):
    P=[(x0+(x1-x0)*i/n,y0+(y1-y0)*i/n,s0+(s1-s0)*i/n) for i in range(n+1)]
    for h in(50,33,16): a.beam(6*(s0+s1)/2,x0,y0-h*s0,x1,y1-h*s1,wood=FRESH)
    for x,y,s in P:
        w=5.6*s; a.poly(FRESH[0],x-w,y+4,x-w,y-60*s,x+w,y-60*s,x+w,y+4,ink=2); a.line(FRESH[1],2.4*s,x-w*.45,y-57*s,x-w*.45,y+1,a=190); a.line(FRESH[2],2*s,x+w*.6,y-57*s,x+w*.6,y+1,a=170)
        a.poly(FRESH[1],x-w-3*s,y-59*s,x,y-70*s,x+w+3*s,y-59*s,ink=1.9); [a.dot(0xb4b8bc,x,y-h*s,1.5*s) for h in(50,33,16)]
        for _ in range(11): g=x+a.R(-15,15); a.line(a.r.choice((0x7f9a48,0x56783a,0x40602f)),1.9,g,y+7,g+a.R(-4,4),y-a.R(2,11)*s,t=0)
# ── третья ступень: изба с крыльцом ──
HONEY=(0x8f6136,0xc18d53,0x553620); CREAM,RED3,TEAL,GOLD3=0xeadfc6,0xb8392e,0x3f7480,0xe6b84c
def lace(a,x0,y0,x1,y1,n,w=9,drop=8):   # резная доска: зубчики с дырочками
    dx,dy=(x1-x0)/n,(y1-y0)/n
    for i in range(n): a.poly(CREAM,x0+dx*i,y0+dy*i,x0+dx*(i+1),y0+dy*(i+1),x0+dx*(i+1),y0+dy*(i+1)+w*.4,x0+dx*(i+.5),y0+dy*(i+.5)+w*.4+drop,x0+dx*i,y0+dy*i+w*.4,ink=1.5); a.dot(RED3,x0+dx*(i+.5),y0+dy*(i+.5)+w*.42,1.7)
    a.beam(w,x0,y0,x1,y1,wood=HONEY)
def shingles(a,q,x0,x1,y0,y1,step=13,row=11):   # лемех: ряды округлых дощечек
    a.c.drawPath(q,a.p(INK,5)); a.c.drawPath(q,a.p(0x4a2618)); a.c.save(); a.c.clipPath(q,True); y=y1+row; k=0
    while y>y0-row:
        xx=x0-step*(k%2)/2
        while xx<x1+step: a.poly(mixc(0x99553a,0x6c3626,a.R(0,1)),xx,y-row*2,xx+step-.8,y-row*2,xx+step-.8,y-5,xx+step/2,y+1.5,xx,y-5,ink=1.1,t=.1); a.line(0xc4805a,1.1,xx+3,y-row,xx+3,y-6,a=110,t=0); xx+=step
        y-=row; k+=1
    a.c.drawPath(q,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([(0,y0),(0,y1)],[C(0xffd9a0,36),C(0,0),C(0,110)],[0,.5,1]))); a.c.restore()
def window3(a,x,y,w,h):   # белый резной наличник, ставни с цветком
    a.glow(0xffb850,120,x,y,w*1.6)
    for s in(-1,1):
        q=x+s*(w/2+14); a.poly(TEAL,q-9,y-h/2-3,q+9,y-h/2-3,q+9,y+h/2+3,q-9,y+h/2+3,ink=2); a.poly(mixc(TEAL,0xffffff,.16),q-6,y-h/2+1,q+6,y-h/2+1,q+6,y+h/2-1,q-6,y+h/2-1)
        [a.dot(RED3,q+4*math.cos(t),y+4*math.sin(t),2.5) for t in(i*math.tau/5 for i in range(5))]; a.dot(GOLD3,q,y,2.1)
        for e in(-1,1): a.line(0x587236,1.7,q,y+e*6,q,y+e*(h/2-4)); a.poly(0x7f9a48,q,y+e*13,q+5,y+e*9,q+1,y+e*8); a.poly(0x7f9a48,q,y+e*15,q-5,y+e*11,q-1,y+e*10)
    a.poly(0xffc862,x-w/2,y-h/2,x+w/2,y-h/2,x+w/2,y+h/2,x-w/2,y+h/2,ink=3); a.poly(0xffe8b0,x-w/2+2,y-h/2+2,x+w/2-2,y-h/2+2,x+w/2-2,y,x-w/2+2,y+3,a=190)
    for s in(-1,1): a.poly(0xc9503f,x+s*(w/2-1),y-h/2+1,x+s*3,y-h/2+1,x+s*(w/2-9),y-1,x+s*(w/2-5),y+h/2-2,x+s*(w/2-1),y+h/2-2,ink=1); a.line(CREAM,1.8,x+s*4,y-h/2+3,x+s*(w/2-8),y-1)
    a.beam(3.4,x,y-h/2,x,y+h/2,wood=HONEY); a.beam(3.4,x-w/2,y-2,x+w/2,y-2,wood=HONEY)
    [a.line(c,k,x+s*(w/2+2),y-h/2-2,x+s*(w/2+2),y+h/2+2,t=0) for s in(-1,1) for c,k in((INK,6.4),(CREAM,3.6))]
    a.line(INK,10,x-w/2-6,y+h/2+4,x+w/2+6,y+h/2+4); a.line(CREAM,6.4,x-w/2-6,y+h/2+4,x+w/2+6,y+h/2+4)
    a.poly(CREAM,x-w/2-9,y-h/2-3,x-w/2-9,y-h/2-9,x-w/4,y-h/2-13,x,y-h/2-25,x+w/4,y-h/2-13,x+w/2+9,y-h/2-9,x+w/2+9,y-h/2-3,ink=2.2); a.line(RED3,2,x-w/2-5,y-h/2-6,x+w/2+5,y-h/2-6); a.dot(RED3,x,y-h/2-14.5,3.4,ink=1); [a.dot(TEAL,x+s*9,y-h/2-10.6,1.9) for s in(-1,1)]
def post3(a,x,y0,y1,w=8):   # точёный столбик
    a.beam(w,x,y0,x,y1,wood=HONEY); h=y0-y1
    for k,g in((.3,1.45),(.5,1.9),(.7,1.45)): a.dot(HONEY[1],x,y0-h*k,w*g*.55,3.6,ink=1.6)
    a.line(RED3,2.4,x-w*.5,y0-h*.4,x+w*.5,y0-h*.4); a.line(RED3,2.4,x-w*.5,y0-h*.6,x+w*.5,y0-h*.6)
def hut3(a,x):
    a.c.save(); a.c.translate(x,GY); a.dot(0x0c140c,0,3,208,14,a=125); L,E,P,Hh,F=152,-158,-304,206,-34   # F — пол и верх каменного низа
    # белёная труба с дымником
    a.poly(0xe6dcc8,74,-322,108,-322,108,-190,74,-190,ink=2.4); a.poly(0xb9ab94,98,-321,107,-321,107,-190,98,-190)
    for xx,yy in((80,-306),(92,-296),(82,-284),(94,-272),(80,-262)): a.poly(0xb5583a,xx,yy,xx+10,yy,xx+10,yy+5,xx,yy+5,ink=.8,t=.1)
    a.poly(0xb5583a,69,-331,113,-331,113,-321,69,-321,ink=2.2); a.line(0xe08a60,2,72,-328,110,-328,a=190); [a.beam(3,q,-331,q,-341,wood=OLD) for q in(75,107)]; a.poly(TEAL,64,-339,91,-355,118,-339,ink=2.2); a.dot(GOLD3,91,-357,3,ink=1.2)
    # каменный низ повыше, сруб медового цвета
    a.poly(0x2b2d2c,-L-9,F-3,L+9,F-3,L+13,3,-L-13,3,ink=2.2)
    for r_ in range(2):
        q=-L-11+(0 if r_ else -8)
        while q<L+8: w=a.R(20,33); u,v=max(q,-L-11)+1,min(q+w,L+11)-1; v-u>4 and a.poly(mixc(0x9a9a90,0x6a6a66,a.R(0,1)),u,F+r_*17,v,F+r_*17-1,v,F+15+r_*17,u,F+15+r_*17,ink=.9,t=.14); q+=w
    a.poly(0x120b08,-L,E-4,L,E-4,L,F,-L,F); y=F-9; k=0
    while y>E-8: q=11 if k%2 else 4; a.beam(16.4,-L-q,y,L+q,y,wood=HONEY); [(a.dot(0xd9ae72,s*(L+q),y,7.8,8.2,ink=1.8),a.dot(0xb5834c,s*(L+q),y,5.2),a.dot(0xd9ae72,s*(L+q),y,2.2)) for s in(-1,1)]; y-=17.4; k+=1
    for i in range(70): xx=a.R(-L,L); yy=F-17.8-17.4*a.r.randrange(0,6); a.line(0xe0cc94,1.6,xx,yy,xx+a.R(5,13),yy+a.R(-.6,.6),a=150)
    window3(a,102,-92,40,46); window3(a,-116,-92,40,46)
    # крыша из лемеха, по краям резные доски
    q=a.path((0,P,66,P+48,128,P+94,Hh,E-2,Hh+5,E+13,-Hh-5,E+13,-Hh,E-2,-128,P+94,-66,P+48),True,.03); shingles(a,q,-Hh-10,Hh+10,P,E+13)
    # светёлка: окошко с балкончиком
    a.c.save(); a.c.translate(0,-25)
    a.poly(HONEY[0],-34,-172,-34,-214,0,-250,34,-214,34,-172,ink=2.4); [a.line(HONEY[2],1.6,-33,yy,33,yy) for yy in(-182,-193,-204,-215)]
    a.glow(0xffb850,120,0,-203,34); a.poly(0xffc862,-13,-184,-13,-210,-7,-220,0,-223,7,-220,13,-210,13,-184,ink=5,t=.06); a.poly(CREAM,-16,-184,-16,-211,-8,-223,0,-227,8,-223,16,-211,16,-184,ink=2,t=.06); a.poly(0xffc862,-11,-184,-11,-209,-6,-217,0,-219.5,6,-217,11,-209,11,-184,ink=1.4,t=.06); a.beam(2.8,0,-219,0,-184,wood=HONEY); a.beam(2.8,-11,-202,11,-202,wood=HONEY)
    [a.beam(8,0,-256,s*46,-206,wood=HONEY) for s in(-1,1)]; [lace(a,s*4,-250,s*42,-209,4,5,5) for s in(-1,1)]; a.dot(GOLD3,0,-256,4,ink=1.6)
    a.beam(6,-40,-172,40,-172,wood=HONEY); [a.beam(3.6,q,-172,q,-187,wood=HONEY) for q in range(-36,37,9)]; a.beam(5,-41,-188,41,-188,wood=HONEY); [(a.dot(0xe0485a,q,-191+abs(q)%3,3,ink=.9),a.dot(0x7f9a48,q+5,-189,2.6)) for q in range(-32,30,8)]; a.c.restore()
    for s in(-1,1): lace(a,s*10,P+4,s*132,P+94,9,7,8); lace(a,s*132,P+94,s*(Hh+7),E+2,5,7,8); a.beam(12,s*-7,P-5,s*66,P+46,s*128,P+91,s*(Hh+9),E+1,wood=HONEY); a.poly(TEAL,s*(Hh+3),E+6,s*(Hh+14),E-4,s*(Hh+18),E+8,s*(Hh+10),E+17,ink=2); a.dot(GOLD3,s*(Hh+11),E+6,2.6)
    a.beam(9,-Hh+6,E+12,Hh-6,E+12,wood=HONEY)
    # конёк тот же, теперь расписной
    for hx,hy,g in((17,-38,20),(19,-27,35),(18,-15,45)): a.poly(RED3,hx-9,P+hy-7,hx+7,P+hy-3,hx+9,P+hy+7,hx-9,P+hy+7,ink=1.8,t=.12)
    for dx in(4,-3): a.poly(HONEY[0],-4+dx,P-50,1+dx,P-64,8+dx,P-48,ink=2)
    a.poly(HONEY[0],-12,P+5,-9,P-10,-15,P-21,-24,P-19,-33,P-16,-38,P-21,-36,P-29,-22,P-41,-9,P-53,5,P-52,14,P-38,16,P-18,13,P+5,ink=2.4,t=.1)
    a.line(HONEY[1],2.4,2,P-47,9,P-34,10,P-14,8,P); a.dot(INK,-11,P-41,2.3); a.dot(INK,-32,P-25,1.5); a.line(INK,1.6,-34,P-20,-26,P-23); a.line(GOLD3,3.4,-23,P-39,-16,P-22); a.line(GOLD3,3.4,-18,P-33,4,P-40); a.line(TEAL,4,-10,P-8,14,P-12); [a.dot(GOLD3,q,P-9-(q+8)*.14,1.6) for q in(-6,2,10)]
    # мухоморов на крыше уже семейка
    a.shroom(-128,E-50,34); a.shroom(-150,E-32,20); a.shroom(-108,E-64,16)
    # крыльцо: пол, дверь в глубине, точёные столбики, своя крыша
    c=-7; a.poly(0x2a1a10,c-53,-128,c+53,-128,c+53,F,c-53,F); [a.beam(15,c-51,yy,c+51,yy,wood=(0x6e4826,0x94683a,0x40291a)) for yy in range(F-8,-130,-17)]
    a.poly(0x0d0806,c-27,F-82,c+27,F-82,c+27,F,c-27,F,ink=3); [a.plank(c-25+i*17,16.4,F-79,F-1,(0xa04a2c,0xc96a42,0x5e2616),.4) for i in range(3)]
    for yy in(F-68,F-14): a.line(INK,6.4,c-25,yy,c+6,yy); a.line(0x7d8288,3.6,c-25,yy,c+6,yy); a.poly(0x7d8288,c+5,yy-4,c+12,yy,c+5,yy+4,ink=1)
    a.dot(GOLD3,c,F-42,7,ink=1.6); [a.dot(RED3,c+4*math.cos(t),F-42+4*math.sin(t),1.7) for t in(i*math.tau/6 for i in range(6))]; a.dot(INK,c+18,F-38,4.6); a.dot(GOLD3,c+18,F-38,3.2)
    [a.line(k,w,c+s*29,F,c+s*29,F-86,t=0) for s in(-1,1) for k,w in((INK,8),(CREAM,5))]; a.line(INK,9,c-34,F-86,c+34,F-86); a.line(CREAM,6,c-34,F-86,c+34,F-86)
    a.glow(0xffb850,130,c+40,F-62,34); a.line(INK,2.4,c+40,F-86,c+40,F-72); a.poly(0xffc862,c+35,F-70,c+45,F-70,c+43.5,F-55,c+36.5,F-55,ink=2.2); a.poly(0x4a4d52,c+33,F-70,c+40,F-78,c+47,F-70,ink=1.6)   # фонарь
    a.poly(0x3a2414,c-59,F,c+59,F,c+59,0,c-59,0,ink=2); [a.plank(c-58+i*11.7,11.2,F+2,0,HONEY,.3) for i in range(10)]
    for i in range(4): yy=-3-i*9; w=45-i*4; a.poly(HONEY[2],c-w,yy-6,c+w,yy-6,c+w,yy+5,c-w,yy+5,ink=2); a.beam(6.5,c-w-3,yy-5,c+w+3,yy-5,wood=HONEY)   # ступени
    a.poly(RED3,c-13,F-4,c+13,F-4,c+17,2,c-17,2,ink=1.2); [a.line(CREAM,2,c+s*(10+d*4),F-4+d*36,c+s*(10+d*4+3),F+8+d*30,t=0) for s in(-1,1) for d in(0,.33,.66)]; [a.line(0x84241d,1.6,c-15,F+5+i*9,c+15,F+5+i*9,t=0) for i in range(3)]   # половичок
    a.beam(8,c-61,F,c-40,F,wood=HONEY); a.beam(8,c+40,F,c+61,F,wood=HONEY)
    for s in(-1,1):   # перильца по бокам от ступеней и столбы
        [a.beam(4.4,c+s*q,F-3,c+s*q,F-24,wood=HONEY) for q in(44,50)]; a.beam(6,c+s*39,F-26,c+s*59,F-26,wood=HONEY); post3(a,c+s*56,2,-126,9); a.beam(6.4,c+s*55,-112,c+s*41,-126,wood=HONEY)
        a.beam(7,c+s*47,2,c+s*47,F+14,wood=HONEY); a.dot(HONEY[1],c+s*47,F+9,5.6,ink=1.8)
    q=a.path((c,-180,c+75,-128,c+75,-119,c-75,-119,c-75,-128),True); shingles(a,q,c-84,c+84,-180,-118,11,9)
    a.poly(HONEY[0],c-40,-124,c,-152,c+40,-124,ink=2.2); a.poly(TEAL,c-30,-126,c,-146,c+30,-126); [a.line(GOLD3,1.8,c,-127,c+17*math.cos(t),-127-17*math.sin(t),t=0) for t in(math.pi*i/8 for i in range(1,8))]; a.dot(GOLD3,c,-127,7.4,ink=1.6)   # солнышко
    [lace(a,c+s*5,-174,c+s*73,-126,6,6,7) for s in(-1,1)]; [a.beam(9,c-s*4,-184,c+s*81,-123,wood=HONEY) for s in(-1,1)]; lace(a,c-68,-118,c+68,-118,11,7,7); a.dot(GOLD3,c,-185,5,ink=1.8)
    # лавочка с котом под окном, цветы под другим
    [a.beam(6,q,2,q,-16,wood=HONEY) for q in(78,132)]; a.beam(8,68,-19,142,-19,wood=HONEY)
    g=0xd98a3c; a.line(INK,8.6,124,-25,134,-24,139,-30,135,-36); a.line(g,5.4,124,-25,134,-24,139,-30,135,-36); a.poly(g,88,-23,86,-34,96,-42,112,-43,124,-38,129,-28,126,-23,ink=2.2,t=.18); [a.line(0xa85c20,2.2,q,-41+abs(q-108)*.08,q+2,-33) for q in(102,109,116)]
    a.poly(g,76,-42,76,-51,82,-46,88,-46,94,-51,94,-41,91,-32,85,-29,79,-32,ink=2.2,t=.1); [a.line(INK,1.4,85+s*5-2,-39,85+s*5,-37.6,85+s*5+2,-39) for s in(-1,1)]; a.dot(0xe0788a,85,-35.6,1.5); a.dot(CREAM,82.6,-33.4,2.3); a.dot(CREAM,87.4,-33.4,2.3)
    for q in range(-150,-78,9): h=a.R(14,24); a.line(0x5c8238,2,q,2,q+a.R(-3,3),-h); a.poly(0x7f9a48,q,-h*.4,q+6,-h*.6,q+2,-h*.3); [a.dot(col,q+4*math.cos(t),-h+4*math.sin(t),2.7,ink=.7) for col in(a.r.choice((0xe0485a,0xf4efe0,0xf0a848,0x8a7ad0)),) for t in(i*math.tau/5 for i in range(5))]; a.dot(GOLD3,q,-h,2)
    # поленница под навесом
    for r_ in range(5): [(a.dot(0xd9ae72,-210+i*15+(7 if r_%2 else 0),-7-r_*13,7.4,ink=1.8),a.dot(0xb5834c,-210+i*15+(7 if r_%2 else 0),-7-r_*13,4.6),a.dot(0xd9ae72,-210+i*15+(7 if r_%2 else 0),-7-r_*13,1.8)) for i in range(3)]
    [a.beam(5.6,q,2,q,-84,wood=HONEY) for q in(-222,-166)]; a.beam(9,-230,-78,-158,-94,wood=HONEY)
    a.shroom(-236,5,18); a.shroom(196,5,15)
    for i in range(150): xx=a.R(-236,200); (xx<c-56 or xx>c+56) and a.line(a.r.choice((0x7f9a48,0x56783a,0x40602f)),1.9,xx,8,xx+a.R(-4,4),a.R(-9,0),t=0)
    a.c.restore()

def well3(a,x,y):   # третий колодец: точёные столбы, крыша из лемеха, колесо вместо крутилки
    a.dot(0x16240f,x,y+5,74,9,a=130)
    for s in(-1,1): post3(a,x+s*40,y-8,y-106,9)
    a.beam(15,x-42,y-68,x+44,y-68,wood=HONEY); [a.line(0xe2c88e,2.6,x-17+i*5,y-75,x-15+i*5,y-61) for i in range(8)]; a.line(INK,3.6,x+2,y-62,x+2,y-44); a.line(0xe2c88e,2,x+2,y-62,x+2,y-44)
    a.poly(TEAL,x-11,y-42,x+15,y-42,x+12,y-14,x-8,y-14,ink=2); [a.line(GOLD3,2.4,x-10+d,y-36+d*4,x+14-d,y-36+d*4) for d in(0,3)]; a.line(INK,2.4,x-11,y-42,x+2,y-50,x+15,y-42,t=.2)
    a.poly(0x0d0a08,x-46,y-37,x+46,y-37,x+42,y-24,x-42,y-24); q=x-58
    while q<x+53: w=min(a.R(15,24),x+58-q); a.poly(mixc(0x9a9a90,0x6a6a66,a.R(0,1)),q,y-5,q+w-1,y-6,q+w-1,y+8,q,y+8,ink=1.4,t=.14); q+=w
    for i in range(3): yy=y-31+i*11.5; a.beam(11.5,x-52,yy,x+52,yy,wood=HONEY); [(a.dot(0xd9ae72,x+s*(52+(i%2)*3),yy,5.8,6.2,ink=1.6),a.dot(0xb5834c,x+s*(52+(i%2)*3),yy,3.6)) for s in(-1,1)]
    [a.poly((RED3,TEAL)[i%2],x-40+i*16,y-19.5,x-34+i*16,y-25.5,x-28+i*16,y-19.5,x-34+i*16,y-13.5,ink=1) for i in range(5)]
    q=a.path((x-70,y-100,x,y-150,x+70,y-100,x+66,y-90,x-66,y-90),True); shingles(a,q,x-76,x+76,y-150,y-90,10,8)
    [lace(a,x+s*4,y-146,x+s*70,y-99,6,5,6) for s in(-1,1)]; [a.beam(7.4,x,y-153,x+s*75,y-99,wood=HONEY) for s in(-1,1)]; lace(a,x-62,y-91,x+62,y-91,11,6,6)
    a.poly(HONEY[1],x-5,y-151,x,y-168,x+5,y-151,ink=2); a.dot(GOLD3,x,y-170,4.6,ink=1.6)
    wx,wy=x+60,y-68   # колесо
    [a.line(c,w,wx,wy,wx+21*math.cos(t),wy+21*math.sin(t),t=0) for c,w in((INK,6),(HONEY[1],3)) for t in(i*math.tau/8+.2 for i in range(8))]
    for c,w in((INK,9),(RED3,5.4)): a.c.drawCircle(wx,wy,22,a.p(c,w))
    a.dot(GOLD3,wx,wy,5.4,ink=2); [(a.line(INK,6.4,wx+21*math.cos(t),wy+21*math.sin(t),wx+30*math.cos(t),wy+30*math.sin(t),t=0),a.line(HONEY[1],3.4,wx+21*math.cos(t),wy+21*math.sin(t),wx+29*math.cos(t),wy+29*math.sin(t),t=0)) for t in(i*math.tau/8+.2 for i in range(8))]
    a.poly(HONEY[0],x-86,y-22,x-61,y-22,x-64,y+5,x-83,y+5,ink=2); a.dot(0x5d8a94,x-73.5,y-22,12.5,3.6,ink=2); a.dot(0xa8d0d4,x-77,y-23,4,1); [a.line(GOLD3,2.2,x-85+d*.6,y-22+d*6,x-62-d*.6,y-22+d*6) for d in(1.2,3.4)]; a.line(INK,2.4,x-86,y-22,x-73,y-38,x-61,y-22,t=.2)
    for i in range(46): g=x+a.R(-90,70); a.line(a.r.choice((0x7f9a48,0x56783a,0x40602f)),1.9,g,y+13,g+a.R(-4,4),y+a.R(-2,6),t=0)

# ── третья изгородь: штакетник, столбы с расписными шапочками ──
def pickets(a,x0,y0,x1,y1,n,s0=1.,s1=1.,sag=()):
    at=lambda k:(x0+(x1-x0)*k,y0+(y1-y0)*k,s0+(s1-s0)*k); steep=abs(y1-y0)>abs(x1-x0)*.5; many=n*(3 if steep else 5)
    for h in(40,16): a.beam(5.4*(s0+s1)/2,x0,y0-h*s0,x1,y1-h*s1,wood=HONEY)
    for i in range(many):
        if i%(many//n)==0: continue
        x,y,s=at(i/many); w=4.6*s; h=(48+3.4*math.cos((i%(many//n)-(many//n)/2)*1.2))*s
        a.poly(HONEY[0],x-w,y-3,x-w,y-h,x,y-h-8*s,x+w,y-h,x+w,y-3,ink=1.8); a.line(HONEY[1],2.2*s,x-w*.35,y-h+1,x-w*.35,y-5,a=190); a.poly(CREAM,x-w+.6,y-h+1,x,y-h-7*s,x+w-.6,y-h+1,x,y-h+5*s); [a.dot(0xb4b8bc,x,y-q*s,1.2*s) for q in(40,16)]
    for i in range(n+1):
        x,y,s=at(i/n); w=6.4*s; a.poly(HONEY[0],x-w,y+4,x-w,y-60*s,x+w,y-60*s,x+w,y+4,ink=2.1); a.line(HONEY[1],2.8*s,x-w*.4,y-57*s,x-w*.4,y+1,a=190); a.line(HONEY[2],2.2*s,x+w*.6,y-57*s,x+w*.6,y+1,a=170)
        a.line(RED3,3*s,x-w,y-52*s,x+w,y-52*s,t=0); a.poly(TEAL,x-w-3.4*s,y-59*s,x,y-73*s,x+w+3.4*s,y-59*s,ink=2); a.dot(GOLD3,x,y-74*s,2.8*s,ink=1.2)
    for i in range(int(many*4)): x,y,s=at(a.R(-.01,1.01)); a.line(a.r.choice((0x7f9a48,0x56783a,0x40602f)),1.9,x,y+7,x+a.R(-4,4),y-a.R(2,11)*s,t=0)

KINDS=[poles,rails,pickets]; WELLS=[well,well2,well3]
# Изгородь по кругу от калитки: ближняя левая, передняя, правая, задняя, дальняя левая. done — какая доля уже новая
def ring():
    bl,br,fl,fr=(YARD[k] for k in('bl','br','fl','fr')); at=lambda k:(bl[0]+(fl[0]-bl[0])*k,bl[1]+(fl[1]-bl[1])*k)
    return [(at(.64),fl),(fl,fr),(fr,br),(br,bl),(bl,at(.30))]
def around(done):   # где сейчас бежит облачко
    R=ring(); D=[math.dist(p,q) for p,q in R]; left=done*sum(D)
    for (p,q),d in zip(R,D):
        if left<=d: return p[0]+(q[0]-p[0])*left/d,p[1]+(q[1]-p[1])*left/d
        left-=d
    return R[-1][1]
def fence(a,part,old,new,done):   # сторона целиком: где облачко пробежало, там уже новая
    R=ring(); D=[math.dist(p,q) for p,q in R]; k=min(1,max(0,(done*sum(D)-sum(D[:part]))/D[part])); (p,q)=R[part]; big=lambda v:.78+.27*(v[1]-574)/120
    n=(1,13,4,10,1)[part]; m=(1,11,3,8,1)[part]; sag=((),(8,),(),(1,),())[part]; mid=(p[0]+(q[0]-p[0])*k,p[1]+(q[1]-p[1])*k); far=1500
    for kind,part_new in((KINDS[old],False),(KINDS[new],True)):
        if (part_new and k==0) or (not part_new and k==1): continue
        a.c.save()
        if 0<k<1:
            up=part in(2,4) and q[1]<p[1]; box=skia.Rect.MakeLTRB(-far,-far,mid[0],far) if (q[0]>p[0])==part_new else skia.Rect.MakeLTRB(mid[0],-far,far,far)
            a.c.clipRect(box)
        kind(a,*p,*q,n if kind is poles else m,big(p),big(q),sag); a.c.restore()
def smoke(a,x,y):
    for i in range(26): k=i/25; a.c.drawCircle(x+11*k*math.sin(i*.42)-52*k*k,y-175*k,5+20*k,skia.Paint(AntiAlias=True,Color=C(0xf4e6d4,int(66*(1-k)+5)),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,4+7*k)))

# ── лес, из которого он выходит ──
def pine(a,i,x,y,h,dark,blur=0,alpha=255):
    im=TRUNKS[i]; k=h/im.height(); w=im.width()*k; a.c.drawImageRect(im,skia.Rect.MakeXYWH(x-w/2,y-h,w,h),SM,skia.Paint(ColorFilter=skia.ColorFilters.Blend(C(0x10201c,dark),skia.BlendMode.kSrcATop),ImageFilter=skia.ImageFilters.Blur(blur,blur) if blur else None))
def forest(a):   # густой слева, к поляне редеет
    r=random.Random(21); T=[]; x=-1480
    while x<240: T.append((r.uniform(574,606),x,r.randrange(4),r.uniform(430,640))); x+=r.uniform(34,64) if x<-250 else r.uniform(62,130)
    for y,x,i,h in sorted(T):
        pine(a,i,x,y,h,int(130-(y-574)*2)); [a.line(r.choice((0x56783a,0x40602f,0x6d8a44)),2,g,y+6,g+r.uniform(-4,4),y-r.uniform(4,15),t=0) for g in [x+r.uniform(-24,24) for _ in range(18)]]
    for x in(-1200,-860,-640,-330,-90): a.shroom(x,WAY-24,r.uniform(12,19),r.choice((0xb8322a,0xa5662e)),True)
def near(a,cam):   # стволы у самой камеры: проносятся мимо
    for i,x in enumerate((-1900,-1560,-1240,-820,-420,-60)): pine(a,i%4,x-cam*1.35+60,H+110,1020,215,2.2)

# ── монеты и пыль ──
COIN=skia.Image.open(os.path.join(ROOT,'Assets','World','CollectNew','coin.png'))
def coins(a,x0,y0,x1,y1,n=17):
    for i in range(n):
        k=i/(n-1); x=x0+(x1-x0)*k; y=y0+(y1-y0)*k-4*250*k*(1-k)+a.R(-9,9); w=(.35+.65*abs(math.cos(i*1.1)))*24; a.glow(0xffd060,90,x,y,24); a.c.drawImageRect(COIN,skia.Rect.MakeWH(COIN.height(),COIN.height()),skia.Rect.MakeXYWH(x-w/2,y-12,w,24),SM)
def cloud(a,L,r,skip=0):   # клубы сливаются в одно облако
    for x,y,s in L: a.dot(INK,x,y,s+2.6)
    for x,y,s in L: a.dot(0xb79f82,x,y,s)
    for x,y,s in L: a.dot(0xdcc8a8,x-s*.07,y-s*.12,s*.86)
    for x,y,s in L: a.c.drawCircle(x-s*.2,y-s*.28,s*.62,skia.Paint(AntiAlias=True,Color=C(0xf6ead2),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,s*.16)))
    for x,y,s in L[skip:]:   # завитки
        if r.random()<.45: q=skia.Path(); q.addArc(skia.Rect.MakeLTRB(x-s*.55,y-s*.55,x+s*.55,y+s*.55),r.uniform(180,230),r.uniform(90,150)); a.c.drawPath(q,a.p(0x8f785e,2.2,170))
def dust(a,k,seed=5):   # k — насколько разрослось облако: клубы сливаются в одно
    r=random.Random(seed); L=[(X+d*(1+.55*k),GY-h*k,s*(.45+.75*k)) for d,h,s in((0,150,92),(-86,96,84),(88,100,86),(-20,60,96),(-128,34,70),(130,36,72),(40,214,66),(-46,210,58))] if k>.5 else []
    for i in range(int(16+20*k)):
        g=math.pi+math.pi*(i+.5)/int(16+20*k)+r.uniform(-.06,.06); L.append((X+math.cos(g)*(138+128*k),GY-8*k+math.sin(g)*(26+236*k),r.uniform(20,32)*(.6+.8*k)))
    L+=[(X-150-118*k+i*(300+236*k)/11,GY+4+r.uniform(-4,5),r.uniform(20,30)*(.7+.5*k)) for i in range(12)]
    cloud(a,L,r,8 if k>.5 else 0)
    for i in range(int(16*k)):   # щепки, доски и звёздочки
        g=r.uniform(-2.9,-.25); d=r.uniform(290,345)*k; x,y=X+math.cos(g)*d*1.05,GY-20+math.sin(g)*d; a.c.save(); a.c.translate(x,y); a.c.rotate(r.uniform(0,180))
        if i%3: a.beam(8,-17,0,17,0,wood=LOG,nails=True)
        else: a.poly(0xffd860,*[v for q in range(10) for v in(math.cos(q*.628)*(13 if q%2==0 else 5.5),math.sin(q*.628)*(13 if q%2==0 else 5.5))],ink=1.6)
        a.c.restore()

def trail(a,done,seed=8):   # облачко бежит вдоль забора, за ним оседает пыль
    r=random.Random(seed); L=[]
    for i in range(16): x,y=around(max(0,done-i*.0065)); f=1-i/17; s=(.7+.35*(y-574)/120); L.append((x+r.uniform(-9,9),y-r.uniform(4,58)*s*f,r.uniform(17,29)*s*(.45+.55*f)))
    cloud(a,L,r)
    x,y=around(done)
    for i in range(7): g=r.uniform(-2.8,-.3); a.c.save(); a.c.translate(x+math.cos(g)*62,y-34+math.sin(g)*58); a.c.rotate(r.uniform(0,180)); a.beam(4.6,-13,0,13,0,wood=OLD); a.c.restore()
def feather(a,x,y,g,c): a.c.save(); a.c.translate(x,y); a.c.rotate(g); a.poly(c,0,-9,4,-2,1,9,-4,-1,ink=1.4,t=.16); a.c.restore()

# ── кадр целиком ──
HUTS=[(hut,(88,-222)),(hut2,(87,-272)),(hut3,(91,-356))]                          # дом и откуда идёт дым
def hero(a,x,jump=0.):   # jump — отскочил от испуга
    if len(sys.argv)<2: return
    im=skia.Image.open(sys.argv[1]); px=im.toarray()[:,:,3]; ys=px.any(1).nonzero()[0]; xs=px.any(0).nonzero()[0]; s=114/(ys[-1]-ys[0]); w=(xs[-1]-xs[0])*s
    a.dot(0x16240f,x,WAY,34-14*jump,6-2*jump,a=130); a.c.save(); a.c.translate(x,WAY-30*jump); a.c.rotate(-19*jump); a.c.drawImageRect(im,skia.Rect.MakeLTRB(xs[0],ys[0],xs[-1]+1,ys[-1]+1),skia.Rect.MakeXYWH(-w/2,-114,w,114),SM); a.c.restore()
    if jump:
        for g in(-150,-120,-90,-60): c,q=math.cos(math.radians(g)),math.sin(math.radians(g)); a.line(INK,6,x-22+c*76,WAY-92+q*76,x-22+c*94,WAY-92+q*94,t=0); a.line(0xfff0c0,3,x-22+c*76,WAY-92+q*76,x-22+c*94,WAY-92+q*94,t=0)
        for i in range(3): a.line(0xf4e6d4,3,x+36+i*13,WAY-22-i*17,x+66+i*13,WAY-22-i*17,a=170,t=0)
def shot(cam=0,at=470,text='',flying=False,cloud=0.,k=1.5,home=0,old=0,new=0,done=0.,jump=0.,bird=None):
    a=Art(7,W,H,0,0,k); a.c.save(); a.c.translate(0,-DY); background(a,cam); a.c.save(); a.c.translate(-cam,0); path(a); forest(a)
    fence(a,3,old,new,done); fence(a,4,old,new,done); fence(a,2,old,new,done); hay(a,1052,602); sunflowers(a,896,606)
    house,(sx,sy)=HUTS[home]; smoke(a,X+sx,GY+sy); house(a,X)
    if cloud: dust(a,cloud)
    if 0<done<1 and around(done)[1]<WAY: trail(a,done)
    hero(a,at,jump)
    if flying: coins(a,at+22,WAY-52,X,GY-190)
    WELLS[new if done>=.45 else old](a,964,646); fence(a,0,old,new,done); fence(a,1,old,new,done)
    if 0<done<1 and around(done)[1]>=WAY: trail(a,done)
    if bird: rooster(a,bird[0],bird[1],1.1); [feather(a,bird[0]+dx,bird[1]+dy,g,c) for dx,dy,g,c in((-40,6,30,0x2c6a58),(-14,24,-50,0xe89a34),(26,18,80,0xa8421f),(44,-6,10,0xe89a34))]
    else: rooster(a,1120,653 if (new if done>=.6 else old)==0 else 640,1.1)
    if new>1: hen(a,846,704,0,1.); hen(a,1010,706,1,0.,True)
    a.c.restore(); near(a,cam); r=random.Random(int(cam)+3)
    for i in range(520): x=r.uniform(0,W); a.line(r.choice((0x1c2f1c,0x2a4526,0x3a5a2e)),r.uniform(2,3.4),x,H+20,x+r.uniform(-8,8),H-r.uniform(-8,16),t=0)
    a.c.restore()
    a.c.drawRect(skia.Rect.MakeWH(W,H),skia.Paint(Shader=skia.GradientShader.MakeRadial((W/2,H*.5),760,[C(0,0),C(0,0),C(0x0a0c14,165)],[0,.58,1])))
    for y in(0,H-BAR): a.c.drawRect(skia.Rect.MakeXYWH(0,y,W,BAR),a.p(0))
    if text: f=skia.Font(skia.Typeface.MakeFromFile(os.path.join(ROOT,'UI','Wood','fonts','Kurale-Regular.ttf')),30); a.c.drawString(text,W/2-f.measureText(text)/2,H-BAR/2+10,f,a.p(0xf2e2c0))
    return a.s.makeImageSnapshot()
def story(name,frames):
    o=skia.Surface(1920,1080); c=o.getCanvas(); [c.drawImageRect(shot(**q,k=.75),skia.Rect.MakeXYWH(i%2*962,i//2*542,958,538),SM) for i,q in enumerate(frames)]; o.makeImageSnapshot().save(os.path.join(HERE,name+'.png'),skia.kPNG)
if '3' in sys.argv[2:]: shot(at=440,home=2,old=2,new=2,text='Наконец-то дома!').save(os.path.join(HERE,'home_design_3.png'),skia.kPNG); sys.exit()   # один новый дом
save=lambda name,**q: shot(**q).save(os.path.join(HERE,name+'.png'),skia.kPNG)
save('home_design',at=468,text='Вот и дома…'); save('home_design_2',at=440,home=1,old=1,new=1,text='Наконец-то дома!')
story('home_story',(dict(cam=-1120,at=-620,text='Светает…'),dict(cam=-420,at=60),dict(at=468,text='Вот и дома…'),dict(at=468,flying=True)))
story('home_story_2',(dict(at=405,cloud=1.,jump=1.),dict(at=400,home=1,new=1,done=.30),dict(at=400,home=1,new=1,done=.50,bird=(1096,556)),dict(at=440,home=1,new=1,old=1,text='Наконец-то дома!')))
print('готово')
