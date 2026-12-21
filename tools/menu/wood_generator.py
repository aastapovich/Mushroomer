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

# ── столбы: два кривых ствола, левый и правый. Низ картинки — земля, лишний верх игра отрезает (wood_sign.gd) ──
POST_W,POST_H=170,760
def spline(keys,y):
    for (y0,a),(y1,b) in zip(keys,keys[1:]):
        if y<=y1: t=(y-y0)/(y1-y0); return a+(b-a)*t*t*(3-2*t)
    return keys[-1][1]
# ветка: сужается от ствола к концу. Возвращает путь-середину
def limb(pts,w0,w1,seed,broken=False):
    r=random.Random(seed); n=len(pts); left=[]; right=[]
    for i,(x,y) in enumerate(pts):
        a,b=pts[max(i-1,0)],pts[min(i+1,n-1)]; L=math.hypot(b[0]-a[0],b[1]-a[1]) or 1; nx,ny=-(b[1]-a[1])/L,(b[0]-a[0])/L; w=w0+(w1-w0)*i/(n-1)+r.uniform(-.5,.5)
        left.append((x+nx*w,y+ny*w)); right.append((x-nx*w,y-ny*w))
    p=skia.Path(); s=smooth(left,False); p.addPath(s); q=right[::-1]
    p.lineTo(*q[0]); [p.quadTo(*q[i],(q[i][0]+q[i+1][0])/2,(q[i][1]+q[i+1][1])/2) for i in range(1,n-1)]; p.lineTo(*q[-1]); p.close()
    xs=[v[0] for v in pts]; ys=[v[1] for v in pts]
    c.drawPath(p,P(INK,w=5.4)); c.drawPath(p,P(sh=lin(min(xs),min(ys)-w0,min(xs),max(ys)+w0,[col(104,72,48),col(62,42,29)])))
    c.save(); c.clipPath(p,True); c.drawPath(smooth([(x,y-w0*.35) for x,y in pts],False),P(col(255,205,150,60),w=1.6)); c.drawPath(smooth([(x,y+w0*.3) for x,y in pts],False),P(col(20,12,8,120),w=1.2)); c.restore()
    if broken:   # обломанный конец: светлый срез с кольцом
        x,y=pts[-1]; c.drawCircle(x,y,w1+1.6,P(INK)); c.drawCircle(x,y,w1,P(col(166,122,78))); c.drawCircle(x,y,w1*.5,P(col(96,62,38),w=1))
def leaf(x,y,ang,s,tone):
    c.save(); c.translate(x,y); c.rotate(ang); c.scale(s,s); p=skia.Path(); p.moveTo(0,0); p.cubicTo(4,-7,13,-7,19,0); p.cubicTo(13,6,4,6,0,0); p.close()
    c.drawPath(p,P(INK,w=2.6/s)); c.drawPath(p,P(sh=lin(0,-6,0,6,[col(*[min(255,v*1.35) for v in tone]),col(*tone)]))); c.drawLine(1,0,16,0,P(col(30,60,24,190),w=1)); [c.drawLine(k,0,k+3,d,P(col(30,60,24,120),w=.7)) for k in(5,9) for d in(-3.4,3.2)]; c.restore()
GREEN=[(74,122,46),(98,146,52),(134,138,48)]
# трутовик: полочка на стволе
def shelf(x,y,s,side):
    c.save(); c.translate(x,y); c.scale(side*s,s); p=skia.Path(); p.moveTo(-3,-5); p.cubicTo(8,-9,21,-4,22,2); p.cubicTo(16,6,4,6,-3,5); p.close()
    c.drawPath(p,P(INK,w=4)); c.drawPath(p,P(sh=lin(0,-7,0,6,[col(196,132,74),col(140,78,40),col(236,212,170)],[0,.62,.8]))); c.drawPath(smooth([(1,-2.5),(10,-4),(18,0)],False),P(col(250,214,160,120),w=1.3)); c.restore()
def post(bend,thick,knots,seed,extra,POST_W=POST_W,POST_H=POST_H,roots=True):
    r=random.Random(seed); X=POST_W/2; mid=lambda y:X+spline(bend,y)
    def half(y):
        k=spline(thick,y)+math.sin(y*.045+seed)*.7
        for ky,kx,kr in knots: k+=kr*.42*math.exp(-((y-ky)/(kr*2.4))**2)
        return k
    ys=[POST_H*i/76 for i in range(77)]; extra(mid,half,False)
    lx=[(mid(y)-half(y)+r.uniform(-.8,.8),y) for y in ys]; rx=[(mid(y)+half(y)+r.uniform(-.8,.8),y) for y in ys]
    p=smooth(lx+rx[::-1]); c.save(); c.translate(3,5); c.drawPath(p,P(col(0,0,0,130),blur=6)); c.restore()
    # корни расходятся по земле
    for dx,dy,w in((-34,-3,6),(33,-2,6.5),(-19,0,7),(17,0,7)) if roots else(): x=mid(POST_H-40); limb([(x+dx*.12,POST_H-46),(x+dx*.42,POST_H-26),(x+dx*.75,POST_H-11),(x+dx,POST_H+dy)],w,2.2,seed+int(dx))
    c.drawPath(p,P(INK,w=5)); c.drawPath(p,P(col(62,42,29))); c.save(); c.clipPath(p,True)
    for i in range(24):   # свет слева, тень справа — вдоль изгиба
        t=-1+2*(i+.5)/24; k=max(0,1-abs(t+.42)/.95); a,b=(40,26,18),(112,77,51); c.drawPath(smooth([(mid(y)+half(y)*t,y) for y in ys],False),P(col(*[a[j]+(b[j]-a[j])*k for j in range(3)]),w=3.4))
    for i in range(11):   # кора: волокна обтекают сучки
        t=-1+2*(i+.5+r.uniform(-.35,.35))/11; ph=r.uniform(0,6); g=[]
        for y in ys:
            x=mid(y)+half(y)*t+math.sin(y*.03+ph)*1.5
            for ky,kx,kr in knots: d=(y-ky)/(kr*2.2); x+=(1 if x>=mid(ky)+kx else -1)*kr*.9*math.exp(-d*d)
            g.append((x,y))
        a=0
        while a<len(g)-3: b=min(len(g),a+r.randint(8,26)); c.drawPath(smooth(g[a:b],False),P(col(20,11,7,r.choice([90,130,170])),w=r.choice([1,1.4,2]))) if b-a>2 else None; c.drawPath(smooth([(x+1.4,y) for x,y in g[a:b]],False),P(col(255,205,150,26),w=1)) if b-a>2 else None; a=b+r.randint(0,2)
    for _ in range(26): y=r.uniform(20,POST_H-20); x=mid(y)+half(y)*r.uniform(-.8,.8); c.drawLine(x-r.uniform(2,5),y,x+r.uniform(2,5),y+r.uniform(-1.5,1.5),P(col(18,10,7,120),w=1.1))     # поперечные трещинки
    for ky,kx,kr in knots:
        x=mid(ky)+kx
        for q,f in((1.25,col(88,58,38)),(1,col(28,16,10)),(.72,col(84,54,34)),(.36,col(20,11,7))): c.drawOval(skia.Rect.MakeLTRB(x-kr*q*.72,ky-kr*q,x+kr*q*.72,ky+kr*q),P(f))
    c.drawPath(smooth([(mid(y)-half(y)+2.6,y) for y in ys],False),P(col(255,210,150,60),w=1.8)); c.restore()
    extra(mid,half,True)
def moss_on(mid,half,y0,y1,s,n,seed):
    r=random.Random(seed)
    for _ in range(n):
        y=r.triangular(y0,y1,(y0+y1)/2); x=mid(y)+s*(half(y)-abs(r.gauss(0,4))+1); q=r.uniform(1.8,4.4); c.drawOval(skia.Rect.MakeXYWH(x-q,y-q*.7,q*2,q*1.5),P(col(*r.choice([(74,98,38),(98,122,48),(55,76,30),(122,142,62)]))))
def left(mid,half,over):
    if not over:
        x=mid(305)-half(305)+4; limb([(x,308),(x-11,300),(x-21,288)],5.4,3.6,3,True)                                       # обломанный сук
        x=mid(520)-half(520)+4; limb([(x,524),(x-14,512),(x-27,506),(x-39,491),(x-46,474)],4.6,1.3,4); limb([(x-26,506),(x-38,507),(x-50,501)],2.2,1,5)   # веточка
        x=mid(420)+half(420)-4; limb([(x,424),(x+7,419),(x+12,411)],3.6,2.4,6,True)
        limb([(128,741),(133,727),(129,713),(136,700)],3.6,1.5,8); limb([(146,733),(155,722),(166,719)],2.8,1.4,21)           # коряжка у корней
        limb([(92,750),(108,741),(124,742),(142,733),(152,739),(163,741)],6.4,3.6,9,True)
    else:
        x=mid(520)-half(520)+4
        for dx,dy,a,s,t in((-46,474,-105,1.05,1),(-41,488,-172,.9,0),(-50,501,-200,.95,0),(-33,499,-60,.72,2)): leaf(x+dx,dy,a,s,GREEN[t])
        moss_on(mid,half,560,690,-1,34,2); moss_on(mid,half,215,290,1,16,3)
def right(mid,half,over):
    if not over:
        x=mid(392)+half(392)-4; limb([(x,397),(x+13,386),(x+24,383),(x+38,369),(x+43,350),(x+53,338)],5,1.3,14); limb([(x+37,370),(x+50,369),(x+60,362)],2.3,1,15); limb([(x+22,383),(x+27,372)],2,1,16)
        x=mid(610)-half(610)+4; limb([(x,613),(x-8,606),(x-13,596)],4.4,3,17,True)
        x=mid(250)+half(250)-4; limb([(x,254),(x+10,249),(x+17,241)],4.6,3.2,18,True)
        limb([(98,744),(116,739),(131,745),(150,739)],4.2,2.4,19); limb([(128,744),(136,733),(134,724)],2.6,1.4,20)
    else:
        x=mid(392)+half(392)-4
        for dx,dy,a,s,t in((53,338,-50,1.0,0),(45,349,-140,.85,1),(60,362,-12,1.05,1),(27,372,-95,.75,2),(48,369,55,.7,0)): leaf(x+dx,dy,a,s,GREEN[t])
        shelf(mid(652)+half(652)-3,652,1.0,1); shelf(mid(672)+half(672)-3,671,.72,1)
        moss_on(mid,half,600,720,-1,30,7); moss_on(mid,half,300,370,-1,14,8)
part('post_0',POST_W,POST_H,lambda:post([(0,3),(130,-5),(262,6),(390,-3),(500,-8),(630,4),(700,1),(760,0)],[(0,14),(200,13.5),(420,14.5),(600,15),(690,18),(760,25)],[(180,2,6),(345,-3,8),(588,3,9)],3,left))
part('post_1',POST_W,POST_H,lambda:post([(0,-3),(120,4),(255,-6),(392,6),(520,3),(640,-7),(710,-1),(760,0)],[(0,14),(200,14.5),(400,13.5),(560,15),(690,18),(760,25)],[(210,-2,7),(455,2,9),(575,-4,6)],8,right))

# ── перекладина: левая и правая половины, те же стволы лёжа. Кривые только края, стык посередине спрятан под вывеской ──
BEAM_L,BEAM_H=640,120
def beam(right,bend,thick,knots,seed,extra):      # d в числах — сколько от внешнего конца; минус в изгибе — вверх
    c.save()
    if right: c.scale(-1,1)
    else: c.translate(BEAM_L,0)
    c.rotate(90)
    if right: c.translate(0,0); c.scale(1,1)
    turn=lambda k:[(BEAM_L-d,v) for d,v in k][::-1]
    post(turn(bend),turn(thick),[(BEAM_L-d,v,q) for d,v,q in knots],seed,extra,BEAM_H,BEAM_L,False)
    # спил на конце: светлый, с кольцами
    x,y,w=BEAM_H/2+bend[0][1],BEAM_L-3,thick[0][1]-1.5
    for q,f in((1.14,INK),(1,col(158,114,72)),(.7,col(112,74,46)),(.6,col(150,106,66)),(.28,col(96,62,38))): c.drawOval(skia.Rect.MakeLTRB(x-w*q,y-5.5*q,x+w*q,y+5.5*q),P(f))
    c.restore()
def beam_left(mid,half,over):
    y=BEAM_L-14; x=mid(y)-half(y)+4; z=BEAM_L-150; u=mid(z)-half(z)+4
    if not over: limb([(x,y),(x-10,y+4),(x-17,y+3)],3,1.2,31); limb([(u,z),(u-11,z+7),(u-19,z+9)],5,3.4,32,True)
    else: leaf(x-17,y+3,150,.9,GREEN[0]); leaf(x-14,y+4,215,.75,GREEN[1]); moss_on(mid,half,BEAM_L-130,BEAM_L-60,-1,24,33)
def beam_right(mid,half,over):
    y=BEAM_L-34; x=mid(y)-half(y)+4; z=BEAM_L-122; u=mid(z)-half(z)+4
    if not over: limb([(x,y),(x-9,y+5),(x-15,y+8)],4.4,3,34,True); limb([(u,z),(u-10,z-4),(u-20,z-3),(u-29,z-10)],3.6,1.2,35)
    else: leaf(u-29,z-10,205,.95,GREEN[1]); leaf(u-21,z-3,140,.8,GREEN[0]); leaf(u-13,z-4,232,.62,GREEN[2]); moss_on(mid,half,BEAM_L-230,BEAM_L-160,-1,20,36)
part('beam_0',BEAM_L,BEAM_H,lambda:beam(False,[(0,-5),(38,1),(105,5),(200,-4),(320,3),(640,0)],[(0,15.5),(40,14),(110,15.5),(210,13.5),(640,14.5)],[(58,3,6),(188,-2,8),(300,2,6)],41,beam_left))
part('beam_1',BEAM_L,BEAM_H,lambda:beam(True,[(0,3),(46,-3),(120,-5),(215,5),(330,-2),(640,0)],[(0,14),(48,15.5),(130,13.5),(220,15.5),(640,14.5)],[(70,-2,7),(170,4,6),(270,-1,8)],47,beam_right))
