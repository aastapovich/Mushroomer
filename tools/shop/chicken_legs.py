# Курьи ножки лавки: бедро в перьях, чешуйчатая цевка и лапа с когтями. Запуск:
#   python3 tools/shop/chicken_legs.py
# Единицы те же, что у лавки (shop_levels.py), рисуется вдвое крупнее.
# Бедро и цевка нарисованы сверху вниз, точка крепления — середина верхнего края.
# Лапа: крепление в суставе, пальцы смотрят вправо, низ подушечек на 24 ниже сустава.
# Длины и точки крепления продублированы в Building/chicken_legs.gd
import skia, math, random, os
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'); OUT=os.path.join(ROOT,'Assets','World','Shop')
K=2
INK=0x0e0806
SKIN=(0xd99a3a,0xf2c46a,0xa8641f)          # тело, блик, тень
CLAW=(0x2a2018,0x5a4a3c)
FEATHER=(0x8a5a32,0xc49260,0x5a3820,0xe8d2a8)
THIGH=(110,64,30)     # длина, ширина сверху и у колена
SHANK=(150,26,20)
def C(rgb,a=255): return skia.Color((rgb>>16)&255,(rgb>>8)&255,rgb&255,a)
def mixc(a,b,k): return sum(int(((a>>s)&255)*(1-k)+((b>>s)&255)*k)<<s for s in(16,8,0))
class Art:
    def __init__(s,w,h,x,y,seed): s.r=random.Random(seed); s.s=skia.Surface(int(w*K),int(h*K)); s.c=s.s.getCanvas(); s.c.clear(0); s.c.scale(K,K); s.c.translate(x,y)
    def p(s,col,w=None,a=255):
        q=skia.Paint(AntiAlias=True,Color=C(col,a))
        if w: q.setStyle(skia.Paint.kStroke_Style); q.setStrokeWidth(w); q.setStrokeCap(skia.Paint.kRound_Cap); q.setStrokeJoin(skia.Paint.kRound_Join)
        return q
    def path(s,v,closed=True,t=.16):
        P=list(zip(v[::2],v[1::2])); n=len(P); q=skia.Path(); q.moveTo(*P[0])
        for i in range(n if closed else n-1):
            g=lambda j: P[j%n] if closed else P[max(0,min(n-1,j))]
            a,b,c,d=g(i-1),g(i),g(i+1),g(i+2)
            q.cubicTo(b[0]+(c[0]-a[0])*t,b[1]+(c[1]-a[1])*t,c[0]-(d[0]-b[0])*t,c[1]-(d[1]-b[1])*t,*c)
        if closed: q.close()
        return q
    def poly(s,col,*v,ink=2.0,t=.16,a=255):
        q=s.path(v,True,t)
        if ink: s.c.drawPath(q,s.p(INK,ink*2))
        s.c.drawPath(q,s.p(col,None,a)); return q
    def line(s,col,w,*v,a=255,t=.16): s.c.drawPath(s.path(v,False,t),s.p(col,w,a))
    def save(s,name): s.s.makeImageSnapshot().save(os.path.join(OUT,name+'.png'),skia.kPNG); print(name)

# Бедро: перья лежат чешуёй, книзу мельче, у колена голая кожа
def thigh():
    L,top,bot=THIGH; a=Art(top+30,L+34,(top+30)/2,10,1)
    q=a.poly(FEATHER[0],-top/2,0,-top/2-4,L*.35,-bot/2-4,L*.8,-bot/2,L+4,bot/2,L+4,bot/2+5,L*.75,top/2+3,L*.3,top/2,0,ink=2.4)
    a.c.save(); a.c.clipPath(q,True)
    for row in range(8):
        y=row*L/8.5; w=top-(top-bot)*row/8; n=max(2,int(w/13))
        for i in range(n+1):
            x=-w/2+i*w/n+(6 if row%2 else 0); col=mixc(FEATHER[0],FEATHER[1],a.r.uniform(0,.5)) if row<6 else mixc(FEATHER[3],FEATHER[1],a.r.uniform(0,.4))
            a.poly(col,x-9,y-2,x,y+15,x+9,y-2,ink=1.1,t=.25)
            a.line(FEATHER[2],1,x,y+1,x,y+11,a=150)
    a.c.drawRect(skia.Rect.MakeLTRB(-top,L*.86,top,L+10),a.p(SKIN[0]))        # кожа у сустава
    a.line(SKIN[2],2,-bot/2,L*.88,bot/2,L*.9,a=160)
    a.c.restore(); a.c.drawPath(q,a.p(INK,2.4))
    a.c.drawCircle(0,L,bot/2+3,a.p(INK)); a.c.drawCircle(0,L,bot/2+1,a.p(SKIN[0]))  # сустав
    a.c.drawCircle(-3,L-3,bot/5,a.p(SKIN[1],None,200))
    a.save('legs_thigh')

# Цевка: жёлтая, поперёк — роговые щитки
def shank():
    L,top,bot=SHANK; a=Art(top+20,L+20,(top+20)/2,10,2)
    q=a.poly(SKIN[0],-top/2,0,-top/2+2,L*.5,-bot/2,L,bot/2,L,top/2-2,L*.5,top/2,0,ink=2.2,t=.1)
    a.c.save(); a.c.clipPath(q,True)
    a.c.drawRect(skia.Rect.MakeLTRB(top*.12,0,top,L),a.p(SKIN[2],None,170))
    a.c.drawRect(skia.Rect.MakeLTRB(-top*.38,0,-top*.12,L),a.p(SKIN[1],None,190))
    y=10
    while y<L-6:                                 # щитки спереди, чешуйки сзади
        w=top-(top-bot)*y/L; a.line(SKIN[2],1.6,-w/2,y,0,y+3,w/2,y,a=220); a.line(SKIN[1],1,-w/2+3,y+2.5,-2,y+4.5,a=150); y+=a.r.uniform(8,10)
    a.c.restore(); a.c.drawPath(q,a.p(INK,2.2))
    a.save('legs_shank')

# Лапа: три пальца вперёд, один назад, на концах чёрные когти
def foot():
    a=Art(180,64,64,26,3)
    def toe(x0,y0,ang,length,w):
        dx,dy=math.cos(ang),math.sin(ang); nx,ny=-dy,dx; ex,ey=x0+dx*length,y0+dy*length
        segs=3
        for k in range(segs,0,-1):              # подушечки-валики
            t0=(k-1)/segs; t1=k/segs; cx,cy=x0+dx*length*(t0+t1)/2,y0+dy*length*(t0+t1)/2; r=w*(1-.18*t0)/2
            a.c.save(); a.c.translate(cx,cy); a.c.rotate(math.degrees(ang)); rr=skia.Rect.MakeLTRB(-length/segs*.62,-r,length/segs*.62,r)
            a.c.drawRoundRect(rr,r,r,a.p(INK,4)); a.c.drawRoundRect(rr,r,r,a.p(SKIN[0])); a.c.drawLine(-length/segs*.4,-r*.45,length/segs*.3,-r*.45,a.p(SKIN[1],1.6,200)); a.c.restore()
        cl=w*1.05; tip=(ex+dx*cl,ey+dy*cl+3)
        a.poly(CLAW[0],ex+nx*w*.42,ey+ny*w*.42,tip[0],tip[1],ex-nx*w*.42,ey-ny*w*.42,ink=1.6,t=.2)
        a.line(CLAW[1],1.2,ex+nx*w*.15,ey+ny*w*.15,tip[0]-dx*4,tip[1]-dy*4-1,a=200)
    toe(-4,8,math.radians(168),32,12)           # задний палец
    toe(2,6,math.radians(-7),60,13)             # дальний, на картинке чуть выше
    toe(0,9,math.radians(4),80,16)              # средний
    toe(-2,12,math.radians(9),62,16)            # ближний
    a.c.drawCircle(0,0,14,a.p(INK)); a.c.drawCircle(0,0,12,a.p(SKIN[0])); a.c.drawCircle(-3,-4,4,a.p(SKIN[1],None,200))
    a.save('legs_foot')

thigh(); shank(); foot()
