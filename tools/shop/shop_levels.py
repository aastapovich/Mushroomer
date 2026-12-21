# Лавка шести уровней: от развалюхи до терема, и седой лавочник. Запуск:
#   python3 -m pip install skia-python  &&  python3 tools/shop/shop_levels.py
# 1 единица = 1 пиксель игры, рисуется вдвое крупнее. Начало координат: середина лавки на земле.
# Слои снизу вверх: back (стены, крыша), inside (светится), лавочник, front (прилавок, навес, вывеска), light (светится).
# Места фонарей, трубы и окна продублированы в Building/shop_visual.gd
import skia, math, random, os
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'); OUT=os.path.join(ROOT,'Assets','World','Shop'); os.makedirs(OUT,exist_ok=True)
K=2; W,H,X0,Y0=600,560,300,530      # холст и где на нём начало координат
def C(rgb,a=255): return skia.Color((rgb>>16)&255,(rgb>>8)&255,rgb&255,a)
def mixc(a,b,k): return sum(int(((a>>s)&255)*(1-k)+((b>>s)&255)*k)<<s for s in(16,8,0))
INK=0x0e0806; OLD=(0x3b3029,0x5a4a3d,0x211914); LOG=(0x4a2f1d,0x75492b,0x2a1a10); NEW=(0x5e3a20,0x93602f,0x351f11); GOLDC=0xe0a540
FONT=skia.Typeface.MakeFromFile(os.path.join(ROOT,'UI','Wood','fonts',[f for f in os.listdir(os.path.join(ROOT,'UI','Wood','fonts')) if f.lower().startswith('ruslan') and f.endswith('.ttf')][0]))
class Art:
    def __init__(s,seed,w=W,h=H,x=X0,y=Y0,k=K): s.r=random.Random(seed); s.s=skia.Surface(int(w*k),int(h*k)); s.c=s.s.getCanvas(); s.c.clear(0); s.c.scale(k,k); s.c.translate(x,y)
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
        ry=ry or rx; s.c.save(); s.c.translate(x,y); s.c.scale(1,ry/rx); s.c.drawCircle(0,0,rx,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((0,0),rx,[C(col,a),C(col,int(a*.35)),C(col,0)],[0,.5,1]))); s.c.restore()
    # бревно или доска: кромка, тело, блик, волокна. wood = (тело, блик, тень)
    def beam(s,w,*v,wood=LOG,nails=False):
        s.line(INK,w+4,*v); s.line(wood[0],w,*v); up=[c-(w*.24 if i%2 else 0) for i,c in enumerate(v)]; dn=[c+(w*.3 if i%2 else 0) for i,c in enumerate(v)]
        s.line(wood[2],w*.3,*dn,a=200); s.line(wood[1],w*.26,*up,a=210)
        if nails: [s.dot(0x9a9a96,v[i],v[i+1],1.6) for i in(0,-2)]
    # вертикальная доска с зазубренным верхом
    def plank(s,x,w,y0,y1,wood,jag=0,tilt=0):
        c=mixc(wood[0],wood[2],s.R(0,.55)); j=lambda:s.R(-jag,jag)
        s.poly(c,x+tilt,y0+j(),x+w*.45+tilt,y0+j()-jag*.4,x+w+tilt,y0+j(),x+w,y1,x,y1,ink=1.1)
        s.line(wood[1],1.1,x+2+tilt,y0+6,x+2,y1-3,a=90)
        for _ in range(2): a=x+s.R(4,w-3); s.line(wood[2],1,a+tilt*.8,y0+s.R(6,25),a+s.R(-1,1),y1-s.R(6,40),a=190)
    def moss(s,x,y,rx,ry,n,col=0x55692a):
        for _ in range(n): s.dot(mixc(col,0x2c3a18,s.R(0,.8)),x+s.R(-rx,rx),y+s.R(-ry,ry),s.R(1.6,4),s.R(1.2,2.6))
    def shroom(s,x,y,h,cap=0xb8322a,dots=True):
        s.poly(0xd8c6a4,x-h*.13,y,x-h*.1,y-h*.6,x+h*.1,y-h*.6,x+h*.15,y,ink=1.2,t=.1)
        s.poly(cap,x-h*.48,y-h*.5,x-h*.36,y-h*.9,x,y-h*1.08,x+h*.36,y-h*.9,x+h*.48,y-h*.5,x,y-h*.42,ink=1.3,t=.16)
        if dots: [s.dot(0xf2e6cf,x+a*h,y-b*h,h*.07,h*.055) for a,b in((-.22,.68),(.04,.88),(.25,.66))]
    def save(s,name): s.s.makeImageSnapshot().save(os.path.join(OUT,name+'.png'),skia.kPNG)

# Вывеска на каждом языке: слово, половина ширины доски и размер букв по уровням
SIGN={'':('ЛАВКА',[70,74,80,84,88,92],[27,28,30,31,32,33]), '_en':('EMPORIUM',[96,99,105,109,114,118],[27,28,30,31,32,33])}
WIN=(-100,-186,100,-64)              # проём окна: у всех уровней один и тот же
PEAK=[-338,-352,-392,-412,-432,-446]; EAVE=[-206,-210,-224,-232,-238,-240]; HALF=[196,202,214,222,230,234]; WALL=150
LAMPS=[[(-176,-108)],[(-178,-112),(180,-108)],[(-182,-112),(182,-112)],[(-184,-116),(184,-116)],[(-188,-120),(188,-120)],[(-190,-122),(190,-122)]]

def roof_path(a,n):
    p,e,h=PEAK[n],EAVE[n],HALF[n]
    if n==0: return a.path((-18,p+16,14,p,48,p+34,80,p+50,122,p+82,h-6,e+2,h+8,e+16,60,e+8,0,e+14,-70,e+6,-h,e+20,-h+4,e+4,-118,p+92,-70,p+38),True,.1)
    if n==1: return a.path((0,p,62,p+48,124,p+88,h,e,h+4,e+12,0,e+10,-h-4,e+14,-h,e+2,-120,p+90,-58,p+46),True,.08)
    return a.path((0,p,60,p+(e-p)*.36,130,p+(e-p)*.7,h,e-2,h+4,e+12,-h-4,e+12,-h,e-2,-130,p+(e-p)*.7,-60,p+(e-p)*.36),True,.06)

def back(n):
    a=Art(40+n); p,e,h=PEAK[n],EAVE[n],HALF[n]; wood=OLD if n<2 else LOG if n<4 else NEW
    # труба
    if n<2: a.poly(0x3c3633,104,p+110,106,p+26,124,p+24,124,p+120,ink=1.8); a.line(0x8a4a26,2,108,p+60,122,p+57); a.line(0x8a4a26,3,107,p+34,114,p+50,a=160); a.poly(0x4a423e,96,p+26,115,p+(6 if n else 12),134,p+24,ink=1.8)
    else:
        x=112; a.poly(0x35373d,x,p+130,x+2,p+18,x+40,p+18,x+44,p+150,ink=1.8)
        for k in range(7 if n<4 else 8):
            for i in range(3): a.poly(mixc(0x54575f,0x3b3d44,a.R(0,1)) if n<4 else mixc(0x7a3f2c,0x57281c,a.R(0,1)),*(lambda l,t:(l,t,l+11,t-.6,l+11,t+9,l,t+9.5))(x+3+i*13-(5 if k%2 else 0)+(5 if k%2 else 0),p+26+k*13),ink=.5)
        a.beam(9,x-5,p+18,x+21,p+15,x+48,p+18,wood=LOG)
        if n==5: a.poly(0x5a2f1c,x-2,p+14,x+21,p-6,x+45,p+14,ink=1.6)
    # стены
    a.c.save()
    if n==0: a.c.skew(.045,0)
    a.poly(0x0b0706,-WALL,e-4,WALL,e-4,WALL,0,-WALL,0)
    if n<2:                                  # гнилые доски вразнобой
        x=-WALL
        while x<WALL-4: w=min(a.R(17,27),WALL-x); a.plank(x,w-(a.R(1,4) if n==0 else 1),e+a.R(0,8),0-(a.R(0,7) if n==0 else 0),OLD,2,a.R(-3,3) if n==0 else 0); x+=w
        for y in(-212+e*0,-22): a.beam(8,-WALL,y+3,0,y,WALL,y+(5 if n==0 else 1),wood=OLD)
        for(x,y,r) in((-128,-92,.2),(118,-46,-.25),(124,-166,.12)) if n else((118,-58,-.2),):   # заплатки
            a.c.save(); a.c.translate(x,y); a.c.rotate(r*57); a.poly(0x6b4a30,-20,-8,21,-9,20,8,-21,9,ink=1.6); a.line(0x8f6641,1.2,-16,-4,16,-5,a=150); [a.dot(0xa5a39d,q,t,1.5) for q in(-16,16) for t in(-4,4)]; a.c.restore()
    else:                                    # сруб
        foot=-34 if n>=4 else 0; y=foot-8; k=0
        while y>e+2: a.beam(15,-WALL-(9 if k%2 else 3),y,WALL+(9 if k%2 else 3),y,wood=wood); y-=16.5; k+=1
        y=foot-8; k=0
        while y>e+2:
            for sx in(-1,1): q=sx*(WALL+(9 if k%2 else 3)); a.dot(wood[1],q,y,7,7.4,ink=1.6); a.dot(wood[0],q,y,4.4); a.dot(wood[1],q,y,1.8)
            y-=16.5; k+=1
        if n>=4:                             # каменный подклет
            a.poly(0x2b2d33,-166,-36,166,-36,170,0,-170,0,ink=2)
            for row in range(3):
                x=-168+row*9
                while x<160: w=a.R(19,33); a.poly(mixc(0x6a6e78,0x41444d,a.R(0,1)),x+2,-33+row*11.4,x+w-2,-34+row*11.4,x+w,-25+row*11.4,x+1,-24+row*11.4,ink=.8,t=.1); x+=w+1
        if n>=3:
            for sx in(-1,1): a.beam(12,sx*WALL*.985,e+6,sx*WALL*.985,foot-2,wood=NEW)
            if n>=4:                         # резьба на угловых столбах
                for sx in(-1,1):
                    for y in range(int(e)+24,-50,24): a.poly(GOLDC if n==5 else NEW[1],sx*WALL*.985,y-7,sx*WALL*.985+4.5,y,sx*WALL*.985,y+7,sx*WALL*.985-4.5,y,ink=.8)
    a.c.restore()
    if n==0:                                 # подпорка и щели
        a.beam(9,212,-2,149,-128,wood=OLD); a.beam(6,200,-30,152,-34,wood=OLD)
    # крыша
    q=roof_path(a,n); a.c.drawPath(q,a.p(INK,5)); a.c.drawPath(q,a.p([0x4e4327,0x584a29,0x402919,0x4a2d1a,0x5a2a1d,0x3b4a52][n])); a.c.save(); a.c.clipPath(q,True)
    if n<2:                                  # солома
        for i in range(950):
            x=a.R(-h,h); y=a.R(p,e+14); side=1 if x>0 else -1; a.line(a.r.choice([0x6e5c30,0x87713b,0x3d3219,0x57481f,0x96804a]),a.R(1,2.1),x,y,x+side*a.R(5,11),y+a.R(13,24),a=200,t=0)
        for(x,y,rx,ry) in((-96,e-38,23,15),(70,e-62,17,12),(-30,e-92,11,8)) if n==0 else((-96,e-36,14,9),):
            a.poly(0x0b0706,x-rx,y,x-rx*.5,y-ry,x+rx*.4,y-ry*.8,x+rx,y+2,x+rx*.5,y+ry,x-rx*.6,y+ry*.8,t=.14); a.line(0x2c2016,3,x-rx,y+3,x+rx,y-3)
            for i in range(9): z=x+a.R(-rx,rx); a.line(0x87713b,1.4,z,y-ry-3,z+a.R(-3,3),y-ry*.2,t=0)
        a.moss(-150,e-10,38,12,70); a.moss(120,e-26,30,13,50); a.moss(20,p+46,18,10,22)
    elif n<4:                                # тёс: доски вдоль ската
        for i in range(-13,14):
            x=i*17+a.R(-1,1); c=mixc((LOG if n==2 else NEW)[0],(LOG if n==2 else NEW)[2],a.R(0,.7)); a.poly(c,x*.25,p-6,x*.25+6,p-6,x*1.12+18,e+16,x*1.12,e+16,ink=.9); a.line(LOG[1],1,x*.3+1,p,x*1.12+4,e+12,a=80,t=0)
        a.moss(-158,e-2,30,9,46 if n==2 else 18); a.moss(146,e-8,22,8,26 if n==2 else 8)
    else:                                    # лемех: деревянная чешуя
        cols=([0x7a3424,0x94452d,0x5c2419] if n==4 else [0x2f5560,0x3d6d78,0x234049]); y=e+14; k=0
        while y>p-8:
            for i in range(-13,14): x=i*19+(9.5 if k%2 else 0); c=a.r.choice(cols); a.poly(c,x-9.5,y-21,x+9.5,y-21,x+9.5,y-7,x,y+3,x-9.5,y-7,ink=1,t=.05); a.line(mixc(c,0xffffff,.25),1.1,x-7,y-8,x,y-.5,a=110,t=0)
            y-=13.5; k+=1
    sh=skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([(0,p),(0,e+14)],[C(0,0),C(0,0),C(0,150)],[0,.55,1])); a.c.drawPath(q,sh); a.c.restore()
    # слуховое окно
    ay=p+(e-p)*(.52 if n else .55)
    if n<2:
        if n==1: a.poly(0x1a100a,-15,ay-14,15,ay-15,15,ay+14,-15,ay+14,ink=2)
        if n==0:
            a.poly(0x120b08,-17,ay-14,16,ay-16,17,ay+13,-16,ay+14,ink=2); a.beam(7,-21,ay-10,20,ay+8,wood=OLD,nails=True); a.beam(7,-20,ay+9,19,ay-11,wood=OLD,nails=True)
    else:
        a.dot((NEW if n>2 else LOG)[0],0,ay,25,ink=2.4); a.dot((NEW if n>2 else LOG)[1],0,ay,25,a=70); a.dot(0x1a0f09,0,ay,18.5)
        if n>=3:
            for i in range(12): t=i*math.pi/6; a.dot(GOLDC if n==5 else NEW[1],math.cos(t)*21.8,ay+math.sin(t)*21.8,1.9)
    # кромки крыши, карниз, конёк
    edge=OLD if n<2 else LOG if n==2 else NEW
    if n==0: a.beam(9,-24,p+6,36,p+18,86,p+50,wood=OLD); a.beam(10,-h+8,e+14,-72,e+6,0,e+13,62,e+7,h+2,e+12,wood=OLD)
    else:
        w=[0,10,13,14,15,16][n]
        for sx in(-1,1): a.beam(w,sx*-8,p-4,sx*62,p+(e-p)*.36+1,sx*132,p+(e-p)*.7,sx*(h+5),e+3,wood=edge)
        a.beam(w*.85,-h+6,e+10,0,e+(9 if n>1 else 12),h-6,e+10,wood=edge)
    if n>=4:                                 # причелины: резные зубцы вдоль кромок
        c=GOLDC if n==5 else NEW[1]
        for sx in(-1,1):
            for i in range(1,15): t=i/15; x=sx*(h+3)*t; y=p+(e-p)*(t*.93+.02)+11; a.dot(c,x,y+(1 if n==4 else 2),3.1,3.6,ink=1)
    if n>=2:
        a.line(INK,8,0,p-2,0,p-28); a.line(edge[0],4.6,0,p-2,0,p-28)
        if n==2: a.dot(edge[0],0,p-31,6,ink=1.8); a.dot(edge[1],-1.5,p-33,2.4)
        elif n in(3,4):                      # резной конь
            a.poly(edge[1],-5,p-14,-8,p-36,-2,p-47,4,p-52,6,p-46,17,p-38,16,p-32,6,p-34,7,p-14,ink=2,t=.13); a.dot(INK,6,p-41,1.5); a.line(edge[2],1.6,-4,p-40,-3,p-22)
        else:                                # золотой петух
            a.poly(GOLDC,-20,p-46,-10,p-34,4,p-30,14,p-38,14,p-50,21,p-48,16,p-58,9,p-58,5,p-46,-6,p-42,-15,p-56,-24,p-56,ink=2,t=.14); a.poly(0xc8322a,9,p-58,8,p-65,12,p-62,14,p-66,17,p-58,ink=1.2,t=.1); a.dot(INK,14,p-54,1.3); a.line(0xfbe08a,1.6,-6,p-38,6,p-37)
    for x,l in(((-188,44),(-170,30),(184,38)) if n<2 else ((-196,30),(192,24)) if n==2 else ()): a.line(0x2d3d1c,2.6,x,e+12,x+4,e+12+l*.5,x-2,e+12+l); a.moss(x,e+12+l*.6,5,l*.4,8)
    a.save(f'shop{n}_back')

def inside(n):
    a=Art(60+n); L,T,Rr,B=WIN
    q=skia.Path(); q.addRect(skia.Rect.MakeLTRB(L,T,Rr,B+4)); top,bot=[(0x9a5a26,0x4e2413),(0xb86e2c,0x5e2c15),(0xe09440,0x81401c),(0xf0a94a,0x96501f),(0xffbd58,0xa8581f),(0xffcb6c,0xb36423)][n]
    a.c.drawPath(q,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([(0,T),(0,B)],[C(top),C(bot)]))); a.c.save(); a.c.clipPath(q,True)
    for x in range(L,Rr,20): a.line(0x2a1208,1.2,x,T,x,B,a=70)
    a.glow(0xfff0b8,120+n*20,18,-146,84,70)
    D=0x3a1a0b
    if n==0: a.line(0x1a0c06,1,L,T+16,L+20,T,a=200); [a.line(0xe8d8b8,.8,L,T+r,L+r*.8,T+r*.75,L+r,T,a=110) for r in(12,20,29)]    # паутина
    shelf=lambda x0,x1,y:(a.line(INK,6.5,x0,y,x1,y),a.line(0x6b3d1d,4,x0,y,x1,y))
    def jar(x,y,c,h=15): a.poly(c,x-5,y,x-5.5,y-h*.65,x-2.6,y-h*.8,x-2.6,y-h,x+2.6,y-h,x+2.6,y-h*.8,x+5.5,y-h*.65,x+5,y,ink=1.2,t=.08); a.line(0xffffff,1.2,x-3,y-h*.55,x-3,y-3,a=110); a.line(0x8a5a30,2.6,x-2.4,y-h-1,x+2.4,y-h-1)
    shelf(-98,-52,-124)
    stock=[[(-86,0x6a7a4a)],[(-88,0x6a7a4a),(-70,0x8a4a3a)],[(-90,0x5f8f6a),(-76,0xb0503a),(-62,0xc99a3a)]][min(n,2)]; [jar(x,-127,c,15+(i%2)*4) for i,(x,c) in enumerate(stock)]
    if n>=1: shelf(58,98,-120); a.shroom(70,-123,13,0x9a5a2c,False)
    if n>=2: a.shroom(86,-123,15); shelf(-98,-56,-92); [jar(x,-95,c,13) for x,c in((-88,0xc98a3a),(-72,0x4a7a9a))]
    if n>=3: shelf(62,98,-154); [jar(x,-157,c,14) for x,c in((72,0x7a4a8a),(88,0x5f8f6a))]
    if n>=4: shelf(-98,-60,-156); [jar(x,-159,c,13) for x,c in((-90,0xc8322a),(-74,0xe0b040))]; a.dot(GOLDC,86,-96,9,9,ink=1.6); a.line(0xfbe9a8,2,82,-100,86,-103)
    for x in [(-40,),(-44,52),(-44,-28,54),(-46,-30,40,56),(-46,-30,40,56),(-46,-30,40,56)][n]:     # связки трав и грибов
        a.line(D,1.4,x,T,x,T+14); a.poly(0x6b7a34 if x%4 else 0x8a4a2a,x-4,T+14,x+4,T+14,x+7,T+31,x,T+36,x-7,T+31,ink=1.3,t=.12)
    a.c.restore(); a.save(f'shop{n}_inside')

def front(n,lang=''):
    a=Art(80+n); L,T,Rr,B=WIN; e=EAVE[n]; wood=OLD if n<2 else LOG if n==2 else NEW
    # рама окна
    if n==0: a.beam(9,L-3,T-6,L+1,-120,L-5,B+2,wood=OLD); a.beam(9,Rr+4,T-2,Rr-1,-110,Rr+3,B+2,wood=OLD); a.beam(9,L-10,T-5,0,T-1,Rr+12,T-6,wood=OLD)
    else:
        w=[0,9,11,13,14,15][n]; [a.beam(w,x,T-4,x,B+2,wood=wood) for x in(L-4,Rr+4)]; a.beam(w,L-12,T-5,Rr+12,T-5,wood=wood)
    if n>=3:                                 # наличник: ставни с узором
        for sx in(-1,1):
            x0=sx*112; x1=sx*138; a.poly(0x7a2a20 if n<5 else 0x2c5a66,x0,T+2,x1,T-2,x1,B,x0,B-2,ink=2); cx=(x0+x1)/2; c=0xe8d2a0 if n<5 else GOLDC
            for y in(T+32,B-30): a.poly(c,cx,y-13,cx+8,y,cx,y+13,cx-8,y,ink=1); a.dot(0x7a2a20 if n<5 else 0x2c5a66,cx,y,3,4)
            a.dot(c,cx,(T+B)/2,3.6,ink=1)
    # прилавок
    if n==0:
        a.poly(0x2a1c13,-96,-60,-70,-60,-68,0,-98,0,ink=2); a.dot(0x6a4e34,-83,-60,14,4,ink=1.4); a.poly(0x2a1c13,64,-58,86,-58,88,0,62,0,ink=2)   # доска на двух пнях
        a.beam(11,-116,-60,0,-64,112,-66,wood=OLD,nails=True)
    else:
        f=[0,20,24,28,30,30][n]
        for i in range(12): x=-106+i*17.7; a.plank(x,17,B+6,B+6+f,wood)
        a.beam([0,11,14,15,16,17][n],-122,B+1,0,B+2,122,B+1,wood=wood)
        if n>=4:
            for i in range(11): x=-95+i*19; a.poly(GOLDC if n==5 else 0xc9965a,x,B+14,x+6,B+20,x,B+28,x-6,B+20,ink=1)
    # товар на прилавке
    if n>=1: a.shroom(-84,B-5,15,0x9a5a2c,False); a.shroom(-70,B-5,12,0x9a5a2c,False)
    if n>=2: a.poly(0xa8682c,56,B-5,58,B-15,72,B-19,88,B-15,90,B-5,ink=1.6,t=.14); [a.line(0xe0a860,1.8,x,B-15,x+5,B-11) for x in(64,71,78)]
    if n>=3: a.shroom(-56,B-5,17)
    if n>=5: a.poly(0xc99a4a,30,B-5,28,B-17,34,B-22,44,B-22,50,B-17,48,B-5,ink=1.6,t=.1); a.line(0x7a5018,2,32,B-19,46,B-19)
    # навес
    if n==0:
        a.poly(0x4a3a30,-104,T-8,-30,T-4,-34,T+14,-46,T+9,-56,T+22,-70,T+12,-84,T+26,-100,T+12,ink=1.8,t=.05); a.line(0x6a5646,1.4,-92,T-2,-88,T+14)   # тряпка вместо навеса
    else:
        cols=[None,(0x6a5238,0x584430),(0x6a4a30,0x4a3524),(0xa8322a,0xe6d3ae),(0xa8322a,0xe6d3ae),(0x2c6a78,0xf0dca8)][n]; k=10; w=[0,26,28,32,34,36][n]
        for i in range(k):
            u0=-104+i*20.8; v0=-116+i*23.2; c=cols[i%2]; a.poly(c,u0,T-8,u0+20.8,T-8,v0+23.2,T+w-10,v0+11.6,T+w+(a.R(-7,2) if n==1 else 0),v0,T+w-10,ink=1.4,t=.04)
        if n==1: a.poly(0x7a5a44,-30,T+2,-10,T,-8,T+14,-28,T+15,ink=1.1); a.line(0xc9b48a,1,-27,T+4,-12,T+3)
        a.c.drawPath(a.path((-104,T-8,104,T-8,112,T+10,-112,T+10)),skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([(0,T-8),(0,T+12)],[C(0,120),C(0,0)])))
        a.beam([0,7,8,9,10,10][n],-108,T-9,108,T-9,wood=wood)
    # вывеска
    sy=e-12 if n else e-10; word,tw,size=SIGN[lang][0],SIGN[lang][1][n],SIGN[lang][2][n]
    a.c.save(); a.c.translate(0,sy)
    if n==0: a.c.translate(12,4); a.c.rotate(-7)
    if n==1: a.c.rotate(1.5)
    if n<3: [a.line(INK,3.4,x,-20,x+3,-40) for x in((-tw+14,tw-14) if n else(tw-16,))]; [a.line(0xa08a5c,1.8,x,-20,x+3,-40) for x in((-tw+14,tw-14) if n else(tw-16,))]
    q=a.poly(wood[0],-tw,-19,-tw*.3,-22,tw*.5,-20,tw+2,-22,tw-3,-4,tw+4,19,tw*.2,21,-tw*.5,19,-tw-3,21,-tw+3,2,ink=2.4,t=.06); a.c.save(); a.c.clipPath(q,True)
    for y in(-12,-3,6,14): a.line(wood[2],1.2,-tw,y,-tw*.2,y+a.R(-2,2),tw*.4,y+a.R(-2,2),tw,y,a=200)
    a.line(wood[1],2.4,-tw,-18,tw,-19,a=170); a.c.restore()
    if n>=4: q=a.path((-tw+7,-14,tw-7,-15,tw-6,14,-tw+7,14)); a.c.drawPath(q,a.p(GOLDC if n==5 else 0xc9965a,1.8))
    [a.dot(0x9c9a94,x,y,2,ink=.8) for x in(-tw+9,tw-9) for y in((-12,12) if n<4 else(0,))]
    f=skia.Font(FONT,size); w=f.measureText(word); a.c.drawString(word,-w/2,11,f,a.p(INK,4)); a.c.drawString(word,-w/2,11,f,a.p([0xb5a486,0xc9b48a,0xd8a860,0xe8b060,0xf0b85a,0xffd070][n]))
    if n==5: a.shroom(-tw-2,16,24); a.shroom(tw+4,16,20)
    a.c.restore()
    # гирлянды сушёных грибов
    if n>=4:
        for sx in(-1,1):
            pts=[(sx*(120+i*13),e+20+math.sin(i/7*math.pi)*17) for i in range(8)]; a.line(0x8a6a3a,1.4,*[c for q in pts for c in q])
            for x,y in pts[1:-1]: a.poly(a.r.choice([0xb8834a,0x9a5a2c,0xc8322a]),x-5,y+4,x-3.5,y-1,x+3.5,y-1,x+5,y+4,ink=1,t=.12); a.line(0xe0cfae,2,x,y+5,x,y+8)
    # фонари: крюк, крышка, стекло (пламя — в слое light)
    for x,y in LAMPS[n]:
        sx=1 if x>0 else -1; iron=0x4a3a30 if n<2 else 0x3a3a40 if n<5 else 0xa87a2c; a.line(INK,5,x-sx*34,y-46,x-sx*8,y-52,x,y-44,x,y-28); a.line(iron,2.6,x-sx*34,y-46,x-sx*8,y-52,x,y-44,x,y-28)
        a.poly(0x1a1210,x-9,y-17,x+9,y-17,x+7,y+17,x-7,y+17,ink=2); a.poly(iron,x-15,y-16,x,y-31,x+15,y-16,ink=2); a.poly(iron,x-11,y+16,x+11,y+16,x+8,y+22,x-8,y+22,ink=1.8)
    # вещи вокруг
    def crate(x,y,w=46,h=40):
        a.poly(wood[0],x,y,x+w,y,x+w,y-h,x,y-h,ink=2); [a.line(wood[2],1.6,x+2,y-h*t,x+w-2,y-h*t) for t in(.33,.66)]; a.beam(5,x+4,y-4,x+w-4,y-h+4,wood=wood); a.beam(5,x+2,y-h+2,x+w-2,y-h+2,wood=wood)
    def barrel(x,y):
        a.poly(wood[0],x-20,y,x-25,y-24,x-20,y-50,x+20,y-50,x+25,y-24,x+20,y,ink=2,t=.12); [a.line(wood[2],1.4,x+t*18,y-48,x+t*23,y-24,x+t*18,y-2) for t in(-.5,0,.5)]; [a.line(0x77777c,3.4,x-21-k,yy,x,yy+3,x+21+k,yy) for yy,k in((y-40,1.5),(y-11,1.5))]; a.dot(wood[1],x,y-50,20,4.5,ink=1.5)
    def sack(x,y,caps=True):
        a.poly(0x8a744e,x-21,y,x-25,y-22,x-13,y-38,x+13,y-38,x+24,y-22,x+20,y,ink=2,t=.14); a.line(0x5e4c30,1.6,x-10,y-28,x-13,y-8); a.line(0xb59c6e,1.8,x+9,y-30,x+13,y-12)
        if caps: a.shroom(x-9,y-34,17); a.shroom(x+9,y-34,16,0x9a5a2c,False); a.shroom(x,y-35,20)
    if n==0:
        a.poly(0x3a2c20,-206,0,-210,-6,-176,-16,-150,-9,-146,0,ink=2,t=.1); a.beam(7,-204,-9,-160,-18,wood=OLD)             # куча хлама и бурьян
        for x in(-222,-214,-140,136,148,222): a.line(0x4a5a26,2.4,x,0,x+a.R(-5,5),-a.R(18,38)); a.line(0x3a4a1e,2,x+5,0,x+a.R(2,14),-a.R(12,26))
    if n==1: crate(-214,0); a.shroom(206,0,18,0x9a5a2c,False); a.shroom(218,0,13,0x9a5a2c,False)
    if n==2: crate(-222,0); barrel(206,0)
    if n==3: crate(-232,0); sack(-164,0); barrel(206,0); a.shroom(242,0,22)
    if n>=4:
        crate(-238,0); crate(-232,-41,36,30); sack(-168,0); barrel(200,0); a.shroom(236,0,26); a.shroom(252,0,18)
        for x in(-120,120):                  # ящики с цветами под ставнями
            a.poly(wood[0],x-22,B+6,x+22,B+6,x+19,B+21,x-19,B+21,ink=1.8)
            for i in range(6): z=x-17+i*7; a.line(0x5a7a34,2,z,B+6,z+a.R(-2,2),B-5); a.dot(0xe8d8b0 if i%2 else 0xd0503a,z,B-7,3.6,ink=.9)
    if n==5:                                 # флажки от конька к карнизу
        p=PEAK[5]
        for sx in(-1,1):
            for i in range(1,8): t=i/8; x=sx*(34+170*t); y=p+60+118*t+math.sin(t*math.pi)*20; a.poly([0xc8322a,GOLDC,0xe8d8b0][i%3],x-6,y,x+6,y,x,y+13,ink=1)
            a.line(0xc9b48a,1.4,*[c for i in range(9) for t in(i/8,) for c in(sx*(34+170*t),p+60+118*t+math.sin(t*math.pi)*20)])
    if n>=2:                                 # решётка подвала: там Лунный Шар
        a.poly(0x0c0808,-26,-25,26,-25,24,-5,-24,-5,ink=2.4,t=.12)
    a.save(f'shop{n}_front{lang}')

def light(n,lang=''):
    a=Art(90+n); e=EAVE[n]; p=PEAK[n]; ay=p+(e-p)*(.52 if n else .55)
    a.glow(0xff9a3a,[34,44,60,70,78,88][n],0,-124,158,120)
    if n==0:                                 # свет сочится сквозь щели
        for x,y,h in((-138,-96,34),(134,-120,42),(127,-40,20)): a.line(0xffa848,2,x,y,x+1,y-h,a=190); a.glow(0xff9a3a,90,x,y-h/2,14,26)
    if n==1: a.poly(0xd08a3a,-12,ay-11,12,ay-12,12,ay+11,-12,ay+11); a.line(0x1a0f09,2.6,0,ay-12,0,ay+12); a.line(0x1a0f09,2.6,-13,ay,13,ay); a.glow(0xffb050,60,0,ay,34)
    if n>=2:
        a.dot(0xffc25a,0,ay,17.5); a.glow(0xfff2c0,220,0,ay-2,17); a.line(0x1a0f09,2.8,0,ay-18,0,ay+18); a.line(0x1a0f09,2.8,-18,ay,18,ay); a.glow(0xffb050,70+n*8,0,ay,58)
    # отсвет Лунного Шара из подвала
    if n<2: a.glow(0x66d8ff,110,0,-4,52,14); [a.line(0x8fe6ff,2,x,-3,x+9,-6,a=200) for x in(-20,-4,12)]
    else:
        a.dot(0x7fe0ff,0,-15,23,8.5); a.glow(0xf0ffff,255,0,-15,16,9); [a.line(0x0a0808,2.8,x,-26,x,-4) for x in(-13,0,13)]; a.glow(0x66d8ff,95,0,-14,78,30)
    for x,y in LAMPS[n]:
        k=.7 if n<2 else 1; a.glow(0xffa030,int(120*k),x,y,54); a.poly(0xffb02e if n else 0xd88a2a,x-7.5,y-15,x+7.5,y-15,x+6,y+15,x-6,y+15); a.glow(0xffffd8,255 if n else 170,x,y+2,9,15); a.line(0x1c1a1a,1.8,x,y-16,x,y+16)
    if n>=3:
        word,tw,size=SIGN[lang][0],SIGN[lang][1][n],SIGN[lang][2][n]; f=skia.Font(FONT,size); w=f.measureText(word); sy=e-12; a.glow(0xff9a30,60,0,sy,tw+16 if lang else 100,30); a.c.drawString(word,-w/2,sy+11,f,a.p([0,0,0,0xf0b868,0xffc670,0xffdc8a][n]))
    if n==5:                                 # огоньки вдоль карниза
        for i in range(-6,7):
            if abs(i)>2: x=i*33; a.glow(0xffc050,150,x,e+22,15); a.dot(0xffe9a8,x,e+22,2.8,3.6)
    a.save(f'shop{n}_light{lang}')

def keeper():
    # седой лавочник по пояс, прилавок закрывает его снизу. Середина лица в (0,0), смотрит чуть вправо
    for name in('keeper','keeper_shut'):
        a=Art(7,120,111,60,64,4); G1,G2,G3=0xd9d6cc,0xa9a69e,0xf7f5ee; SK,SKD=0xdca27a,0xb0745a
        a.poly(0x4c5a38,-46,104,-44,52,-34,36,-12,27,14,27,36,36,45,52,47,104,ink=1.8,t=.12); a.poly(0x3a462a,-46,104,-44,54,-34,40,-30,104,t=.08)      # зелёный кафтан
        a.line(0x2c3620,2,-27,50,-25,100); a.line(0x2c3620,2,30,50,29,100); a.poly(0xe6dac0,-9,26,16,26,11,52,3,60,-5,50,ink=1.3,t=.08)
        a.poly(G2,-23,-8,-25,10,-20,25,-9,24,-10,-10,ink=1.6,t=.14); a.poly(G2,22,-8,24,8,20,18,14,12,14,-8,ink=1.6,t=.14)                                  # седые волосы
        a.poly(SK,-17,-19,17,-19,20,-2,17,14,3,20,-13,14,-18,-2,ink=1.7,t=.15); a.poly(SKD,-17,-18,-11,-18,-13,12,-18,0,t=.12,a=150)
        a.poly(SK,-20,-3,-16,-5,-14,2,-17,8,-20,5,ink=1.3,t=.14)
        a.poly(G1,-17,5,-9,9,3,7,14,9,19,4,21,18,15,38,5,55,-4,44,-14,30,-18,17,ink=1.7,t=.13)                                                           # борода
        for x,y,d in((-11,15,3),(-5,18,3),(2,20,1),(9,18,-1),(15,14,-3)): a.line(G2,1.5,x,y,x+d*.6,y+11,x+d,y+21)
        for x,y in((-8,13),(6,14),(12,22),(-1,28)): a.line(G3,1.6,x,y,x+1,y+9)
        a.line(0x5a2c20,2,-2,11.5,4,13.5,10,11.5)
        a.poly(G3,-9,8,-3,3.4,4,5.6,11,3.4,18,7,11,10.5,4,8.6,-3,10.5,ink=1.2,t=.14)                                                                     # усы
        for x,r in((-4.5,3.9),(9,3.6)):
            if name=='keeper': a.dot(0xfffdf6,x,-5,r,4,ink=1); a.dot(0x3a5a7a,x+1,-4.6,1.9,2.3); a.dot(INK,x+1.1,-4.6,1.1,1.4); a.dot(0xffffff,x+1.7,-5.6,.7)
            else: a.line(INK,1.7,x-r,-4,x,-2.4,x+r,-4)
        a.poly(0xd08a68,1.5,-4,5,-4,8,2,5,5,0,4,-.6,1,ink=1.3,t=.15); a.dot(0xf0b898,3.6,.6,1.4,1.1)
        a.poly(G3,-11,-11,-5,-14,1,-11.5,-5,-9.4,ink=1.1,t=.14); a.poly(G3,5,-11.5,10,-14,15.5,-11,10,-9.4,ink=1.1,t=.14)                                    # кустистые брови
        [a.line(SKD,1,x,-9+i*2.2,x+3,-8+i*1.6,a=150) for i in range(2) for x in(13.6,)]
        a.poly(0x6b4426,-21,-15,-19,-31,-8,-40,8,-40,19,-31,21,-15,0,-13,ink=1.8,t=.13); a.poly(0x4a2d18,-21,-15,-19,-31,-9,-39,-11,-15,t=.1,a=170)         # шапка с меховой опушкой
        a.poly(0xa89a84,-24,-13,-23,-20,-12,-22,0,-22.5,12,-22,23,-20,24,-13,12,-12,0,-11.5,-12,-12,ink=1.7,t=.12); [a.line(0x7c705e,1.2,x,-19,x-1.5,-14) for x in range(-19,23,5)]; [a.line(0xd2c6b0,1.2,x+2,-20,x+1,-17) for x in range(-17,21,6)]
        a.save(name)

for n in range(6):
    back(n); inside(n)
    for lang in SIGN:
        front(n,lang)
        if n>=3 or not lang: light(n,lang)   # буквы светятся с третьего уровня
keeper()
