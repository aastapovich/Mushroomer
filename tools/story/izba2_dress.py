# Праздничная рубашка Лукьяна и вышитая скатерть в новом доме. Пишет части в Assets/Story/Izba/2 и целый кадр в izba2_dress.png.
# Места частей печатаются в конце: они в izba.gd, NEW_SPOTS.
# Комната — izba2_generator.py. Запуск:  python3 tools/story/izba2_dress.py
import os
SRC2=os.path.join(os.path.dirname(os.path.abspath(__file__)),'izba2_generator.py'); __file__=SRC2
exec(open(SRC2,encoding='utf-8').read().split('def still2')[0])
CREAM=C(0xf5e6c4); SHIRT,SHIRT_D,SHIRT_L=C(0xbf352b),C(0x84211b),C(0xdb5a48); STITCH={'#':C(0xb5302a),'b':C(0x2f6472),'g':C(0x5c7f3a),'y':C(0xd99a34)}
# ── вышивка крестиком ──
COCK=("...........#.#..","..........####..","y.........#.#yy.","yy..b....#####..","yyb.bb..######..",".bbb.########...","..bb###bbb###...",".bb##bbbbb###...","bb.##bbbb###....","....#######.....",".....#####......","......y.y.......",".....yy.yy......")
SHROOM=("....#####....","..#########..",".###.####.##.",".###########.","##.####.####.","############.","....yyyy.....","....yyyy.....","....yyyy.....","...yyyyyy....",".g.yyyyyy.g..","gggggggggggg.","..ggggggggg..")
FIR=(".....b.....","....bbb....","...bbbbb...",".....b.....","...bbbbb...","..bbbbbbb..",".....b.....","..bbbbbbb..",".bbbbbbbbb.","bbbbbbbbbbb",".....y.....","....yyy....","...yyyyy...")
def stitch(a,art,x,y,k,flip=False):
    for j,line in enumerate(art):
        for i,ch in enumerate(line[::-1] if flip else line):
            if ch in STITCH: a.rect(STITCH[ch],x+i*k+.22,y+j*k+.22,x+(i+1)*k-.22,y+(j+1)*k-.22)
def cloth2(a):   # белёный лён: петушки, грибы и ёлочки, по краю кружево
    L_,R_=200,1050; k=2.7
    for i in range(35):   # кружево
        x=L_+12+i*24.3; a.D(INK,x,642,14.6,14.6)
    for i in range(35): x=L_+12+i*24.3; a.D(C(0xf2e8d2),x,642,11.6,11.6)
    for i in range(35):
        x=L_+12+i*24.3
        for t in(.5,1.05,1.57,2.1,2.64): a.D(C(0x8c7a5e),x+math.cos(t)*7.4,643+math.sin(t)*7.4,1.7,1.7)
    q=a.path((250,514,1000,514,1050,574,1050,641,200,641,200,574),True,False); a.c.drawPath(q,a.p(INK,9)); a.c.drawPath(q,a.p(C(0xf4ecda))); a.clip(q)
    a.rect(C(0xe4d8bf),190,575,1060,650)
    # верх стола: двойная строчка и крестики вдоль края
    a.L(STITCH['#'],3,268,522,982,522); a.L(STITCH['#'],3,268,522,222,569); a.L(STITCH['#'],3,982,522,1028,569); a.L(STITCH['b'],2,276,528,974,528)
    for x in range(232,1024,14): a.L(STITCH['#'],2,x-3,562,x+3,568); a.L(STITCH['#'],2,x+3,562,x-3,568)
    a.L(C(0xfffdf4),4,200,573.5,1050,573.5)
    # складки мягкие
    for i in range(16):
        x=228+i*53; f=skia.Paint(AntiAlias=True,Color=C(0x8d7a58,62),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,5)); a.c.drawRect(skia.Rect.MakeLTRB(x,578,x+9,646),f)
        f=skia.Paint(AntiAlias=True,Color=C(0xffffff,90),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,5)); a.c.drawRect(skia.Rect.MakeLTRB(x+22,578,x+32,646),f)
    # кайма: зубчики сверху и снизу, между ними узор
    n=int((R_-L_)/k)
    for i in range(n):
        x=L_+i*k; t=i%6
        for y0,s in((581,1),(630.5,-1)): a.rect(STITCH['#'],x,y0,x+k-.4,y0+k-.4); u=(0,1,2,2,1,0)[t]; a.rect(STITCH['b' if u==2 else '#'],x+.2,y0+s*(1+u)*k,x+k-.2,y0+s*(1+u)*k+k-.4)
    y=593; x=207; i=0
    for x0,art,flip in [(x0,art,flip) for m in range(5) for x0,art,flip in((m*176+6,SHROOM,False),(m*176+50,COCK,True),(m*176+99,FIR,False),(m*176+137,COCK,False))]:
        if x0+45<R_-L_: stitch(a,art,L_+x0,y,k,flip)
    a.end()
# ── рубашка ──
def dressed(draw):   # та же рубаха, другие краски
    def go(*v):
        global LINEN,LINEN_D,LINEN_L,RED,RED_D
        keep=LINEN,LINEN_D,LINEN_L,RED,RED_D; LINEN,LINEN_D,LINEN_L,RED,RED_D=SHIRT,SHIRT_D,C(0x2f6472),CREAM,SHIRT
        draw(*v); LINEN,LINEN_D,LINEN_L,RED,RED_D=keep
    return go
def body2(a):
    dressed(body)(a); q=a.path((-40,92,40,92,96,112,142,146,150,262,-150,262,-142,146,-96,112),True); a.clip(q)
    # вышитая планка: бирюзовые ромбы по кремовому, золотая кромка
    a.L(CREAM,30,38,96,42,262); [a.L(GOLD,3,38+s*15,96,42+s*15,262) for s in(-1,1)]
    for i in range(9): y=108+i*17; x=38.4+i*.4; a.G(SHIRT,x,y-8,x+8.5,y,x,y+8,x-8.5,y); a.G(CREAM,x,y-3.6,x+3.8,y,x,y+3.6,x-3.8,y)
    for i in range(8): y=116.5+i*17; [a.D(C(0x2f6472),40+s*9.5,y,2.2,2.2) for s in(-1,1)]
    a.L(SHIRT_L,5,-112,140,-104,180); a.L(SHIRT_L,5,96,136,90,168); a.end()
def sleeve(a,shoulder,elbow,wrist,hand):
    dressed(arm)(a,shoulder,elbow,wrist,hand); t=.36; x,y=(shoulder[i]+(elbow[i]-shoulder[i])*t for i in(0,1)); a.at(x,y,1,math.degrees(math.atan2(elbow[1]-shoulder[1],elbow[0]-shoulder[0])))
    a.rect(CREAM,-10,-30,10,30); [a.L(GOLD,3,s*11,-29.4,s*11,29.4) for s in(-1,1)]   # вышитое оплечье
    for i in range(-1,2): a.G(SHIRT,0,i*19-8.6,7.6,i*19,0,i*19+8.6,-7.6,i*19); a.G(CREAM,0,i*19-3.6,3.4,i*19,0,i*19+3.6,-3.4,i*19)
    for i in(-1,1): [a.D(C(0x2f6472),s*6.4,i*9.5,2.2,2.2) for s in(-1,1)]
    a.c.restore()
def ahead(a,i,old=pupil): a.at(-4.6,1); old(a,i); a.c.restore()   # смотрит прямо, как в игре
pupil=ahead
def still3():
    a=Art(7); walls(a); beamtop(a); bright_window(a); stove(a); tiles(a); things(a); dried(a); pendulum(a); doors_shut(a); hands(a,2)
    x,y=634,292; a.glow(0x000000,110,x-10,y+70,215,230,add=False); a.at(x,y); body2(a); face(a); a.c.restore()
    table(a); cloth2(a); a.glow(0x000000,90,x,540,230,20,add=False); samovar(a,322,556); jug(a,884,548); a.at(686,552); a.c.scale(-1,1); mug(a,0,0); a.c.restore()
    a.at(x,y); sleeve(a,(-116,152),(-172,226),(-88,240),palm); sleeve(a,(116,152),(174,226),(106,232),grip); a.c.restore(); light(a)
    for y0 in(0,H-BAR): a.rect(C(0),0,y0,W,y0+BAR)
    a.s.makeImageSnapshot().save(os.path.join(HERE,'izba2_dress.png'),skia.kPNG)
def parts2():
    # рубаху и рукава рисует izba_alive.py parts, здесь — только стол
    global OUT
    OUT=os.path.join(OUT,'2'); os.makedirs(OUT,exist_ok=True); me=(634,292); SPOTS.clear()
    part('table',lambda a: (table(a),cloth2(a),a.glow(0x000000,90,634,540,230,20,add=False),samovar(a,322,556),jug(a,884,548)))
    print('const NEW_SPOTS := {'+', '.join('"%s": Vector2(%d, %d)'%(n,*v) for n,v in SPOTS.items())+'}')
if __name__=='__main__': still3(); parts2()
