# Крупный план к уходу лавки: Лукьян разинул рот, в глазах отражается лавка на курьих ножках.
# Части для игры:  python3 tools/story/leave_close.py parts   → Assets/Story/Wow. Места печатает в конце: они в UI/Story/wow_shot.gd
#   Лес берёт из leave_forest.png: это кусок снимка игры на рассвете
# Кадр для автора: python3 tools/story/leave_close.py КАДР_ИГРЫ.png ПАПКА   → leave_close.png
# КАДР_ИГРЫ — снимок 1280×720 с этого места (check.py finale, ru16x9_1_wow.png): из него лес за спиной и отражение
import os,sys
PARTS=sys.argv[1]=='parts'; SHOT,OUT_DIR=(None,None) if PARTS else sys.argv[1:3]; SRC3=os.path.join(os.path.dirname(os.path.abspath(__file__)),'izba_alive.py'); sys.argv=['',OUT_DIR or '.']; __file__=SRC3
code=open(SRC3,encoding='utf-8').read().split('# ── кадр ──')[0]
# крупно видно то, чего не видно в избе: пряди острые с обоих концов, линии носа у переносицы сходят на нет
for was,now in (("math.sin(math.pi*min(1,.18+t*.82))**.7","math.sin(math.pi*t)**.8"),("a.L(INK,7,*n);","a.L(INK,7,*n[2:-2]); lock(a,INK,9.5,28,15,23,-2,15.5,-17); lock(a,INK,9.5,-12,15,-7,-2,-.5,-17);")):
    assert code.count(was)==1; code=code.replace(was,now)
exec(code)
K,Z=2,2.8; AT=(622,322)            # крупность лица и где переносица
R_=skia.Rect.MakeXYWH; CUBIC=skia.SamplingOptions(skia.CubicResampler.Mitchell())
def iris(a,px,py,r=13.4):    # вместо обычного зрачка: шире, а в нём — всё, что он видит
    a.D(C(0x241006),px,py,r,r+.2); a.D(C(0x6b3d1b),px,py,r-1.3,r-1.1); a.c.save(); q=skia.Path(); q.addCircle(px,py,r-2.3); a.c.clipPath(q,skia.ClipOp.kIntersect,True)
    a.c.translate(px,py); a.c.scale(-1,1); g=r-2.3; warm=skia.ColorFilters.Matrix([1.5,0,0,0,.05, 0,1.45,0,0,.03, 0,0,1.35,0,.02, 0,0,0,1,0]); a.c.drawImageRect(shot,R_(700,138,420,420),R_(-g,-g,g*2,g*2),CUBIC,skia.Paint(ColorFilter=warm)); a.c.restore()
    a.c.save(); a.c.clipPath(q,skia.ClipOp.kIntersect,True); a.c.drawCircle(px,py,g,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((px,py),g,[C(0,0),C(0,0),C(0x140602,215)],[0,.66,1]))); a.c.restore()
    a.D(C(0xffffff,235),px+6.2,py-7.4,2.5,2.1); a.D(C(0xffffff,120),px-6,py+7,1.5,1.2)
def hat(a):
    HAT,HD,HL=C(0x7d4c2a),C(0x54301a),C(0xa8734a)
    q=a.O(HAT,-84,-86,-72,-160,-40,-210,20,-216,62,-176,88,-86,ink=9); a.clip(q); a.F(HD,-100,-80,-84,-170,-40,-214,-52,-150,-58,-80); a.L(HL,10,58,-160,72,-96); a.L(RED,17,-100,-88,-40,-79,40,-79,104,-88); a.end()
    q=a.O(HAT,-132,-76,-124,-92,-88,-96,-40,-86,8,-83,54,-86,98,-97,130,-92,137,-74,112,-60,60,-62,6,-66,-50,-63,-104,-59,ink=9); a.clip(q); a.F(HD,-140,-72,-90,-68,6,-73,100,-68,142,-72,120,-50,-120,-50); a.L(HL,5,-116,-82,-84,-86,-44,-78,-14,-76); a.L(HL,5,40,-77,84,-87,116,-84)
    [a.L(alpha(HD,170),2.4,x,y,x+12,y-3) for x,y in((-100,-78),(-66,-74),(18,-76),(64,-76),(98,-78))]; a.end()
def brim(a): soft(a,C(0x1a0a10),150,4,-58,96,20)    # тень от полей на лбу
def pieces():    # крупнее, чем в избе: точка рисунка — 4 точки картинки
    out=os.path.join(ROOT,'Assets','Story','Wow'); os.makedirs(out,exist_ok=True); bare=Pose(bare=True); spots={}; k=4
    def part(name,draw):
        b=(-170,-230,170,200); a=Art(7,b,k); a.at(0,0); draw(a); a.c.restore(); im=a.s.makeImageSnapshot(); al=im.toarray()[:,:,3]; ys,xs=al.any(1).nonzero()[0],al.any(0).nonzero()[0]
        x0,y0=max(0,int(xs[0])-2)//k*k,max(0,int(ys[0])-2)//k*k; im.makeSubset(skia.IRect.MakeLTRB(x0,y0,min(int(xs[-1])+3,im.width()),min(int(ys[-1])+3,im.height()))).save(os.path.join(out,name+'.png'),skia.kPNG); spots[name]=(x0//k+b[0],y0//k+b[1])
    def torso(a):
        body3(a,bare)
        for s in(-1,1): v=(s*116,152,s*140,300); a.L(INK,69,*v); a.L(LINEN,60,*v)
    def ring(a):     # ободок и блики поверх отражения
        g=11.1; a.c.drawCircle(0,0,g+.9,a.p(C(0x6b3d1b),1.9)); a.c.drawCircle(0,0,g+2,a.p(C(0x241006),1.6)); a.c.drawCircle(0,0,g,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((0,0),g,[C(0,0),C(0,0),C(0x140602,215)],[0,.66,1]))); a.D(C(0xffffff,235),6.2,-7.4,2.5,2.1); a.D(C(0xffffff,120),-6,7,1.5,1.2)
    for n,f in(('body',torso),('head',lambda a: (head2(a,bare),brim(a))),('hair',hair),('wrinkles',lambda a: wrinkles(a,Pose(brow=((9,0),(9,0))))),('frown',lambda a: frown(a,1)),('blush',lambda a: [soft(a,C(0xd9604a),90,x,24,27,20) for x in(-48,58)]),('beard',lambda a: beard(a,bare)),('nose',lambda a: nose2(a,bare)),('hat',hat),('iris',ring)): part(n,f)
    for i in(0,1): part('brow_%d'%i,lambda a: brows(a,bare,(i,))); part('whisk_%d'%i,lambda a: moustache2(a,bare,(i,))); part('cheek_%d'%i,lambda a: cheeks(a,Pose(puff=1),((-1,1)[i],)))
    print('const SPOTS := {'+', '.join('"%s": Vector2(%d, %d)'%(n,*v) for n,v in spots.items())+'}')
    # лес за спиной: снимок и его отражение рядом, хватает на экран 32:9; посередине шов прячет голова
    f=skia.Image.open(os.path.join(ROOT,'tools','story','leave_forest.png')); w,h=f.width(),f.height(); o=skia.Surface(w,h//2); c=o.getCanvas()
    for s in(1,-1): c.save(); c.translate(w/2,0); c.scale(s*.5,.5); c.drawImage(f,-w,0,skia.SamplingOptions(skia.FilterMode.kLinear),skia.Paint(ImageFilter=skia.ImageFilters.Blur(8,8,skia.TileMode.kClamp))); c.restore()
    o.makeImageSnapshot().save(os.path.join(out,'back.png'),skia.kPNG)
    o=skia.Surface(320,320); g=h*.8; o.getCanvas().drawImageRect(f,skia.Rect.MakeXYWH(w*.55,h*.16,g,g),skia.Rect.MakeWH(320,320),skia.SamplingOptions(skia.CubicResampler.Mitchell()),skia.Paint(ImageFilter=skia.ImageFilters.Blur(3.5,3.5,skia.TileMode.kClamp))); o.makeImageSnapshot().save(os.path.join(out,'sky.png'),skia.kPNG)   # небо и лес для отражения
if PARTS: pieces(); sys.exit()
shot=skia.Image.open(SHOT)
def man(a,p):
    body3(a,p); a.c.save(); a.c.translate(4,120+p.dy); a.c.rotate(p.tilt); a.c.translate(-4,-120); head2(a,p); eyes(a,p); beard(a,p); cheeks(a,p); mouth(a,p); moustache2(a,p); nose2(a,p); brows(a,p)
    brim(a); hat(a); a.c.restore()
o=skia.Surface(W*K,H*K); c=o.getCanvas(); c.scale(K,K)
c.drawImageRect(shot,R_(20,86,700,394),R_(-40,40,1360,765),CUBIC,skia.Paint(ImageFilter=skia.ImageFilters.Blur(9,9)))
p=Pose(look=((1.5,-4),(1.5,-4)),lid=(-1.75,-1.75),low=(-.9,-.9),brow=((13,4),(13,4)),mw=17,mo=25,mc=0,jaw=22,must=(2.5,2.5),tilt=-3)
a=Art(7,(0,0,W,H),K); a.at(*AT,Z); man(a,p); a.c.restore(); im=a.s.makeImageSnapshot()
# рассвет: общий сумрак, тёплый свет окон с той стороны, где лавка, холодная тень с другой
b=skia.Surface(W*K,H*K); d=b.getCanvas(); d.scale(K,K); d.save(); d.resetMatrix(); d.drawImage(im,0,0); d.restore()
def over(cols,pos,p0,p1,mode): d.drawRect(R_(0,0,W,H),skia.Paint(Shader=skia.GradientShader.MakeLinear([p0,p1],cols,pos),BlendMode=mode))
def spot(col,al,x,y,r,mode): d.drawRect(R_(0,0,W,H),skia.Paint(Shader=skia.GradientShader.MakeRadial((x,y),r,[C(col,al),C(col,int(al*.45)),C(col,0)],[0,.5,1]),BlendMode=mode))
over([C(0x7c6a8c),C(0xc9a08e),C(0xffe2bc)],[0,.5,1],(330,0),(940,0),skia.BlendMode.kModulate)
spot(0xffa040,120,960,330,420,skia.BlendMode.kScreen)
d.save(); d.resetMatrix(); d.drawImage(im,0,0,skia.SamplingOptions(),skia.Paint(BlendMode=skia.BlendMode.kDstIn)); d.restore()
# глаза светятся сами: поверх сумрака
e=Art(7,(0,0,W,H),K); e.at(*AT,Z); e.c.translate(4,120); e.c.rotate(p.tilt); e.c.translate(-4,-120)
for i,(x,w,s) in enumerate(EYES): e.c.save(); q=skia.Path(); q.addCircle(x+1.5,-14.4,11.1); lid=e.path((x-w-2.6,-9,x-w*.55,-9-22.75*.82,x,-31.7,x+w*.55,-9-22.75*.82,x+w+2.6,-9,x+w*.5,-9+8.1*.8,x,-.9,x-w*.5,-9+8.1*.8),True); e.c.clipPath(lid,skia.ClipOp.kIntersect,True); e.c.clipPath(q,skia.ClipOp.kIntersect,True); iris(e,x+1.5,-14.4); e.c.restore()
c.save(); c.resetMatrix(); c.drawImage(b.makeImageSnapshot(),0,0); c.drawImage(e.s.makeImageSnapshot(),0,0,skia.SamplingOptions(),skia.Paint(Alphaf=.8)); c.restore()
r=random.Random(5)
for _ in range(26): x,y,g=r.uniform(0,W),r.uniform(100,620),r.uniform(1.2,3.4); c.drawCircle(x,y,g*3,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((x,y),g*3,[C(0xffc870,170),C(0xffc870,0)])))
c.drawRect(R_(0,0,W,H),skia.Paint(Shader=skia.GradientShader.MakeRadial((640,350),780,[C(0,0),C(0,0),C(0x08040a,200)],[0,.55,1])))
c.drawRect(R_(0,0,W,BAR),skia.Paint()); c.drawRect(R_(0,H-BAR,W,BAR),skia.Paint()); f=skia.Font(FONT,27); t='— Ого!'; c.drawString(t,640-f.measureText(t)/2,687,f,skia.Paint(AntiAlias=True,Color=C(0xf5e6c4)))
o.makeImageSnapshot().save(os.path.join(OUT_DIR,'leave_close.png'),skia.kPNG)
