// Генератор лавки в стиле силуэтов. Запуск: generate.ps1
// Холст 480x440, земля на y=430. Слои снизу вверх: body, inside (светится), keeper, front, light (светится).
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Drawing.Text;
public class ShopGenerator {
  const int W=480,H=440,G=430; Random r; Graphics g; Bitmap bmp;
  ShopGenerator(int seed){ r=new Random(seed); bmp=new Bitmap(W,H,PixelFormat.Format32bppArgb); g=Graphics.FromImage(bmp); g.SmoothingMode=SmoothingMode.AntiAlias; g.TextRenderingHint=TextRenderingHint.AntiAlias; }
  double R(double a,double b){ return a+r.NextDouble()*(b-a); }
  static Color C(int rgb,int a=255){ return Color.FromArgb(a,(rgb>>16)&255,(rgb>>8)&255,rgb&255); }
  static PointF[] P(params float[] v){ var p=new PointF[v.Length/2]; for(int i=0;i<p.Length;i++) p[i]=new PointF(v[2*i],v[2*i+1]); return p; }
  void Poly(Color c,params float[] v){ using(var b=new SolidBrush(c)) g.FillPolygon(b,P(v)); }
  void Curve(Color c,float t,params float[] v){ using(var b=new SolidBrush(c)) g.FillClosedCurve(b,P(v),FillMode.Winding,t); }
  void Dot(Color c,double x,double y,double rx,double ry){ using(var b=new SolidBrush(c)) g.FillEllipse(b,(float)(x-rx),(float)(y-ry),(float)(2*rx),(float)(2*ry)); }
  void Line(Color c,double w,double x1,double y1,double x2,double y2){ using(var p=new Pen(c,(float)w)){ p.StartCap=p.EndCap=LineCap.Round; g.DrawLine(p,(float)x1,(float)y1,(float)x2,(float)y2);} }
  void Arc(Color c,double w,params float[] v){ using(var p=new Pen(c,(float)w)){ p.StartCap=p.EndCap=LineCap.Round; g.DrawCurve(p,P(v),.5f);} }
  void Glow(int rgb,int a,double x,double y,double rx,double ry){ using(var gp=new GraphicsPath()){ gp.AddEllipse((float)(x-rx),(float)(y-ry),(float)(2*rx),(float)(2*ry)); using(var b=new PathGradientBrush(gp)){ b.CenterColor=C(rgb,a); b.SurroundColors=new[]{C(rgb,0)}; g.FillPath(b,gp);} } }
  // бревно: тёмная кромка, тело, блик и волокна
  void Beam(double w,params float[] v){ Arc(C(0x120b08),w+3,v); Arc(C(0x33221a),w,v); var hi=(float[])v.Clone(); for(int i=1;i<hi.Length;i+=2) hi[i]-=(float)(w*.22); Arc(C(0x4d3628,190),w*.34,hi);
    for(int i=0;i<3;i++){ var f=(float[])v.Clone(); float o=(float)R(-w*.3,w*.35); for(int k=1;k<f.Length;k+=2) f[k]+=o; Arc(C(0x1a100b,130),1,f);} }
  void Leaves(int rgb,double x,double y,double rx,double ry,int n){ for(int i=0;i<n;i++) Dot(C(rgb,(int)R(150,255)),x+R(-rx,rx),y+R(-ry,ry),R(1.5,3.6),R(1,2.2)); }
  void Shroom(int rgb,double x,double y,double h){ Line(C(rgb),h*.16,x,y,x+h*.05,y-h*.8); using(var b=new SolidBrush(C(rgb))) g.FillPie(b,(float)(x-h*.45),(float)(y-h*1.2),(float)(h*.98),(float)(h*.9),180,180); }
  void Save(string p){ g.Dispose(); bmp.Save(p,ImageFormat.Png); bmp.Dispose(); }

  static void Body(string dir){ var s=new ShopGenerator(5);
    // труба из камня
    s.Poly(C(0x15171c),318,175,322,84,356,80,362,185); for(int i=0;i<16;i++) s.Dot(C(0x262a32,200),s.R(327,354),s.R(96,170),s.R(5,9),s.R(3,5)); s.Beam(9,315,82,338,79,362,78);
    // стены
    s.Curve(C(0x070606),.05f,104,212,376,212,370,330,380,418,396,430,84,430,100,418,110,330);
    for(int y=232;y<420;y+=15) s.Arc(C(0x17110e,170),1.6,112,y+(float)s.R(-2,2),180,y+(float)s.R(-2,2),300,y+(float)s.R(-2,2),368,y+(float)s.R(-2,2));
    s.Beam(13,118,232,122,330,114,424); s.Beam(13,362,232,358,330,366,424);
    // крыша: широкая, с просевшими скатами
    s.Curve(C(0x110c0a),.35f,240,66,300,122,356,182,424,232,240,240,56,232,124,182,180,122);
    for(int k=0;k<6;k++){ float y=108+k*22, d=(y-66)*1.02f; s.Arc(C(0x251913,210),2,240-d+8,y+6,240-d*.4f,y+12,240+d*.4f,y+12,240+d-8,y+6);
      for(float x=240-d+14;x<240+d-12;x+=17) s.Line(C(0x1e140f,200),1.4,x+s.R(-2,2),y+8,x+s.R(-2,2),y+26); }
    s.Leaves(0x4a5524,120,196,34,12,60); s.Leaves(0x4a5524,352,188,26,10,44); s.Leaves(0x6b5a22,200,120,16,10,16);
    s.Beam(17,246,62,186,118,126,180,50,236); s.Beam(17,234,62,294,118,354,180,430,236); s.Beam(13,66,236,160,242,240,243,330,242,414,236);
    s.Line(C(0x33221a),5,240,60,240,30); s.Dot(C(0x33221a),240,28,6,6); // конёк
    // лианы с карниза
    foreach(int x in new[]{84,98,400}) s.Arc(C(0x1c2614),2.2,x,240,x+4,258,x-3,276,x+2,(float)s.R(286,300));
    s.Save(dir+"/shop_body.png"); }

  static void Inside(string dir){ var s=new ShopGenerator(8); // тёплая глубина лавки
    using(var b=new LinearGradientBrush(new Rectangle(160,270,160,112),C(0xffc766),C(0xa8501c),90f)) s.g.FillRectangle(b,164,274,152,104);
    s.Glow(0xfff0b8,220,262,308,62,52);
    s.Line(C(0x3a1a0b),4,166,318,206,318); s.Line(C(0x3a1a0b),4,276,322,314,322);
    int[] bx={172,183,195}; foreach(int x in bx){ double h=s.R(12,19); s.Dot(C(0x3a1a0b),x,312,4.4,5); s.Line(C(0x3a1a0b),3,x,316-h*.4,x,316-h); } // склянки
    s.Dot(C(0x3f8f6a),184,312,2.4,2.6); s.Dot(C(0x9a3030),286,314,5,6); s.Dot(C(0x3a1a0b),300,315,6,5); s.Line(C(0x3a1a0b),3,286,310,286,302);
    foreach(int x in new[]{176,190,304}){ s.Line(C(0x3a1a0b),1.2,x,276,x,288); s.Dot(C(0x2a1208),x,296,3.6,8.5); } // связки трав
    // круглое чердачное окно с переплётом
    s.Dot(C(0x2a1a10),240,132,22,22); s.Dot(C(0xffc25a),240,132,17,17); s.Glow(0xfff2c0,200,240,130,16,16); s.Line(C(0x1a0f09),3,240,114,240,150); s.Line(C(0x1a0f09),3,222,132,258,132);
    // подвал: отсвет Лунного Шара
    s.Dot(C(0x7fe0ff),240,411,22,8); s.Glow(0xf0ffff,255,240,411,14,7); for(int x=226;x<=254;x+=9) s.Line(C(0x0a0808),2.4,x,400,x,422);
    s.Save(dir+"/shop_inside.png"); }

  static void Keeper(string dir){ var s=new ShopGenerator(3); Color k=C(0x140a08); // гоблин-торговец
    s.Curve(k,.4f,212,392,216,356,232,346,250,346,266,356,270,392); s.Dot(k,241,332,15,16);
    s.Poly(k,230,328,206,316,229,340); s.Poly(k,252,328,276,316,253,340); // уши
    s.Curve(C(0x4a1216),.4f,223,324,228,310,244,304,262,310,268,322,256,322); s.Dot(C(0x4a1216),270,324,4,4); // колпак
    s.Dot(C(0xffe27a),235,333,2.6,2); s.Dot(C(0xffe27a),248,333,2.6,2); s.Save(dir+"/shop_keeper.png"); }

  static void Front(string dir){ var s=new ShopGenerator(11);
    // прилавок
    for(int i=0;i<9;i++) s.Poly(C(i%2==0?0x15100d:0x1b1410),158+i*18.2f,380,175+i*18.2f,380,175+i*18.2f,400,158+i*18.2f,400);
    s.Beam(12,150,379,240,381,330,379); s.Beam(8,160,276,162,330,159,376); s.Beam(8,320,276,318,330,321,376);
    s.Dot(C(0x4a2a12),296,369,15,7); s.Dot(C(0x6b3d18),292,366,10,5); s.Shroom(0x3a1a14,186,374,15); s.Shroom(0x3a1a14,198,374,11); // хлеб и грибы
    // навес с фестонами
    for(int i=0;i<8;i++){ float x0=170+i*17.5f,x1=152+i*22f; var c=C(i%2==0?0x3d1218:0x221214); s.Poly(c,x0,254,x0+17.8f,254,x1+22.3f,284,x1,284); s.Dot(c,x1+11,284,11,9); }
    s.Beam(8,166,253,240,251,314,253);
    // вывеска на цепях
    s.Line(C(0x2c2420),2,186,206,186,186); s.Line(C(0x2c2420),2,294,206,294,186);
    s.Curve(C(0x120b08),.15f,160,200,240,196,320,200,324,222,318,241,240,245,162,241,156,222); s.Curve(C(0x38261b),.15f,164,203,240,199,316,203,320,222,314,238,240,242,166,238,160,222);
    s.Arc(C(0x1e130d,160),1.2,166,213,240,210,314,213); s.Arc(C(0x1e130d,160),1.2,166,229,240,232,314,229);
    // бочка, ящик, мешок с грибами
    s.Curve(C(0x1a120d),.35f,392,430,386,404,392,378,426,378,432,404,426,430); s.Arc(C(0x3a3330),3,389,390,409,393,429,390); s.Arc(C(0x3a3330),3,389,418,409,421,429,418); s.Dot(C(0x2c1d14),409,378,17,4);
    s.Poly(C(0x1c130e),52,430,52,388,98,388,98,430); s.Line(C(0x35241a),4,54,390,96,390); s.Line(C(0x35241a),4,54,428,96,428); s.Line(C(0x35241a),4,56,426,94,392);
    s.Curve(C(0x2a2119),.5f,100,430,96,408,106,394,128,394,138,408,134,430); s.Shroom(0x5a1a1c,108,398,14); s.Shroom(0x6b2222,118,396,17); s.Shroom(0x5a1a1c,129,398,13);
    s.Shroom(0x2b201a,372,430,20); s.Shroom(0x2b201a,384,430,13);
    // кованые крюки и фонари (пламя — в слое light)
    foreach(int x in new[]{96,388}){ s.Line(C(0x1c1a1a),3,x,262,x,318); s.Poly(C(0x1c1a1a),x-14,326,x,312,x+14,326); s.Poly(C(0x1c1a1a),x-11,326,x+11,326,x+9,360,x-9,360); s.Line(C(0x1c1a1a),4,x-11,361,x+11,361); s.Line(C(0x1c1a1a),3,x,262,x<240?x+20:x-20,254); }
    s.Save(dir+"/shop_front.png"); }

  static void Light(string dir){ var s=new ShopGenerator(2);
    s.Glow(0xff9a3a,70,240,330,120,92); s.Glow(0xffb050,70,240,132,52,52); s.Glow(0x66d8ff,95,240,414,64,26);
    foreach(int x in new[]{96,388}){ s.Glow(0xffa030,110,x,343,48,48); s.Poly(C(0xffb02e),x-8,329,x+8,329,x+6.5f,357,x-6.5f,357); s.Glow(0xffffd8,255,x,346,8,13); s.Line(C(0x1c1a1a),1.6,x,328,x,358); }
    using(var f=new Font("Georgia",22,FontStyle.Bold,GraphicsUnit.Pixel)) using(var sf=new StringFormat{Alignment=StringAlignment.Center,LineAlignment=StringAlignment.Center}){ using(var d=new SolidBrush(C(0xff9a30,70))) for(int dx=-1;dx<=1;dx++) for(int dy=-1;dy<=1;dy++) s.g.DrawString("\u041B \u0410 \u0412 \u041A \u0410",f,d,240+dx*1.5f,222+dy*1.5f,sf); using(var d=new SolidBrush(C(0xffd27a))) s.g.DrawString("\u041B \u0410 \u0412 \u041A \u0410",f,d,240,222,sf); }
    s.Save(dir+"/shop_light.png"); }
  public static void Run(string dir){ Body(dir); Inside(dir); Keeper(dir); Front(dir); Light(dir); }
}