# Чаща у домов монстров: сухие сосны и кусты. Рисует картинки в Assets/World/Props/Чаща.
# Запуск:  python3 -m pip install skia-python  &&  python3 tools/forest/thicket_generator.py
# Картинки вдвое крупнее, чем в игре. Низ картинки — земля, середина — где стоит ствол.
import skia, math, random, os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Assets','World','Props','Чаща'); os.makedirs(OUT,exist_ok=True)
K=2
def P(c,w=None,blur=0):
    p=skia.Paint(AntiAlias=True,Color=skia.Color(*[max(0,min(255,int(v))) for v in c]))
    if w: p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(w); p.setStrokeCap(skia.Paint.kRound_Cap); p.setStrokeJoin(skia.Paint.kRound_Join)
    if blur: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,blur))
    return p
def poly(pts):
    p=skia.Path(); p.moveTo(*pts[0]); [p.lineTo(*q) for q in pts[1:]]; p.close(); return p
BARK=(92,82,76); DARK=(44,38,38); LIGHT=(142,136,134)
def save(name,w,h,draw):
    s=skia.Surface(w*K,h*K); c=s.getCanvas(); c.clear(0); c.scale(K,K); c.translate(w/2,h); draw(c)
    s.makeImageSnapshot().save(os.path.join(OUT,name+'.png'),skia.kPNG)

# Сук: изломанный, к концу тоньше. Сухие сосновые суки отвисают и загибаются кверху кончиком
def branch(c,r,x,y,side,L,w,twigs=True):
    a=r.uniform(-.12,.42); pts=[(x,y)]; n=max(3,int(L/12))
    for i in range(n):
        a+=r.uniform(-.22,.14); x+=side*math.cos(a)*L/n; y+=math.sin(a)*L/n; pts.append((x,y))
    for i in range(n):
        ww=w*(1-i/n)**.8+.7; col=[d+(b-d)*.45 for d,b in zip(DARK,BARK)]
        c.drawLine(*pts[i],*pts[i+1],P(col,ww)); c.drawLine(pts[i][0],pts[i][1]-ww*.25,pts[i+1][0],pts[i+1][1]-ww*.25,P((*LIGHT,70),ww*.25))
        if twigs and i>0 and r.random()<.6:
            b=r.uniform(-1.1,1.1); l=r.uniform(8,24)*(1-i/n*.5); c.drawLine(*pts[i],pts[i][0]+side*math.cos(b)*l,pts[i][1]+math.sin(b)*l,P(col,1.2))

def pine(seed,H,w0,lean,broken):
    def draw(c):
        r=random.Random(seed); n=26; mid=[]; bend=r.uniform(-9,9)
        for i in range(n+1):
            t=i/n; mid.append((lean*t+bend*math.sin(t*math.pi),-H*t,(w0*(1-t)**.75*(.5 if broken else .52)+(3.4 if broken else 1.2))+w0*.75*max(0,1-t*9)**2))
        at=lambda t: mid[min(n,int(t*n))]
        # дальние суки — за стволом
        for k in range(int(H/34)):
            t=.2+.76*r.random()**.8; x,y,_=at(t); branch(c,r,x,y,r.choice([-1,1]),r.uniform(16,34)+58*t*r.random(),2+3.4*(1-t))
        L=[(x-w+r.uniform(-.9,.9),y) for x,y,w in mid]; Rr=[(x+w+r.uniform(-.9,.9),y) for x,y,w in mid]
        if broken:  # верхушку сломало ветром: щепа
            x,y,w=mid[-1]; top=[(x-w*.55,y-r.uniform(10,20)),(x-w*.1,y-4),(x+w*.35,y-r.uniform(18,32)),(x+w*.7,y-3)]
        else: top=[(mid[-1][0],mid[-1][1]-14)]
        body=poly(L+top+Rr[::-1]); c.drawPath(body,P(BARK))
        c.save(); c.clipPath(body,True)
        for x,y,w in mid:  # тень справа, лунный край слева
            c.drawCircle(x+w*.75,y,w*.75+4,P((*DARK,120),blur=3))
        for _ in range(int(H*.55)):  # трещины коры
            t=r.random()**1.2; x,y,w=at(t); q=x+r.uniform(-w,w); l=r.uniform(6,24); c.drawLine(q,y,q+r.uniform(-1.4,1.4),y-l,P((*r.choice([DARK,DARK,LIGHT]),r.randint(50,130)),r.uniform(.6,1.8)))
        for i in range(n): c.drawLine(L[i][0]+1,L[i][1],L[i+1][0]+1,L[i+1][1],P((*LIGHT,120),1.6))
        for _ in range(3):  # голая древесина, где кора отвалилась
            t=r.uniform(.2,.8); x,y,w=at(t); c.drawOval(skia.Rect.MakeXYWH(x-w*.5,y-16,w*.7,r.uniform(18,36)),P((128,116,104,150),blur=1.2))
        c.restore()
        for k in range(int(H/75)):  # обломанные сучки — спереди
            t=.14+.5*r.random(); x,y,w=at(t); s=r.choice([-1,1]); branch(c,r,x+s*w*.5,y,s,r.uniform(9,24),4.2,False)
        for k in range(7):  # корни
            s=r.choice([-1,1]); c.drawLine(s*w0*.4,-3,s*(w0*.8+r.uniform(4,18)),2,P(DARK,r.uniform(3,6)))
    save(f'сосна_{seed}',240,H+44,draw)

def bush(seed,W,H):
    def draw(c):
        r=random.Random(seed*7)
        tips=[]
        for k in range(26):
            a=r.uniform(-1.15,1.15); l=H*r.uniform(.6,.98)*(1-.3*abs(a)); x=r.uniform(-W*.14,W*.14); y=0; px,py=x,y
            for i in range(1,8):
                t=i/7; nx=x+math.sin(a*(.5+.6*t))*l*t*W/H*.55; ny=-math.cos(a*(.4+.5*t))*l*t
                c.drawLine(px,py,nx,ny,P([v*.85 for v in DARK],2.6*(1-t)+.8)); px,py=nx,ny
                if t>.35: tips.append((nx,ny,a))
        for depth,(col,n) in enumerate([((26,38,34),2),((40,58,46),1),((62,82,58),1)]):
            for x,y,a in tips:
                for _ in range(n):
                    if r.random()<(.25,.45,.72)[depth]: continue
                    c.save(); c.translate(x+r.uniform(-8,8),y+r.uniform(-7,7)-depth); c.rotate(r.uniform(0,360)); c.drawOval(skia.Rect.MakeXYWH(-5,-2.2,10,4.4),P(col)); c.restore()
    save(f'куст_{seed}',W+30,H+14,draw)

pine(1,540,26,22,False); pine(2,430,30,-16,True); pine(3,350,20,30,True); pine(4,590,22,-12,False)
bush(1,150,78); bush(2,110,56)
