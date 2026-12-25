# Лицо Лукьяна по кусочкам для мимики в игре: Player/hero_face.gd. Те же мазки, что в peasant_generator.py и пробе mimic_design.py.
# Запуск:  python3 tools/hero/face_generator.py   → Assets/Player/Peasant/Face/*.png
# Все куски на одном листе 24×28 единиц, середина лица — в точке (12, 17). Шапка — Assets/Player/Peasant/hat.png
import os
HERE=os.path.dirname(os.path.abspath(__file__)); FACE=os.path.join(HERE,'..','..','Assets','Player','Peasant','Face'); os.makedirs(FACE,exist_ok=True)
exec(open(os.path.join(HERE,'peasant_generator.py'),encoding='utf-8').read().split('# ── голова')[0].replace('os.path.abspath(__file__)',repr(os.path.join(HERE,'peasant_generator.py'))))
OUT=FACE
def part(name,draw): h=Part(name,24,28,12,17); draw(h); h.save()
def back(h):    # волосы сзади, кожа, ухо
    q=h.O(HAIR,-1,-6.6,3,-6.2,2,-1,1,3.4,-2.4,5,-6.2,4.4,-7.4,1,-7.2,-3.4,-5,-6.2); h.clip(q)
    h.F(HAIR_D,-7.6,-2,-6,0,-5.4,5,-8,5); [h.L(HAIR_D,.4,x,-5,x-.7,0,x-.2,4.6) for x in(-5.2,-3.6,-2)]; h.L(HAIR_L,.5,-4.4,-5.4,-5,-1.6); h.end()
    q=h.O(SKIN,-2,-5.8,2.6,-5.8,5.4,-4.6,5.8,-1,5.2,3,1.6,4.4,-1.6,2.6,-2.6,-1); h.clip(q); h.F(SKIN_D,-3,-6,-1.6,-2,-1,3,-3.4,3); h.D(C(0xd98f70,120),1,1.2,1.5,1); h.end()
    h.O(SKIN,-2.9,-.4,-1.8,-1.4,-1.1,-.3,-1.7,1.2,-2.7,1,ink=1.1); h.L(SKIN_D,.4,-2.3,-.3,-1.9,.4)
def tufts(h):    # растрёпанная макушка: видна, только когда шапки нет
    q=h.O(HAIR,-7.3,-2.4,-7.4,-6,-5.6,-9.2,-2,-10.8,2,-10.4,4.8,-8.4,5.8,-5.2,5.4,-4.2,4.2,-6.4,2.4,-6.9,1.6,-5,.2,-6.9,-1.4,-5.6,-2.2,-1.6,-3.2,-1.4,-4.4,-2)
    h.clip(q); h.F(HAIR_D,-8,-2,-7,-9,-4,-10,-5,-6,-4.6,-1); [h.L(HAIR_D,.4,x,y,x+.5,y+1.8) for x,y in((-3.4,-9.4),(-1.2,-9.8),(1.2,-9.6),(3.2,-8.6))]; [h.L(HAIR_L,.45,x,y,x+.3,y+1.6) for x,y in((-2.4,-9.6),(2.2,-9.4),(.1,-9.9))]; h.end()
    for v in((-3,-10.4,-3.6,-12.6),(-.4,-10.8,-.2,-13.2),(1.8,-10.4,3,-12.2)): h.L(INK,1.7,*v); h.L(HAIR,.8,*v)
def beard(h):
    q=h.O(HAIR,-2.2,1,-.4,1.9,1.8,1.5,3.4,1.1,5.4,1.4,6.4,2.8,6,5.8,4.2,8.8,2.2,9.8,-.4,8.2,-2.2,5); h.clip(q)
    h.F(HAIR_D,-2.6,1,-.6,4,1.6,8,2.4,10.4,-2,9); [h.L(HAIR_D,.38,x,y,x+.4,y+2.4,x+d,y+4.4) for x,y,d in((.4,3.4,.9),(2.4,4.2,.6),(4.2,3.6,-.2),(1.4,5,.8))]; [h.L(HAIR_L,.42,x,y,x+.3,y+2.6) for x,y in((3.3,3.4),(5.2,3.2),(1.4,3.2))]; h.end()
def mouth(h,o,sm):    # раскрытый рот; sm — смеётся, видны зубы
    x0,x1=1.9-sm*.5,5.3+sm*.5; q=h.O(C(0x4a1216),x0+.3-sm*.2,2.5-sm*.35,3.6,2.6,x1-.3+sm*.2,2.5-sm*.35,x1-.6,3.2+o*1.5,3.7,3.3+o*2.7,x0+.7,3.2+o*1.5,ink=.8); h.clip(q)
    h.D(C(0xd0605a),3.7,3.6+o*2.4,1.5,.9*o+.2)
    if sm: h.G(C(0xfff8e8),1,1.8,6.4,1.8,6.2,3.1,1.2,3.1)
    h.end()
def teeth(h): q=h.O(C(0xfff8e8),2,2.6,3.6,2.5,5.2,2.6,5.1,4.1,3.6,4.4,2.1,4.1,ink=.75); h.clip(q); h.L(INK,.28,1,3.65,6.4,3.55); [h.L(INK,.24,x,2,x,5) for x in(2.7,3.7,4.6)]; h.end()
def moustache(h,s):    # s: кончики вверх (рад), вниз (сердит)
    a=s*1.15; j=max(s,0); h.O(HAIR_L,.9-j*.4,2.4-a,2.6,.9,4,1.3,5.6,.8,6.9+j*.3,2.1-a,5.4,2.5-a*.2,4.1,2.1,2.7,2.7-a*.2,ink=.9)
EYES=((2.1,.95),(4.9,.75))
def white(h,i): x,r=EYES[i]; h.D(INK,x,-1.6,r+.2,1.35); h.D(C(0xfffdf6),x,-1.6,r,1.15)
def pupil(h,i): x,_=EYES[i]; h.D(INK,x,-1.6,.52,.76); h.D(C(0xffffff),x+.17,-1.9,.17,.21)
def lids(h,lid,angry):    # полуприкрытые: тяжёлые или сдвинутые
    for i,(x,r) in enumerate(EYES):
        q=skia.Path(); q.addOval(skia.Rect.MakeLTRB(x-r-.05,-2.8,x+r+.05,-.4)); h.clip(q); t=angry*.45*(1 if i==0 else -1); y=-2.75+lid*2.3
        h.G(SKIN,x-r-1,-5,x+r+1,-5,x+r+1,y+t,x-r-1,y-t); h.L(INK,.4,x-r-.4,y-t,x+r+.4,y+t); h.end()
def shut(h,kind,only=(0,1)):
    for i in only:
        x,r=EYES[i]; a,b,m=x-r*.95,x+r*.95,1 if i==0 else -1
        if kind=='happy': h.L(INK,.62,a,-1.1,x,-2.05,b,-1.1)
        elif kind=='wince': h.L(INK,.62,x-m*r*.9,-2.4,x+m*r*.8,-1.5); h.L(INK,.62,x+m*r*.8,-1.5,x-m*r*.9,-.7)
        else: h.L(INK,.55,a,-1.5,x,-1,b,-1.5)
def nose(h): h.O(NOSE,3.6,-1.4,4.8,-1,6.8,.5,6.2,1.6,4.6,1.6,3.6,.8,ink=1); h.D(C(0xf3bd9c),5.6,.3,.5,.4)
def drop(h): h.O(C(0x9fdcf5),0,-1.5,.86,.23,0,1.03,-.86,.23,ink=.8); h.D(C(0xffffff),-.23,0,.2,.32)
part('back',back); part('tufts',tufts); part('beard',beard); part('blush',lambda h: h.D(C(0xd8543a,150),1,1,1.8,1.2))
part('mouth_calm',lambda h: h.L(INK,.75,2.6,3.3,3.7,3.6,4.8,3.2)); part('mouth_open',lambda h: mouth(h,1.,0.)); part('mouth_laugh',lambda h: mouth(h,1.,1.)); part('mouth_teeth',teeth)
for n,s in(('calm',0.),('up',1.),('down',-.9)): part('moustache_'+n,lambda h: moustache(h,s))
for i,n in enumerate(('near','far')): part('white_'+n,lambda h: white(h,i)); part('pupil_'+n,lambda h: pupil(h,i))
part('lids_tired',lambda h: lids(h,.48,0.)); part('lids_angry',lambda h: lids(h,.24,1.))
for n in('sleep','happy','wince'): part('shut_'+n,lambda h: shut(h,n))
part('shut_wink',lambda h: shut(h,'wince',(0,)))
part('nose',nose); part('brow_near',lambda h: h.L(HAIR_D,1.05,.6,-3.1,2,-3.45,3.2,-2.9)); part('brow_far',lambda h: h.L(HAIR_D,.95,4.1,-2.9,5.1,-3.4,6,-3.1)); part('drop',drop)
