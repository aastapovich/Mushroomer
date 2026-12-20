# Герой-грибник: войлочная шапка, борода, рубаха с вышивкой, порты, онучи и лапти; корзина и палка-ковырялка.
# Рисует части в Assets/Player/Peasant. Запуск:
#   python3 -m pip install skia-python  &&  python3 tools/hero/peasant_generator.py
# 1 единица = 8 пикселей. Точки крепления (px, py) продублированы в Player/hero_rig.gd
import skia, math, random, os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Assets','Player','Peasant'); os.makedirs(OUT,exist_ok=True)
K=8
def C(rgb,a=255): return skia.Color((rgb>>16)&255,(rgb>>8)&255,rgb&255,a)
INK=C(0x0e0b0a); LINEN=C(0xf0e6d0); LINEN_D=C(0xc9b898); LINEN_L=C(0xfffaec); RED=C(0xc8322a); RED_D=C(0x8e1f1c)
SKIN=C(0xe2ad84); SKIN_D=C(0xb5785a); NOSE=C(0xd98f70); HAIR=C(0x9a5a2c); HAIR_D=C(0x6b3a1b); HAIR_L=C(0xc98646)
FELT=C(0x7a4c2c); FELT_D=C(0x52301b); FELT_L=C(0xa3704a); PORT=C(0x4d6fae); PORT_D=C(0x324b80); PORT_L=C(0x86a4d8)
WRAP=C(0xd9cbb0); WRAP_D=C(0xa8977a); CORD=C(0x6b4a2a); BAST=C(0xd2a35a); BAST_D=C(0x93672f); WOOD=C(0x8a5c34); WOOD_D=C(0x5a3a20); WOOD_L=C(0xbd8a55)
class Part:
    def __init__(s,name,w,h,px,py):
        s.name=name; s.s=skia.Surface(int(w*K),int(h*K)); s.c=s.s.getCanvas(); s.c.clear(0); s.c.scale(K,K); s.c.translate(px,py)
    def p(s,col,w=None):
        q=skia.Paint(AntiAlias=True,Color=col)
        if w: q.setStyle(skia.Paint.kStroke_Style); q.setStrokeWidth(w); q.setStrokeCap(skia.Paint.kRound_Cap); q.setStrokeJoin(skia.Paint.kRound_Join)
        return q
    def path(s,v,closed,smooth=True):
        P=list(zip(v[::2],v[1::2])); q=skia.Path(); q.moveTo(*P[0]); n=len(P)
        if not smooth: [q.lineTo(*a) for a in P[1:]]
        else:
            for i in range(n if closed else n-1):
                g=lambda j: P[j%n] if closed else P[max(0,min(n-1,j))]
                a,b,c,d=g(i-1),g(i),g(i+1),g(i+2); t=.17
                q.cubicTo(b[0]+(c[0]-a[0])*t,b[1]+(c[1]-a[1])*t,c[0]-(d[0]-b[0])*t,c[1]-(d[1]-b[1])*t,*c)
        if closed: q.close()
        return q
    def L(s,col,w,*v): s.c.drawPath(s.path(v,False),s.p(col,w))
    def F(s,col,*v): s.c.drawPath(s.path(v,True),s.p(col))
    def G(s,col,*v): s.c.drawPath(s.path(v,True,False),s.p(col))
    def O(s,col,*v,ink=1.5): q=s.path(v,True); s.c.drawPath(q,s.p(INK,ink)); s.c.drawPath(q,s.p(col)); return q   # с обводкой
    def D(s,col,x,y,rx,ry): s.c.drawOval(skia.Rect.MakeLTRB(x-rx,y-ry,x+rx,y+ry),s.p(col))
    def clip(s,q): s.c.save(); s.c.clipPath(q,True)
    def end(s): s.c.restore()
    def save(s): s.s.makeImageSnapshot().save(os.path.join(OUT,s.name+'.png'),skia.kPNG)

# ── голова: середина лица в (0,0), смотрит вправо ──
h=Part('head',24,28,12,17)
q=h.O(HAIR,-1,-6.6,3,-6.2,2,-1,1,3.4,-2.4,5,-6.2,4.4,-7.4,1,-7.2,-3.4,-5,-6.2); h.clip(q)          # волосы «под горшок»
h.F(HAIR_D,-7.6,-2,-6,0,-5.4,5,-8,5); [h.L(HAIR_D,.4,x,-5,x-.7,0,x-.2,4.6) for x in(-5.2,-3.6,-2)]; h.L(HAIR_L,.5,-4.4,-5.4,-5,-1.6); h.end()
q=h.O(SKIN,-2,-5.8,2.6,-5.8,5.4,-4.6,5.8,-1,5.2,3,1.6,4.4,-1.6,2.6,-2.6,-1); h.clip(q); h.F(SKIN_D,-3,-6,-1.6,-2,-1,3,-3.4,3); h.D(C(0xd98f70,120),1,1.2,1.5,1); h.end()
h.O(SKIN,-2.9,-.4,-1.8,-1.4,-1.1,-.3,-1.7,1.2,-2.7,1,ink=1.1); h.L(SKIN_D,.4,-2.3,-.3,-1.9,.4)       # ухо
q=h.O(HAIR,-2.2,1,-.4,1.9,1.8,1.5,3.4,1.1,5.4,1.4,6.4,2.8,6,5.8,4.2,8.8,2.2,9.8,-.4,8.2,-2.2,5); h.clip(q)   # борода
h.F(HAIR_D,-2.6,1,-.6,4,1.6,8,2.4,10.4,-2,9); [h.L(HAIR_D,.38,x,y,x+.4,y+2.4,x+d,y+4.4) for x,y,d in((.4,3.4,.9),(2.4,4.2,.6),(4.2,3.6,-.2),(1.4,5,.8))]; [h.L(HAIR_L,.42,x,y,x+.3,y+2.6) for x,y in((3.3,3.4),(5.2,3.2),(1.4,3.2))]; h.end()
h.L(INK,.75,2.6,3.3,3.7,3.6,4.8,3.2)                                                              # рот
h.O(HAIR_L,1,2.2,2.6,.9,4,1.3,5.6,.8,6.8,2,5.4,2.5,4.1,2.1,2.7,2.7,ink=.9)                         # усы
h.O(NOSE,3.6,-1.4,4.8,-1,6.8,.5,6.2,1.6,4.6,1.6,3.6,.8,ink=1); h.D(C(0xf3bd9c),5.6,.3,.5,.4)
for x,r in((2.1,.95),(4.9,.75)): h.D(C(0xfffdf6),x,-1.6,r,1.15); h.D(INK,x+.25,-1.5,.5,.75); h.D(C(0xffffff),x+.42,-1.8,.16,.2)
h.L(HAIR_D,.95,.7,-3.2,2,-3.5,3.1,-2.9); h.L(HAIR_D,.85,4.2,-2.9,5.1,-3.4,5.9,-3.1)                 # брови
q=h.O(FELT,-5.2,-5.6,-4.7,-9.6,-3.4,-13.2,-.4,-14.4,2.6,-13.6,4,-10,5,-5.6,0,-4.6); h.clip(q)          # войлочная шапка
h.F(FELT_D,-6,-5,-5.4,-10,-3.6,-14,-2.6,-10,-2.8,-4); h.L(FELT_L,.9,1.7,-12.6,2.9,-9.6,3.6,-7); [h.L(C(0x3e2413,150),.35,x,y,x+1.1,y-.4) for x,y in((-.8,-11),(1,-9),(-1.6,-8.4),(.4,-12.6),(2.2,-10.8))]; h.end()
q=h.O(FELT,-7.6,-5.4,-4,-6.4,0,-6.1,4,-6.4,7.6,-5.6,7,-4.3,3,-4.3,0,-3.9,-4,-4.2,-7.2,-4.2); h.clip(q); h.L(FELT_L,.5,-6.6,-5.4,-3.6,-5.9,0,-5.6,4,-5.9,6.8,-5.3); h.L(FELT_D,.8,-7,-4.2,0,-4,7,-4.4); h.end()
h.L(RED,.8,-4.9,-6.9,0,-6.6,4.6,-7)                                                               # красный шнурок
h.save()

# закрытые глаза: моргание, боль, гибель
h=Part('lids',24,28,12,17)
for x,r in((2.1,1.05),(4.9,.85)): h.D(SKIN,x,-1.6,r+.1,1.3); h.L(INK,.5,x-r*.8,-1.2,x,-.8,x+r*.8,-1.2)
h.O(NOSE,3.6,-1.4,4.8,-1,6.8,.5,6.2,1.6,4.6,1.6,3.6,.8,ink=1); h.D(C(0xf3bd9c),5.6,.3,.5,.4); h.save()

# ── рубаха: таз в (0,0), шея в (0,-11) ──
t=Part('torso',20,24,10,14)
q=t.O(LINEN,-3.2,-11.6,0,-12,3.4,-11.6,5,-8,4.5,-3,4.7,0,6.4,6.4,3,7,0,7.2,-3,7,-6.2,6.4,-4.7,0,-4.6,-3,-5,-8); t.clip(q)
t.F(LINEN_D,-6,-12,-3,-11.4,-3.4,-5,-3,0,-3.8,8,-8,8); t.L(LINEN_D,.5,1.6,1.2,2.2,5); t.L(LINEN_D,.5,-1.2,1.2,-1.6,5); t.L(LINEN_D,.5,3.4,-7,2.6,-4.4); t.L(LINEN_L,.8,4,-9,4.2,-6)
t.L(RED,1.15,-7,5.5,-3,6,0,6.2,3,6,7,5.4); t.L(RED,.4,-7,3.2,-3,3.7,0,3.9,3,3.7,7,3.1)                # вышивка по подолу
for i in range(8): x=-5.2+i*1.5; y=4.75-abs(i-3.5)*.1; t.G(RED,x,y-.6,x+.55,y,x,y+.6,x-.55,y)
t.L(RED,1.9,2.1,-12,2.3,-6.4); [t.D(LINEN_L,2.2,y,.36,.36) for y in(-10.4,-8.8,-7.2)]                # застёжка сбоку: косоворотка
t.L(RED,1.1,-3.4,-11.4,0,-11.1,3.6,-11.4); t.end()
t.L(INK,2.9,-4.5,-.5,0,.1,4.5,-.5); t.L(RED,1.6,-4.4,-.5,0,.1,4.4,-.5); [t.L(C(0xf2c14e),.4,x,-.75,x+.5,.2) for x in(-3.4,-1.8,-.2,1.4,3)]
t.save()
# концы пояса: узел в (0,0), свисают и развеваются
b=Part('belt',10,13,5,2)
b.L(INK,2.3,0,0,-1.4,4,-1.9,7.6); b.L(INK,2.3,.2,0,1,3.4,1,6.2); b.L(RED_D,1.1,.2,0,1,3.4,1,6.2); b.L(RED,1.1,0,0,-1.4,4,-1.9,7.6)
for x,y in((-1.9,7.8),(1,6.4)): b.D(INK,x,y+.5,1.25,1.5); b.D(C(0xf2c14e),x,y+.5,.65,.95)
b.D(INK,0,0,1.6,1.5); b.D(RED,0,0,.95,.85); b.save()

# ── рука: звенья по 5.5; рукав широкий, на запястье вышивка ──
a=Part('arm',12,13,6,4); a.L(INK,5,0,0,0,5.5); a.L(LINEN,3.5,0,0,0,5.5); a.L(LINEN_D,1,-1.1,.6,-1.2,5.4); a.save()
a=Part('forearm',12,14,6,3); q=a.O(LINEN,-1.7,-1.3,0,-1.9,1.7,-1.3,2.2,3.4,0,3.9,-2.2,3.4); a.clip(q); a.L(LINEN_D,1,-1.4,-1,-1.8,4); a.L(RED,1.3,-3,2.7,0,3.1,3,2.7); a.L(RED,.35,-3,1.3,0,1.7,3,1.3); a.end()
a.D(INK,0,5.9,2.4,2.5); a.D(SKIN,0,5.9,1.65,1.75); a.L(SKIN_D,.4,-.2,6.4,.9,6.2); a.L(SKIN_D,.4,-.3,7,.7,6.9); a.save()
# ── нога: звенья по 7; порты в полоску, онучи со шнуром ──
l=Part('thigh',12,14,6,3); l.L(INK,5.6,0,0,0,7); l.L(PORT,4.1,0,0,0,7); [l.L(PORT_L,.4,x,-.8,x,7.8) for x in(.2,1.3)]; l.L(PORT_D,1.1,-1.4,.2,-1.4,6.9); l.save()
l=Part('shin',16,15,6,3); l.L(INK,5,0,0,0,6.2)
q=l.O(PORT,-2.2,-1.6,2.2,-1.6,2.5,1.2,0,2,-2.5,1.2,ink=1.2); l.clip(q); [l.L(PORT_L,.4,x,-2,x,2) for x in(.2,1.3)]; l.L(PORT_D,1,-1.6,-1.4,-1.8,1.6); l.end()
q=l.O(WRAP,-1.9,1.6,0,2.1,1.9,1.6,1.7,6.8,-1.8,6.8,ink=1.2); l.clip(q); l.L(WRAP_D,1,-1.5,1.4,-1.5,7); [l.L(CORD,.5,-2.2,y,2.2,y+1.8) for y in(1.6,3.4,5.2)]; [l.L(CORD,.5,2.2,y,-2.2,y+1.8) for y in(1.6,3.4,5.2)]; l.end()
l.save()
# лапоть отдельно, щиколотка в (0,0): подошва ложится на землю ровно
l=Part('foot',13,8,4,3); l.c.translate(0,-7)
q=l.O(BAST,-2.3,6.6,1.2,6.3,3.2,6.9,6,7.6,6.4,8.6,5.2,9,-2.2,9,-2.6,8,ink=1.3); l.clip(q)
for i in range(-3,9): l.L(BAST_D,.36,i*1.1-1,6,i*1.1+1.6,9.4); l.L(BAST_D,.36,i*1.1+1.6,6,i*1.1-1,9.4)
l.L(BAST_D,.9,-2.6,8.9,6.2,8.9); l.L(C(0xf0cd8a),.5,1.4,6.8,3.2,7.2,5.4,7.9); l.end(); l.save()

# ── палка-ковырялка: рука в (0,0), рогулька на конце справа ──
w=Part('stick',30,14,7,7)
stick=(-5.4,.5,-2,-.1,2,.3,6,-.4,10,.3,13.6,-.3)
def shape(col,d): w.L(col,d,*stick); w.L(col,d*.86,13,-.2,15.4,-1.5,18.2,-1.5,19.6,-3); w.L(col,d*.8,13.2,-.2,15.6,1.1,17.8,2.4); w.L(col,d*.62,7.6,-.2,8.8,-2.1,9.6,-2.9)
shape(INK,3.4); shape(WOOD,1.9)
w.L(WOOD_L,.5,-4.6,0,-2,-.6,2,-.2,6,-.9,10,-.2,13,-.7,15.4,-1.9,18,-1.9); w.L(WOOD_D,.5,-5,.9,-2,.5,2,.9,6,.2,10,.9,13.4,.4,15.4,1.6)
for x,y in((4.2,0),(10.8,.1)): w.D(WOOD_D,x,y,.75,.5); w.D(WOOD_L,x,y,.3,.2)
w.L(INK,2.1,-1.4,-.9,-1.4,1.1); w.L(INK,2.1,.9,-.8,.9,1.2); w.L(RED,1,-1.4,-.9,-1.4,1.1); w.L(RED,1,.9,-.8,.9,1.2)   # тряпичная обмотка
w.O(C(0x6fa044),9.4,-2.8,10.2,-4.4,12,-4.8,11.2,-3.2,ink=.8); w.save()
# свет вокруг палки, когда герой колдует
g=Part('glow',30,14,7,7)
for i in range(9):
    x=3+i*2; g.c.drawCircle(x,-.2,4.4,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((x,-.2),4.4,[C(0x6fd8ff,80),C(0x6fd8ff,0)])))
g.L(C(0xe2faff,235),.6,4,.2,8,-.2,13.4,-.2,16,-1.4,19,-2.4); g.L(C(0xe2faff,200),.45,13.4,0,17.4,2.1); g.save()

# магический шар: разгорается в корзине перед броском
s=Part('ball',12,12,6,6)
s.c.drawCircle(0,0,5.8,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((0,0),5.8,[C(0xff9030,230),C(0xff5018,110),C(0xff3010,0)],[0,.5,1])))
s.c.drawCircle(0,0,2.5,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((-.6,-.7),3,[C(0xfff0b0),C(0xff9a30),C(0xf03a18)],[0,.4,1]))); s.save()

# ── корзина: дужка в (0,0), кузов висит под ней. При защите поворачивается дном к врагу ──
k=Part('basket',24,22,12,3)
k.L(INK,2.6,-6.6,7,-5.4,1.8,0,-.2,5.4,1.8,6.6,7); k.L(BAST_D,1.4,-6.6,7,-5.4,1.8,0,-.2,5.4,1.8,6.6,7); k.L(BAST,.6,-6.2,5.4,-5,1.8,0,-.5,5,1.8,6.2,5.4)
def cap(x,y,s,col,dot):
    k.c.save(); k.c.translate(x,y); k.c.scale(s,s); k.O(C(0xeee3c8),-1,0,1,0,1.3,3,-1.3,3,ink=1.2); q=k.O(col,-3.2,.4,-2.4,-2,0,-3.2,2.4,-2,3.2,.4,0,1,ink=1.2)
    k.L(C(0xffffff,90),.5,-1.8,-1.6,-.4,-2.4); [k.D(LINEN_L,a,b,.5,.45) for a,b in((-1.3,-.8),(.4,-1.9),(1.7,-.5))] if dot else None; k.c.restore()
cap(-3.6,6.2,.95,C(0xa8683a),False); cap(3.7,6.1,.9,C(0xd58a34),False); cap(.1,5.3,1.1,RED,True)
q=k.O(BAST,-7.8,7.4,0,8.2,7.8,7.4,7.2,12,5.4,16.6,0,17.6,-5.4,16.6,-7.2,12); k.clip(q)
for r in range(6):      # плетение: лозинки через одну
    y=8.9+r*1.65
    for i in range(-6,7):
        x=i*1.5+(.75 if r%2 else 0); k.c.drawRoundRect(skia.Rect.MakeLTRB(x-.95,y-.62,x+.95,y+.62),.6,.6,k.p(BAST_D)); k.c.drawRoundRect(skia.Rect.MakeLTRB(x-.72,y-.5,x+.72,y+.3),.45,.45,k.p(C(0xe0b56c)))
k.F(C(0x3a200c,95),-8.4,7,-5.4,8,-4.6,13,-3,18,-9,18); k.L(C(0x3a200c,110),1.6,-6,17.2,0,18,6,17.2); k.end()
k.L(INK,3.1,-7.6,7.5,0,8.3,7.6,7.5); k.L(BAST,1.8,-7.6,7.5,0,8.3,7.6,7.5); [k.L(BAST_D,.5,x,7.3+(.5-abs(x)*.06),x+.8,8.5-abs(x)*.06) for x in(-6.6,-5,-3.4,-1.8,-.2,1.4,3,4.6,6.2)]
k.save()
