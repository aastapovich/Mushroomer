// Части героя. 1 единица = 4 пикселя; точки крепления продублированы в hero_rig.gd
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging;
public class HeroGenerator {
  const float K=4; Graphics g; Bitmap bmp;
  static readonly Color Ink=Color.FromArgb(255,9,12,14), Blue=C(0x2a5fa8), BlueDark=C(0x163462), BlueLite=C(0x5b9be0), Skin=C(0xd9a67e), SkinDark=C(0xa56f50), Leather=C(0x6a4428), LeatherDark=C(0x3b2414), LeatherLite=C(0x9a6a40), Gold=C(0xd9a63a), Silver=C(0xc3ccd6), Cloth=C(0x4b4238);
  HeroGenerator(float w,float h,float px,float py){ bmp=new Bitmap((int)(w*K),(int)(h*K),PixelFormat.Format32bppArgb); g=Graphics.FromImage(bmp); g.SmoothingMode=SmoothingMode.AntiAlias; g.ScaleTransform(K,K); g.TranslateTransform(px,py); }
  static Color C(int rgb,int a=255){ return Color.FromArgb(a,(rgb>>16)&255,(rgb>>8)&255,rgb&255); }
  static PointF[] P(float[] v){ var p=new PointF[v.Length/2]; for(int i=0;i<p.Length;i++) p[i]=new PointF(v[2*i],v[2*i+1]); return p; }
  void L(Color c,float w,params float[] v){ using(var p=new Pen(c,w)){ p.StartCap=p.EndCap=LineCap.Round; p.LineJoin=LineJoin.Round; if(v.Length>4) g.DrawCurve(p,P(v),.5f); else g.DrawLines(p,P(v)); } }
  void D(Color c,float x,float y,float rx,float ry){ using(var b=new SolidBrush(c)) g.FillEllipse(b,x-rx,y-ry,2*rx,2*ry); }
  void F(Color c,float t,params float[] v){ using(var b=new SolidBrush(c)) g.FillClosedCurve(b,P(v),FillMode.Winding,t); }
  void Poly(Color c,params float[] v){ using(var b=new SolidBrush(c)) g.FillPolygon(b,P(v)); }
  void Glow(int rgb,int a,float x,float y,float r){ using(var gp=new GraphicsPath()){ gp.AddEllipse(x-r,y-r,2*r,2*r); using(var b=new PathGradientBrush(gp)){ b.CenterColor=C(rgb,a); b.SurroundColors=new[]{C(rgb,0)}; g.FillPath(b,gp);} } }
  void Save(string p){ g.Dispose(); bmp.Save(p,ImageFormat.Png); bmp.Dispose(); }
  public static void Run(string dir){ HeroGenerator s;
    // голова в капюшоне: середина лица в (0,0), смотрит вправо
    s=new HeroGenerator(28,22,17,12);
    s.F(Ink,.45f,0,-8.8f,4.6f,-7.2f,6.8f,-3,6.2f,2.4f,3.6f,5.6f,-1.6f,6.6f,-6,5,-8,1.4f,-11.4f,1.6f,-15,-.6f,-10.6f,-3,-7,-6.6f);
    s.F(Blue,.45f,0,-7.7f,4,-6.3f,5.7f,-2.8f,5.2f,2,3,4.5f,-1.4f,5.5f,-5.4f,4.2f,-7.4f,.4f,-11,.5f,-13,-.6f,-10,-2,-6.4f,-5.7f);
    s.F(BlueDark,.5f,-12.6f,-.5f,-8,-1,-5.4f,1,-3,4.8f,-5.4f,4.1f,-7.4f,.5f,-11,.5f); s.F(BlueLite,.5f,-4.6f,-6,0,-7.2f,3.4f,-6,0,-6.2f,-3.6f,-4.6f);
    s.F(Ink,.5f,.4f,-5,4.8f,-4.4f,6,-.6f,5,3.4f,1.8f,4.4f,-1.2f,2,-1.6f,-2); s.F(Skin,.5f,.8f,-4,4.4f,-3.6f,5.3f,-.6f,4.3f,2.7f,2,3.5f,-.2f,1.6f,-.6f,-2); s.F(SkinDark,.5f,-.4f,-2,.8f,-.6f,.8f,2.2f,2,3.4f,-.2f,1.6f);
    s.Poly(Ink,-.6f,-5,5.2f,-4.8f,5.4f,-1.4f,4,-2.6f,3,-.8f,2,-2.6f,.6f,-.4f,.2f,-2.4f,-1,-1); s.Poly(Silver,0,-4.4f,4.7f,-4.2f,4.7f,-2.8f,3.9f,-3.4f,3,-1.9f,2.1f,-3.4f,.8f,-1.6f,.4f,-3.2f,-.4f,-2.4f);
    s.D(Ink,1.9f,.1f,.75f,1.05f); s.D(Ink,4.3f,.1f,.6f,1); s.L(Ink,.5f,2.6f,2.5f,4,2.1f); s.L(Ink,.75f,.9f,-1.6f,2.7f,-.9f); s.L(Ink,.75f,3.7f,-.9f,5,-1.5f); s.Save(dir+"/head.png");
    s=new HeroGenerator(28,22,17,12); s.Glow(0x9fe8ff,90,1.9f,.1f,2.4f); s.Glow(0x9fe8ff,90,4.3f,.1f,2.2f); s.D(C(0xd8f6ff),2.1f,.2f,.4f,.45f); s.D(C(0xd8f6ff),4.4f,.2f,.34f,.42f); s.Save(dir+"/eyes.png");
    // туловище: таз в (0,0), шея в (0,-10.5)
    s=new HeroGenerator(16,20,8,13);
    s.F(Ink,.35f,-4,-11.4f,4,-11.4f,5.6f,-7,4.8f,-1,6.2f,4.6f,2.6f,4,0,5.4f,-2.6f,4,-6,4.6f,-4.8f,-1,-5.4f,-7); s.F(Blue,.35f,-3.3f,-10.4f,3.3f,-10.4f,4.5f,-6.8f,3.8f,-1,5,3.5f,2.6f,3,0,4.2f,-2.6f,3,-4.9f,3.5f,-3.8f,-1,-4.3f,-6.8f);
    s.F(BlueDark,.4f,-3.3f,-10.4f,-1.2f,-9.6f,-2,-4,-1.8f,2.8f,-4.8f,3.4f,-3.8f,-1,-4.3f,-6.8f); s.L(BlueLite,.7f,3.5f,-8.8f,3.7f,-5.6f); s.L(BlueLite,.6f,3,.8f,3.8f,2.8f);
    s.L(Ink,2.4f,-3.6f,-9.4f,3.6f,-2.4f); s.L(Leather,1.3f,-3.4f,-9.2f,3.4f,-2.6f); s.L(Ink,2.8f,-4.2f,-.8f,0,-.3f,4.2f,-.8f); s.L(LeatherLite,1.5f,-4,-.8f,0,-.3f,4,-.8f); s.D(Ink,1.2f,-.5f,1.5f,1.4f); s.D(Gold,1.2f,-.5f,1,.9f); s.D(Ink,-3,1.2f,1.7f,1.9f); s.D(Leather,-3,1.2f,1.1f,1.3f);
    s.D(Ink,1.8f,-7.4f,1.5f,1.5f); s.D(Gold,1.8f,-7.4f,1,1); s.Save(dir+"/torso.png");
    s=new HeroGenerator(12,12,6,6); s.Glow(0x8fe6ff,150,0,0,5.6f); s.D(C(0xe6fbff),0,0,.7f,.7f); s.Save(dir+"/amulet.png");
    // плащ: плечи в (0,0), свисает назад
    s=new HeroGenerator(22,24,15,3); s.Poly(Ink,4,-1.6f,-4,-2,-7,4,-11,13,-13,18.4f,-9.4f,17.4f,-8,20,-5,17,-2,19,0,15.4f,3,8); s.Poly(BlueDark,3,-.5f,-3.4f,-.9f,-6,4.4f,-9.8f,13.2f,-11.2f,17,-9,16.2f,-7.8f,18.2f,-5,15.6f,-2.4f,17.2f,-1,14.8f,2,7.6f); s.Poly(C(0x0e2240),-1,0,-3.4f,7,-5.8f,15.4f,-4.8f,15.4f,-2,9); s.Poly(Blue,-3.2f,-.4f,-5.6f,4.6f,-8.6f,12.4f,-7,11,-4,4); s.Save(dir+"/cloak.png");
    // рука: плечо и предплечье с перчаткой, звенья по 5.5
    s=new HeroGenerator(10,12,5,3); s.L(Ink,4.4f,0,0,0,5.5f); s.L(Blue,2.6f,0,0,0,5.5f); s.L(BlueDark,.9f,-.8f,.4f,-.8f,5.4f); s.D(Ink,0,.2f,2.8f,2.5f); s.D(LeatherLite,0,.1f,1.9f,1.6f); s.D(Leather,-.3f,.6f,1.3f,1); s.Save(dir+"/arm.png");
    s=new HeroGenerator(10,13,5,3); s.L(Ink,4,0,0,0,5.4f); s.L(Skin,2.2f,0,0,0,2); s.L(Leather,2.6f,0,2.4f,0,5); s.L(LeatherDark,.8f,-.8f,2.4f,-.8f,5); s.D(Ink,0,6.2f,2.4f,2.3f); s.D(LeatherLite,0,6.1f,1.5f,1.5f); s.Save(dir+"/forearm.png");
    // нога: звенья по 6.5
    s=new HeroGenerator(10,13,5,3); s.L(Ink,5,0,0,0,6.5f); s.L(Cloth,3.2f,0,0,0,6.5f); s.L(C(0x2e2822),1,-1,.2f,-1,6.4f); s.Save(dir+"/thigh.png");
    s=new HeroGenerator(13,14,5,3); s.L(Ink,4.6f,0,0,0,6); s.F(Ink,.4f,-2.4f,5,2,4.6f,6,6.6f,6.2f,9,-2.6f,9); s.L(Cloth,2.8f,0,0,0,1.5f); s.L(Leather,3,0,2.2f,0,6); s.F(Leather,.4f,-1.5f,5.8f,2,5.6f,5,7.2f,5.1f,8,-1.6f,8); s.L(LeatherLite,1.1f,-1.5f,2,1.5f,2); s.L(LeatherDark,.9f,-1.4f,8,4.8f,8); s.Save(dir+"/shin.png");
    // меч: рукоять в (0,0), клинок вправо
    s=new HeroGenerator(26,12,6,6); s.Poly(Ink,1.4f,-2,14.4f,-1.9f,18.4f,0,14.4f,1.9f,1.4f,2); s.Poly(C(0xb9c6d2),2,-1.1f,14.2f,-1,16.6f,0,2,0); s.Poly(C(0x6f8090),2,0,16.6f,0,14.2f,1,2,1.1f); s.L(Ink,2.8f,1.4f,-3,1.4f,3); s.L(Gold,1.4f,1.4f,-2.8f,1.4f,2.8f); s.L(Ink,2.6f,-3,0,.6f,0); s.L(Leather,1.2f,-2.8f,0,.6f,0); s.D(Ink,-3.6f,0,1.4f,1.4f); s.D(Gold,-3.6f,0,.8f,.8f); s.Save(dir+"/sword.png");
    s=new HeroGenerator(26,12,6,6); for(int i=0;i<7;i++) s.Glow(0x6fd8ff,70,3+i*2.1f,0,3.6f); s.L(C(0xe2faff,235),.7f,3,0,15.4f,0); for(int i=0;i<3;i++) s.L(C(0xe2faff,235),.45f,5+i*3.4f,-.9f,6.2f+i*3.4f,.9f); s.Save(dir+"/blade.png");
    // щит с грибом: центр в (0,0)
    s=new HeroGenerator(18,18,9,9); s.D(Ink,0,0,7.9f,8.3f); s.D(C(0x8794a0),0,0,7,7.4f); s.D(C(0x4c5866),.5f,.5f,6.4f,6.8f); s.D(BlueDark,0,0,5.6f,6); s.D(Blue,.5f,-.5f,4.9f,5.2f);
    s.F(Ink,.4f,-1.8f,0,1.8f,0,2.2f,4,-2.2f,4); s.F(C(0xe6dfc4),.4f,-1,0,1,0,1.4f,3.2f,-1.4f,3.2f); s.F(Ink,.5f,-4.2f,.6f,-3.2f,-3,0,-4.6f,3.2f,-3,4.2f,.6f,0,1.4f); s.F(C(0xc23a48),.5f,-3.3f,0,-2.6f,-2.5f,0,-3.8f,2.6f,-2.5f,3.3f,0,0,.5f); s.D(C(0xf6ecd4),-1.5f,-1.4f,.6f,.6f); s.D(C(0xf6ecd4),.6f,-2.4f,.65f,.6f); s.D(C(0xf6ecd4),1.9f,-.8f,.5f,.5f); s.Save(dir+"/shield.png");
  }
}
