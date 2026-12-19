// Части скелета. 1 единица = 4 пикселя; точки крепления продублированы в skeleton_rig.gd
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging;
public class SkeletonGenerator {
  const float K=4; Graphics g; Bitmap bmp; float ox,oy;
  static readonly Color Ink=Color.FromArgb(255,9,12,14), Bone=Color.FromArgb(255,168,176,156), Shade=Color.FromArgb(255,104,114,104), Lite=Color.FromArgb(255,214,218,194);
  SkeletonGenerator(float w,float h,float px,float py){ bmp=new Bitmap((int)(w*K),(int)(h*K),PixelFormat.Format32bppArgb); g=Graphics.FromImage(bmp); g.SmoothingMode=SmoothingMode.AntiAlias; ox=px; oy=py; g.ScaleTransform(K,K); g.TranslateTransform(px,py); }
  static Color C(int rgb,int a=255){ return Color.FromArgb(a,(rgb>>16)&255,(rgb>>8)&255,rgb&255); }
  static PointF[] P(float[] v){ var p=new PointF[v.Length/2]; for(int i=0;i<p.Length;i++) p[i]=new PointF(v[2*i],v[2*i+1]); return p; }
  void L(Color c,float w,params float[] v){ using(var p=new Pen(c,w)){ p.StartCap=p.EndCap=LineCap.Round; p.LineJoin=LineJoin.Round; if(v.Length>4) g.DrawCurve(p,P(v),.5f); else g.DrawLines(p,P(v)); } }
  void D(Color c,float x,float y,float rx,float ry){ using(var b=new SolidBrush(c)) g.FillEllipse(b,x-rx,y-ry,2*rx,2*ry); }
  void F(Color c,float t,params float[] v){ using(var b=new SolidBrush(c)) g.FillClosedCurve(b,P(v),FillMode.Winding,t); }
  void Poly(Color c,params float[] v){ using(var b=new SolidBrush(c)) g.FillPolygon(b,P(v)); }
  void Glow(int rgb,int a,float x,float y,float r){ using(var gp=new GraphicsPath()){ gp.AddEllipse(x-r,y-r,2*r,2*r); using(var b=new PathGradientBrush(gp)){ b.CenterColor=C(rgb,a); b.SurroundColors=new[]{C(rgb,0)}; g.FillPath(b,gp);} } }
  void Save(string p){ g.Dispose(); bmp.Save(p,ImageFormat.Png); bmp.Dispose(); }
  // кость от (0,0) вниз на len
  void Limb(float len,float w){ D(Ink,0,0,w+1,w+1); D(Ink,0,len,w+.9f,w+.9f); L(Ink,w+1.9f,0,0,0,len); D(Bone,-.5f,0,w*.62f,w*.8f); D(Bone,.6f,0,w*.62f,w*.8f); D(Bone,-.5f,len,w*.55f,w*.7f); D(Bone,.6f,len,w*.55f,w*.7f); L(Bone,w*.85f,0,0,0,len); L(Lite,w*.3f,-.3f,1,-.3f,len-1); L(Shade,w*.25f,.55f,1,.55f,len-1); }
  public static void Run(string dir){ SkeletonGenerator s;
    // корона: середина нижнего края в (0,0)
    s=new SkeletonGenerator(26,22,13,18); s.Poly(Ink,-9.4f,1.8f,-11.6f,-9.6f,-6.4f,-5.2f,-4.4f,-12.4f,-.4f,-6.4f,1.4f,-15,4.6f,-6.4f,7.6f,-11.6f,8.2f,-5,11.4f,-8.6f,9.4f,1.8f);
    s.Poly(C(0xc8962e),-8,.5f,-9.6f,-6.8f,-5.4f,-3.4f,-3.9f,-9.6f,-.2f,-4.2f,1.4f,-12,4,-4.4f,7,-8.6f,7.2f,-3.2f,9.6f,-5.6f,8,.5f); s.Poly(C(0xf0c95a),-8,.5f,-9.6f,-6.8f,-6.6f,-4.4f,-6,.5f); s.Poly(C(0xf0c95a),-.2f,-4.2f,1.4f,-12,2,-6,1.4f,.5f,-.6f,.5f);
    s.L(Ink,3,-8.4f,0,0,1,8.4f,0); s.L(C(0xe0b040),1.6f,-8.2f,0,0,.9f,8.2f,0); s.L(Ink,.6f,5,-4,5.8f,-2,5,-.6f); s.D(Ink,1.2f,-2.2f,2,2.3f); s.D(C(0xc01e3a),1.2f,-2.2f,1.3f,1.6f); s.D(C(0xff8a9a),.8f,-2.8f,.4f,.5f); s.D(C(0x3fa4d8),-5,-1.6f,.9f,1); s.Save(dir+"/crown.png");
    // плащ: крепится к плечам в (0,0), свисает назад (влево)
    s=new SkeletonGenerator(36,46,24,5); s.Poly(Ink,5.5f,-2.4f,-5,-3.4f,-10,4,-15,18,-20.6f,34,-15.6f,32,-14,38.6f,-9.6f,33,-6.4f,39.6f,-2.6f,33.6f,1.6f,37,3,24,6,8);
    s.Poly(C(0x4a1420),4.4f,-1,-4.4f,-2,-8.8f,4.6f,-13.6f,18,-18,31.6f,-14.6f,30,-13,35.2f,-9.8f,30.6f,-6.4f,36,-2.8f,31,.6f,34,1.8f,23,4.6f,8); s.Poly(C(0x2c0c14),-2,0,-5,12,-9,30,-6.4f,35,-4.4f,32,-1,14); s.Poly(C(0x2c0c14),-7,6,-11,18,-15.6f,30,-13.4f,32,-9,18);
    for(int i=0;i<6;i++) s.D(C(0xb8b2a0),-5.5f+i*2,-1.6f+(i%2)*.7f,1.8f,1.6f); s.Save(dir+"/cape.png");
    s=new SkeletonGenerator(10,18,5,3); s.Limb(11.5f,1.8f); s.Save(dir+"/thigh.png");
    s=new SkeletonGenerator(14,20,5,3); s.F(Ink,.4f,-2,10.5f,2,10,7,12.4f,7.2f,14,-2.4f,14); s.Limb(11.5f,1.6f); s.F(Bone,.4f,-1.3f,11.4f,2,11.2f,6,12.8f,6.2f,13.3f,-1.5f,13.3f); s.Save(dir+"/shin.png");
    s=new SkeletonGenerator(10,16,5,3); s.Limb(9.5f,1.5f); s.Save(dir+"/arm.png");
    s=new SkeletonGenerator(12,18,6,3); s.Limb(9.5f,1.3f); s.D(Ink,0,10.4f,2.7f,2.6f); s.D(Bone,0,10.3f,1.8f,1.8f); for(int i=-1;i<=1;i++) s.L(Ink,.35f,i*.9f,9.6f,i*1f,11.6f); s.Save(dir+"/forearm.png");
    // торс: таз в (0,0), шея в (0,-22)
    s=new SkeletonGenerator(24,36,12,27);
    s.Poly(C(0x1a1416),-5,-1,5,-1,6.4f,4,5,8,3.4f,5,1.8f,8.6f,0,5.2f,-2.4f,8.2f,-3.6f,5,-6,7.4f); s.L(C(0x3a2224),1.1f,-4.6f,-.4f,4.6f,-.4f); // лохмотья
    s.L(Ink,4.2f,0,0,-1,-8,0,-22); for(int i=0;i<9;i++) s.D(i%2==0?Bone:Shade,-.5f+(float)Math.Sin(i*.35)*-.5f,-1.5f-i*2.4f,1.35f,1.05f);
    s.F(Ink,.5f,-5,-3,0,-1,5,-3,4,1.6f,0,2.4f,-4,1.6f); s.F(Bone,.5f,-3.9f,-2.3f,0,-.8f,3.9f,-2.3f,3,.7f,0,1.4f,-3,.7f); s.D(Ink,-1.8f,-.4f,.9f,.8f); s.D(Ink,1.8f,-.4f,.9f,.8f);
    for(int i=0;i<5;i++){ float y=-19+i*2.75f, w=5.2f+(float)Math.Sin((i+1)*.62)*2.2f; s.L(Ink,2.7f,-1,y,-w,y+1.2f,-w*.75f,y+3); s.L(Ink,2.7f,0,y,w,y+1.2f,w*.72f,y+3.2f); }
    for(int i=0;i<5;i++){ float y=-19+i*2.75f, w=5.2f+(float)Math.Sin((i+1)*.62)*2.2f; s.L(Shade,1.2f,-1,y,-w,y+1.2f,-w*.75f,y+3); s.L(i<2?Lite:Bone,1.3f,0,y,w,y+1.2f,w*.72f,y+3.2f); }
    s.L(Ink,3.4f,-5.5f,-19.4f,0,-20.8f,5.5f,-19.4f); s.L(Bone,1.7f,-5.5f,-19.4f,0,-20.8f,5.5f,-19.4f); s.Save(dir+"/torso.png");
    // череп: точка глаз в (0,0), смотрит вправо
    s=new SkeletonGenerator(26,26,15,13);
    s.F(Ink,.4f,-3.5f,4,3.6f,4.6f,4.4f,8,1.4f,9.6f,-3,8); s.F(Shade,.4f,-2.6f,5,3,5.4f,3.4f,7.4f,1.2f,8.5f,-2.2f,7.1f); // челюсть
    s.F(Ink,.55f,5.4f,-1,4.6f,-6.4f,0,-9.6f,-6.4f,-9.4f,-10.6f,-5,-10,1,-6,4.4f,-2,4.4f,0,5.8f,4.6f,5.4f,5.6f,2); s.F(Bone,.55f,4.4f,-1,3.6f,-5.6f,-.4f,-8.5f,-6,-8.3f,-9.5f,-4.6f,-9,.5f,-5.6f,3.3f,-1.6f,3.3f,.4f,4.7f,3.7f,4.4f,4.5f,1.8f);
    s.F(Lite,.5f,2,-5.4f,-2,-7.6f,-6,-7,-7.6f,-4.6f,-3,-5.2f); s.D(Shade,-6,-1,1.6f,2); s.L(Ink,.45f,-4.2f,-8.2f,-3.4f,-6,-4.6f,-4.6f,-3.9f,-3);
    s.D(Ink,-1.3f,0,2.3f,2.5f); s.D(Ink,2.9f,0,1.5f,2.2f); s.Poly(Ink,1.3f,3,2.5f,1.6f,3.1f,3.1f); for(int i=0;i<4;i++) s.L(Ink,.4f,-.2f+i*1.1f,3.9f,-.2f+i*1.1f,6.1f); s.Save(dir+"/skull.png");
    s=new SkeletonGenerator(26,26,15,13); s.Glow(0xff3a1e,120,-1.2f,0,6); s.Glow(0xff3a1e,120,3,0,5); s.D(C(0xff5a2a),-1.1f,.1f,1.15f,1.25f); s.D(C(0xff5a2a),2.9f,.1f,.85f,1.15f); s.D(C(0xffe6b0),-1,0,.5f,.55f); s.D(C(0xffe6b0),2.9f,0,.4f,.5f); s.Save(dir+"/eyes.png");
    s=new SkeletonGenerator(22,22,11,11); s.Glow(0x35ff8a,150,0,0,10.5f); s.Glow(0xd8ffe6,230,0,0,3.4f); s.Save(dir+"/soul.png");
    // меч: рукоять в (0,0), клинок вправо
    s=new SkeletonGenerator(42,14,7,7); s.Poly(Ink,2,-2.3f,28,-2,33.5f,.2f,27,2.2f,2,2.3f); s.Poly(C(0x8d9aa0),3,-1.4f,27.6f,-1.2f,31.4f,.2f,3,.2f); s.Poly(C(0x56636b),3,.2f,31.4f,.2f,26.6f,1.4f,3,1.4f); s.Poly(Ink,12,-2.6f,14,-.6f,15.4f,-2.4f); s.Poly(Ink,20,2.6f,21.2f,.9f,23,2.4f); s.D(C(0x6b3018,170),17,.4f,2.6f,.7f);
    s.L(Ink,3.2f,1.6f,-4.4f,1.6f,4.4f); s.L(C(0x6a5230),1.6f,1.6f,-4.2f,1.6f,4.2f); s.L(Ink,3,-4.6f,0,1,0); s.L(C(0x3a2416),1.6f,-4.4f,0,1,0); s.D(C(0x6a5230),-5,0,1.3f,1.3f); s.Save(dir+"/sword.png");
    s=new SkeletonGenerator(26,30,13,15); s.D(Ink,0,0,9.4f,12.6f); s.D(C(0x4a4640),0,0,8.4f,11.6f); s.D(C(0x2c1e16),0,0,7,10.2f); for(int i=-2;i<=2;i++) s.L(C(0x160e0a),.5f,i*2.7f,-9+Math.Abs(i)*1.4f,i*2.7f,9-Math.Abs(i)*1.4f);
    s.D(C(0x7c8f98),.4f,0,3.8f,4.6f); s.D(C(0x2c1e16),2.2f,-.8f,3.2f,4); s.L(Ink,.8f,-6,-6,-3,-3.4f,-4,-1,-1.4f,1.6f); foreach(var a in new[]{0,1,2,3,4,5}){ float x=(float)Math.Cos(a*1.047+.5)*7.7f,y=(float)Math.Sin(a*1.047+.5)*10.9f; s.D(C(0x8a8678),x,y,.6f,.6f);} s.Save(dir+"/shield.png");
  }
}