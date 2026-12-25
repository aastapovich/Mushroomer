# Проба мимики Лукьяна: лицо из отдельных кусков, шесть сценок крупно и рядом в размере игры. В игру не входит.
# Запуск:  python3 tools/hero/mimic_design.py СНИМОК_ЛЕСА.png [скелет.png]  → tools/hero/проба_мимики: лица.png и мимика.mp4
#   только кадр: добавить слово  лица
import skia, math, os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.join(HERE,'..','..'); OUT_DIR=os.path.join(HERE,'проба_мимики'); os.makedirs(OUT_DIR,exist_ok=True)
SM=skia.SamplingOptions(skia.FilterMode.kLinear,skia.MipmapMode.kLinear)
IMG={}
src=open(os.path.join(HERE,'peasant_generator.py'),encoding='utf-8').read().replace('\nK=8\n','\nK=24\n')
line=next(l for l in src.split('\n') if l.startswith('    def save(s):'))
exec(src.replace(line,'    def save(s): IMG[s.name]=(s.s.makeImageSnapshot().withDefaultMipmaps(),s.px,s.py)').replace('s.name=name;','s.name=name; s.px=px; s.py=py;'))   # части тела те же, только крупнее; в папку игры ничего не пишем
class Pen(Part):
    def __init__(s,c): s.c=c
mix=lambda a,b,k: a+(b-a)*k
clamp=lambda v,a=0.,b=1.: max(a,min(b,v))
def smooth(a,b,v): v=clamp((v-a)/(b-a)); return v*v*(3-2*v)
def kf(t,*keys):    # плавно по ключам (время, значение)
    if t<=keys[0][0]: return keys[0][1]
    for (t0,a),(t1,b) in zip(keys,keys[1:]):
        if t<=t1: k=smooth(t0,t1,t); return tuple(mix(x,y,k) for x,y in zip(a,b)) if isinstance(a,tuple) else mix(a,b,k)
    return keys[-1][1]

# ── лицо ─────────────────────────────────────────────────────────────────────
# look — куда смотрят зрачки, turn — поворот головы, lid — веки (0 открыты), wide — вытаращил, angry — брови (+ сердит, − жалобно),
# lift — брови вверх, smile, open — рот, teeth — стиснул зубы, shut: 'sleep' дугой вниз, 'happy' дугой вверх, 'wince' зажмурился
FACE=dict(look=(.25,.1),turn=0.,lid=(0.,0.),wide=0.,angry=0.,lift=0.,smile=0.,open=0.,teeth=0.,shut='sleep',blush=0.,hat=(0.,0.),sweat=0.,drop=0.)
def head(c,f):
    h=Pen(c); f={**FACE,**f}; t=f['turn']*.75; jaw=f['open']*1.9+f['teeth']*.45; sm=f['smile']
    if f['hat'][0]>.2: h.O(HAIR,-6,-4,-5.6,-7.6,-2.6,-9.4,1.6,-9.3,4.4,-7.4,5,-4)      # шапка приподнята: под ней волосы
    q=h.O(HAIR,-1,-6.6,3,-6.2,2,-1,1,3.4,-2.4,5,-6.2,4.4,-7.4,1,-7.2,-3.4,-5,-6.2); h.clip(q)
    h.F(HAIR_D,-7.6,-2,-6,0,-5.4,5,-8,5); [h.L(HAIR_D,.4,x,-5,x-.7,0,x-.2,4.6) for x in(-5.2,-3.6,-2)]; h.L(HAIR_L,.5,-4.4,-5.4,-5,-1.6); h.end()
    q=h.O(SKIN,-2,-5.8,2.6,-5.8,5.4,-4.6,5.8,-1,5.2,3,1.6,4.4,-1.6,2.6,-2.6,-1); h.clip(q); h.F(SKIN_D,-3,-6,-1.6,-2,-1,3,-3.4,3); h.D(C(0xd98f70,120),1+t,1.2,1.5,1)
    if f['blush']: h.D(C(0xd8543a,int(150*f['blush'])),1+t,1,1.8,1.2)
    h.end()
    h.O(SKIN,-2.9-t*.4,-.4,-1.8-t*.4,-1.4,-1.1-t*.4,-.3,-1.7-t*.4,1.2,-2.7-t*.4,1,ink=1.1); h.L(SKIN_D,.4,-2.3-t*.4,-.3,-1.9-t*.4,.4)
    c.save(); c.translate(t*.6,0); J=lambda y: y+jaw*clamp((y-1.5)/4)
    q=h.O(HAIR,-2.2,1,-.4,1.9,1.8,1.5,3.4,1.1,5.4,1.4,6.4,2.8,6,J(5.8),4.2,J(8.8),2.2,J(9.8),-.4,J(8.2),-2.2,J(5)); h.clip(q)
    h.F(HAIR_D,-2.6,1,-.6,4,1.6,J(8),2.4,J(10.4),-2,J(9)); [h.L(HAIR_D,.38,x,J(y),x+.4,J(y+2.4),x+d,J(y+4.4)) for x,y,d in((.4,3.4,.9),(2.4,4.2,.6),(4.2,3.6,-.2),(1.4,5,.8))]; [h.L(HAIR_L,.42,x,J(y),x+.3,J(y+2.6)) for x,y in((3.3,3.4),(5.2,3.2),(1.4,3.2))]; h.end()
    # рот под усами
    up=f['open']*.35+max(sm,0)*.3+f['teeth']*.4; x0,x1=1.9-max(sm,0)*.5,5.3+max(sm,0)*.5
    if f['open']>.06:
        o=f['open']; q=h.O(C(0x4a1216),x0+.3-sm*.2,2.5-sm*.35,3.6,2.6,x1-.3+sm*.2,2.5-sm*.35,x1-.6,3.2+o*1.5,3.7,3.3+o*2.7,x0+.7,3.2+o*1.5,ink=.8); h.clip(q)
        h.D(C(0xd0605a),3.7,3.6+o*2.4,1.5,.9*o+.2)
        if sm>.3: h.G(C(0xfff8e8),1,1.8,6.4,1.8,6.2,3.1,1.2,3.1)
        h.end()
    elif f['teeth']>.1:
        k=f['teeth']; q=h.O(C(0xfff8e8),x0+.1,2.6,3.6,2.5,x1-.1,2.6,x1-.2,2.8+1.3*k,3.6,3+1.4*k,x0+.2,2.8+1.3*k,ink=.75); h.clip(q); h.L(INK,.28,1,3.3+.35*k,6.4,3.2+.35*k); [h.L(INK,.24,x,2,x,5) for x in(2.7,3.7,4.6)]; h.end()
    else: h.L(INK,.75,2.4-max(sm,0)*.6,3.35-sm*.55,3.7,3.5+sm*.45,5-(-max(sm,0))*.5,3.25-sm*.55)
    a,b=sm*1.15,-up    # кончики усов вверх, когда рад, вниз — когда сердит
    h.O(HAIR_L,.9-max(sm,0)*.4,2.4-a+b,2.6,.9+b,4,1.3+b,5.6,.8+b,6.9+max(sm,0)*.3,2.1-a+b,5.4,2.5+b-a*.2,4.1,2.1+b,2.7,2.7+b-a*.2,ink=.9)
    c.restore()
    c.save(); c.translate(t,-up*.25)
    for i,(x,r) in enumerate(((2.1,.95),(4.9,.75))):    # глаза — под носом
        w=1+f['wide']*.42; rx,ry=r*w,1.15*w; lid=f['lid'][i]; y=-1.6-f['wide']*.15
        if lid>.86:
            e=x-r*.95,x+r*.95
            if f['shut']=='happy': h.L(INK,.62,e[0],-1.1,x,-2.05,e[1],-1.1)
            elif f['shut']=='wince': m=1 if i==0 else -1; h.L(INK,.62,x-m*r*.9,-2.4,x+m*r*.8,-1.5); h.L(INK,.62,x+m*r*.8,-1.5,x-m*r*.9,-.7)
            else: h.L(INK,.55,e[0],-1.5,x,-1,e[1],-1.5)
            continue
        q=skia.Path(); q.addOval(skia.Rect.MakeLTRB(x-rx,y-ry,x+rx,y+ry)); h.D(INK,x,y,rx+.2,ry+.2); h.D(C(0xfffdf6),x,y,rx,ry); h.clip(q)
        px,py=x+f['look'][0]*rx*.55,y+f['look'][1]*ry*.55; s=1-f['wide']*.12; h.D(INK,px,py,.52*s,.76*s); h.D(C(0xffffff),px+.17,py-.3,.17,.21)
        g=clamp(lid+max(f['angry'],0)*.22); tilt=f['angry']*.45*(1 if i==0 else -1)
        if g>.02: yy=y-ry+g*ry*2; h.G(SKIN,x-rx-1,y-ry-2,x+rx+1,y-ry-2,x+rx+1,yy+tilt,x-rx-1,yy-tilt); h.L(INK,.4,x-rx-.4,yy-tilt,x+rx+.4,yy+tilt)
        if max(sm,0)>.5 and f['open']<.9: h.D(SKIN,x,y+ry*1.75,rx*1.5,ry)       # улыбка поджимает глаз снизу
        h.end()
    h.O(NOSE,3.6,-1.4,4.8,-1,6.8,.5,6.2,1.6,4.6,1.6,3.6,.8,ink=1); h.D(C(0xf3bd9c),5.6,.3,.5,.4)
    a,l=f['angry'],-f['lift']*.75-f['wide']*.35; W=.12*abs(a)+.05*f['wide']
    h.L(HAIR_D,1+W,.6,-3.1+l-max(a,0)*.35-min(a,0)*.75,2,-3.45+l+a*.25,3.2-max(a,0)*.1,-2.9+l+a*.75)
    h.L(HAIR_D,.9+W,4.1+max(a,0)*.1,-2.9+l+a*.75,5.1,-3.4+l+a*.25,6,-3.1+l-max(a,0)*.35-min(a,0)*.75)
    c.restore()
    c.save(); c.translate(0,-f['hat'][0]); c.rotate(f['hat'][1],0,-5)
    q=h.O(FELT,-5.2,-5.6,-4.7,-9.6,-3.4,-13.2,-.4,-14.4,2.6,-13.6,4,-10,5,-5.6,0,-4.6); h.clip(q)
    h.F(FELT_D,-6,-5,-5.4,-10,-3.6,-14,-2.6,-10,-2.8,-4); h.L(FELT_L,.9,1.7,-12.6,2.9,-9.6,3.6,-7); [h.L(C(0x3e2413,150),.35,x,y,x+1.1,y-.4) for x,y in((-.8,-11),(1,-9),(-1.6,-8.4),(.4,-12.6),(2.2,-10.8))]; h.end()
    q=h.O(FELT,-7.6,-5.4,-4,-6.4,0,-6.1,4,-6.4,7.6,-5.6,7,-4.3,3,-4.3,0,-3.9,-4,-4.2,-7.2,-4.2); h.clip(q); h.L(FELT_L,.5,-6.6,-5.4,-3.6,-5.9,0,-5.6,4,-5.9,6.8,-5.3); h.L(FELT_D,.8,-7,-4.2,0,-4,7,-4.4); h.end()
    h.L(RED,.8,-4.9,-6.9,0,-6.6,4.6,-7); c.restore()
    if f['sweat']:    # капля сползает по виску и срывается
        k=f['drop']%1; x,y=-.3-k*.3,-3.4+k*5.5; s=1.15*smooth(0,.2,k)*(1-smooth(.85,1,k))
        if s>.05: h.O(C(0x9fdcf5),x,y-1.3*s,x+.75*s,y+.2*s,x,y+.9*s,x-.75*s,y+.2*s,ink=.7*s); h.D(C(0xffffff),x-.2*s,y,.18*s,.28*s)

# ── тело: та же сборка, что в Player/hero_rig.gd ─────────────────────────────
GROUND,HIP,TORSO,LEG,ARM=26.,11.2,11.,7.,5.5
def bone(c,name,x,y,a,far=False,k=1.):
    im,px,py=IMG[name]; c.save(); c.translate(x,y); c.rotate(math.degrees(a)); c.scale(k/K,k/K); c.drawImage(im,-px*K,-py*K,SM,skia.Paint(ColorFilter=skia.ColorFilters.Blend(skia.Color(178,178,191),skia.BlendMode.kModulate)) if far else None); c.restore()
def limb(a,b,L,bend):
    dx,dy=b[0]-a[0],b[1]-a[1]; d=clamp(math.hypot(dx,dy),.01,L*2-.01); g=math.atan2(dy,dx); q=g+math.acos(d/(2*L))*bend; j=(a[0]+math.cos(q)*L,a[1]+math.sin(q)*L); e=(a[0]+math.cos(g)*d,a[1]+math.sin(g)*d)
    return (*a,q-math.pi/2),(*j,math.atan2(e[1]-j[1],e[0]-j[0])-math.pi/2)
POSE=dict(lean=.04,nod=0.,hip=(0.,0.),hand=(5.5,11.5),stick=-50.,basket=(7.5,10.),near=(2.5,26.),far=(-2.5,26.),breath=1.,rate=2.6)
def neck(p,t):
    b=math.sin(t*p['rate'])*p['breath']; hip=(p['hip'][0],HIP+b*.2+p['hip'][1]); lean=p['lean']+(p['breath']-1)*.02*b; nod=p['nod']+b*.03
    up=(math.sin(lean),-math.cos(lean)); un=(math.sin(lean+nod),-math.cos(lean+nod)); return b,hip,lean,nod,up,(hip[0]+up[0]*TORSO+un[0]*4+.6,hip[1]+up[1]*TORSO+un[1]*4)
def hero(c,p,f,t):
    p={**POSE,**p}; b,hip,lean,nod,up,hd=neck(p,t); sh=(hip[0]+up[0]*(TORSO-1.6),hip[1]+up[1]*(TORSO-1.6))
    for side,ox in(('far',-1.2),('near',1.2)):
        foot=p[side]; u,l=limb((hip[0]+ox,hip[1]),(foot[0],foot[1]-2),LEG,-1.); fa=side=='far'; far_arm=limb((sh[0]+1.5,sh[1]),(p['basket'][0],p['basket'][1]+b*.3),ARM,1.)
        bone(c,'thigh',*u,fa); bone(c,'shin',*l,fa); bone(c,'foot',l[0]-math.sin(l[2])*LEG,l[1]+math.cos(l[2])*LEG,0,fa)
        if fa: bone(c,'arm',*far_arm[0],True)
    bone(c,'torso',*hip,lean); bone(c,'belt',hip[0]+2.6,hip[1]-.3,math.sin(t*3.2)*.05)
    grip=lambda q: (q[0]-math.sin(q[2])*(ARM+.4),q[1]+math.cos(q[2])*(ARM+.4))
    bone(c,'basket',*grip(far_arm[1]),math.sin(t*3)*.04,False,.72); bone(c,'forearm',*far_arm[1],True)
    c.save(); c.translate(*hd); c.rotate(math.degrees(lean*.4+nod)); head(c,f); c.restore()
    u,l=limb((sh[0]-1.5,sh[1]+.3),(p['hand'][0],p['hand'][1]+b*.4),ARM,1.); bone(c,'stick',*grip(l),math.radians(p['stick'])); bone(c,'arm',*u); bone(c,'forearm',*l)

# ── сценки: время → поза, лицо, что вокруг ───────────────────────────────────
def blink(t,*at): return max([0.]+[1. for a in at if a<t<a+.13])
def lids(v): return (v,v)
def coin(t):
    d=lambda x,y,g,x1,y1,g1: 0
    k=smooth(.5,1.05,t); A,B,D=(44,-26),(27,-24),(8.5,13)
    if t<1.5: return mix(70,A[0],k),mix(-30,A[1],k)+math.sin(t*5)*1.2
    k=clamp((t-1.5)/1.0); return mix(A[0],D[0],k),mix(A[1],D[1],k)-math.sin(k*math.pi)*16
def s_coin(t):
    x,y=coin(t); got=smooth(2.5,2.62,t); seen=smooth(.6,.8,t)*(1-got); a=math.atan2(y+8,x-4); lk=(mix(.25,math.cos(a),seen),mix(.1,math.sin(a),seen)); back=1-smooth(3.7,4.1,t); joy=got*back
    f=dict(look=lk,turn=.35*seen,wide=seen*.9,lift=seen*.8+joy*.6,smile=max(seen*.35,joy),open=joy*.75+seen*.22,blush=joy,shut='happy' if got else 'sleep',lid=lids(1. if .02<joy and t<3.75 and got>.5 else blink(t,.25,4.0)))
    return dict(nod=-.16*seen*math.sin(-a)+math.sin(t*13)*.05*joy,hip=(0,-abs(math.sin((t-2.5)*7))*1.1*joy),basket=(7.5,10+1.6*math.exp(-6*abs(t-2.62)) if t>2.5 else 10)),f,dict(coin=(x,y) if t<2.55 else None,spark=t-2.5)
def s_foe(t):
    k=smooth(.7,.95,t); far=mix(112,46,smooth(.4,2.6,t)); f=dict(look=(mix(.1,1.,k),mix(.1,.15,k)),turn=.45*k,angry=kf(t,(.7,0.),(.8,-.5),(1.05,-.4),(1.35,1.)),wide=kf(t,(.7,0.),(.8,1.),(1.05,1.),(1.35,.1)),lift=kf(t,(.7,0.),(.8,.9),(1.05,.9),(1.35,0.)),smile=-smooth(1.1,1.35,t)*.9,teeth=smooth(2.1,2.3,t),lid=lids(blink(t,.3)))
    m=smooth(1.1,1.5,t); return dict(lean=.04+.13*m,nod=-.05*m,hip=(1.2*m,.9*m),hand=(mix(5.5,1.5,m),mix(11.5,8.5,m)),stick=mix(-50,-112,m),near=(2.5+2*m,26),far=(-2.5-2*m,26)),f,dict(foe=far)
def s_hit(t):
    h=smooth(.8,.86,t)*(1-smooth(1.05,1.3,t)); w=1. if .8<t<1.6 else 0.; one=1.6<=t<2.1; mad=smooth(2.15,2.4,t); sh=math.sin((t-2.1)*26)*.09*(1-smooth(2.1,2.5,t)) if t>2.1 else 0
    f=dict(look=(.8,.1),turn=-.5*h+.3*mad+sh*3,lid=(1. if w or one else 0.,1. if w else (.35 if one else 0.)) if t<2.15 else lids(blink(t,2.2)),shut='wince',teeth=max(w,.8 if one else 0.),angry=kf(t,(.8,0.),(.86,.7),(1.7,-.7),(2.1,-.7),(2.4,1.)),smile=-.9*max(mad,w),hat=(kf(t,(.8,0.),(.92,2.6),(1.2,0.),(1.3,0.)),kf(t,(.8,0.),(.95,-13.),(1.25,-5.),(2.1,-5.),(2.3,0.))))
    return dict(lean=.04-.4*h+.08*mad,nod=-.3*h+sh,hip=(-2.6*h,.4*h),hand=(mix(5.5,-9,h),mix(11.5,5,h)),stick=mix(-50,-168,h),basket=(7.5+h,10-5*h)),f,dict(flash=.8<t<.9,stars=t-.8)
def s_tired(t):
    k=smooth(.3,1.,t); b=.5+.5*math.sin(t*5.2)
    f=dict(look=(.2,.55*k),lid=lids(max(mix(0,.42,k)+.1*b*k,blink(t,1.6,3.3,3.55))),angry=-.95*k,lift=.35*k+.25*b*k,smile=-.35*k,open=k*(.28+.42*b),blush=.75*k,sweat=t>.6,drop=(t-.6)*.75)
    return dict(lean=.04+(.24+.05*b)*k,nod=(-.06+.05*b)*k,hip=(-1.*k,(1.5-.7*b)*k),hand=(mix(5.5,10,k),mix(11.5,11.5-.3*b,k)),stick=mix(-50,52,k),basket=(7.5,10+3*k)),f,dict(red=k)
def s_bored(t):
    yawn=kf(t,(1.9,0.),(2.5,1.),(3.3,1.),(3.7,0.)); lk=kf(t,(0,(.25,.1)),(.3,(.25,.1)),(.45,(-.1,-.95)),(1.,(-.7,-.8)),(1.15,(-.9,.1)),(1.7,(-.9,.2)),(1.85,(0,.1)),(3.8,(0,.1)),(3.95,(-.55,.12)),(4.7,(-.55,.12)),(4.85,(.25,.1)))
    f=dict(look=lk,turn=kf(t,(.3,0.),(.6,-.3),(1.2,-.7),(1.8,-.4),(3.8,-.2),(4.,-.7),(4.7,-.7),(4.9,0.)),lid=lids(1. if yawn>.55 else max(yawn,mix(0,.3,smooth(.4,1.,t)*(1-smooth(3.7,3.9,t))),blink(t,3.75,4.3))),open=yawn*1.15,lift=yawn+.7*smooth(3.9,4.,t)*(1-smooth(4.6,4.8,t)),angry=-.55*yawn,smile=.7*smooth(4.,4.15,t)*(1-smooth(4.7,4.9,t)))
    return dict(nod=-.24*yawn,lean=.04-.07*yawn,hip=(-.3*yawn,-.5*yawn)),f,{}
def s_win(t):
    k=smooth(.5,.7,t)*(1-smooth(2.9,3.2,t)); j=abs(math.sin((t-.5)*6.2))*k if t<2.02 else 0
    f=dict(look=(.3,-.2*k),smile=k,open=.95*k,lift=.7*k,blush=.8*k,shut='happy',lid=lids(1. if .62<t<1.9 else blink(t,3.1)),hat=(2.6*j,-7*j))
    return dict(nod=-.12*k,hip=(0,-3.4*j),near=(2.5+1.5*j,26-4.2*j),far=(-2.5-1.5*j,26-4.2*j),hand=(mix(5.5,-10.5,k),mix(11.5,-3.5,k)),stick=mix(-50,-112+math.sin(t*12)*8,k)),f,dict(spark=t-.55,up=1)
SCENES=(('Заметил монету',s_coin,4.4,1.9),('Увидел скелета',s_foe,3.8,2.7),('Получил удар',s_hit,3.6,1.),('Здоровья мало',s_tired,4.8,2.7),('Заскучал',s_bored,5.2,2.9),('Победил',s_win,3.5,1.02))

# ── кадр ─────────────────────────────────────────────────────────────────────
ARGS=[a for a in sys.argv[1:] if a!='лица']; FOREST=skia.Image.open(ARGS[0]); FOE=skia.Image.open(ARGS[1]).withDefaultMipmaps() if len(ARGS)>1 else None
SOFT=skia.Image.open(os.path.join(ROOT,'Assets','Story','Wow','back.png')); COIN=skia.Image.open(os.path.join(ROOT,'Assets','World','CollectNew','coin.png'))
FONT=skia.Typeface.MakeFromFile(os.path.join(ROOT,'UI','Wood','fonts','Kurale-Regular.ttf')); GAME=2.63   # точек экрана на единицу в игре
def star(c,x,y,r,a,col):
    q=skia.Path(); [q.moveTo(x+math.cos(b)*s,y+math.sin(b)*s) if i==0 else q.lineTo(x+math.cos(b)*s,y+math.sin(b)*s) for i,(b,s) in enumerate((a+j*math.pi/5,r if j%2==0 else r*.45) for j in range(10))]; q.close()
    c.drawPath(q,skia.Paint(AntiAlias=True,Color=INK,Style=skia.Paint.kStroke_Style,StrokeWidth=r*.4,StrokeJoin=skia.Paint.kRound_Join)); c.drawPath(q,skia.Paint(AntiAlias=True,Color=col))
def around(c,e,t):    # монета, скелет, звёздочки — в единицах героя
    if e.get('foe') is not None and FOE: k=128/342/GAME*1.02; c.save(); c.translate(e['foe'],26-abs(math.sin(t*5))*.7); c.scale(k,k); c.drawImage(FOE,-400,-672,SM); c.restore()
    if e.get('coin'): x,y=e['coin']; i=int(t*12)%8; c.drawImageRect(COIN,skia.Rect.MakeXYWH(i*64,0,64,64),skia.Rect.MakeXYWH(x-5.5,y-5.5,11,11),SM)
    s=e.get('spark',-1)
    if 0<s<.6: [star(c,(1 if e.get('up') else 8)+math.cos(g)*(4+s*30),(-16 if e.get('up') else 12)+math.sin(g)*(4+s*30),1.7*(1-s/.6)+.2,s*6+g,C(0xffd75a)) for g in(-2.9,-2.2,-1.5,-.8,-.2)]
    s=e.get('stars',-1)
    if 0<s<.8: [star(c,2+math.cos(s*7+i*2.1)*9,-19+math.sin(s*7+i*2.1)*2.4,1.6,s*3+i,C(0xffd75a)) for i in range(3)]
def person(c,scene,t):
    p,f,e=scene(t); around(c,e,t)
    if e.get('flash'): c.saveLayer(None,skia.Paint(ColorFilter=skia.ColorFilters.Blend(skia.ColorWHITE,skia.BlendMode.kSrcIn)))
    hero(c,p,f,t+.4)
    if e.get('flash'): c.restore()
def follow(scene,t):    # крупно камера едет за головой
    p={**POSE,**scene(t)[0]}; h=neck(p,t)[5]; return -(h[0]-1.2)*.75,-(h[1]+3.8)*.5
def forest(c,x,y,w,h):    # чистый кусок снимка, 1:1
    c.save(); c.clipRect(skia.Rect.MakeXYWH(x,y,w,h)); c.drawImage(FOREST,x-60,y+h-720); c.restore()
def frame(c,scene,t,title):
    c.clear(skia.ColorBLACK); c.save(); c.clipRect(skia.Rect.MakeWH(766,640)); c.drawImageRect(SOFT,skia.Rect.MakeXYWH(-520,0,640*917/272,640),SM); c.drawRect(skia.Rect.MakeWH(766,640),skia.Paint(Color=skia.Color(20,12,24,70)))
    c.translate(330,462); c.scale(20,20); c.translate(-.8,3.8); c.translate(*follow(scene,t)); person(c,scene,t); c.restore()
    forest(c,774,0,506,640); c.save(); c.clipRect(skia.Rect.MakeXYWH(774,0,506,640)); c.translate(930,582-26*GAME); c.scale(GAME,GAME); person(c,scene,t); c.restore()
    f=skia.Font(FONT,30); c.drawString(title,383-f.measureText(title)/2,692,f,skia.Paint(AntiAlias=True,Color=C(0xf5e6c4))); f=skia.Font(FONT,22); s='так в игре'; c.drawString(s,1027-f.measureText(s)/2,690,f,skia.Paint(AntiAlias=True,Color=C(0xa89c84)))
def sheet():
    s=skia.Surface(1560,1180); c=s.getCanvas(); c.clear(C(0x14100f)); f=skia.Font(FONT,28)
    for i,(name,scene,_,at) in enumerate(SCENES):
        x,y=i%3*520,i//3*590; c.save(); c.translate(x+4,y+4); c.clipRect(skia.Rect.MakeWH(512,526)); c.drawImageRect(SOFT,skia.Rect.MakeXYWH(-600,0,526*917/272,526),SM); c.drawRect(skia.Rect.MakeWH(512,526),skia.Paint(Color=skia.Color(20,12,24,70)))
        c.save(); c.clipRect(skia.Rect.MakeWH(362,526)); c.translate(168,372); c.scale(15,15); c.translate(-.8,3.8); c.translate(*follow(scene,at)); person(c,scene,at); c.restore()
        forest(c,366,0,146,526); c.clipRect(skia.Rect.MakeXYWH(366,0,146,526)); c.translate(420,468-26*GAME); c.scale(GAME,GAME); person(c,scene,at); c.restore()
        c.drawString(name,x+185-f.measureText(name)/2,y+566,f,skia.Paint(AntiAlias=True,Color=C(0xf5e6c4)))
    s.makeImageSnapshot().save(os.path.join(OUT_DIR,'лица.png'),skia.kPNG)
sheet()
if 'лица' in sys.argv: sys.exit()
import imageio_ffmpeg
s=skia.Surface(1280,720); c=s.getCanvas(); w=imageio_ffmpeg.write_frames(os.path.join(OUT_DIR,'мимика.mp4'),(1280,720),pix_fmt_in='rgba',fps=30,codec='libx264',output_params=['-crf','18','-pix_fmt','yuv420p','-movflags','+faststart']); w.send(None)
for name,scene,long,_ in SCENES:
    for i in range(int(long*30)): frame(c,scene,i/30,name); w.send(s.toarray(colorType=skia.kRGBA_8888_ColorType).tobytes())
w.close(); print('готово')
