# Эскиз кнопок для телефона поверх снимка игры 1600×720 (экран 20:9). В игру пока не входит.
# Запуск:  python3 tools/touch/touch_design.py снимок.png  → tools/touch/touch_design.png
import os, sys, math, random, skia
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.join(HERE,'..','..')
# Доски и краски — из генератора меню, без его части, которая пишет картинки в игру
with open(os.path.join(ROOT,'tools','menu','wood_generator.py'),encoding='utf-8') as f: code=f.read().split('# ── детали ──')[0]
code=code.replace('os.makedirs(OUT,exist_ok=True)','pass'); __file__=os.path.join(ROOT,'tools','menu','wood_generator.py'); exec(code)
W,H=1600,720
shot=skia.Image.open(sys.argv[1]); surf=skia.Surface(W,H); c=surf.getCanvas(); SM=skia.SamplingOptions(skia.CubicResampler.Mitchell())
c.drawImage(shot,0,0)
# полоска лавки мешает большому пальцу: переносим её под здоровье героя
c.drawImageRect(shot,skia.Rect.MakeLTRB(700,684,1100,720),skia.Rect.MakeLTRB(1130,684,1600,720),SM)
c.drawImageRect(shot,skia.Rect.MakeLTRB(1145,686,1592,714),skia.Rect.MakeXYWH(1080,37,447,28),SM,skia.Paint(BlendMode=skia.BlendMode.kLighten))

def picture(name,x,y,w,ang=0,glowing=None):
    im=skia.Image.open(os.path.join(ROOT,'Assets','Player','Peasant',name+'.png')); s=w/im.width()
    c.save(); c.translate(x,y); c.rotate(ang); c.drawImageRect(im,skia.Rect.MakeXYWH(-w/2,-im.height()*s/2,w,im.height()*s),SM); c.restore()
def faded(a): c.saveLayerAlpha(None,int(a*255))
def saw(x,y,r,seed,light=.35):     # спил бревна: кора, кольца, трещинки
    q=random.Random(seed); n=22
    ring=lambda k,j: smooth([(x+math.cos(i/n*math.tau)*(r*k+q.uniform(-j,j)),y+math.sin(i/n*math.tau)*(r*k+q.uniform(-j,j))) for i in range(n)])
    c.save(); c.translate(2,6); c.drawCircle(x,y,r,P(col(0,0,0,170),blur=7)); c.restore()
    bark=ring(1,r*.022); c.drawPath(bark,P(sh=lin(x,y-r,x,y+r,[col(112,78,50),col(52,34,23)]))); c.drawPath(bark,P(INK,w=3.2))
    face=ring(.86,r*.012); mix=lambda a,b:[a[i]+(b[i]-a[i])*light for i in range(3)]
    c.drawPath(face,P(sh=rad(x-r*.2,y-r*.3,r*1.3,[col(*mix((150,104,66),(224,164,98))),col(*mix((112,74,46),(170,112,62))),col(*mix((72,46,30),(110,68,38)))],[0,.55,1])))
    for k in (.72,.58,.43,.29,.15): c.drawPath(ring(k,r*.018),P(col(48,26,14,95),w=1.4))
    for _ in range(3):
        a=q.uniform(0,math.tau); c.drawLine(x+math.cos(a)*r*.84,y+math.sin(a)*r*.84,x+math.cos(a+.07)*r*.6,y+math.sin(a+.07)*r*.6,P(col(28,15,9,170),w=2))
    c.drawPath(face,P(INK,w=2)); c.drawArc(skia.Rect.MakeXYWH(x-r*.93,y-r*.93,r*1.86,r*1.86),205,95,False,P(col(255,214,150,90),w=2.4))
    for _ in range(int(r*.35)):
        a=q.gauss(2.5,.28); s=q.uniform(2,4.6); d=r*q.uniform(.9,1.02)
        c.drawOval(skia.Rect.MakeXYWH(x+math.cos(a)*d-s,y+math.sin(a)*d-s*.6,s*2,s*1.3),P(col(*q.choice([(74,98,38),(98,122,48),(55,76,30),(122,142,62)]))))
def shape(pts,fill,w=2.6):
    p=skia.Path(); p.moveTo(*pts[0]); [p.lineTo(*q) for q in pts[1:]]; p.close(); c.drawPath(p,P(INK,w=w*2)); c.drawPath(p,fill); return p
def arrow(x,y,s,d,a=255): shape([(x+d*s,y),(x-d*s*.55,y-s*.95),(x-d*s*.55,y+s*.95)],P(sh=lin(x,y-s,x,y+s,[col(255,226,140,a),col(226,142,44,a)])))

# ── ходьба: бревно с ползунком. Дальше потянул — побежал ──
faded(.8); plank(205,664,340,54,0,43,.12)
for x,d in ((62,-1),(81,-1),(329,1),(348,1)): arrow(x,664,11,d)
c.restore()
faded(.93); saw(205,660,46,5,.75); arrow(190,660,12,-1); arrow(220,660,12,1); c.restore()
# ── бой ──
faded(.93)
saw(1462,590,84,8,.5); picture('stick',1462,590,132,-38)
saw(1300,640,56,12); glow(1300,640,52,(255,120,40),170); picture('ball',1300,640,106)
saw(1322,503,56,17); picture('basket',1322,504,84)
saw(1446,428,56,23); glow(1446,428,54,(70,200,255),190)
bolt=[(1456,391),(1424,435),(1443,435),(1434,466),(1470,419),(1450,419)]
shape(bolt,P(sh=lin(0,391,0,466,[col(235,253,255),col(70,190,250)])))
# шар стоит алмаз
shape([(1341,664),(1351,664),(1358,672),(1346,689),(1334,672)],P(sh=lin(1334,664,1358,689,[col(200,242,255),col(38,130,220)])),2)
# ── пауза ──
saw(1553,104,33,31); [c.drawRoundRect(skia.Rect.MakeXYWH(x,91,8,26),2,2,P(col(255,214,120))) for x in (1542,1556)]
c.restore()
# ── торговля: появляется только рядом с лавкой, на месте нынешней подсказки ──
plank(800,122,250,58,0,49,.35)
font=skia.Font(skia.Typeface.MakeFromFile(os.path.join(ROOT,'UI','Wood','fonts','RuslanDisplay-Regular.ttf')),31); t='торговать'; x=800-font.measureText(t)/2
c.drawString(t,x,132,font,P(INK,w=6)); c.drawString(t,x,132,font,P(sh=lin(0,108,0,136,[col(255,232,150),col(232,146,44)])))
surf.makeImageSnapshot().save(os.path.join(HERE,'touch_design.png'),skia.kPNG)
