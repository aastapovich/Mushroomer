# «В корзине остался один-единственный гриб. Гриб подмигнул.» — корзина крупно в темноте.
# Части для игры:  python3 tools/story/basket_wink.py parts   → Assets/Story/Basket: гриб без пятен и лица, листья, узор плетения, луч.
#   Корзина в игре поворачивается, поэтому плетение, жгуты, пятна и лицо рисует код по этим же числам: UI/Story/basket_shot.gd, wicker_basket.gd
# Кадр для автора: python3 tools/story/basket_wink.py ПАПКА   → basket_wink.png
import os,sys
OUT_DIR=sys.argv[1]; PARTS=OUT_DIR=='parts'; SRC4=os.path.join(os.path.dirname(os.path.abspath(__file__)),'izba_alive.py'); sys.argv=['',OUT_DIR]; __file__=SRC4
exec(open(SRC4,encoding='utf-8').read().split('# ── кадр ──')[0].replace("math.sin(math.pi*min(1,.18+t*.82))**.7","math.sin(math.pi*t)**.8"))
K=2; CX,RIM=640,452; RX,RY=262,58; R4=random.Random(7)
STRAW,ST_D,ST_L,ST_DD=C(0xc8924a),C(0x8a5a28),C(0xeabf78),C(0x54331a)
def shade_at(th,low=0.):    # свет падает справа сверху
    k=clamp(.62+.42*math.sin(th)-.22*math.sin(th)**8-low*.3); return skia.ColorSetRGB(*[int(mix(u,v,k)) for u,v in zip((0x5e,0x3a,0x1c),(0xe2,0xb0,0x66))])
def wide(y): return mix(RX,164,clamp((y-RIM)/340)**1.25)       # книзу уже
def on(th,y): return CX+wide(y)*math.sin(th),y+RY*math.cos(th)*mix(1,.8,clamp((y-RIM)/340))
def weave(a):
    e=[on(math.radians(g),RIM) for g in range(-90,91,6)]; b=[on(math.radians(g),RIM+340) for g in range(90,-91,-6)]; q=a.path([c for p in e+b for c in p],True,False); a.c.drawPath(q,a.p(INK,15)); a.c.drawPath(q,a.p(ST_DD)); a.clip(q)
    for r in range(15):
        y=RIM+10+r*23
        for i in range(-9,10):
            g=i*12+(6 if r%2 else 0); t0,t1=[math.radians(clamp(g+d,-90,90)) for d in(-6.6,6.6)]
            if t1-t0<.05: continue
            m=(t0+t1)/2; p=[on(t0,y-7),on(m,y-12),on(t1,y-7),on(t1,y+8),on(m,y+12),on(t0,y+8)]; v=[c for z in p for c in z]; a.L(INK,5,*v,*v[:2]); a.F(shade_at(m,r/15),*v)
            h=[on(mix(t0,t1,.2),y-5),on(m,y-7),on(mix(t0,t1,.8),y-5)]; a.L(alpha(ST_L,120*clamp(.3+math.sin(m))),3,*[c for z in h for c in z]); w=[on(mix(t0,t1,.15),y+4),on(m,y+6),on(mix(t0,t1,.85),y+4)]; a.L(alpha(ST_DD,110),2.4,*[c for z in w for c in z])
    a.end()
def braid(a,pts,w,n):    # плетёный жгут вдоль линии
    a.L(INK,w+13,*[c for p in pts for c in p]); a.L(ST_D,w,*[c for p in pts for c in p]); m=len(pts)-1
    for i in range(n):
        f=lambda t: (lambda j,k: (mix(pts[j][0],pts[j+1][0],k),mix(pts[j][1],pts[j+1][1],k)))(min(m-1,int(t*m)),t*m-min(m-1,int(t*m)))
        t=(i+.5)/n; (x0,y0),(x1,y1)=f(max(0,t-.9/n)),f(min(1,t+.9/n)); d=math.hypot(x1-x0,y1-y0) or 1; nx,ny=-(y1-y0)/d,(x1-x0)/d; s=w*.36
        lit=clamp((x0-CX)/RX*.5+.55); col=skia.ColorSetRGB(*[int(mix(u,v,lit)) for u,v in zip((0x7a,0x4c,0x22),(0xf0,0xc6,0x80))]); v=(x0+nx*s,y0+ny*s,(x0+x1)/2,(y0+y1)/2,x1-nx*s,y1-ny*s); lock(a,INK,w*.86,*v); lock(a,col,w*.62,*v)
def back_rim(a): braid(a,[on(math.radians(g),RIM) for g in range(90,271,6)],20,26)
def front_rim(a): braid(a,[on(math.radians(g),RIM) for g in range(-88,89,4)],30,24)
def handle(a): braid(a,[(CX-248*math.cos(t),RIM-6-300*math.sin(t)) for t in(j*math.pi/40 for j in range(41))],34,34)
def inside(a):
    q=skia.Path(); q.addOval(skia.Rect.MakeLTRB(CX-RX,RIM-RY,CX+RX,RIM+RY)); a.c.drawPath(q,a.p(C(0x24140a))); a.clip(q); soft(a,C(0xffb050),70,CX,RIM,170,46)
    for x,y,g,c in((-170,10,-20,0x5c7f3a),(-120,26,30,0x46682e),(150,18,-35,0x5c7f3a),(196,2,15,0x8a6a2a),(100,34,10,0x46682e),(-60,40,-12,0x8a6a2a)): leaf(a,CX+x,RIM+y,g,1.25,c)
    a.end()
def leaf(a,x,y,g,k,c): a.at(x,y,k,g); a.O(C(c),-30,0,-12,-13,14,-10,32,2,12,11,-14,10,ink=5); a.L(C(0x20300f,160),2.2,-24,0,26,2); [a.L(C(0x20300f,110),1.6,d,0,d+8,s*7) for d in(-12,0,12) for s in(-1,1)]; a.c.restore()
def wink(a):
    ex,ey=-19,32; a.D(INK,ex,ey,13.5,15.5); a.D(C(0xfffaf0),ex,ey,10.6,12.6); a.D(C(0x3a1d0c),ex+3,ey+1,6.8,8); a.D(INK,ex+3,ey+1,4,5); a.D(C(0xffffff),ex+6,ey-3,2.5,2.7); a.D(C(0xffffff,170),ex,ey+5,1.3,1.3)
    a.L(INK,4.2,ex-13,ey-20,ex-2,ey-25,ex+10,ey-21)
    wx=22; a.L(INK,5.6,wx-13,ey+1,wx-4,ey+7,wx+6,ey+6,wx+14,ey-2); [a.L(INK,2.8,wx+x,ey+y,wx+x+u,ey+y+v) for x,y,u,v in((12,1,5,4),(6,6,3,6),(-2,7,-1,6))]; a.L(INK,4.2,wx-10,ey-11,wx+1,ey-14,wx+13,ey-9)
    a.L(C(0x9c5638),2.2,wx-14,ey+15,wx-2,ey+18,wx+12,ey+14)
    q=a.path((-20,60,0,65,24,55,16,73,0,77,-13,71),True); a.c.drawPath(q,a.p(INK,6)); a.c.drawPath(q,a.p(C(0x5a1712))); a.clip(q); a.D(C(0xd2685a),2,77,12,6); a.end(); a.L(INK,4,-25,57,-20,60); a.L(INK,4,24,55,29,50)
def mushroom(a,face=True,tilt=-5):    # точка 0,0 — под шляпкой
    a.at(CX,RIM-128,1.18,tilt); CREAM_,CR_D=C(0xf3e4c4),C(0xb99a70)
    q=a.O(CREAM_,-46,-8,-50,40,-58,96,-54,150,54,150,60,96,50,40,46,-8,ink=9); a.clip(q); soft(a,C(0x7a4a2a),190,-58,70,44,110); soft(a,C(0x5a2a1a),200,0,-4,80,26); soft(a,C(0xfff6de),200,28,60,22,60)
    [a.L(alpha(CR_D,150),2.4,x,96,x-2,118,x+1,146) for x in(-34,-14,12,33)]; [soft(a,C(0xe0785a),150,x,60,17,11) for x in(-32,34) if face]; a.end()
    # юбочка
    q=a.O(C(0xfff3d8),-54,86,-30,76,0,79,32,76,56,86,64,104,48,98,38,110,24,99,8,112,-8,100,-24,111,-38,98,-52,107,-64,101,ink=7); a.clip(q); [a.L(alpha(CR_D,170),2,x*.8,80,x,104) for x in range(-54,60,12)]; soft(a,C(0x7a4a2a),120,-50,96,30,20); a.end()
    # лицо: один глаз хитро глядит, другим подмигнул. В игре его рисует код
    if face: wink(a)
    # шляпка
    q=a.O(C(0xcf2f26),-122,2,-116,-42,-84,-88,-34,-112,24,-113,80,-90,114,-44,122,2,92,16,40,10,0,8,-44,10,-94,16,ink=10); a.clip(q)
    soft(a,C(0x4a0a10),220,-110,-10,96,90); soft(a,C(0xff7a4a),200,56,-76,60,34); a.F(C(0x7a1414),-130,0,-90,3,0,-4,90,3,130,0,120,24,-120,24)
    for x,y,rx,ry,g in() if not face else((-70,-52,17,13,-30),(-22,-88,16,10,-8),(34,-62,22,17,6),(84,-36,14,14,30),(-28,-34,15,11,-6),(74,-82,9,6,30),(8,-24,8,6,0),(-100,-18,9,10,-20),(56,-12,11,7,8)): a.at(x,y,1,g); a.D(C(0x5a0e12,130),-1.5,2.6,rx+1.5,ry+1.5); a.D(C(0xf2e6cc),0,0,rx,ry); a.D(C(0xffffff,170),rx*.2,-ry*.25,rx*.6,ry*.5); a.c.restore()
    a.end(); a.L(C(0xffd9b8,190),6,30,-101,66,-88,90,-64); a.c.restore()
R_=skia.Rect.MakeXYWH
def glow(col,al,x,y,r,mode=skia.BlendMode.kScreen): c.drawCircle(x,y,r,skia.Paint(BlendMode=mode,Shader=skia.GradientShader.MakeRadial((x,y),r,[C(col,al),C(col,int(al*.42)),C(col,0)],[0,.45,1])))
def night():    # темнота и луч луны. Луч начинается выше кадра: на экране 4:3 видно и там
    c.clear(C(0x05040a)); glow(0x2b3f63,190,CX+40,330,560); glow(0xb8742c,120,CX+10,330,330)
    c.save(); q=skia.Path(); [q.moveTo(*p) if i==0 else q.lineTo(*p) for i,p in enumerate(((744,-260),(840,-260),(900,900),(280,900)))]; q.close(); c.drawPath(q,skia.Paint(MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,26),BlendMode=skia.BlendMode.kScreen,Shader=skia.GradientShader.MakeLinear([(820,60),(640,640)],[C(0x8fa8d8,95),C(0x8fa8d8,16)]))); c.restore()
def lit(im,box,k):    # светло в луче, темнее к краям
    m=skia.Surface(im.width(),im.height()); d=m.getCanvas(); d.drawImage(im,0,0); d.scale(k,k); d.translate(-box[0],-box[1])
    d.drawRect(R_(box[0],box[1],box[2]-box[0],box[3]-box[1]),skia.Paint(BlendMode=skia.BlendMode.kModulate,Shader=skia.GradientShader.MakeRadial((CX+30,320),420,[C(0xfff2dc),C(0xd8b49a),C(0x5a4a66)],[0,.45,1])))
    d.resetMatrix(); d.drawImage(im,0,0,skia.SamplingOptions(),skia.Paint(BlendMode=skia.BlendMode.kDstIn)); return m.makeImageSnapshot()
def leaves(b): leaf(b,CX-150,RIM+30,-24,1.5,0x5c7f3a); leaf(b,CX+176,RIM+22,28,1.3,0xb0742a)
STEP=55.    # 12 градусов корзины посередине
def tile(a):    # узор плетения на развёртке: повторяется каждые 12 градусов
    a.rect(ST_DD,-10,-10,STEP+10,360)
    for r in range(15):
        for i in range(-1,3):
            m=(i+(.5 if r%2 else 0))*STEP; y=10+r*23; f=lambda g,dy: (m+g/12*STEP,y+dy); p=[f(-6.6,-7),f(0,-12),f(6.6,-7),f(6.6,8),f(0,12),f(-6.6,8)]; v=[c for z in p for c in z]; a.L(INK,5,*v,*v[:2]); a.F(C(0xe2b066),*v)
            a.L(alpha(C(0xfff0c8),110),3,*f(-4,-5),*f(0,-7),*f(4,-5)); a.L(alpha(ST_DD,110),2.4,*f(-4.6,4),*f(0,6),*f(4.6,4))
if PARTS:
    out=os.path.join(ROOT,'Assets','Story','Basket'); os.makedirs(out,exist_ok=True); box=(0,0,1280,820)
    a=Art(3,box,K); mushroom(a,False,0); im=lit(a.s.makeImageSnapshot(),box,K); al=im.toarray()[:,:,3]; ys,xs=al.any(1).nonzero()[0],al.any(0).nonzero()[0]; x0,y0=max(0,int(xs[0])-2)//2*2,max(0,int(ys[0])-2)//2*2
    im.makeSubset(skia.IRect.MakeLTRB(x0,y0,int(xs[-1])+3,int(ys[-1])+3)).save(os.path.join(out,'shroom.png'),skia.kPNG); print('shroom',(x0//2,y0//2))
    for n,col in(('green',0x5c7f3a),('dark',0x46682e),('brown',0x8a6a2a),('orange',0xb0742a)): a=Art(3,(-40,-24,40,24),4); leaf(a,0,0,0,1,col); a.s.makeImageSnapshot().save(os.path.join(out,'leaf_%s.png'%n),skia.kPNG)
    a=Art(3,(0,0,55,345),4); tile(a); a.s.makeImageSnapshot().save(os.path.join(out,'weave.png'),skia.kPNG)
    o=skia.Surface(840,520); c=o.getCanvas(); c.scale(.5,.5); c.translate(200,160); night(); c.drawRect(R_(-200,-160,1680,1040),skia.Paint(BlendMode=skia.BlendMode.kModulate,Shader=skia.GradientShader.MakeLinear([(-200,0),(1480,0)],[C(0),C(0xffffff),C(0xffffff),C(0)],[0,.25,.8,1]))); o.makeImageSnapshot().save(os.path.join(out,'night.png'),skia.kPNG); sys.exit()
o=skia.Surface(W*K,H*K); c=o.getCanvas(); c.scale(K,K); night()
a=Art(3,(0,0,W,H),K); handle(a); inside(a); back_rim(a); mushroom(a); weave(a)
front_rim(a); leaves(a); c.save(); c.resetMatrix(); c.drawImage(lit(a.s.makeImageSnapshot(),(0,0,W,H),K),0,0); c.restore()
for _ in range(34): x,y,g=R4.gauss(660,240),R4.uniform(100,620),R4.uniform(1,2.6); glow(0xffcf80,150,x,y,g*4); c.drawCircle(x,y,g*.7,skia.Paint(AntiAlias=True,Color=C(0xffe6b0,190)))
# блеск у подмигнувшего глаза
x,y=CX+88,RIM-100; q=skia.Path(); [q.moveTo(x+math.cos(t)*r,y+math.sin(t)*r) if i==0 else q.lineTo(x+math.cos(t)*r,y+math.sin(t)*r) for i,(t,r) in enumerate((j*math.pi/4-math.pi/2,(17 if j%2==0 else 4)) for j in range(8))]; q.close(); glow(0xfff0c0,150,x,y,30); c.drawPath(q,skia.Paint(AntiAlias=True,Color=C(0xfff8e0)))
c.drawRect(R_(0,0,W,BAR),skia.Paint()); c.drawRect(R_(0,H-BAR,W,BAR),skia.Paint()); f=skia.Font(FONT,27)
for i,t in enumerate(('В корзине остался один-единственный гриб.','Гриб подмигнул.')): c.drawString(t,640-f.measureText(t)/2,670+i*33,f,skia.Paint(AntiAlias=True,Color=C(0xf5e6c4)))
o.makeImageSnapshot().save(os.path.join(OUT_DIR,'basket_wink.png'),skia.kPNG)
