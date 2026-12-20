# Дом монстров и его руины. Запуск:
#   python3 -m pip install skia-python  &&  python3 tools/house/monster_house.py
# 1 единица = 1 пиксель игры, рисуется в K раз крупнее. Начало координат — середина дома, земля на y = 143.
# MobHom.png: 4 x 2 кадра. Нулевой — белая вспышка от удара, остальные семь — дым из трубы.
# Стёкла нижнего окна и проём двери в них прозрачные: за ними house_inside.png (свет и темнота),
# а между ними ходит тень скелета house_shadow.png, см. Building/house_inside.gd
# Места окна, трубы и двери продублированы в Building/monster_hous.gd, monster_hous.tscn и lair_decor.gd
import skia, math, random, os, sys
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')
OUT=sys.argv[1] if len(sys.argv)>1 else os.path.join(ROOT,'Assets','World','Decor','Hous')
K=2.5; W,H=288,286.4; FW,FH=int(W*K),int(H*K)
INK=0x070504; FRAMES=7
def C(rgb,a=255): return skia.Color((rgb>>16)&255,(rgb>>8)&255,rgb&255,int(a))
def mixc(a,b,k): return sum(int(((a>>s)&255)*(1-k)+((b>>s)&255)*k)<<s for s in(16,8,0))
# (тело, блик, тень)
LOG=(0x2c201a,0x4b382c,0x150e0b); BOARD=(0x33261e,0x54402f,0x1a120d); EDGE=(0x46321f,0x6f5234,0x23170e)
CHAR=(0x1a1513,0x342b27,0x0b0807); ASH=(0x211b18,0x3d342f,0x0e0a09)
PEAK=(-10,-129); LEFT=(-134,5); RIGHT=(134,20)          # конёк и концы скатов
DOOR=(57,35,100,38,96,124,62,124)                       # проём двери
PANES=[(-72,39,-57,62),(-53,38,-34,63),(-72,68,-57,90),(-53,69,-34,90)]
ATTIC=[(-26,-64,-1,-41),(-26,-36,-1,-14)]

class Art:
    def __init__(s,seed): s.r=random.Random(seed); s.s=skia.Surface(FW,FH); s.c=s.s.getCanvas(); s.c.clear(0); s.c.scale(K,K); s.c.translate(W/2,H/2)
    def R(s,a,b): return s.r.uniform(a,b)
    def p(s,col,w=None,a=255):
        q=skia.Paint(AntiAlias=True,Color=C(col,a))
        if w: q.setStyle(skia.Paint.kStroke_Style); q.setStrokeWidth(w); q.setStrokeCap(skia.Paint.kRound_Cap); q.setStrokeJoin(skia.Paint.kRound_Join)
        return q
    def path(s,v,closed=True,t=0.):
        P=list(zip(v[::2],v[1::2])); n=len(P); q=skia.Path(); q.moveTo(*P[0])
        for i in range(n if closed else n-1):
            g=lambda j: P[j%n] if closed else P[max(0,min(n-1,j))]
            a,b,c,d=g(i-1),g(i),g(i+1),g(i+2)
            if t: q.cubicTo(b[0]+(c[0]-a[0])*t,b[1]+(c[1]-a[1])*t,c[0]-(d[0]-b[0])*t,c[1]-(d[1]-b[1])*t,*c)
            else: q.lineTo(*c)
        if closed: q.close()
        return q
    def poly(s,col,*v,ink=0,t=0.,a=255):
        q=s.path(v,True,t)
        if ink: s.c.drawPath(q,s.p(INK,ink*2))
        s.c.drawPath(q,s.p(col,None,a)); return q
    def line(s,col,w,*v,a=255,t=.17): s.c.drawPath(s.path(v,False,t),s.p(col,w,a))
    def dot(s,col,x,y,rx,ry=None,a=255,ink=0):
        ry=ry or rx
        if ink: s.c.drawOval(skia.Rect.MakeLTRB(x-rx-ink,y-ry-ink,x+rx+ink,y+ry+ink),s.p(INK))
        s.c.drawOval(skia.Rect.MakeLTRB(x-rx,y-ry,x+rx,y+ry),s.p(col,None,a))
    def glow(s,col,a,x,y,rx,ry=None):
        ry=ry or rx; s.c.save(); s.c.translate(x,y); s.c.scale(1,ry/rx)
        s.c.drawCircle(0,0,rx,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((0,0),rx,[C(col,a),C(col,a*.35),C(col,0)],[0,.5,1]))); s.c.restore()
    def shade(s,q,y0,y1,a0,a1): s.c.drawPath(q,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([(0,y0),(0,y1)],[C(0,a0),C(0,a1)])))
    def beam(s,w,*v,wood=LOG,nails=False):
        s.line(INK,w+3,*v); s.line(wood[0],w,*v); up=[c-(w*.24 if i%2 else 0) for i,c in enumerate(v)]; dn=[c+(w*.3 if i%2 else 0) for i,c in enumerate(v)]
        s.line(wood[2],w*.3,*dn,a=210); s.line(wood[1],w*.2,*up,a=190)
        if nails: [s.dot(0x8b8a84,v[i],v[i+1],1.3) for i in(0,-2)]
    def butt(s,x,y,r,wood=EDGE):                        # торец бревна с годовыми кольцами
        s.dot(wood[0],x,y,r,ink=1.6); s.dot(wood[1],x-r*.08,y-r*.08,r*.82); s.dot(wood[0],x,y,r*.62); s.dot(wood[1],x,y,r*.42); s.dot(wood[2],x+.4,y+.3,r*.16)
        s.line(wood[2],.8,x,y,x+r*.7,y-r*.35)
    def moss(s,x,y,rx,ry,n,col=0x3f5426):
        for _ in range(n): s.dot(mixc(col,0x1c2a14,s.R(0,.9)),x+s.R(-rx,rx),y+s.R(-ry,ry),s.R(1,2.6),s.R(.8,1.8))
    def erase(s,*v,t=0.): q=s.p(0); q.setBlendMode(skia.BlendMode.kClear); s.c.drawPath(s.path(v,True,t),q)

def rect(b,j=0): l,t,r,d=b; return (l,t+j,r-j*.4,t,r,d,l+j*.3,d-j*.3)
def along(a,b,k): return a[0]+(b[0]-a[0])*k,a[1]+(b[1]-a[1])*k

def chimney(a,burnt):
    x0,x1=43,65; top=-92 if not burnt else -78
    q=a.poly(0x2a0f0c if not burnt else 0x120d0c,x0+1,top,x1-1,top,x1+2,-30,x0-1,-40,ink=1.6); a.c.save(); a.c.clipPath(q,True)
    for k in range(10):
        for i in range(-1,4):
            x=x0+i*8.6+(4.3 if k%2 else 0); y=top+2+k*6.6+a.R(-.4,.4); c=a.r.choice([0x8a2a20,0x75221a,0x9a3527,0x611b15]) if not burnt else a.r.choice([0x2a201d,0x1d1614,0x352723])
            a.poly(c,x,y,x+7.6,y-.4,x+7.8,y+5.4,x+.2,y+5.6); a.line(mixc(c,0xffffff,.22),.7,x+1,y+.9,x+6.6,y+.6,a=130)
    a.shade(q,-92,-40,0,130); a.poly(0,x1-6,top,x1+3,top,x1+3,-30,x1-4,-30,a=70); a.c.restore()
    if not burnt:
        a.poly(0x8a2a20,x0-5,-99,x1+4,-100,x1+5,-91,x0-5,-90,ink=1.6); a.line(0xc2543f,1.2,x0-3,-97.4,x1+2,-98.2,a=200); a.line(0x4a130e,1.6,x0-3,-91.8,x1+3,-92.6)
        for x in(x0+3,x0+12,x0+20): a.line(0x4a130e,.9,x,-98,x,-92)
        a.line(0x14201a,2.4,x0,-99.4,x1-1,-100,a=200)
    else: a.poly(0x2a201d,x0+1,top+2,x0+3,top-8,x0+8,top-3,x0+12,top-13,x0+15,top-3,x1-2,top+1,ink=1.4)

def walls(a,burnt):
    wood=CHAR if burnt else LOG
    a.poly(0x0a0706,-114,-6,119,14,112,132,-108,132); y=124; k=0
    while y>0:
        n=(y-2)/124; xl=-115+7*n-(4 if k%2 else 0); xr=118-7*n+(4 if k%2 else 0) if y>24 else 96; sag=a.R(-1.2,1.2); c=tuple(mixc(v,INK,a.R(0,.28)) for v in wood)
        a.beam(12.4,xl,y,-30,y+sag,40,y-sag,xr,y+.6,wood=c)
        for _ in range(7): x=a.R(xl+8,xr-30); a.line(c[2],.8,x,y+a.R(-3.5,3),x+a.R(8,24),y+a.R(-3.5,3),a=230,t=0)
        for _ in range(2): x=a.R(xl+8,xr-10); a.dot(c[2],x,y+a.R(-2,2),1.9,1.3); a.dot(c[1],x,y,.7)
        y-=13.4; k+=1
    y=124; k=0
    while y>14:
        n=(y-2)/124
        for x in(-115+7*n-(4 if k%2 else 0),118-7*n+(4 if k%2 else 0)):
            if x<0 or y>24: a.butt(x,y,6.4,wood)
        y-=13.4; k+=1
    if not burnt:
        for x,y in((-96,108),(20,30),(-16,74),(34,112),(-98,40)): a.moss(x,y+5,9,1.6,11)
        a.c.save(); a.c.translate(10,92); a.c.rotate(-9); a.poly(BOARD[0],-21,-5,20,-6,22,5,-20,6,ink=1.4); a.line(BOARD[1],1,-18,-3,17,-4,a=170); [a.dot(0x8b8a84,q,0,1.3) for q in(-16,16)]; a.c.restore()
        for i in range(3): a.line(0x0a0706,2.2,0+i*7,48+i*2,5+i*7,60,9+i*6.4,74-i*3); a.line(0x75583f,.8,1.8+i*7,48+i*2,6.8+i*7,60,10.6+i*6.4,73-i*3,a=200)   # следы когтей

def gable(a,burnt):
    q=a.path((PEAK[0],PEAK[1]+2,RIGHT[0]-6,RIGHT[1]+1,LEFT[0]+8,LEFT[1])); wood=ASH if burnt else BOARD
    a.c.drawPath(q,a.p(INK,4)); a.c.drawPath(q,a.p(wood[2])); a.c.save(); a.c.clipPath(q,True); x=-124
    while x<134:
        w=a.R(11,17); c=mixc(wood[0],wood[2],a.R(0,.75)); t=a.R(-1.5,1.5); a.poly(c,x+t,-134,x+w-1+t,-134,x+w-1,28,x,28,ink=.7)
        a.line(wood[1],.9,x+1.8+t,-130,x+1.8,26,a=100,t=0)
        for _ in range(3): u=x+a.R(3,w-3); v=a.R(-110,10); a.line(wood[2],.9,u,v,u+a.R(-.8,.8),v+a.R(10,34),a=230,t=0)
        if a.r.random()<.5: u=x+w*.5; v=a.R(-90,10); a.dot(wood[2],u,v,1.7,2.6); a.dot(wood[1],u,v,.7,1.1,a=160)
        x+=w
    for k in(0,1):                                      # тень от крыши
        e=(LEFT,RIGHT)[k]; a.line(0,26,*PEAK,*e,a=95,t=0); a.line(0,15,*PEAK,*e,a=110,t=0)
    a.c.restore(); a.beam(8,-118,6,-40,10,45,18,121,23,wood=EDGE if not burnt else CHAR)
    if not burnt:
        for x in(-84,-20,44,96): a.dot(0x8b8a84,x,8+(x+118)*.068,1.3)

def roof(a,burnt):
    wood=CHAR if burnt else EDGE
    for e,s in((LEFT,-1),(RIGHT,1)):
        dx,dy=e[0]-PEAK[0],e[1]-PEAK[1]; L=math.hypot(dx,dy); ux,uy=dx/L,dy/L; nx,ny=(uy,-ux) if s>0 else (-uy,ux)   # наружу от ската
        for row,(off,ln) in enumerate(((3.5,15),(6.5,13))):    # дранка лежит внахлёст и торчит
            d=L+3
            while d>-2:
                b=d+a.R(-1.5,1.5); w=a.R(9,ln); c=mixc(wood[0],0x18110c,a.R(.1,.8)); o=off+a.R(-.6,1.3)
                x,y=PEAK[0]+ux*b+nx*o,PEAK[1]+uy*b+ny*o; x2,y2=x-ux*w-nx*2.6,y-uy*w-ny*2.6
                a.poly(c,x,y,x2,y2,x2-nx*6,y2-ny*6,x-nx*5,y-ny*5,ink=.9); a.line(wood[1],.8,x-nx*.9,y-ny*.9,x2-nx*.6,y2-ny*.6,a=130,t=0); d-=a.R(6.5,9.5)
        m=along(PEAK,e,.52); sag=2.2; pts=(PEAK[0]+ux*2,PEAK[1]+uy*2,m[0]-nx*sag,m[1]-ny*sag,e[0],e[1])
        a.beam(10.5,*pts,wood=wood)
        for _ in range(16):
            k=a.R(.05,.9); g=along(PEAK,e,k); l=a.R(6,20); o=a.R(-3.4,3.2)-sag*math.sin(k*math.pi); a.line(wood[2],.8,g[0]+nx*o,g[1]+ny*o,g[0]+nx*o+ux*l,g[1]+ny*o+uy*l,a=210,t=0)
        if not burnt:
            for k in(.2,.47,.75): g=along(PEAK,e,k); [a.moss(g[0]+ux*i*3+nx*5.5,g[1]+uy*i*3+ny*5.5,2.6,2,5) for i in range(-3,4)]
            for k in(.3,.62,.9): g=along(PEAK,e,k); a.dot(0x8b8a84,g[0]-nx*sag*.7,g[1]-ny*sag*.7,1.3)
        a.butt(e[0],e[1],7.6,wood)
    a.butt(PEAK[0],PEAK[1],7.4,wood)

def attic(a,burnt):
    a.poly(0x08090d,-30,-68,3,-69,4,-9,-30,-9,ink=1.5)
    for b in ATTIC:
        q=a.poly(0x1c2c4c,*rect(b,.8)); a.c.save(); a.c.clipPath(q,True); a.shade(q,b[1]-4,b[3]+10,120,10); a.poly(0x7c9cc8,b[0]+3,b[3],b[0]+13,b[1],b[0]+18,b[1],b[0]+8,b[3],a=42); a.c.restore()
    a.line(0x9fb6d8,.7,-24,-38,-15,-46,-13,-56,a=120,t=0); a.line(0x9fb6d8,.7,-15,-46,-6,-44,a=120,t=0)      # трещина
    for i in range(4): a.line(0xc4ccd4,.5,-26,-64,-26+12*math.cos(i*.5),-64+12*math.sin(i*.5),a=90,t=0)
    for k in(.5,.85): a.line(0xc4ccd4,.5,*[v for i in range(4) for v in(-26+12*k*math.cos(i*.5),-64+12*k*math.sin(i*.5))],a=90,t=0)
    for v in((-30,-70,-30,-8),(4,-70,4,-8)): a.beam(4,*v,wood=EDGE)
    a.beam(3.6,-29,-38.5,3,-38.5,wood=EDGE); a.beam(5,-34,-70,8,-71,wood=EDGE,nails=True); a.beam(5.4,-35,-9,9,-8,wood=EDGE,nails=True)

def door(a):
    a.poly(0x050605,*DOOR,ink=2); a.erase(*DOOR)
    for i,(x,l) in enumerate(((59,8),(66,13),(73,7),(81,11),(88,15),(94,7))): a.poly(mixc(BOARD[0],BOARD[2],(i%3)*.3),x,34,x+7,34.4,x+5.6,36+l,x+3.4,38+l*.62,x+1.4,37+l*.8,ink=1.1); a.line(BOARD[1],.8,x+1.6,36,x+2.2,35+l*.6,a=150)   # обломки досок, как зубы
    a.beam(6,55,32,60,126,wood=EDGE); a.beam(6,102,35,98,126,wood=EDGE); a.beam(8,50,32,76,29,107,34,wood=EDGE,nails=True)
    # сорванная дверь прислонена к косяку
    a.poly(BOARD[2],103,58,115,60,113,130,100,130,ink=1.5)
    for i in range(2): a.poly(mixc(BOARD[0],BOARD[2],i*.4),103.6+i*6-.2*i,59+i,108.6+i*6,59.6+i,107+i*6,129.4,101+i*6,129.4); a.line(BOARD[1],.8,104.8+i*6,62,102.6+i*6,127,a=140)
    a.beam(3.4,102.6,74,114.4,75,wood=EDGE); a.beam(3.4,101.6,112,113.4,113,wood=EDGE); a.dot(0x9a7a3a,105,94,1.7,ink=.8)

def window(a):
    a.glow(0xff9a30,120,-53,64,46,50); a.poly(0x1a0d06,-76,34,-30,33,-29,95,-76,95,ink=1.5); [a.erase(*rect(b,1)) for b in PANES]
    for b in PANES: a.line(0xffffff,.9,b[0]+2.4,b[3]-5,b[0]+2.4,b[1]+3.4,b[0]+6,b[1]+2.6,a=90,t=0)
    a.beam(3.6,-55,35,-55,94,wood=EDGE); a.beam(3.8,-75,65.5,-31,66,wood=EDGE)
    for v in((-76,33,-75,96),(-30,32,-30,96)): a.beam(4.6,*v,wood=EDGE)
    a.beam(5.6,-81,32,-25,31,wood=EDGE,nails=True); a.beam(6.4,-82,96,-24,96,wood=EDGE,nails=True)
    for x,l in((-72,5),(-64,8),(-44,6),(-36,9)): a.poly(0xd8a860,x-1.6,98.8,x+1.6,98.8,x+.2,98.8+l,a=150,t=.1)       # потёки воска

def inside():                                           # то, что видно сквозь стёкла и проём
    a=Art(7); v=(-77,33,-28,32,-28,96,-77,96); a.c.save(); a.c.clipPath(a.path(v),True)
    a.c.drawRect(skia.Rect.MakeLTRB(-80,30,-25,100),skia.Paint(Shader=skia.GradientShader.MakeLinear([(0,38),(0,91)],[C(0xffe08a),C(0xf6b24e),C(0xc9692a)],[0,.45,1]))); a.glow(0xfff6c8,170,-50,52,24); a.c.restore()
    v=(54,32,103,34,99,127,59,127); a.poly(0x050605,*v); a.c.save(); a.c.clipPath(a.path(v),True); a.glow(0x3f8a3a,70,78,128,34,46); a.c.restore(); return a.s.makeImageSnapshot()

def shadow():                                           # скелет в профиль, идёт вправо; ступни на y = 124, сам около x = 0
    a=Art(7); D=0x1a0c07; L=lambda w,*v,t=.17:a.line(D,w,*v,t=t)
    a.dot(D,0,53,9.6,9); a.poly(D,-4,57,9.4,54,9.6,60,8,66.5,1.5,67,-3,62,t=.1); a.line(0xffc060,.9,3,62.2,9.2,61.4); [a.line(0xffc060,.6,x,60.6,x,63.4) for x in(4.6,6.6,8.4)]   # череп и зубы
    a.dot(0x5a1608,4.6,53.4,2.7,2.5); a.dot(0xff4a20,5,53.4,1.6); a.dot(0xffd080,5.3,53.2,.7)
    L(3,-1,62,-3,74,-3,88,-1,97); [a.dot(D,-2.6,64+i*4.2,2.5,1.5) for i in range(9)]
    for i,w in enumerate((8.5,9.6,9.4,8)): y=72+i*5; L(1.9,-3,y-1,w*.6,y-1.6,w,y+2.2,w*.55,y+4.6)
    L(2.6,-8,70.5,0,68.6,6,70.5); a.poly(D,-7,95,5,95,6,99,1,103,-5,102,t=.12)
    L(2.6,0,101,6,111,3,123,9,123.4); L(2.6,-2,101,-6,111,-12,121,-7,123.4)
    L(2.6,-6,71,-11,81,-1,87); L(2.4,5,71,10,81,17,78)                          # руки, в передней меч
    a.poly(D,16,80,19,78.6,27.5,46,24,42,21.6,46); L(2.6,12.4,75.6,22.4,78.4); return a.s.makeImageSnapshot()

def ground(a,burnt):
    c=(0x34332f,0x57564f) if not burnt else (0x1c1a18,0x35312d); x=-125
    a.poly(0x0c0a09,-124,143,-122,130,-100,125,110,125,126,130,130,143)
    while x<124: w=a.R(13,24); k=a.R(0,.7); a.poly(mixc(c[0],0x121110,k),x,143,x+1.5,132+a.R(-1,2),x+w*.5,129.5+a.R(-1,1.5),x+w-1.5,132+a.R(-1,2),x+w,143,ink=1.2,t=.1); a.line(c[1],.9,x+3,133,x+w*.5,131.4,a=170); x+=w+.6
    if not burnt: a.beam(7,56,131,101,131,wood=EDGE); a.moss(-96,132,24,3,34); a.moss(20,133,30,3,28); a.moss(118,134,9,3,14)
    else: a.moss(0,134,110,4,24,0x2a2420)
    if not burnt:                                       # черепок и косточки у порога
        a.line(0x0a0706,4.4,28,139,47,135); a.line(0xa39d84,2.6,28,139,47,135); [a.dot(0xa39d84,*v,1.9) for v in((27.4,137.6),(28,140.6),(47.6,133.6),(48,136.4))]
        a.dot(0xb3ad93,22,133,6.6,6,ink=1.2); a.poly(0xb3ad93,18,136,26,136,25,141,19,141,ink=1.1); a.dot(0xb3ad93,22,133.4,6.2,5.6)
        for s in(-1,1): a.dot(0x120c0a,22+s*2.5,133.6,1.8,2)
        for i in(-1,0,1): a.line(0x120c0a,.8,22+i*2,138.4,22+i*2,141)
    for x in range(-126,132,4):
        if not(54<x<102) and a.r.random()<.6: a.line(a.r.choice([0x1d2e18,0x2c4420,0x16230f]) if not burnt else 0x14120f,1.2,x,143,x+a.R(-2,2),143-a.R(4,10))

def smoke(a,frame):
    for j in range(4):
        k=((frame-1)/FRAMES+j/4)%1; x=55+k*k*40+math.sin(k*7+j*2)*4; y=-100-k*36; r=3.4+k*8; f=min(k/.12,1)*(1-k)**1.1
        a.glow(0x9fb39a,120*f,x,y,r*1.5); a.dot(0x6f7d6e,x,y,r,r*.9,a=85*f); a.dot(0xaebda8,x-r*.25,y-r*.25,r*.6,r*.52,a=75*f)

def house(frame):
    a=Art(7); smoke(a,frame); chimney(a,False); walls(a,False); gable(a,False); attic(a,False); ground(a,False); door(a); window(a); roof(a,False); return a.s.makeImageSnapshot()

def ruins():
    a=Art(7); chimney(a,True); walls(a,True); gable(a,True); ground(a,True); roof(a,True)
    a.glow(0,150,-53,62,52,50); a.glow(0,150,78,84,44,60)     # копоть вокруг проёмов
    J=lambda v:(a.c.drawPath(a.path(v),a.p(0x0a0706,4)),a.erase(*v))
    J((-78,44,-66,36,-62,40,-58,33,-52,48,-46,34,-32,35,-31,58,-42,60,-31,68,-30,90,-46,96,-76,92,-80,70,-70,56))  # окно
    J((58,35,80,32,100,37,97,62,101,68,96,74,96,124,62,124))                                                        # дверь
    J((-27,-64,-1,-64,0,-12,-12,-25,-26,-38))                                                                       # чердак
    a.erase(-150,-30,-112,-20,-121,-6,-104,2,-116,12,-99,22,-112,30,-118,52,-150,60); a.erase(-150,104,-106,108,-120,114,-104,120,-150,126)
    a.erase(150,52,112,66,104,60,108,78,116,74,112,92,150,96)
    J((-96,-34,-84,-50,-78,-44,-70,-64,-60,-58,-52,-78,-40,-72,-46,-58,-58,-52,-56,-40,-70,-38,-72,-26,-84,-30))    # пролом в скате
    J((66,-62,78,-50,84,-40,78,-30,70,-36,62,-34,64,-48,56,-54))
    for v in((-128,26,-92,-34,-64,-66),(-92,-20,-44,-70)): a.beam(5.4,*v,wood=CHAR)                                  # голые стропила
    a.beam(8,-139,139,-100,100,-84,82,wood=CHAR); a.beam(6.4,24,139,66,88,104,50,wood=CHAR); a.beam(5,-28,-38,2,-36,wood=CHAR); a.beam(7,-40,138,18,134,wood=CHAR)
    a.butt(-139,137,5,CHAR); a.butt(104,50,4,CHAR)
    for x,y in((-64,-66),(-44,-70),(66,-60),(-32,60),(99,66)): a.poly(CHAR[0],x-4,y+3,x-2,y-7,x,y-1,x+3,y-9,x+5,y+3,ink=1)
    for _ in range(60):                                       # тлеет зелёным, как и огонь внутри
        x,y=a.r.choice(((-128,26),(-92,-34),(-60,-62),(-84,84),(66,88),(0,135),(70,-40),(-78,60),(98,90))); x+=a.R(-12,12); y+=a.R(-6,6); g=a.R(.6,1.4); q=a.p(0x4ad06a,a=50); q.setBlendMode(skia.BlendMode.kSrcATop); a.c.drawCircle(x,y,g*2,q); q=a.p(0x8af0a0,a=200); q.setBlendMode(skia.BlendMode.kSrcATop); a.c.drawCircle(x,y,g*.5,q)   # только на доме, не в воздухе
    return a.s.makeImageSnapshot()

if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); sheet=skia.Surface(FW*4,FH*2); c=sheet.getCanvas(); c.clear(0); shots=[house(i) for i in range(1,FRAMES+1)]
    white=skia.Paint(ColorFilter=skia.ColorFilters.Blend(C(0xffffff),skia.BlendMode.kSrcIn)); flash=Art(7); chimney(flash,False); walls(flash,False); gable(flash,False); ground(flash,False); door(flash); roof(flash,False)
    c.drawImage(flash.s.makeImageSnapshot(),0,0,skia.SamplingOptions(),white)
    c.save(); c.scale(K,K); c.translate(W/2,H/2); [c.drawPath(flash.path(rect(b)),flash.p(0xa8a8a8)) for b in PANES+ATTIC]; c.drawPath(flash.path(DOOR),flash.p(0x8a8a8a)); c.restore()
    for i,s in enumerate(shots,1): c.drawImage(s,(i%4)*FW,(i//4)*FH)
    sheet.makeImageSnapshot().save(os.path.join(OUT,'MobHom.png'),skia.kPNG); inside().save(os.path.join(OUT,'house_inside.png'),skia.kPNG); shadow().save(os.path.join(OUT,'house_shadow.png'),skia.kPNG); ruins().save(os.path.join(OUT,'Home_0_crash.png'),skia.kPNG); print(FW,FH)
