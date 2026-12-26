# Заставка «Изба» в новом доме (вторая ступень): своя комната, а Лукьян, часы, огонь и кружка общие (izba_generator.py).
# Пишет room.png в Assets/Story/Izba/2 и целый кадр в izba2_design.png (там ещё прежние рубаха и скатерть).
# Рубашка и скатерть — izba2_dress.py. Запуск:  python3 tools/story/izba2_generator.py
# Мелочи, что подпрыгивают от шагов лавки (loose: горшок, корзина, герань, баранки, лук, кувшин), в комнате не нарисованы: это отдельные части.
# Их места печатаются в конце, они в izba.gd (LOOSE).
import os,sys
SRC=os.path.join(os.path.dirname(os.path.abspath(__file__)),'izba_generator.py'); __file__=SRC; code=open(SRC,encoding='utf-8').read().split("if __name__==")[0]
for old,new in ((0x6b4226,0xa06c3e),(0x8f5d36,0xc99358),(0x3f2515,0x68421f),(0x4a2c1a,0x7a4e2c),(0x643f26,0x9a683c),(0x2b190f,0x4a2d18)): code=code.replace('0x%06x'%old,'0x%06x'%new)   # свежий сруб светлее
i=code.index('    for v in((60,250,74,268'); code=code[:i]+code[code.index('\n',i)+1:]   # новая печь без трещин
exec(code)
BLUE,BLUE_D,GOLD=C(0x3f7480),C(0x274e58),C(0xe6b84c)
def dot(a,col,x,y,rx,ry,ink): a.D(INK,x,y,rx+ink/2+1,ry+ink/2+1); a.D(col,x,y,rx,ry)
def tiles(a):   # изразцы на печи: пояс под карнизом и рамка у пола
    q=a.path((26,196,388,196,388,217,26,217),True,False); a.c.drawPath(q,a.p(INK,5)); a.c.drawPath(q,a.p(C(0xf3ead6))); a.clip(q)
    for i in range(17):
        x=37+i*21.2; a.L(BLUE,2,x-10.6,194,x-10.6,220)
        if i%2: a.G(BLUE,x,199,x+7.5,206.5,x,214,x-7.5,206.5); a.D(GOLD,x,206.5,2.6,2.6)
        else: [a.D(BLUE,x+math.cos(t)*4.6,206.5+math.sin(t)*4.6,2.7,2.7) for t in(j*math.tau/4 for j in range(4))]; a.D(RED,x,206.5,2.2,2.2)
    a.end()
    for x0 in(34,340):
        for i in range(6):
            y=492+i*34; q=a.path((x0,y,x0+38,y,x0+38,y+32,x0,y+32),True,False); a.c.drawPath(q,a.p(INK,3.4)); a.c.drawPath(q,a.p(C(0xf3ead6))); a.G(BLUE,x0+19,y+5,x0+31,y+16,x0+19,y+27,x0+7,y+16); a.D(GOLD,x0+19,y+16,3.4,3.4)
def bright_window(a):   # расписной наличник, красные занавески, герань
    window(a); a.at(8,26)
    for s,x in((1,940),(-1,1160)):
        q=a.O(C(0xb8392e),x,176,x+s*84,176,x+s*70,232,x+s*40,286,x+s*20,330,x+s*4,336,ink=6); a.clip(q)
        [a.L(C(0x84241d),3,x+s*o,180,x+s*(o*.62),310) for o in(18,38,58)]; [a.D(LINEN,x+s*(8+(i%3)*24),196+(i//3)*30+(i%3)*6,3.6,3.6) for i in range(12)]; a.L(LINEN,7,x+s*90,190,x+s*76,232,x+s*46,286,x+s*24,326); a.end()
        a.L(INK,11,x+s*4,284,x+s*48,268); a.L(GOLD,6,x+s*4,284,x+s*48,268)
    q=a.O(BLUE,914,170,914,150,960,142,1010,120,1050,104,1090,120,1140,142,1186,150,1186,170,ink=6); a.clip(q); a.L(C(0x5c98a4),5,920,154,1010,126,1050,111,1090,126,1180,154); a.end()
    a.G(GOLD,1050,118,1064,138,1050,158,1036,138); [(a.D(GOLD,1050+s*52,150,5.4,5.4),a.D(RED,1050+s*92,158,4.6,4.6)) for s in(-1,1)]
    a.L(INK,13,922,176,1178,176); a.L(GOLD,6,922,176,1178,176); [(a.D(INK,x,176,11,11),a.D(RED,x,176,7,7)) for x in(920,1180)]
    a.c.restore()
    if not LOOSE: herb(a)
def herb(a):   # герань на подоконнике
    a.at(8,26); x=1006
    for dx,h in((-22,46),(-8,66),(8,58),(22,42)): a.L(C(0x4b6a2c),4,x,376,x+dx,376-h); [dot(a,C(0x6f8a3e),x+dx*.8+d,376-h*.55+abs(d)*.3,9,6.4,ink=3) for d in(-9,8)]
    for dx,h in((-22,48),(-7,70),(9,60),(23,44)): [dot(a,C(0xe0485a),x+dx+math.cos(t)*6,374-h+math.sin(t)*5,5,5,ink=2.4) for t in(j*math.tau/5 for j in range(5))]; [a.D(C(0xf0707e),x+dx+math.cos(t)*5,374-h+math.sin(t)*4,3.6,3.6) for t in(j*math.tau/5 for j in range(5))]
    q=a.O(C(0xb5613a),x-24,372,x+24,372,x+18,408,x-18,408,ink=6); a.clip(q); a.L(LINEN,3.4,x-26,384,x+26,384); a.L(C(0xe79a6c),4,x-16,376,x-12,404); a.end(); a.c.restore()
def dried(a):   # связка лука и баранки под матицей
    if not LOOSE: onion(a); bagels(a)
def onion(a):
    a.L(C(0xc9b48a),4,1196,92,1196,250)
    for i in range(8): s=1 if i%2 else -1; y=126+i*17; q=a.O(C(0xc9762c),1196+s*4,y-13,1196+s*20,y-4,1196+s*20,y+9,1196+s*6,y+13,1196+s*-4,y+4,ink=5); a.clip(q); a.L(C(0xf0a850),3,1196+s*8,y-8,1196+s*14,y+7); a.end()
def bagels(a):   # к самовару
    a.L(C(0xc9b48a),3,556,90,650,126,744,90)
    for i in range(9): t=(i+.5)/9; x=556+188*t; y=96+math.sin(t*math.pi)*26; a.L(INK,15,*[c for k in range(13) for c in(x+math.cos(k*math.tau/12)*8,y+math.sin(k*math.tau/12)*9.5)]); a.L(C(0xd9a055),9,*[c for k in range(13) for c in(x+math.cos(k*math.tau/12)*8,y+math.sin(k*math.tau/12)*9.5)]); a.L(C(0xf3cf8c),2.6,x-8,y-4,x-3,y-9)
def samovar(a,x,y):   # медный, на краю стола
    a.glow(0x000000,150,x,y+2,66,12,add=False)
    for s in(-1,1): a.L(INK,14,x+s*40,y-104,x+s*62,y-100,x+s*60,y-74,x+s*40,y-72); a.L(C(0xb87426),7,x+s*40,y-104,x+s*62,y-100,x+s*60,y-74,x+s*40,y-72)
    a.slab(C(0x9a5c1c),x-34,y-13,x+34,y,5,5); a.O(C(0xb87426),x-18,y-30,x+18,y-30,x+24,y-12,x-24,y-12,ink=6)
    q=a.O(C(0xd98f34),x-36,y-130,x+36,y-130,x+44,y-96,x+36,y-52,x+20,y-28,x-20,y-28,x-36,y-52,x-44,y-96,ink=8); a.clip(q); a.F(C(0x99591a),x+16,y-136,x+50,y-130,x+50,y-20,x+4,y-24,x+26,y-70); a.L(C(0xffdf9a),8,x-26,y-120,x-31,y-92,x-24,y-58); a.L(C(0x8a4e16),3,x-50,y-116,x+50,y-116); a.end()
    a.slab(C(0xe8a848),x-40,y-140,x+40,y-128,5,5); q=a.O(C(0xd98f34),x-24,y-141,x-16,y-156,x+16,y-156,x+24,y-141,ink=6)
    a.O(C(0xf2e9d6),x-17,y-158,x+17,y-158,x+22,y-172,x+12,y-190,x-12,y-190,x-22,y-172,ink=6); a.L(INK,10,x+20,y-176,x+33,y-184); a.L(C(0xf2e9d6),5,x+20,y-176,x+33,y-184); [a.D(RED,x+d,y-174,4,4) for d in(-9,0,9)]; dot(a,BLUE,x,y-194,5,4.4,ink=4)
    a.L(INK,15,x+4,y-52,x+4,y-40,x+30,y-38); a.L(C(0xe8a848),8,x+4,y-52,x+4,y-40,x+30,y-38); a.L(INK,8,x+16,y-52,x+16,y-42); a.L(GOLD,4,x+9,y-53,x+23,y-53)
def cloth(a):   # скатерть с вышитой каймой
    q=a.path((250,514,1000,514,1050,574,1052,644,*[c for i in range(1,17) for c in(1052-i*53.1,644+(7 if i%2 else 0))],198,644,200,574),True,False)
    a.c.drawPath(q,a.p(INK,9)); a.c.drawPath(q,a.p(LINEN)); a.clip(q); a.rect(C(0xd8ccb2),190,574,1060,660); a.L(C(0xfffaf0),4,200,573,1050,573); a.L(RED,4,190,600,1060,600); a.L(RED,4,190,634,1060,634)
    for i in range(30): x=212+i*29; a.G(RED,x,606,x+11,617,x,628,x-11,617); a.G(C(0xd8ccb2),x,612,x+5,617,x,622,x-5,617)
    [a.L(C(0xb8aa8c),2.4,x,578,x+(x-625)*.02,650) for x in range(240,1050,54)]; a.end()
def still2():
    a=Art(7); walls(a); beamtop(a); bright_window(a); stove(a); tiles(a); things(a); dried(a); pendulum(a); doors_open(a); cuckoo(a); hands(a,2)
    x,y=634,292; a.glow(0x000000,110,x-10,y+70,215,230,add=False); a.at(x,y); body(a); face(a); a.c.restore()
    table(a); cloth(a); a.glow(0x000000,90,x,540,230,20,add=False); samovar(a,322,556); jug(a,884,548); a.at(686,552); a.c.scale(-1,1); mug(a,0,0); a.c.restore()
    a.at(x,y); arm(a,(-116,152),(-172,226),(-88,240),palm); arm(a,(116,152),(174,226),(106,232),grip); a.c.restore(); light(a)
    cloud(a,890,172,316,100,('Хорошо-то как…','А грибов опять нет.'),((748,224,10),(731,243,6)))
    for y0 in(0,H-BAR): a.rect(C(0),0,y0,W,y0+BAR)
    a.s.makeImageSnapshot().save(os.path.join(HERE,'izba2_design.png'),skia.kPNG)
def room2():
    a=Art(7,(-660,-60,1940,780),1.5); walls(a,True); beamtop(a); floor(a); bright_window(a); stove(a,False); tiles(a); things(a); dried(a); a.glow(0x000000,110,624,362,215,230,add=False); light(a)
    a.s.makeImageSnapshot().save(os.path.join(OUT,'room.png'),skia.kPNG)
def pane():   # что закрасилось и белым, и чёрным — то и стекло: рамы, занавески и герань поверх
    import numpy as np
    from PIL import Image
    src=inspect_window(); shots=[]
    for col in(0x000000,0xffffff):
        exec(src.replace('1150,410,950,410); a.end()','1150,410,950,410); a.rect(C(0x%06x),900,100,1200,500); a.end()'%col),globals())
        a=Art(7,(940,200,1170,440)); bright_window(a); shots.append(a.s.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType)[...,:3].astype(int))
    al=(shots[1]-shots[0]).max(2).clip(0,255).astype('uint8'); out=np.full(al.shape+(4,),255,'uint8'); out[...,3]=al
    Image.fromarray(out).save(os.path.join(OUT,'pane.png'))
def inspect_window(): i=code.index('def window(a):'); return code[i:code.index('\n\n',i)]
def loose():
    SPOTS.clear()
    for n,f in(('pot',pot),('herb',herb),('basket',basket),('bagels',bagels),('onion',onion)): part(n,f)
    part('table_bare',lambda a: (table(a),a.glow(0x000000,110,634,540,230,20,add=False),a.glow(0x000000,150,888,548,62,13,add=False)))
    part('jug',lambda a: (setattr(a,'glow',lambda *v,**k: None),jug(a,884,548)))
    print('LOOSE',', '.join('"%s": Vector2(%d, %d)'%(n,*v) for n,v in SPOTS.items()))
still2(); OUT=os.path.join(OUT,'2'); os.makedirs(OUT,exist_ok=True); LOOSE=True; room2(); pane(); loose()
