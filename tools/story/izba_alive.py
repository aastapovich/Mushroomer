# Лукьян за столом: лицо с выражениями, руки с пальцами, рубаха (простая и праздничная), кружка и муха.
# Рисуется по числам (Pose), поэтому выражения плавно переходят одно в другое. В игре то же самое делает UI/Story/izba_face.gd.
# Части для игры:  python3 tools/story/izba_alive.py parts   → Assets/Story/Izba (и 2 — красная рубаха). В конце печатает места: они в izba.gd
# Проба для автора:
# Запуск:  python3 tools/story/izba_alive.py ПАПКА      → alive_sheet.png (было и стало, выражения лица)
#          python3 tools/story/izba_alive.py ПАПКА film → alive.mp4 (сценка с мухой; нужен imageio-ffmpeg)
import os,sys
SRC=os.path.join(os.path.dirname(os.path.abspath(__file__)),'izba_generator.py'); DIR=sys.argv[1]; __file__=SRC
exec(open(SRC,encoding='utf-8').read().split("if __name__==")[0])
import numpy as np
from types import SimpleNamespace as NS
HERO=(634,292); LIP,LIP_D,MOUTH=C(0xcf7a66),C(0xa24f42),C(0x4a1512); SKIN_L=C(0xf3c6a0); MID=C(0xa9652f)
Q=random.Random(4); U=Q.uniform
mix=lambda a,b,k: a+(b-a)*k
clamp=lambda v,a=0.,b=1.: max(a,min(b,v))
def alpha(col,k): return skia.ColorSetA(col,int(k))
def Pose(**k):
    p=dict(look=((0,0),(0,0)),lid=(0,0),low=(0,0),brow=((0,0),(0,0)),mw=30,mo=0,mc=3,teeth=0,pout=0,puff=0,jaw=0,must=(0,0),sniff=0,tilt=0,dx=0,dy=0,drum=(0,0,0,0),breath=0,mug=0,blush=0,sweat=0,bare=False); p.update(k); return NS(**p)

# прядь: толстая у корня, острая на конце
def lock(a,col,w,x0,y0,x1,y1,x2,y2):
    L_,R_=[],[]
    for i in range(9):
        t=i/8; x=(1-t)**2*x0+2*t*(1-t)*x1+t*t*x2; y=(1-t)**2*y0+2*t*(1-t)*y1+t*t*y2; u=(1-t)*(x1-x0)+t*(x2-x1); v=(1-t)*(y1-y0)+t*(y2-y1); n=math.hypot(u,v) or 1; h=w*.5*math.sin(math.pi*min(1,.18+t*.82))**.7; L_+=[(x-v/n*h,y+u/n*h)]; R_+=[(x+v/n*h,y-u/n*h)]
    q=skia.Path(); q.moveTo(*L_[0]); [q.lineTo(*p) for p in L_[1:]+R_[::-1]]; q.close(); a.c.drawPath(q,a.p(col))
def fold(a,w,x0,y0,x1,y1,x2,y2,k=1.):   # складка: сходит на нет с обоих концов, под ней светлая кромка
    for col,ww,dy in((alpha(LIGHT,150*k),w*.55,w*.55),(alpha(FOLD,175*k),w,0)):
        L_,R_=[],[]
        for i in range(11):
            t=i/10; x=(1-t)**2*x0+2*t*(1-t)*x1+t*t*x2; y=(1-t)**2*y0+2*t*(1-t)*y1+t*t*y2+dy; u=(1-t)*(x1-x0)+t*(x2-x1); v=(1-t)*(y1-y0)+t*(y2-y1); n=math.hypot(u,v) or 1; h=ww*.5*math.sin(math.pi*t); L_+=[(x-v/n*h,y+u/n*h)]; R_+=[(x+v/n*h,y-u/n*h)]
        q=skia.Path(); q.moveTo(*L_[0]); [q.lineTo(*p) for p in L_[1:]+R_[::-1]]; q.close(); a.c.drawPath(q,a.p(col))
def shade(a,al,w,blur,*v): q=a.p(alpha(FOLD,al),w); q.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,blur)); a.c.drawPath(a.path(v,False),q)
def soft(a,col,al,x,y,rx,ry): a.c.save(); a.c.translate(x,y); a.c.scale(1,ry/rx); a.c.drawCircle(0,0,rx,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((0,0),rx,[alpha(col,al),alpha(col,al*.55),alpha(col,0)],[0,.5,1]))); a.c.restore()

# ── волосы, лоб, уши ──
BACK=[(U(-90,-74),U(-60,-20),U(-92,-80),U(40,90)) for _ in range(12)]+[(U(74,84),U(-60,-20),U(74,84),U(40,86)) for _ in range(9)]
TOP=[]
for i in range(44):
    t=i/43; x0=mix(-60,66,t)+U(-3,3); y0=-126+abs(t-.5)**2*110+U(-2,3); x1=mix(-72,76,t); hem=np.interp(x1,[-76,-68,-54,-30,-12,0,7,14,26,40,58,69,76],[-40,-60,-90,-103,-98,-80,-72,-80,-98,-102,-90,-62,-40]); TOP.append((x0,y0,mix(x0,x1,.6)+U(-3,3),mix(y0,hem,.5),x1+U(-3,3),hem-U(3,12),U(2,4.6),Q.choice((HAIR_D,HAIR_D,MID,HAIR_L,HAIR_L))))
def head2(a,p):
    q=a.O(HAIR,-64,-96,-84,-60,-92,-10,-94,40,-90,70,-92,88,-78,86,-70,96,-60,90,60,90,70,94,80,82,88,82,85,60,88,38,86,-10,80,-60,62,-96,ink=9); a.clip(q)
    a.F(HAIR_D,-100,-20,-84,10,-76,60,-60,100,-110,100); a.F(HAIR_D,100,0,80,30,72,100,110,100)
    [lock(a,HAIR_L if i%3==0 else C(0x4a2412),4,x,y,(x+u)/2+(-3 if x<0 else 3),(y+v)/2,u,v) for i,(x,y,u,v) in enumerate(BACK)]; a.end()
    for s,x,w in((-1,-78,1),(1,78,.8)):
        q=a.O(SKIN,x-s*8*w,-20,x+s*8*w,-24,x+s*15*w,-8,x+s*10*w,12,x,24,x-s*8*w,18,ink=7); a.clip(q); soft(a,C(0xc2604a),150,x+s*2*w,0,12,18); a.end()
        a.L(SKIN_D,3,x+s*2*w,-15,x+s*10*w,-12,x+s*9*w,2,x+s*4*w,10); a.L(C(0x9c5a42),2.4,x+s*3*w,-6,x+s*6*w,-1,x+s*3*w,6); [a.L(HAIR,1.4,x+s*4*w,-19+i*3,x+s*(9+i)*w,-26+i*3) for i in(0,1)]
    q=a.O(SKIN,-74,20,-77,-30,-70,-76,-46,-108,2,-120,46,-108,70,-76,77,-30,74,20,62,70,0,90,-62,70,ink=8); a.clip(q)
    soft(a,C(0xb06a4c),150,-84,-10,40,96); soft(a,C(0xb06a4c),90,88,0,30,90); soft(a,SKIN_L,190,32,-72,34,24); soft(a,SKIN_L,90,-30,-74,26,16)
    soft(a,C(0xa8644a),110,-31,-20,28,17); soft(a,C(0xa8644a),110,40,-20,26,17)   # глазницы
    for x,s in((-48,-1),(58,1)): soft(a,C(0xd9604a),125+70*p.blush,x,24,27,20); soft(a,SKIN_L,120,x+s*2,12,14,8)
    [a.D(C(0xa8603f,110),x,y,1.2,1.1) for x,y in((-58,14),(-51,20),(-44,13),(-38,21),(62,14),(54,20),(67,21),(48,15))]   # веснушки
    if p.bare: a.end(); return
    wrinkles(a,p); a.end(); hair(a)
def wrinkles(a,p):
    up=(p.brow[0][0]+p.brow[1][0])/2; k=clamp(up/9)   # морщины на лбу собираются, когда брови вверх
    for i,(x0,x1,y) in enumerate(((-36,10,-68),(-30,34,-58),(-22,28,-49.5))):
        al=95+120*k-20*i; a.L(alpha(C(0xa8623f),clamp(al,30,230)),2.2+1.2*k,x0,y-up*.45,mix(x0,x1,.3),y-3-up*.7,mix(x0,x1,.7),y-2-up*.7,x1,y+1-up*.45); a.L(alpha(SKIN_L,al*.6),1.6,x0+4,y+3.4-up*.45,(x0+x1)/2,y+.8-up*.7,x1-4,y+4-up*.45)
    frown(a,clamp(-up/6))
def frown(a,fr):
    fr and [a.L(alpha(C(0x9c5638),210*fr),2.8,x,-42,x+d,-28) for x,d in((0,-1),(9,1))]   # складки между бровями
def hair(a):
    q=a.O(HAIR,-76,-38,-83,-74,-68,-108,-38,-130,4,-138,44,-130,70,-108,82,-74,76,-38,69,-58,58,-88,40,-102,26,-98,14,-78,7,-70,0,-78,-12,-98,-30,-103,-54,-88,-68,-58,ink=8); a.clip(q)
    soft(a,HAIR_L,120,16,-124,46,16); a.F(HAIR_D,-90,-30,-86,-80,-66,-116,-60,-98,-74,-66,-72,-30); [lock(a,c,w,x0,y0,x1,y1,x2,y2) for x0,y0,x1,y1,x2,y2,w,c in TOP]; a.end()
    for v in((-20,-134,-28,-148,-40,-150),(8,-137,14,-150,26,-152),(30,-134,42,-146,52,-143),(-70,-104,-84,-108,-92,-100),(78,-88,90,-88,94,-78)): lock(a,INK,6.4,*v); lock(a,HAIR,3.2,*v)   # вихры

# ── глаза ──
def iris(a,px,py):
    a.D(C(0x33190b),px,py,9.6,9.8); a.D(C(0x7a4a22),px,py,8.3,8.5); a.c.drawCircle(px,py+2.6,5.6,a.p(C(0xa8703a,170))); [a.L(C(0x4d2b12,150),.9,px+math.cos(g)*4.6,py+math.sin(g)*4.6,px+math.cos(g)*7.8,py+math.sin(g)*7.8) for g in(j*.52 for j in range(12))]
    a.D(INK,px,py,4.7,4.9); a.D(C(0xffffff),px+3.2,py-3.4,2.7,2.7); a.D(C(0xffffff,170),px-3,py+3.4,1.4,1.4)
def eyes(a,p):
    for i,(x,w,s) in enumerate(EYES):
        t=mix(10.5,-3.4,clamp(p.lid[i])) if p.lid[i]>=0 else 10.5-p.lid[i]*7; b=mix(4.5,-2.5,clamp(p.low[i])) if p.low[i]>=0 else 4.5-p.low[i]*4; w=w+max(0,-p.lid[i])*1.5
        shut=t+b<2.4; top=(x-w,-9,x-w*.55,-9-t*.82,x,-9-t,x+w*.55,-9-t*.82,x+w,-9); bot=(x+w*.5,-9+b*.8,x,-9+b,x-w*.5,-9+b*.8)
        if not shut:
            q=a.path(top+bot,True); a.c.drawPath(q,a.p(C(0xfffaf0))); a.clip(q); soft(a,C(0xd98a78),110,x-s*w*.95,-8,7,6)
            u,v=p.look[i]; px,py=x+u,-10.4+v; iris(a,px,py); a.L(C(0x2a1810,95),6.4,*top); a.end()
        # веки: кожа сверху и мешочек снизу
        fold=-9-t-6.5+(3 if p.lid[i]>0 else 0); a.F(C(0xcf9670),*top[:10],x+w*.7,fold+3,x,fold-1,x-w*.7,fold+3)
        a.L(INK,4.8,x-w-1.5,-8,*top[2:8],x+w+1.5,-8); a.L(INK,2.2,x-w,-8.6,x-w*.5,-9+b*.8,x,-9+b,x+w*.5,-9+b*.8,x+w,-8.6)
        [a.L(INK,2.2,x+s*(w-2+j*1.5),-10-j*2.5,x+s*(w+4+j*1.2),-12.5-j*3.6) for j in(0,1)]   # ресницы
        a.L(C(0x9c5a3c,220),2.4,x-w*.95,-12-t*.35,x-w*.5,fold,x,fold-3,x+w*.5,fold,x+w*.95,-12-t*.35)
        lift=clamp(p.low[i])*4; a.L(C(0xa8623f,170),2.6,x-w*.8,2-lift,x-w*.2,7-lift,x+w*.4,7-lift,x+w*.9,1-lift); a.L(alpha(SKIN_L,130),1.8,x-w*.5,9.6-lift,x+w*.1,11-lift,x+w*.6,9-lift)
        k=.45+.55*clamp(p.low[i]); [a.L(alpha(C(0x9c5638),200*k),2.4,x+s*(w+6),y,x+s*(w+11),y+d*.4,x+s*(w+17),y+d) for y,d in((-16,-6),(-9,0),(-2,5))]
BROWS=[(-58,-34,-47,-44.5,-28,-47,-10,-38,-11,-31,-28,-36,-46,-35),(20,-38,34,-47,53,-46,65,-35,60,-30,48,-36,31,-36)]
def brows(a,p,which=(0,1)):
    for i in which:
        cx=(-34,42)[i]; s=(1,-1)[i]; dy,g=p.brow[i]; a.c.save(); a.c.translate(cx,-38-dy); a.c.rotate(g*s); a.c.translate(-cx,38); q=a.O(HAIR_D,*BROWS[i],ink=5)
        for j in range(9): t=j/8; x=cx+s*mix(-22,20,t); y=-37-6*math.sin(math.pi*(.15+t*.75)); lock(a,INK,5,x,y+4,x-s*4,y-1,x-s*11,y-5+t*3); lock(a,(HAIR,MID,HAIR_D)[j%3],3.2,x,y+4,x-s*4,y-1,x-s*10,y-4+t*3)
        a.c.restore()

# ── борода, рот, усы, нос ──
HAIRS=[]
for i in range(74):
    x=U(-74,76); y=max(16+abs(x-3)*-.1,56-abs(x-3)*.42)+U(0,46); k=clamp((y-10)/140); ex=mix(x,8,.30+.42*k)+U(-3,3); ey=min(y+U(34,62),152-abs(ex-8)*.9); HAIRS.append((x,y,x+(6 if x<0 else -5),(y+ey)/2,ex,ey,U(2.4,5.4),Q.choice((HAIR_D,HAIR_D,C(0x5c2f17),MID,HAIR_L,HAIR_L,C(0xe0a463)))))
def beard(a,p):
    f=lambda y: y+p.jaw*clamp((y-44)/46)
    m=lambda *v: [f(c) if j%2 else c for j,c in enumerate(v)]
    q=a.O(HAIR,*m(-79,8,-68,18,-54,40,-30,50,6,46,40,50,62,40,72,18,79,8,83,34,81,54,85,64,75,82,74,96,64,106,61,120,49,128,44,142,32,144,24,157,11,153,1,163,-7,151,-21,151,-28,138,-41,135,-46,121,-58,113,-62,98,-74,88,-74,72,-84,58),ink=9); a.clip(q)
    a.F(HAIR_D,*m(-92,0,-66,34,-54,84,-24,130,4,166,-60,170,-95,80)); soft(a,HAIR_L,120,34,f(78),34,40)
    [lock(a,c,w,x0,f(y0),x1,f(y1),x2,f(y2)) for x0,y0,x1,y1,x2,y2,w,c in HAIRS]; soft(a,C(0x2a1208),120,10,f(66),46,13); a.end()
def mouth(a,p):
    w,o,c=p.mw,p.mo,p.mc; x=10; y=60+max(0,-c)*.2; j=p.jaw*.3; low=y+6+o+j-max(0,-c)*.35; pout=p.pout*5; r=clamp((26-w)/12)*clamp(o/8)   # r — рот кружком
    e=y-c; s1,s2=mix(.72,.94,r),mix(.36,.55,r); m=mix(.62,.42,r); top=y+2-max(0,-c)*.8
    a.O(LIP,x-w,e,x-w*.5,top,x,top,x+w*.5,top,x+w,e,x+w*s1+2*r,mix(e,low+6,m),x+w*s2,low+7+pout-2*r,x,low+8+pout,x-w*s2,low+7+pout-2*r,x-w*s1-2*r,mix(e,low+6,m),ink=5)
    q=a.path((x-w+3,e+.6,x-w*.5,top-2,x,top-3,x+w*.5,top-2,x+w-3,e+.6,x+w*mix(.62,.84,r),mix(e,low,mix(.7,.5,r)),x+w*.4*r,mix(low+.6,low-1,r) if r else low+.6,x,low+.6,x-w*.4*r-.01,low-1*r+.6*(1-r),x-w*mix(.62,.84,r),mix(e,low,mix(.7,.5,r))),True); a.c.drawPath(q,a.p(MOUTH)); a.clip(q)
    if o>9: a.D(C(0xc8604e),x,low+2,w*.55,o*.38)
    if p.teeth>.05: a.F(alpha(C(0xf4ead2),255*clamp(p.teeth*2)),x-w,e-12,x+w,e-12,x+w*.9,e+4,x+w*.4,top+3+4*p.teeth,x,top+4+4*p.teeth,x-w*.4,top+3+4*p.teeth,x-w*.9,e+4); [a.L(C(0xa89878),1.4,x+d*w*.2,y-6,x+d*w*.19,y+9) for d in(-3,-2,-1,0,1,2,3)]
    a.end(); a.c.drawPath(q,a.p(INK,2)); a.L(alpha(C(0xf0a892),190),2.4,x-w*.25,low+4.4+pout*.6,x+w*.2,low+4.8+pout*.6)
WHISK=[(U(0,1),U(-6,7),Q.choice((HAIR,HAIR,MID,C(0xeebc7c),C(0xf4cf96)))) for _ in range(15)]
def moustache2(a,p,which=(0,1)):
    for i,s in((0,-1),(1,1)):
        if i not in which: continue
        k=(1.,.92)[i]; up,g=p.must[i],0; a.c.save(); a.c.translate(7,38); a.c.rotate(s*-up*(2.6 if up>0 else 3.8)); a.c.scale(s*k,1); a.c.translate(0,-up*.35)
        q=a.O(HAIR_L,-3,-7,16,-9,34,-2,51,5,64,-1,72,-10,71,3,64,15,52,24,34,25,16,18,2,11,-3,8,ink=6); a.clip(q)
        for t,d,c in WHISK: x=mix(0,46,t); lock(a,c,2.6,x,d*.8-1+t*6,x+14,d+4+t*3,x+27,d*.8+5-t*9)
        soft(a,HAIR_D,120,2,8,20,8); a.end(); a.c.restore()
def nose2(a,p):
    a.c.save(); a.c.translate(8,30-4*p.sniff); a.c.scale(1+.06*p.sniff,1-.08*p.sniff); a.c.translate(-8,-30)
    n=(16,-14,24,4,37,14,38,28,28,37,8,40,-12,37,-22,28,-20,14,-8,4,-1,-14); a.L(INK,7,*n); q=a.path(n,True); a.c.drawPath(q,a.p(NOSE)); m=a.p(SKIN); m.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,1.6)); a.c.drawPath(a.path((-1,-19,17,-19,18.5,-9,8,-3,-3,-9),True),m); a.clip(q)
    soft(a,C(0xb4503c),170,-14,30,22,18); soft(a,C(0xc8583f),130,12,30,24,14); soft(a,C(0xf7c9aa),150,8,-8,11,20); a.D(C(0xfbdcc4),17,14,8,6); a.D(C(0xffffff,150),19,12,3.4,2.4)
    [a.D(C(0xa84a38,110),x,y,1,1) for x,y in((-8,18),(-2,24),(4,17),(26,24),(30,18),(-13,24),(8,28),(20,27))]; a.end()
    a.L(INK,3.6,-15,33,-8,29,-2,33.5); a.L(INK,3.6,20,33.5,26,29,32,32); a.L(alpha(C(0x9c4a34),200),2.6,-13,17,-17,23,-15,29); a.L(alpha(C(0x9c4a34),160),2.6,30,17,33,23,32,28); a.c.restore()
def cheeks(a,p,which=(-1,1)):   # щёки: приподняты улыбкой или надуты
    k=clamp((p.low[0]+p.low[1])/2)
    if p.puff>.03:
        for x,s in((-46,-1),(62,1)):
            if s not in which: continue
            r=24*p.puff+6; q=a.O(SKIN,*[c for j in range(12) for c in(x+s*4*p.puff+math.cos(j*math.tau/12)*r,40+math.sin(j*math.tau/12)*r*.86)],ink=6); a.clip(q); soft(a,C(0xd9604a),220,x+s*6,46,r,r*.8); soft(a,SKIN_L,200,x+s*3,30,r*.5,r*.3); a.end()
    elif k>.1:
        for x,s in((-46,-1),(58,1)): a.L(alpha(C(0x9c5638),210*k),2.8,x-s*18,17,x-s*2,11-3*k,x+s*14,15)
def face2(a,p):
    a.c.save(); a.c.translate(4+p.dx,120+p.dy); a.c.rotate(p.tilt); a.c.translate(-4,-120)
    head2(a,p); eyes(a,p); beard(a,p); cheeks(a,p); mouth(a,p); moustache2(a,p); nose2(a,p); brows(a,p)
    if p.sweat>.05: a.O(C(0xa8d8ea),62,-78+p.sweat*22,67,-68+p.sweat*22,62,-62+p.sweat*22,57,-68+p.sweat*22,ink=3)
    a.c.restore()

# ── рубаха и руки ──
SH,FOLD,LIGHT=C(0xe8dcc2),C(0xb9a684),C(0xfbf3df)
def body3(a,p):
    q=a.O(LINEN,-40,92,40,92,96,112,142,146,150,262,-150,262,-142,146,-96,112,ink=9); a.clip(q)
    soft(a,C(0x5a4630),190,4,110,96,58); a.F(LINEN_D,-160,120,-108,132,-98,270,-160,270)
    for v,w in(((-88,150,-60,190,-74,250),9),((-64,150,-50,196,-56,236),6),((96,150,72,196,86,250),9),((70,160,62,196,66,232),5),((-24,196,-10,226,-18,262),6),((58,204,50,236,56,262),5)): fold(a,w,*v)
    a.L(C(0x8a1f1a),27,38,96,42,262); a.L(RED,23,38,96,42,262)
    for i in range(8): y=128+i*17; a.G(LINEN_L,40,y-6,46,y,40,y+6,34,y); a.D(RED_D,40,y,1.8,1.8); [a.D(LINEN_L,40+s*8.4,y+8.5,1.3,1.3) for s in(-1,1)]
    if FEAST: placket(a); a.end(); return
    [a.L(C(0xf4e8cc,200),1.4,38+s*14.6,y,38+s*14.8,y+4) for s in(-1,1) for y in range(100,262,8)]; a.end()
def finger(a,w,bx,by,mx,my,tx,ty,nail=1,ex=0):   # от костяшки через сустав к кончику
    v=(bx,by,mx,my,tx,ty); a.L(INK,w+5.6,*v); a.L(SKIN,w,*v); g=math.atan2(ty-my,tx-mx); n=(-math.sin(g),math.cos(g))
    a.L(alpha(SKIN_D,150),w*.36,bx+n[0]*w*.3,by+w*.3,mx,my+w*.32,tx-n[0]*0+n[0]*w*.28,ty+n[1]*w*.28); a.L(alpha(SKIN_L,170),w*.2,bx+4,by-w*.24,mx,my-w*.27,mix(mx,tx,.6),mix(my,ty,.6)-w*.26)
    [a.L(alpha(C(0x9c5638),200),1.6,mx+d,my-w*.36,mx+d+1.6,my-w*.05,mx+d,my+w*.2) for d in(-1.7,1.7)]
    if nail: a.at(tx+math.cos(g)*w*.1,ty+math.sin(g)*w*.1-w*.1,1,math.degrees(g)); a.O(C(0xf6d3bd),-w*.2,-w*.3,w*.28,-w*.27,w*.42,0,w*.28,w*.2,-w*.2,w*.2,-w*.34,-.4,ink=2.2); a.L(C(0xffffff,200),1.3,-w*.05,-w*.14,w*.2,-w*.12); a.c.restore()
FINGERS=((12,40,-15,37,-5),(12.6,43,-5.5,40,2),(12,43,4.4,36,9),(10.6,39,13.5,28,17))
def rest_hand(a,p,part=None):   # ладонью вниз на столе; пальцы умеют барабанить. part: 'back', номер пальца, 'top'
    a.c.save(); a.c.rotate(-9); a.c.scale(1.03,1.03)
    if part in(None,'back'): a.O(SKIN,0,-18,20,-22,36,-21,46,-13,49,2,45,16,24,21,0,18,ink=7); finger(a,13.4,12,-12,27,-26,43,-27)
    D=p.drum
    for i,(w,x,y,l,g) in enumerate(FINGERS):
        if part not in(None,i): continue
        g=math.radians(g); u=D[i]; finger(a,w,x,y,x+math.cos(g)*l*.5,y+math.sin(g)*l*.5-4-u*8,x+math.cos(g)*l,y+math.sin(g)*l+1-u*13)
    if part not in(None,'top'): a.c.restore(); return
    a.F(SKIN,0,-14,14,-15,30,-16,41,-15,45,-5,45,5,41,13,24,17,0,14); [a.L(alpha(C(0x9c5638),165),2,x-3,y-3.6,x+1,y-.4,x-3,y+3.4) for x,y in((41,-14),(44,-5),(44,4.6),(40,13))]
    [a.L(alpha(SKIN_D,150),2.2,x,y,x+15,y+d) for x,y,d in((17,-9,-2),(19,-2,-1),(18,6,1))]; soft(a,SKIN_L,150,22,-11,17,6); [a.L(alpha(HAIR,150),1.2,x,y,x+5,y+2.4) for x,y in((8,-7),(13,-12),(11,1),(17,8),(24,11),(8,8),(25,-3))]
    a.c.restore()
def grip_hand(a,p):   # держит кружку: большой палец у края, четыре поверх
    a.c.save(); a.c.scale(1,-1); a.O(SKIN,-2,-19,18,-25,32,-22,38,-6,37,12,30,24,14,25,-2,18,ink=7); finger(a,12.6,14,-15,27,-31,41,-37)
    for w,x,y,l in((11.8,29,-17,36),(12.4,31,-6,40),(12,30,5.4,37),(10.8,27,16.4,30)): finger(a,w,x,y,x+l*.5,y-2.4,x+l,y+1.6)
    a.F(SKIN,0,-14,14,-20,27,-19,33,-6,32,8,26,20,12,21,0,14); [a.L(alpha(C(0x9c5638),165),2,x-3,y-3.4,x+1,y,x-3,y+3.4) for x,y in((29,-17),(32,-6),(31,5.4),(27,16))]
    [a.L(alpha(SKIN_D,150),2.2,x,y,x+13,y+d) for x,y,d in((10,-9,-3),(12,-1,-1),(11,8,2))]; soft(a,C(0xa8623f),120,8,18,20,8); soft(a,SKIN_L,140,16,-14,13,6); [a.L(alpha(HAIR,150),1.2,x,y,x+5,y+2) for x,y in((5,-6),(9,-13),(8,2),(14,11),(20,3))]
    a.c.restore()
def cuff(a):
    q=a.O(LINEN_L,-17,-27,-4,-29,9,-27,13,-9,13,9,9,27,-4,29,-17,27,-14,0,ink=7); a.clip(q); a.L(RED,15,-1,-36,1.5,0,-1,36); [a.G(LINEN_L,.8,y-5.4,5.6,y,.8,y+5.4,-4,y) for y in(-21,-7,7,21)]; [a.D(LINEN_L,1,y,1.3,1.3) for y in(-14,0,14)]
    [a.L(C(0xb0302a),1.6,x,y,x+3,y+2.4) for x in(-12.6,) for y in range(-27,27,5)]; a.L(alpha(FOLD,200),2,10.8,-28,12,0,10.8,28); a.end()
def patched(a): q=a.path((-17,-14,15,-16,17,13,-15,15),True); a.c.drawPath(q,a.p(C(0x5d7a80))); a.clip(q); [a.L(C(0x4a646a),1.5,x,-20,x,20) for x in range(-16,18,6)]; [a.L(C(0x7c989c),1.2,-20,y,20,y) for y in range(-14,16,6)]; a.end(); a.c.drawPath(q,a.p(C(0x3b4f54),2)); [a.L(C(0xf4ecd8),1.8,x,y,x+u,y+v_) for x,y,u,v_ in [(-12+j*8,-18,1,6) for j in range(4)]+[(-12+j*8,11,1,6) for j in range(4)]+[(-19,-8+j*8,6,1) for j in range(3)]+[(13,-9+j*8,6,1) for j in range(3)]]
def arm2(a,p,shoulder,elbow,wrist,hand,patch=False):
    dx,dy=wrist[0]-elbow[0],wrist[1]-elbow[1]; n=math.hypot(dx,dy); sx=1 if elbow[0]>0 else -1; end=(wrist[0]-dx/n*36,wrist[1]-dy/n*36); g=math.degrees(math.atan2(dy,dx))
    a.at(*wrist,1,g); hand and hand(a,p); a.c.restore()
    v=(*shoulder,*elbow); a.L(INK,69,*v); a.L(INK,64,*elbow,*end); a.L(LINEN,60,*v); a.L(LINEN,55,*elbow,*end)
    # тень снизу и складки от локтя, сборка у манжеты
    m=skia.Path(); [m.addPath(P_) for P_ in(stroke(v,60),stroke((*elbow,*end),55))]; m.setFillType(skia.PathFillType.kWinding); a.clip(m)
    shade(a,210,20,6,elbow[0]-sx*2,elbow[1]+30,end[0],end[1]+29); shade(a,190,16,6,shoulder[0]+sx*31,shoulder[1]+4,elbow[0]+sx*33,elbow[1]-4)
    for t,l,w in((.2,36,6),(.46,46,7),(.72,38,6)): x,y=mix(shoulder[0],elbow[0],t)-sx*25,mix(shoulder[1],elbow[1],t)+15; fold(a,w,x,y,x+sx*l*.5,y-1,x+sx*l,y-12)
    for x0,y0,l in((14,-22,40),(8,-6,46),(16,10,36)): x,y=elbow[0]-sx*x0,elbow[1]+y0; fold(a,6,x,y,x-sx*l*.5,y+4,x-sx*l,y+3)
    a.at(*end,1,g); [fold(a,4,4,y*.9,14,y*.86,27,y*.7,.9) for y in(-24,-14,-5,5,14,24)]; a.c.restore()
    if patch: a.at(elbow[0]+4,elbow[1]-2,1,-24); patched(a); a.c.restore()   # заплатка на локте
    if FEAST: shoulder_band(a,shoulder,elbow)
    a.end()
    a.at(*wrist,1,g); cuff(a); a.c.restore()   # манжета поверх сборки
def stroke(v,w):
    q=skia.Path(); q.moveTo(*v[:2]); q.lineTo(*v[2:]); o=skia.Path(); skia.Paint(Style=skia.Paint.kStroke_Style,StrokeWidth=w,StrokeCap=skia.Paint.kRound_Cap).getFillPath(q,o); return o
def mug2(a,p):
    mug(a,0,0); [a.L(C(0x7d522c,190),1.2,x,-40+i*7%20,x+U2[i],-22+i*5%14) for i,x in enumerate((-22,-10,-7,4,7,15,18,25))]; [a.L(C(0x9a9aa4),1.6,-27,y,27,y) for y in(-51.6,-14.6)]; [a.D(C(0xb8b8c0),x,y,1.5,1.5) for x in(-19,2,19) for y in(-49.5,-12.5)]
    [a.c.drawCircle(x,y,r,a.p(C(0xcdbb94),1.4)) for x,y,r in((-16,-66,2.8),(-8,-69,1.9),(8,-71,3),(15,-66,2.2),(1,-65,1.8),(20,-68,1.6))]; q=a.O(C(0xf6ead0),-20,-62,-9,-62,-10,-49,-14.5,-45,-19,-50,ink=4.4); a.F(C(0xf6ead0),-22,-67,-6,-67,-9,-57,-19,-57)
U2=[.6,-.8,1,-.4,.7,-1,.5,-.6]

# ── праздничная рубаха: красная, с вышитой планкой и оплечьем ──
FEAST=False
def feast(draw):
    def go(*v,**k):
        global LINEN,LINEN_D,LINEN_L,RED,RED_D,FOLD,LIGHT,FEAST
        keep=LINEN,LINEN_D,LINEN_L,RED,RED_D,FOLD,LIGHT; LINEN,LINEN_D,LINEN_L,RED,RED_D,FOLD,LIGHT,FEAST=C(0xbf352b),C(0x84211b),C(0x2f6472),C(0xf5e6c4),C(0xbf352b),C(0x7a1c17),C(0xdb5a48),True
        draw(*v,**k); LINEN,LINEN_D,LINEN_L,RED,RED_D,FOLD,LIGHT=keep; FEAST=False
    return go
GOLD_=C(0xe6b84c)
def shoulder_band(a,shoulder,elbow):
    t=.36; a.at(mix(shoulder[0],elbow[0],t),mix(shoulder[1],elbow[1],t),1,math.degrees(math.atan2(elbow[1]-shoulder[1],elbow[0]-shoulder[0]))); a.rect(RED,-10,-31,10,31); [a.L(GOLD_,3,s*11,-31,s*11,31) for s in(-1,1)]
    for i in range(-1,2): a.G(LINEN,0,i*19-8.6,7.6,i*19,0,i*19+8.6,-7.6,i*19); a.G(RED,0,i*19-3.6,3.4,i*19,0,i*19+3.6,-3.4,i*19)
    [a.D(LINEN_L,s*6.4,i*9.5,2.2,2.2) for s in(-1,1) for i in(-1,1)]; a.c.restore()
def placket(a):
    a.L(RED,30,38,96,42,262); [a.L(GOLD_,3,38+s*15,96,42+s*15,262) for s in(-1,1)]
    for i in range(9): y=108+i*17; x=38.4+i*.4; a.G(LINEN,x,y-8,x+8.5,y,x,y+8,x-8.5,y); a.G(RED,x,y-3.6,x+3.8,y,x,y+3.6,x-3.8,y)
    [a.D(LINEN_L,40+s*9.5,116.5+i*17,2.2,2.2) for s in(-1,1) for i in range(8)]

# ── рука, которой вытирает нос: звенья лежат вправо от сустава ──
def wipe_upper2(a):
    v=(0,0,93,0); a.L(INK,69,*v); a.L(LINEN,60,*v); a.clip(stroke(v,60)); shade(a,200,18,6,-20,28,110,28); [fold(a,6,x,20-i*4,x+18,16-i*6,x+34,24-i*3) for i,x in enumerate((4,34,62))]; FEAST and shoulder_band(a,(0,0),(93,0)); a.end()
def wipe_elbow2(a): a.D(LINEN,0,0,30,30); a.clip(stroke((0,0,.1,0),60)); shade(a,170,14,6,-20,24,22,24); FEAST or (a.at(-3,2,1,20),patched(a),a.c.restore()); a.end()
def wipe_fore2(a):
    v=(0,0,122,0); a.L(INK,64,*v); a.L(LINEN,55,*v); a.clip(stroke(v,55)); shade(a,200,16,6,0,27,130,27); [fold(a,6,*q) for q in((14,-16,34,-8,58,-14),(22,8,48,14,80,8),(64,-6,84,0,104,-6))]; [fold(a,4,140,y*.9,126,y*.86,108,y*.7,.9) for y in(-24,-14,-5,5,14,24)]; a.end(); a.at(154,0); cuff(a); a.c.restore()
def wipe_hand2(a):   # кисть расслаблена, пальцы поджаты
    a.O(SKIN,-10,-18,14,-22,36,-21,48,-12,50,3,44,17,22,21,-10,18,ink=7); finger(a,13,12,-12,30,-25,47,-23)
    for w,x,y,l,g in((12,38,-13,24,14),(12.6,41,-3.5,26,22),(12,40,6,23,30),(10.6,35,14.5,18,40)): g=math.radians(g); finger(a,w,x,y,x+math.cos(g)*l*.6,y+math.sin(g)*l*.2,x+math.cos(g)*l,y+math.sin(g)*l)
    a.F(SKIN,-10,-14,14,-16,30,-16,39,-13,43,-4,42,6,36,14,22,17,-10,14); [a.L(alpha(C(0x9c5638),165),2,x-3,y-3.6,x+1,y-.4,x-3,y+3.4) for x,y in((39,-12),(42,-3),(41,6),(36,14))]; [a.L(alpha(SKIN_D,150),2.2,x,y,x+15,y+d) for x,y,d in((14,-9,-2),(16,-2,-1),(15,6,1))]; soft(a,SKIN_L,150,20,-11,17,6); [a.L(alpha(HAIR,150),1.2,x,y,x+5,y+2.4) for x,y in((8,-7),(13,-12),(11,1),(17,8),(24,11))]

# ── муха ──
def fly(a,x,y,t,sits,size=1.):
    a.at(x,y,1.25*size); fl=math.sin(t*190)
    if sits: [a.L(INK,1.3,s*2,1,s*(5+i*1.6),4.6-i*1.4+(.9*math.sin(t*22+i) if i==0 else 0)) for s in(-1,1) for i in(0,1,2)]
    for s in(-1,1):
        q=a.path((s*1.5,-3,s*(5 if sits else 9),-8-(0 if sits else 3*fl),s*(9 if sits else 13),-5-(0 if sits else 5*fl),s*6,-1),True); a.c.drawPath(q,a.p(C(0xe8f2ff,150))); a.c.drawPath(q,a.p(C(0x5a6672,200),1))
    a.D(INK,0,1.6,4.6,5.2); a.D(C(0x3c4a5c),0,1.6,3.2,3.8); a.L(C(0x8fa4b8),1,-1.6,0,1.6,0); a.D(INK,0,-4,3.9,3.3); [a.D(C(0xc8402e),s*2,-4.4,1.6,1.8) for s in(-1,1)]; a.c.restore()

# ── кадр ──
def back(k):
    a=Art(7,(0,0,W,H),k); walls(a); beamtop(a); window(a); stove(a,False); things(a); doors_shut(a); hands(a,1); a.glow(0x000000,120,HERO[0]-10,HERO[1]+70,215,230,add=False); return a.s.makeImageSnapshot()
def front(k):
    a=Art(7,(0,0,W,H),k); table(a); a.glow(0x000000,110,634,540,230,20,add=False); jug(a,884,548); return a.s.makeImageSnapshot()
def glare(k):      # свет и темнота раздельно: их не надо считать в каждом кадре заново
    out=[]
    for bg in(0x000000,0xffffff): a=Art(7,(0,0,W,H),k); a.rect(C(bg),0,0,W,H); light(a); out.append(a.s.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType)[...,:3].astype(np.float32)/255)
    return out
def lit(rgb,L): return L[0]+rgb*(L[1]-L[0])   # из чёрного и белого кадра видно, что свет делает с любым цветом
def pic(im): return im.toarray(colorType=skia.kRGBA_8888_ColorType)
def scene(k,p,B,F,t=0.,flies=(),man=True):
    a=Art(7,(0,0,W,H),k); im=lambda i: (a.c.save(),a.c.resetMatrix(),a.c.drawImage(i,0,0),a.c.restore()); im(B)
    for i,(col,z) in enumerate(FLAME):
        for j,(sx,h,w) in enumerate(((-34,.66,.85),(0,1.,1.),(36,.82,.96),(62,.5,.7))): b=j*1.9+i*.5; a.c.save(); a.c.translate(196+sx,440); a.c.skew(.10*math.sin(t*4.7+b),0); a.c.scale(w,h*(1+.13*math.sin(t*7.3+b)+.08*math.sin(t*12.1+b*2.3))); a.c.translate(-196,-440); tongue(a,196,112,26,col,z); a.c.restore()
    a.at(466,298,1,11.5*math.sin(t*math.pi/.6)); a.c.translate(-466,-298); pendulum(a); a.c.restore()
    a.at(*HERO); a.c.save(); a.c.translate(0,262); a.c.scale(1,1+.014*p.breath); a.c.translate(0,-262); body3(a,p); a.c.restore(); face2(a,p); a.c.restore(); im(F)
    a.at(686,552-p.mug); a.c.scale(-1,1); mug2(a,p); a.c.restore()
    a.at(*HERO); soft(a,C(0x1c0d05),130,-48,268,56,11); arm2(a,p,(-116,152-p.breath),(-172,226),(-88,240),rest_hand,True); arm2(a,p,(116,152-p.breath),(174,226),(106,232-p.mug),grip_hand); a.c.restore()
    [fly(a,*f) for f in flies]; return a.s.makeImageSnapshot()
def finish(im,L,bars=True):
    x=(lit(pic(im)[...,:3].astype(np.float32)/255,L)*255).clip(0,255).astype(np.uint8)
    if bars: b=int(BAR*x.shape[1]/W); x[:b]=0; x[-b:]=0
    return x
E=dict(
 спокоен=Pose(look=((0,0),(0,0))),
 доволен=Pose(look=((5,-2),(5,-2)),low=(.75,.75),lid=(.12,.12),mw=36,mo=7,mc=10,teeth=.6,jaw=4,must=(3,3),brow=((4,2),(4,2)),blush=.5),
 удивлён=Pose(look=((0,0),(0,0)),lid=(-1,-1),low=(-.6,-.6),brow=((11,3),(11,3)),mw=15,mo=16,mc=0,jaw=14,must=(1,1)),
 подозрение=Pose(look=((7,2),(7,2)),lid=(.42,.1),low=(.5,.2),brow=((-6,9),(8,-4)),mw=24,mc=-2,must=(-2,2),tilt=-3),
 испуган=Pose(look=((-6,1),(-6,1)),lid=(-1.2,-1.2),low=(-.4,-.4),brow=((9,-13),(9,-13)),mw=31,mo=8,mc=-7,teeth=1,jaw=7,must=(-3,-3),sweat=1),
 сердит=Pose(look=((0,1),(0,1)),lid=(.3,.3),low=(.45,.45),brow=((-8,15),(-8,15)),mw=29,mo=5,mc=-10,teeth=1,jaw=1,must=(-4,-4),sniff=.7,blush=.8),
 устал=Pose(look=((0,3),(0,3)),lid=(.55,.6),low=(0,0),brow=((-2,-9),(-1,-9)),mw=23,mc=-6,pout=.4,must=(-3,-3),dy=3,tilt=2),
 надулся=Pose(look=((6,3),(-6,3)),lid=(.05,.05),low=(.2,.2),brow=((-5,8),(-5,8)),mw=9,mo=1,mc=0,pout=.7,puff=1,must=(1,1),blush=1))
def sheet():
    k=2; B,F,L=back(k),front(k),glare(k); from PIL import Image,ImageDraw,ImageFont
    old=Image.open(os.path.join(HERE,'izba_design.png')).convert('RGB'); new=Image.fromarray(finish(scene(k,E['доволен'],B,F,.3),L)); o=Image.new('RGB',(1840,1960),(24,18,14)); f=ImageFont.truetype(os.path.join(ROOT,'UI','Wood','fonts','Kurale-Regular.ttf'),34); d=ImageDraw.Draw(o)
    for i,(im,n) in enumerate(((old,'было'),(new,'стало'))): o.paste(im.crop([v*2 for v in(414,136,864,586)]).resize((900,900),3),(12+i*916,12)); d.text((28+i*916,20),n,font=f,fill=(255,230,170),stroke_width=3,stroke_fill=(20,10,6))
    for i,(n,p) in enumerate(E.items()): im=Image.fromarray(finish(scene(k,p,B,F,.3),L,False)).crop([v*2 for v in(514,134,764,464)]).resize((375,495),3); x,y=100+i%4*425,930+i//4*515; o.paste(im,(x,y)); d.text((x+10,y+446),n,font=f,fill=(255,230,170),stroke_width=3,stroke_fill=(20,10,6))
    o.save(os.path.join(DIR,'alive_sheet.png')); new.save(os.path.join(DIR,'alive_still.png'))

# ── сценка: муха садится на кружку, потом на нос; сдул — а она вернулась ──
FPS,LONG=24,14.
def keys(t,*K):   # числа, пары и тройки плавно от точки к точке
    if t<=K[0][0]: return K[0][1]
    for (t0,v0),(t1,v1) in zip(K,K[1:]):
        if t<t1: k=(t-t0)/(t1-t0); k=k*k*(3-2*k); return v0+(v1-v0)*k if not isinstance(v0,tuple) else tuple(q+(z-q)*k for q,z in zip(v0,v1))
    return K[-1][1]
def blend(p,q,k):
    z=lambda u,v: tuple(z(m,n) for m,n in zip(u,v)) if isinstance(u,tuple) else u+(v-u)*k
    return NS(**{n:z(getattr(p,n),getattr(q,n)) if n!='bare' else False for n in vars(p)})
ON_NOSE=(HERO[0]+15,HERO[1]+3); ON_MUG=(678,470)
def fly_at(t):   # где муха и сидит ли
    w=lambda k=1.: (math.sin(t*9.1)*9*k+math.sin(t*23)*4*k,math.cos(t*11.3)*8*k+math.sin(t*19)*3*k)
    P=((0,(905,372)),(.7,(842,352)),(1.3,(925,345)),(2.,(870,380)),(2.5,(800,330)),(3.1,ON_MUG),(4.5,ON_MUG),(4.9,(770,380)),(5.3,(800,200)),(5.7,(660,118)),(6.1,(500,190)),(6.5,(560,330)),(6.95,ON_NOSE),(9.55,ON_NOSE),(9.7,(660,250)),(10.,(800,110)),(10.4,(1010,150)),(10.9,(960,300)),(11.4,(780,230)),(11.9,ON_NOSE),(20,ON_NOSE))
    x,y=keys(t,*P); sits=3.1<=t<=4.5 or 6.95<=t<=9.55 or t>=11.9
    if not sits: n=min(1.,min(abs(t-q) for q in(3.1,4.5,6.95,9.55,11.9))/.25); u,v=w(n); x+=u; y+=v
    elif t<4.6: x+=6*math.sin(max(0,t-3.5)*2.4)
    return x,y,sits
FACES=[(0,'спокоен'),(1.6,'спокоен'),(2.2,'интерес'),(3.2,'подозрение'),(4.5,'подозрение'),(4.9,'интерес'),(6.7,'интерес'),(7.05,'удивлён2'),(7.7,'удивлён2'),(8.0,'сердит2'),(8.7,'сердит2'),(9.2,'надулся2'),(9.45,'надулся2'),(9.56,'дует'),(9.85,'дует'),(10.25,'доволен2'),(11.7,'доволен2'),(12.0,'удивлён3'),(12.45,'удивлён3'),(12.9,'смирился'),(20,'смирился')]
def acting(t):
    E.update(интерес=Pose(lid=(-.25,-.25),brow=((4,0),(4,0)),mw=25,mc=1),удивлён2=E['удивлён'],сердит2=E['сердит'],удивлён3=Pose(lid=(-.5,-.5),brow=((7,2),(7,2)),mw=20,mc=-2,must=(-1,-1)),
      надулся2=blend(E['надулся'],Pose(puff=1.05,mw=8,brow=((-4,6),(-4,6)),dy=-5,blush=1,must=(2,2)),.7),дует=Pose(lid=(.6,.6),low=(.6,.6),brow=((-2,2),(-2,2)),mw=10,mo=8,mc=0,pout=1,jaw=4,must=(5,5),dy=3,puff=.12),
      доволен2=blend(E['доволен'],Pose(brow=((10,4),(1,0)),lid=(.1,.1),low=(.8,.8),mw=36,mo=7,mc=10,teeth=.6,jaw=4,must=(4,4),tilt=3),.6),смирился=Pose(lid=(.52,.52),brow=((-1,-7),(-1,-7)),mw=25,mc=-6,pout=.3,must=(-2.5,-2.5),dy=4))
    for (t0,n0),(t1,n1) in zip(FACES,FACES[1:]):
        if t0<=t<t1: k=(t-t0)/(t1-t0); k=k*k*(3-2*k); p=blend(E[n0],E[n1],k); break
    fx,fy,_=fly_at(t); track=keys(t,(0,0.),(1.5,0.),(1.7,1.),(10.,1.),(10.2,.0),(10.9,0.),(11.1,1.),(12.5,1.),(12.8,0.),(20,0.)); look=[]
    for x,w_,s_ in EYES:   # каждый глаз сам смотрит на муху: сядет на нос — сойдутся
        dx,dy=fx-HERO[0]-x,fy-HERO[1]+10; n=math.hypot(dx,dy) or 1; g=min(1,n/26); look.append((dx/n*8.4*g*track,dy/n*4.6*g*track))
    p.look=tuple(look); p.tilt+=clamp((fx-HERO[0])/260,-1,1)*3.4*track*(0 if 6.8<t<9.6 else 1); p.breath=.5+.5*math.sin(t*1.9)
    if 8.<t<8.75: q=math.sin((t-8)*26); p.must=(p.must[0]*.4+3*q,p.must[1]*.4-3*q); p.dx+=1.5*q   # гоняет усами
    if 11<t<11.6: p.brow=((p.brow[0][0]+3*math.sin((t-11)*21),p.brow[0][1]),p.brow[1])
    for b in(.9,2.65,5.2,10.6,13.1):   # моргает
        k=1-abs(t-b)/.1
        if k>0: p.lid=tuple(max(v,mix(v,1.15,clamp(k*1.6))) for v in p.lid)
    dr=lambda i: max(0,math.sin((t*2.3-i*.13)%1*math.pi*2)) if (.3<t<1.9 or t>12.9) else 0
    p.drum=tuple(dr(i)*.55 for i in(3,2,1,0)); p.mug=keys(t,(4.35,0.),(4.5,5.),(4.65,0.)) ; return p
def film():
    import imageio_ffmpeg,subprocess
    k=1.; B,F,L=back(k),front(k),glare(k); out=os.path.join(DIR,'alive_mute.mp4'); w=imageio_ffmpeg.write_frames(out,(W,H),fps=FPS,quality=8,macro_block_size=8); w.send(None); grab=[.5,3.8,5.4,7.4,8.3,9.3,9.65,10.5,13.]; r=random.Random(3); D=[(r.random(),r.uniform(-90,90),r.uniform(.7,1.5),r.uniform(.012,.03),r.random()*6) for _ in range(40)]
    for n in range(int(LONG*FPS)):
        t=n/FPS; x,y,sits=fly_at(t); p=acting(t); on=sits and t>5; x+=p.dx*on; y+=p.dy*on; im=scene(k,p,B,F,t,((x,y,t,sits),)); a=Art(1,(0,0,W,H),k); a.c.drawImage(im,0,0)
        if 9.56<t<9.9:   # струя воздуха
            q=(t-9.56)/.34; [a.L(C(0xffffff,int(200*(1-q))),3,646+d*6,360-q*30,650+d*(16+q*26),330-q*60,652+d*(22+q*40),296-q*84) for d in(-1.6,-.5,.6,1.7)]
        z=finish(a.s.makeImageSnapshot(),L); a=skia.Surface(z.shape[1],z.shape[0])
        for u,dx,rad,sp,ph in D: m=(u+t*sp)%1; X,Y=int(1050-m*420+dx*(1+m*.6)),int(280+m*270+14*math.sin(t*.6+ph)); z[max(BAR,Y-1):min(H-BAR,Y+1),max(0,X-1):X+1]=np.minimum(255,z[max(BAR,Y-1):min(H-BAR,Y+1),max(0,X-1):X+1]*.6+np.array([255,236,190])*.4*math.sin(m*math.pi)+z[max(BAR,Y-1):min(H-BAR,Y+1),max(0,X-1):X+1]*.4).astype(np.uint8)
        w.send(z.tobytes())
        if grab and t>=grab[0]: from PIL import Image; Image.fromarray(z).save(os.path.join(DIR,'alive_%04.1f.png'%grab.pop(0)))
    w.close(); sound(out)
def sound(mute):   # часы, печь и муха — из игры; постукивание пальцев и «пфф» собраны здесь
    import imageio_ffmpeg,subprocess,wave
    exe=imageio_ffmpeg.get_ffmpeg_exe(); SR=44100; n=int(LONG*SR); T=np.arange(n)/SR; o=np.zeros(n); R=np.random.default_rng(2)
    def load(name): return np.frombuffer(subprocess.run([exe,'-v','error','-i',os.path.join(ROOT,'Assets','Sound','Звуки',name+'.wav'),'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,'<f4').astype(float)
    def put(x,t,v): i=int(t*SR); x=x[:max(0,n-i)]; o[i:i+len(x)]+=x*v
    tick=load('Часы_тик'); [put(tick,i*.6,.35) for i in range(int(LONG/.6)+1)]; o+=np.resize(load('Печь_треск'),n)*.3
    buzz=load('Муха'); buzz=buzz[int(2*SR):int(10*SR)]; e=np.array([0. if fly_at(i/100)[2] else 1. for i in range(int(LONG*100)+1)]); e=np.convolve(e,np.ones(7)/7,'same'); o+=np.resize(buzz/abs(buzz).max(),n)*np.interp(T*100,np.arange(len(e)),e)*.3
    z=np.arange(int(.05*SR))/SR; tap=(np.sin(z*2*math.pi*210)*.8+R.normal(0,.25,len(z)))*np.exp(-z*95)
    for i in range(4):   # палец коснулся стола
        for j in range(1,40):
            t=(j-.5+i*.13)/2.3
            if .35<t<1.95 or 12.95<t<LONG-.1: put(tap,t,.22+.05*(i==3))
    z=np.arange(int(.42*SR))/SR; y=R.normal(0,1,len(z)); y=np.convolve(y,np.ones(9)/9,'same')*np.minimum(z/.02,1)*np.exp(-z*8); put(y*(1+.35*np.sin(z*2*math.pi*31)),9.55,.5)
    o*=.9/max(.9,abs(o).max()); wav=mute.replace('.mp4','.wav')
    with wave.open(wav,'w') as q: q.setnchannels(1); q.setsampwidth(2); q.setframerate(SR); q.writeframes((o*32767).astype('<i2').tobytes())
    subprocess.run([exe,'-v','error','-y','-i',mute,'-i',wav,'-c:v','copy','-c:a','aac','-shortest','-movflags','+faststart',mute.replace('_mute','')],check=True); os.remove(wav); os.remove(mute)
# ── части для игры ──
def fly_body(a): a.D(INK,0,1.6,4.6,5.2); a.D(C(0x3c4a5c),0,1.6,3.2,3.8); a.L(C(0x8fa4b8),1,-1.6,0,1.6,0); a.D(INK,0,-4,3.9,3.3); [a.D(C(0xc8402e),s*2,-4.4,1.6,1.8) for s in(-1,1)]
def pieces():
    global OUT,SPOTS
    me=HERO; bare=Pose(bare=True); wrist=(me[0]-88,me[1]+240); g=math.degrees(math.atan2(240-226,-88+172))
    def at_wrist(what):
        def go(a): a.at(-88,240,1,g); rest_hand(a,Pose(),what); a.c.restore()
        return go
    part('head',lambda a: head2(a,bare),me); part('hair',hair,me); part('wrinkles',lambda a: wrinkles(a,Pose(brow=((9,0),(9,0)))),me,lit=False); part('frown',lambda a: frown(a,1),me,lit=False)
    part('blush',lambda a: [soft(a,C(0xd9604a),90,x,24,27,20) for x in(-48,58)],me,lit=False); part('beard',lambda a: beard(a,bare),me); part('nose',lambda a: nose2(a,bare),me,lit=False)   # свет комнаты темнит полупрозрачное
    for i in(0,1): part('brow_%d'%i,lambda a: brows(a,bare,(i,)),me); part('whisk_%d'%i,lambda a: moustache2(a,bare,(i,)),me); part('cheek_%d'%i,lambda a: cheeks(a,Pose(puff=1),((-1,1)[i],)),me)
    part('iris',lambda a: iris(a,0,0),lit=False,frame=(-20,-20,20,20)); part('fly',fly_body,lit=False,frame=(-20,-20,20,20))
    part('mug',lambda a: (a.at(686,552),a.c.scale(-1,1),mug2(a,bare),a.c.restore()))
    part('hand_back',at_wrist('back'),me); part('hand_top',at_wrist('top'),me); [part('finger_%d'%i,at_wrist(i),me) for i in range(4)]
    part('hand_grip',lambda a: (a.at(106,232,1,math.degrees(math.atan2(232-226,106-174))),grip_hand(a,bare),a.c.restore()),me); part('wipe_hand',wipe_hand2,lit=False,frame=(-60,-60,260,60)); part('wipe_joint',wipe_joint,lit=False,frame=(-60,-60,260,60))
    clothes={}
    for suit in(lambda f: f,feast):
        old=SPOTS; SPOTS=clothes
        part('body',suit(lambda a: body3(a,bare)),me); part('arm_rest',suit(lambda a: arm2(a,bare,(-116,152),(-172,226),(-88,240),None,not FEAST)),me); part('arm_mug',suit(lambda a: arm2(a,bare,(116,152),(174,226),(106,232),None)),me)
        for n,f in(('upper',wipe_upper2),('elbow',wipe_elbow2),('fore',wipe_fore2)): part('wipe_'+n,suit(f),lit=False,frame=(-60,-60,260,60))
        print('рубаха:',', '.join('"%s": Vector2(%d, %d)'%(n,*v) for n,v in clothes.items())); SPOTS=old; OUT=os.path.join(OUT,'2')
    print(', '.join('"%s": Vector2(%d, %d)'%(n,*v) for n,v in SPOTS.items()))
    # костяшки пальцев в кадре и свет комнаты у глаз и рта: цвет*k+b
    f=lambda x,y,t: (x*math.cos(t)-y*math.sin(t),x*math.sin(t)+y*math.cos(t)); t=math.radians(g-9); print('KNUCKLES',[tuple(round(c+w,1) for c,w in zip(f(x*1.03,y*1.03,t),wrist)) for _,x,y,_,_ in FINGERS])
    L=glare(1); [print(n,'k',[round(float(v),3) for v in (L[1]-L[0])[me[1]+y,me[0]+x]],'b',[round(float(v),3) for v in L[0][me[1]+y,me[0]+x]]) for n,x,y in(('глаз0',-31,-10),('глаз1',40,-10),('рот',10,66))]
if sys.argv[1]=='parts': pieces()
elif len(sys.argv)<3: sheet()
else: film()
