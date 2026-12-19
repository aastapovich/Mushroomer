// Части гриба. 1 единица = 4 пикселя; точки крепления продублированы в mushroom_rig.gd
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging;
public class MushroomGenerator {
  const float K=4; Graphics g; Bitmap bmp; float ox,oy;
  static readonly Color Ink=Color.FromArgb(255,9,12,14), Flesh=C(0x9a937c), Shade=C(0x5f5b50), Lite=C(0xc6bfa2), Red=C(0x6c1c30), RedDark=C(0x3a0f1e), RedLite=C(0xa33a4c);
  MushroomGenerator(float w,float h,float px,float py){ bmp=new Bitmap((int)(w*K),(int)(h*K),PixelFormat.Format32bppArgb); g=Graphics.FromImage(bmp); g.SmoothingMode=SmoothingMode.AntiAlias; ox=px; oy=py; g.ScaleTransform(K,K); g.TranslateTransform(px,py); }
  static Color C(int rgb,int a=255){ return Color.FromArgb(a,(rgb>>16)&255,(rgb>>8)&255,rgb&255); }
  static PointF[] P(float[] v){ var p=new PointF[v.Length/2]; for(int i=0;i<p.Length;i++) p[i]=new PointF(v[2*i],v[2*i+1]); return p; }
  void L(Color c,float w,params float[] v){ using(var p=new Pen(c,w)){ p.StartCap=p.EndCap=LineCap.Round; p.LineJoin=LineJoin.Round; if(v.Length>4) g.DrawCurve(p,P(v),.5f); else g.DrawLines(p,P(v)); } }
  void D(Color c,float x,float y,float rx,float ry){ using(var b=new SolidBrush(c)) g.FillEllipse(b,x-rx,y-ry,2*rx,2*ry); }
  void F(Color c,float t,params float[] v){ using(var b=new SolidBrush(c)) g.FillClosedCurve(b,P(v),FillMode.Winding,t); }
  void Poly(Color c,params float[] v){ using(var b=new SolidBrush(c)) g.FillPolygon(b,P(v)); }
  void Glow(int rgb,int a,float x,float y,float r){ using(var gp=new GraphicsPath()){ gp.AddEllipse(x-r,y-r,2*r,2*r); using(var b=new PathGradientBrush(gp)){ b.CenterColor=C(rgb,a); b.SurroundColors=new[]{C(rgb,0)}; g.FillPath(b,gp);} } }
  void Save(string p){ g.Dispose(); bmp.Save(p,ImageFormat.Png); bmp.Dispose(); }
  public static void Run(string dir){ MushroomGenerator s;
    // ножка с лицом: низ в (0,0), шляпка на -22
    s=new MushroomGenerator(24,30,12,26);
    s.F(Ink,.5f,-5,-23,5.2f,-23,6.6f,-16,6.4f,-10,8.6f,-4.6f,7,.6f,0,2,-7,.6f,-8.8f,-4.6f,-6.4f,-10,-5.8f,-16);
    s.F(Flesh,.5f,-4,-23,4.2f,-23,5.5f,-16,5.3f,-10,7.4f,-4.6f,6,-.4f,0,.8f,-6,-.4f,-7.6f,-4.6f,-5.3f,-10,-4.7f,-16);
    s.F(Shade,.5f,-4,-23,-1.8f,-22,-2.6f,-15,-3,-10,-4.4f,-5,-2.6f,-.2f,-6,-.6f,-7.5f,-4.6f,-5.2f,-10,-4.6f,-16);
    s.F(Lite,.5f,5.2f,-8.4f,6.8f,-4.8f,5.6f,-1.6f,4.6f,-4.6f); s.L(Shade,.5f,-.6f,-6.4f,-.2f,-3.6f,-.8f,-1.4f); s.L(Shade,.5f,2.6f,-6,3,-3.4f,2.4f,-1.6f); s.D(Shade,1.2f,-3.4f,.6f,.8f);
    // оборка под лицом
    s.Poly(Ink,-6.6f,-10.6f,0,-11.6f,7,-10.4f,8.2f,-6.6f,5.6f,-7.6f,4.2f,-5.2f,2.2f,-7.2f,.2f,-4.8f,-2,-7.2f,-4.4f,-5.2f,-5.4f,-7.6f,-8,-6.8f);
    s.Poly(Lite,-5.8f,-9.8f,0,-10.7f,6.2f,-9.6f,6.9f,-7.8f,5.2f,-8.5f,4,-6.7f,2.2f,-8.4f,.2f,-6.3f,-2,-8.4f,-4.2f,-6.6f,-5,-8.5f,-6.8f,-7.9f);
    s.Poly(Shade,-5.8f,-9.8f,-2.4f,-10.4f,-2.4f,-8.2f,-4.2f,-6.6f,-5,-8.5f,-6.8f,-7.9f);
    // глазницы и зубастая пасть
    s.Poly(Ink,-3,-19,1.6f,-17.4f,1.4f,-15,-1.6f,-14.8f,-3,-16.4f); s.Poly(Ink,2.6f,-17.4f,6,-18.8f,6,-15.6f,4.6f,-14.8f,2.8f,-15.2f);
    s.F(Ink,.4f,-2.4f,-13.6f,2,-14.2f,6,-13.6f,5.4f,-11.2f,2,-10.6f,-1.6f,-11.2f); for(int i=0;i<4;i++){ float x=-1.6f+i*1.8f; s.Poly(C(0xe8e2c4),x,-13.7f,x+1.5f,-13.7f,x+.75f,-12.2f); s.Poly(C(0xe8e2c4),x+.6f,-11,x+1.9f,-11,x+1.2f,-12.1f);} s.Save(dir+"/body.png");
    s=new MushroomGenerator(24,30,12,26); foreach(float x in new[]{-.4f,4.2f}) s.Glow(0xff3a1e,130,x,-16.6f,5); s.Poly(C(0xff4a24),-2,-17.8f,1,-16.6f,.6f,-15.6f,-1.2f,-15.6f); s.Poly(C(0xff4a24),3.2f,-16.6f,5.6f,-17.6f,5.2f,-15.6f,3.6f,-15.6f); s.D(C(0xffe6b0),-.4f,-16.4f,.5f,.5f); s.D(C(0xffe6b0),4.4f,-16.4f,.45f,.5f); s.Save(dir+"/eyes.png");
    // шляпка: середина в (0,0)
    s=new MushroomGenerator(34,20,17,14);
    s.F(Ink,.5f,-15.4f,1,-13.6f,-5,-7.6f,-9.8f,0,-11.4f,7.8f,-9.6f,13.8f,-4.8f,15.4f,1,12.6f,3.4f,6,2.6f,0,3.2f,-6,2.6f,-12.6f,3.4f);
    s.F(RedDark,.5f,-14.2f,1,-12.6f,-4.6f,-7,-8.8f,0,-10.3f,7.2f,-8.6f,12.8f,-4.4f,14.2f,1,12,2.3f,6,1.6f,0,2.2f,-6,1.6f,-12,2.3f);
    s.F(Red,.5f,-12.6f,-1.4f,-10.6f,-5.6f,-5.4f,-8.8f,.8f,-10,7.4f,-8.2f,12.4f,-4,13.4f,-.2f,6,-1.8f,0,-1.2f,-6,-2);
    s.F(RedLite,.5f,0,-8.8f,6.4f,-7.4f,10.8f,-4.2f,6.6f,-5.4f,1,-6.6f); for(int i=-5;i<=5;i++) s.L(Ink,.4f,i*2.2f,.1f,i*2.5f,1.7f);
    foreach(var p in Spots) { s.D(Ink,p[0],p[1],p[2]+.6f,p[3]+.6f); s.D(C(0x2f6f86),p[0],p[1],p[2],p[3]); } s.Save(dir+"/cap.png");
    s=new MushroomGenerator(34,20,17,14); foreach(var p in Spots){ s.Glow(0x4fd0ff,110,p[0],p[1],p[2]*2.3f); s.D(C(0x6fdcff,220),p[0],p[1],p[2]*.85f,p[3]*.85f); s.D(C(0xdcf8ff,230),p[0]+.2f,p[1]-.2f,p[2]*.45f,p[3]*.45f);} s.Save(dir+"/spots.png");
    // рука с когтями: плечо в (0,0), вниз на 9
    s=new MushroomGenerator(12,20,6,4); s.L(Ink,5,0,0,-.4f,5,0,8.6f); s.Poly(Ink,-3,8,3,8,3.6f,14,1.4f,12,.2f,15,-1.2f,12,-3.2f,13.8f); s.L(Flesh,3.1f,0,0,-.4f,5,0,8); s.L(Shade,.9f,-1,.4f,-1.3f,5,-.9f,8); s.D(Red,0,9.6f,2.3f,2.2f); s.Poly(RedLite,-2.2f,10,-1,10.6f,-2.5f,12.8f); s.Poly(RedLite,-.7f,11,.9f,11,.2f,13.8f); s.Poly(RedLite,1.2f,10.6f,2.3f,10,2.9f,12.9f); s.Save(dir+"/arm.png");
    // нога: бедро в (0,0), подошва на 8
    s=new MushroomGenerator(14,14,6,4); s.L(Ink,6,0,0,0,5.4f); s.F(Ink,.4f,-3,4.6f,2,4.2f,6,6.4f,6,8.4f,-3,8.4f); s.L(Flesh,4,0,0,0,5); s.L(Shade,1.2f,-1.2f,0,-1.2f,5); s.F(Red,.4f,-2,5.5f,2,5.2f,4.9f,6.8f,4.9f,7.5f,-2,7.5f); s.Save(dir+"/leg.png");
  }
  static readonly float[][] Spots={new[]{-8f,-4.6f,1.9f,1.5f},new[]{-1.4f,-6.6f,2.5f,1.8f},new[]{5.6f,-4f,2f,1.5f},new[]{10.4f,-2f,1.2f,.9f},new[]{-3.6f,-2.2f,1.1f,.8f}};
}