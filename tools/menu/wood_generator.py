# Детали деревянных меню: доски, брёвна, фонарь, грибы, плющ, свиток. Рисует картинки в UI/Wood/art.
# Запуск:  python3 -m pip install skia-python numpy  &&  python3 tools/menu/wood_generator.py
# Картинки вдвое крупнее, чем на экране (K = 2): чётко и на больших мониторах.
import skia, math, random, os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','UI','Wood','art'); os.makedirs(OUT,exist_ok=True)
K=2; PAD=24   # поля вокруг детали: в них тень
c=None
def part(name,w,h,draw,k=K,pad=PAD):
    global c
    surf=skia.Surface(int((w+pad*2)*k),int((h+pad*2)*k)); c=surf.getCanvas(); c.clear(skia.Color(0,0,0,0)); c.scale(k,k); c.translate(pad,pad); draw()
    surf.makeImageSnapshot().save(os.path.join(OUT,name+'.png'),skia.kPNG)
R=random.Random(11)
def col(r,g,b,a=255): return skia.Color(int(r),int(g),int(b),int(a))
def P(color=None,**k):
    p=skia.Paint(AntiAlias=True)
    if color is not None: p.setColor(color)
    if 'w' in k: p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(k['w']); p.setStrokeCap(skia.Paint.kRound_Cap); p.setStrokeJoin(skia.Paint.kRound_Join)
    if 'blur' in k: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,k['blur']))
    if 'sh' in k: p.setShader(k['sh'])
    if k.get('add'): p.setBlendMode(skia.BlendMode.kPlus)
    return p
def lin(x0,y0,x1,y1,cs,ps=None): return skia.GradientShader.MakeLinear([skia.Point(x0,y0),skia.Point(x1,y1)],cs,ps)
def rad(x,y,r,cs,ps=None): return skia.GradientShader.MakeRadial(skia.Point(x,y),r,cs,ps)
def smooth(pts,close=True):
    p=skia.Path(); n=len(pts)
    if close:
        m=lambda a,b:((a[0]+b[0])/2,(a[1]+b[1])/2); s=m(pts[-1],pts[0]); p.moveTo(*s)
        for i in range(n): e=m(pts[i],pts[(i+1)%n]); p.quadTo(*pts[i],*e)
        p.close()
    else:
        p.moveTo(*pts[0])
        for i in range(1,n-1): p.quadTo(*pts[i],(pts[i][0]+pts[i+1][0])/2,(pts[i][1]+pts[i+1][1])/2)
        p.lineTo(*pts[-1])
    return p
INK=col(18,11,8)
def glow(x,y,r,color,a=150):
    r0,g0,b0=color; c.drawCircle(x,y,r,P(sh=rad(x,y,r,[col(r0,g0,b0,a),col(r0,g0,b0,a*.35),col(r0,g0,b0,0)],[0,.4,1]),add=True))
# доска: кривые края, расколотые торцы, волокна, сучки, гвозди
def plank(cx,cy,w,h,ang,seed,light=0.0,moss=True):
    r=random.Random(seed); c.save(); c.translate(cx,cy); c.rotate(ang)
    top=[]; bot=[]; n=9
    bow=r.uniform(-3,3)
    for i in range(n):
        t=i/(n-1); x=-w/2+w*t; b=bow*math.sin(t*math.pi)
        top.append((x,-h/2+b+r.uniform(-2.6,2.6)+(3 if i in(0,n-1) else 0))); bot.append((x,h/2+b+r.uniform(-2.6,2.6)-(3 if i in(0,n-1) else 0)))
    def end(sx):
        out=[]; m=5
        for j in range(1,m): out.append((sx*(w/2+r.choice([-9,7,-4,11,2])*(1 if j%2 else .4)),-h/2+h*j/m+r.uniform(-2,2)))
        return out
    pts=top+end(1)+bot[::-1]+end(-1)[::-1]
    path=skia.Path(); path.moveTo(*pts[0]); [path.lineTo(*q) for q in pts[1:]]; path.close()
    e=skia.Paint(AntiAlias=True); e.setPathEffect(skia.CornerPathEffect.Make(6))
    sh=P(col(0,0,0,150),blur=7); sh.setPathEffect(skia.CornerPathEffect.Make(6)); c.save(); c.translate(3,8); c.drawPath(path,sh); c.restore()
    mix=lambda a,b:tuple(a[i]+(b[i]-a[i])*light for i in range(3))
    A=mix((104,72,47),(196,128,66)); B=mix((74,49,33),(142,86,42)); D=mix((46,30,21),(92,53,27))
    f=P(sh=lin(0,-h/2,0,h/2,[col(*A),col(*B),col(*D)],[0,.45,1])); f.setPathEffect(skia.CornerPathEffect.Make(6)); c.drawPath(path,f)
    c.save(); c.clipPath(path,True)
    knots=[(r.uniform(-.42,.42)*w,r.uniform(-.25,.25)*h,r.uniform(3.5,6.5)) for _ in range(2)]
    for i in range(max(5,int(h/6))):
        y=-h/2+h*(i+.5+r.uniform(-.3,.3))/max(5,int(h/6)); ph=r.uniform(0,6); pp=[]
        for k in range(28):
            x=-w/2-10+(w+20)*k/27; yy=y+math.sin(x*.018+ph)*2.2
            for kx,ky,kr in knots:
                d=(x-kx)/(kr*3.2); yy+=(1 if yy>=ky else -1)*kr*1.1*math.exp(-d*d)
            pp.append((x,yy))
        g=smooth(pp,False); c.save(); c.translate(0,1.4); c.drawPath(g,P(col(255,210,150,20+20*light),w=1)); c.restore()
        c.drawPath(g,P(col(25,14,8,r.choice([70,95,125])),w=r.choice([.9,1.2,1.7])))
    for kx,ky,kr in knots:
        for q,a in((1.5,60),(1,150),(.45,220)): c.drawOval(skia.Rect.MakeLTRB(kx-kr*q*1.3,ky-kr*q*.8,kx+kr*q*1.3,ky+kr*q*.8),P(col(30,16,9,a)))
    for sx in(-1,1):   # трещины от торцов
        y=r.uniform(-.3,.3)*h; L=r.uniform(22,48); c.drawPath(smooth([(sx*(w/2+12),y),(sx*(w/2-L*.5),y+3),(sx*(w/2-L),y-1)],False),P(col(14,8,5,220),w=2.2))
    rim=P(col(255,205,140,70+60*light),w=2.5); c.save(); c.translate(0,2.6); rim.setPathEffect(skia.CornerPathEffect.Make(6)); c.drawPath(path,rim); c.restore()
    c.drawRect(skia.Rect.MakeLTRB(-w,h*.22,w,h),P(sh=lin(0,h*.22,0,h*.55,[col(0,0,0,0),col(0,0,0,110)])))
    c.restore()
    o=P(INK,w=3.2); o.setPathEffect(skia.CornerPathEffect.Make(6)); c.drawPath(path,o)
    for sx in(-1,1):
        x,y=sx*(w/2-17),r.uniform(-4,4); c.drawCircle(x,y+1,4.6,P(INK)); c.drawCircle(x,y,3.6,P(col(98,100,106))); c.drawCircle(x-1,y-1.2,1.3,P(col(205,212,222)))
    if moss:
        for side in r.sample([-1,1],1):
            for _ in range(26):
                x=side*(w/2-abs(r.gauss(0,w*.09))-4); y=-h/2+abs(r.gauss(0,4))-2; s=r.uniform(2.2,5.5)
                c.drawOval(skia.Rect.MakeXYWH(x-s,y-s*.5,s*2,s*1.15),P(col(*r.choice([(74,98,38),(98,122,48),(55,76,30),(122,142,62)]))))
    c.restore()
def log(x0,y0,x1,y1,r0,seed=1):
    r=random.Random(seed); L=math.hypot(x1-x0,y1-y0); a=math.degrees(math.atan2(y1-y0,x1-x0)); c.save(); c.translate(x0,y0); c.rotate(a)
    n=8; t=[(L*i/(n-1),-r0+r.uniform(-1.6,1.6)) for i in range(n)]; b=[(L*i/(n-1),r0+r.uniform(-1.6,1.6)) for i in range(n)]
    p=smooth([(-6,0)]+t+[(L+6,0)]+b[::-1]); c.save(); c.translate(0,0); c.drawPath(p,P(col(0,0,0,130),blur=6)); c.restore()
    c.drawPath(p,P(sh=lin(0,-r0,0,r0,[col(96,66,45),col(70,47,33),col(34,22,16)],[0,.4,1]))); c.save(); c.clipPath(p,True)
    for i in range(6):
        y=-r0+2*r0*(i+.5)/6; c.drawPath(smooth([(L*k/10,y+math.sin(k*1.3+i)*1.5) for k in range(11)],False),P(col(20,12,8,120),w=1.3))
    c.drawPath(smooth([(L*k/10,-r0*.55+math.sin(k)*1) for k in range(11)],False),P(col(255,205,150,45),w=2.5)); c.restore(); c.drawPath(p,P(INK,w=3)); c.restore()
def cap(x,y,s,seed=1,lean=0,stem=True,glowing=True):
    r=random.Random(seed); c.save(); c.translate(x,y); c.rotate(lean); c.scale(s,s)
    if stem:
        st=smooth([(-5,-14),(-4,-6),(-7,1),(0,3),(7,1),(4,-6),(5,-14)]); c.drawPath(st,P(sh=lin(-7,0,7,0,[col(232,222,205),col(150,136,124)]))); c.drawPath(st,P(INK,w=1.8))
    p=skia.Path(); p.moveTo(-19,-13); p.cubicTo(-18,-31,-7,-37,0,-37); p.cubicTo(7,-37,18,-31,19,-13); p.quadTo(0,-7,-19,-13); p.close()
    c.drawPath(p,P(sh=rad(-5,-31,30,[col(226,70,56),col(160,32,34),col(84,14,24)],[0,.5,1])))
    c.save(); c.clipPath(p,True)
    for sx,sy,q in((-9,-21,4),(1,-29,4.4),(10,-20,3.6),(-1,-16,2.6),(-15,-15,2.2),(15,-14,2)):
        c.drawOval(skia.Rect.MakeXYWH(sx-q,sy-q*.75,q*2,q*1.5),P(col(150,232,255) if glowing else col(240,232,215)))
    c.restore(); c.drawPath(p,P(INK,w=2.2)); c.restore()
def lantern(x,y,s,sway=0):
    c.save(); c.translate(x,y); c.rotate(sway); c.scale(s,s)
    c.drawLine(0,-2,0,10,P(INK,w=3.4)); c.drawLine(0,-2,0,10,P(col(92,84,80),w=1.4))
    def poly(q,f): p=skia.Path(); p.moveTo(*q[0]); [p.lineTo(*z) for z in q[1:]]; p.close(); c.drawPath(p,f); c.drawPath(p,P(INK,w=2.4))
    poly([(-12,22),(12,22),(9,52),(-9,52)],P(sh=rad(0,40,22,[col(255,250,205),col(255,190,60),col(206,104,22)],[0,.5,1])))
    c.drawLine(0,22,0,52,P(col(62,38,22),w=2)); poly([(-17,23),(0,6),(17,23)],P(sh=lin(0,6,0,23,[col(120,84,54),col(62,40,26)]))); poly([(-13,51),(13,51),(13,56),(-13,56)],P(col(80,54,36))); c.restore()

# ── детали ──
for i in range(4):
    for lit in (0,1): part(f'plank_{i}'+('_lit' if lit else ''),300,52,lambda:plank(150,26,300,52,0,40+i*3,.62*lit,moss=i in(1,3)))
for i in range(3):
    for lit in (0,1): part(f'long_{i}'+('_lit' if lit else ''),640,50,lambda:plank(320,25,640,50,0,70+i,.55*lit,moss=False))
part('title',664,112,lambda:plank(332,56,664,112,0,21,.12))
part('log',600,30,lambda:log(6,15,594,15,13,5))
part('lantern',40,62,lambda:lantern(20,2,1.0))
part('mushroom',40,40,lambda:cap(20,36,.92,2))
part('cap',40,32,lambda:cap(20,38,1,1,stem=False))
def vine(L,seed):
    r=random.Random(seed); pp=[(14+math.sin(k*.9+seed)*6,L*k/7) for k in range(8)]; c.drawPath(smooth(pp,False),P(col(40,66,34),w=2.4))
    for q in pp[1:]:
        c.save(); c.translate(*q); c.rotate(r.uniform(0,360)); c.drawOval(skia.Rect.MakeXYWH(0,-3,10,6),P(col(*r.choice([(66,98,44),(88,120,52)])))); c.restore()
part('vine_0',28,70,lambda:vine(66,3)); part('vine_1',28,100,lambda:vine(96,8))
def grass():
    r=random.Random(5)
    for _ in range(40):
        a=r.uniform(6,74); h=r.uniform(8,24); c.drawLine(a,28,a+r.uniform(-5,5),28-h,P(col(*r.choice([(30,62,34),(44,86,44),(20,44,28)])),w=2))
part('grass',80,28,grass)
part('glow',128,128,lambda:c.drawCircle(64,64,64,P(sh=rad(64,64,64,[col(255,255,255,255),col(255,255,255,90),col(255,255,255,0)],[0,.4,1]))),k=1,pad=0)
def rope(L):   # верёвка: игра отрезает от неё сколько нужно
    c.drawLine(0,5,L,5,P(INK,w=7)); c.drawLine(0,5,L,5,P(col(150,116,72),w=4.2))
    for i in range(int(L/5)): x=i*5+2.5; c.drawLine(x-1.6,3.2,x+1.6,6.8,P(col(84,58,32),w=1.3))
part('rope',400,10,lambda:rope(400),pad=0)
# свиток: рваные края, пятна, загнутые углы
def paper(w,h):
    r=random.Random(12); pts=[]
    def edge(x0,y0,x1,y1):
        n=int(math.hypot(x1-x0,y1-y0)/16)
        for i in range(n):
            t=i/n; pts.append((x0+(x1-x0)*t+r.uniform(-2.6,2.6),y0+(y1-y0)*t+r.uniform(-2.6,2.6)))
    edge(4,4,w-4,4); edge(w-4,4,w-4,h-4); edge(w-4,h-4,4,h-4); edge(4,h-4,4,4)
    p=skia.Path(); p.moveTo(*pts[0]); [p.lineTo(*q) for q in pts[1:]]; p.close()
    c.save(); c.translate(3,7); c.drawPath(p,P(col(0,0,0,150),blur=7)); c.restore()
    c.drawPath(p,P(sh=rad(w/2,h/2,max(w,h)*.62,[col(240,220,172),col(228,202,148),col(176,134,82)],[0,.6,1])))
    c.save(); c.clipPath(p,True)
    for _ in range(46):
        x,y,q=r.uniform(0,w),r.uniform(0,h),r.uniform(8,60); c.drawCircle(x,y,q,P(col(140,96,48,r.randint(4,12)),blur=q*.3))
    for _ in range(90):
        x,y=r.uniform(0,w),r.uniform(0,h); a=r.uniform(0,3.1); L=r.uniform(4,16); c.drawLine(x,y,x+math.cos(a)*L,y+math.sin(a)*L,P(col(120,84,44,r.randint(16,40)),w=.7))
    c.drawPath(p,P(col(96,58,26,120),w=16,blur=8)); c.restore(); c.drawPath(p,P(col(62,36,18),w=2.4))
    for x,y in((20,20),(w-20,20),(20,h-20),(w-20,h-20)): c.drawCircle(x,y+1,5,P(INK)); c.drawCircle(x,y,4,P(col(98,100,106))); c.drawCircle(x-1,y-1.3,1.4,P(col(205,212,222)))
part('paper',720,420,lambda:paper(720,420))
# для темы: вкладки и ручка ползунка, один к одному
part('tab',130,38,lambda:plank(65,19,128,36,0,90,0,moss=False),k=1,pad=18)
part('tab_lit',130,38,lambda:plank(65,19,128,36,0,90,.62,moss=False),k=1,pad=18)
part('grabber',30,30,lambda:cap(15,27,.7,1),k=1,pad=0)
part('grabber_lit',34,34,lambda:cap(17,31,.84,1),k=1,pad=0)
part('tick',4,8,lambda:c.drawRect(skia.Rect.MakeXYWH(1,1,2,6),P(col(150,110,66,170))),k=1,pad=0)
