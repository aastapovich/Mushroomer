// Монета (8 кадров 64x64), кристалл (8 кадров 96x136), сердечки героя, лавки и HUD
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging;
public class CollectGenerator {
  static readonly Color Ink=Color.FromArgb(255,9,12,14);
  static Color C(int rgb,int a=255){ return Color.FromArgb(a,(rgb>>16)&255,(rgb>>8)&255,rgb&255); }
  static Color Mix(int a,int b,float k){ k=Math.Max(0,Math.Min(1,k)); Color x=C(a),y=C(b); return Color.FromArgb(255,(int)(x.R+(y.R-x.R)*k),(int)(x.G+(y.G-x.G)*k),(int)(x.B+(y.B-x.B)*k)); }
  static void Oval(Graphics g,Color c,float x,float y,float rx,float ry){ using(var b=new SolidBrush(c)) g.FillEllipse(b,x-rx,y-ry,2*rx,2*ry); }
  static void Glow(Graphics g,int rgb,int a,float x,float y,float rx,float ry){ using(var gp=new GraphicsPath()){ gp.AddEllipse(x-rx,y-ry,2*rx,2*ry); using(var b=new PathGradientBrush(gp)){ b.CenterColor=C(rgb,a); b.SurroundColors=new[]{C(rgb,0)}; g.FillPath(b,gp);} } }
  static Graphics On(Bitmap b){ var g=Graphics.FromImage(b); g.SmoothingMode=SmoothingMode.AntiAlias; g.PixelOffsetMode=PixelOffsetMode.HighQuality; return g; }
  static void Star(Graphics g,float x,float y,float r){ if(r<=0) return; float q=r*.16f; using(var b=new SolidBrush(C(0xffffff,240))) g.FillPolygon(b,new[]{new PointF(x,y-r),new PointF(x+q,y-q),new PointF(x+r,y),new PointF(x+q,y+q),new PointF(x,y+r),new PointF(x-q,y+q),new PointF(x-r,y),new PointF(x-q,y-q)}); }

  static void Coin(Graphics g,int i){
    double a=i*Math.PI/8; float w=Math.Max((float)Math.Abs(Math.Cos(a)),.04f), side=(float)Math.Sin(a)*4.5f; if(Math.Cos(a)<0) side=-side;
    const float R=22;
    Glow(g,0xffb830,110,0,0,31,31);
    Oval(g,Ink,-side,0,R*w+3,R+3); Oval(g,Ink,side,0,R*w+3,R+3); g.FillRectangle(new SolidBrush(Ink),-Math.Abs(side),-R-3,2*Math.Abs(side),2*R+6);
    g.FillRectangle(new SolidBrush(C(0x9a5e14)),-Math.Abs(side),-R,2*Math.Abs(side),2*R); Oval(g,C(0x9a5e14),-side,0,R*w,R);
    Oval(g,C(0xf2b632),side,0,R*w,R); Oval(g,C(0xb9761c),side,0,(R-4)*w,R-4); Oval(g,C(0xe0a028),side+.8f*w,1,(R-5)*w,R-5);
    if(w>.2f){ var st=g.Save(); g.TranslateTransform(side,1); g.ScaleTransform(w,1);   // гриб на монете
      using(var dark=new SolidBrush(C(0x7a4510))) using(var lite=new SolidBrush(C(0xffe08a))){
        g.FillClosedCurve(dark,new[]{new PointF(-5,0),new PointF(5,0),new PointF(6,12),new PointF(-6,12)},FillMode.Winding,.3f); g.FillClosedCurve(dark,new[]{new PointF(-13,2),new PointF(-9,-9),new PointF(0,-13.5f),new PointF(9,-9),new PointF(13,2),new PointF(0,4)},FillMode.Winding,.45f);
        g.FillClosedCurve(lite,new[]{new PointF(-3,2),new PointF(3,2),new PointF(3.8f,10),new PointF(-3.8f,10)},FillMode.Winding,.3f); g.FillClosedCurve(lite,new[]{new PointF(-10.5f,.4f),new PointF(-7.4f,-7.4f),new PointF(0,-11.2f),new PointF(7.4f,-7.4f),new PointF(10.5f,.4f),new PointF(0,2)},FillMode.Winding,.45f); }
      Oval(g,C(0xb9761c),-4.5f,-4,2,1.8f); Oval(g,C(0xb9761c),2,-7,2.1f,1.7f); Oval(g,C(0xb9761c),6,-2.4f,1.5f,1.3f); g.Restore(st); }
    using(var p=new Pen(C(0xfff2c0,220),2)){ p.StartCap=p.EndCap=LineCap.Round; if(w>.3f) g.DrawArc(p,side-(R-2)*w,-R+2,2*(R-2)*w,2*R-4,200,60); }
    Star(g,side-R*w*.62f,-R*.62f,i==0?9:i==1||i==7?6:0);
  }

  static void Gem(Graphics g,int i){
    double turn=i*Math.PI/3/8;   // шестигранник: через 60 градусов картинка повторяется
    var top=new PointF(0,-56); var low=new PointF(0,56); var a=new PointF[6]; var b=new PointF[6]; var z=new double[6];
    for(int k=0;k<6;k++){ double f=turn+k*Math.PI/3; float x=(float)Math.Cos(f)*33; z[k]=Math.Sin(f); a[k]=new PointF(x,-22+(float)z[k]*6); b[k]=new PointF(x,12+(float)z[k]*6); }
    Glow(g,0x38b8ff,120,0,0,47,66);
    using(var pen=new Pen(Ink,7)){ pen.LineJoin=LineJoin.Round; for(int k=0;k<6;k++){ int n=(k+1)%6; g.DrawPolygon(pen,new[]{top,a[k],b[k],low,b[n],a[n]}); } }
    using(var edge=new Pen(C(0x0c3a6a),1.4f)){ edge.LineJoin=LineJoin.Round;
      for(int k=0;k<6;k++){ int n=(k+1)%6; double f=turn+(k+.5)*Math.PI/3, nz=Math.Sin(f), nx=Math.Cos(f); if(nz<-0.01) continue;
        float shade=(float)(.42*nz-.45*nx);
        using(var u=new SolidBrush(Mix(0x1f7fd0,0xd8f8ff,shade+.45f))) g.FillPolygon(u,new[]{top,a[k],a[n]});
        using(var m=new SolidBrush(Mix(0x14539c,0x7fd8ff,shade+.3f))) g.FillPolygon(m,new[]{a[k],a[n],b[n],b[k]});
        using(var d=new SolidBrush(Mix(0x0d356f,0x3f9fe8,shade+.2f))) g.FillPolygon(d,new[]{low,b[k],b[n]});
        g.DrawPolygon(edge,new[]{top,a[k],a[n]}); g.DrawPolygon(edge,new[]{a[k],a[n],b[n],b[k]}); g.DrawPolygon(edge,new[]{low,b[k],b[n]}); } }
    Glow(g,0xe8fcff,150,-4,-8,17,24); Star(g,-13,-30,i==2?15:i==1||i==3?9:0); Star(g,14,18,i==6?10:i==5||i==7?6:0);
  }

  // сердечко шириной 2*w вокруг (0,0)
  static GraphicsPath HeartPath(float w){ var p=new GraphicsPath(); float h=w*.9f; p.AddBezier(0,h,-w*.35f,h*.62f,-w,h*.2f,-w,-h*.34f); p.AddBezier(-w,-h*.34f,-w,-h*1.02f,-w*.22f,-h*1.12f,0,-h*.5f); p.AddBezier(0,-h*.5f,w*.22f,-h*1.12f,w,-h*1.02f,w,-h*.34f); p.AddBezier(w,-h*.34f,w,h*.2f,w*.35f,h*.62f,0,h); p.CloseFigure(); return p; }
  static void Heart(Graphics g,int dark,int mid,int lite,int halo,bool house){
    Glow(g,halo,130,0,0,56,52);
    using(var p=HeartPath(39)) using(var pen=new Pen(Ink,8)){ pen.LineJoin=LineJoin.Round; g.DrawPath(pen,p); using(var b=new LinearGradientBrush(new PointF(0,-38),new PointF(0,38),C(mid),C(dark))) g.FillPath(b,p);
      g.SetClip(p); Glow(g,lite,230,-12,-16,30,26); using(var b=new SolidBrush(C(0xffffff,200))) { var st=g.Save(); g.TranslateTransform(-21,-19); g.RotateTransform(-35); g.FillEllipse(b,-8,-3.6f,16,7.2f); g.Restore(st); } Oval(g,C(0xffffff,170),-30,-5,2.6f,3.2f); g.ResetClip(); }
    if(house){ using(var k=new SolidBrush(Ink)) using(var w=new SolidBrush(C(0xfff4c8))){ g.FillPolygon(k,new[]{new PointF(0,-21),new PointF(23,1),new PointF(16,3),new PointF(16,20),new PointF(-16,20),new PointF(-16,3),new PointF(-23,1)}); g.FillPolygon(w,new[]{new PointF(0,-16.5f),new PointF(16.5f,-.6f),new PointF(-16.5f,-.6f)}); g.FillRectangle(w,-12.5f,1.6f,25,15); g.FillRectangle(k,-4,5,8,12); } }
    else Star(g,22,-22,9);
  }
  static void One(string path,int w,int h,Action<Graphics> draw){ using(var b=new Bitmap(w,h,PixelFormat.Format32bppArgb)){ using(var g=On(b)){ g.TranslateTransform(w/2f,h/2f); draw(g);} b.Save(path,ImageFormat.Png);} }
  static void Strip(string path,int w,int h,int n,Action<Graphics,int> draw){ using(var b=new Bitmap(w*n,h,PixelFormat.Format32bppArgb)){ using(var g=On(b)) for(int i=0;i<n;i++){ g.ResetTransform(); g.SetClip(new Rectangle(w*i,0,w,h)); g.TranslateTransform(w*i+w/2f,h/2f); draw(g,i);} b.Save(path,ImageFormat.Png);} }
  public static void Run(string dir){
    Strip(dir+"/coin.png",64,64,8,Coin); Strip(dir+"/crystal.png",96,136,8,Gem);
    One(dir+"/heart_hero.png",112,104,g=>Heart(g,0x8e0a2a,0xe8203c,0xff8a7a,0xff3048,false));
    One(dir+"/heart_shop.png",112,104,g=>Heart(g,0xa85e0c,0xf0a820,0xffe490,0xffb830,true));
    // для HUD: серая заготовка, цвет и уровень даёт heart_fill.gdshader; чёрное — обводка
    One(dir+"/heart_hud.png",104,92,g=>{ using(var p=HeartPath(43)) using(var pen=new Pen(Color.Black,9)) using(var b=new LinearGradientBrush(new PointF(0,-44),new PointF(0,44),C(0xe0e0e0),C(0xb0b0b0))){ pen.LineJoin=LineJoin.Round; g.DrawPath(pen,p); g.FillPath(b,p); g.SetClip(p); Glow(g,0xffffff,200,-18,-18,22,18); } });
  }
}
