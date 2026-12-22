// Генератор фонового леса. Запуск: generate.ps1
// cnt — сколько деревьев в слое, ht — высота, wd — толщина, col — цвета слоёв от дальнего к ближнему.
// Другой лес: поменяйте число в new ForestGenerator(20+L*7).
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging;
public class ForestGenerator {
  const int W=1280,H=967,GROUND=905; Random r; Graphics g; Bitmap bmp;
  ForestGenerator(int seed){ r=new Random(seed); bmp=new Bitmap(W,H,PixelFormat.Format32bppArgb); g=Graphics.FromImage(bmp); g.SmoothingMode=SmoothingMode.AntiAlias; }
  double R(double a,double b){ return a+r.NextDouble()*(b-a); }
  static Color C(int rgb,int a){ return Color.FromArgb(a,(rgb>>16)&255,(rgb>>8)&255,rgb&255); }
  // всё рисуется трижды со сдвигом на ширину — слой бесшовно повторяется
  void Dot(Color c,double x,double y,double rx,double ry){ using(var br=new SolidBrush(c)) for(int k=-1;k<=1;k++) g.FillEllipse(br,(float)(x-rx+k*W),(float)(y-ry),(float)(2*rx),(float)(2*ry)); }
  void Seg(Color c,double x1,double y1,double x2,double y2,double w){ using(var p=new Pen(c,(float)w)){ p.StartCap=p.EndCap=LineCap.Round; for(int k=-1;k<=1;k++) g.DrawLine(p,(float)(x1+k*W),(float)y1,(float)(x2+k*W),(float)y2);} }
  void Glow(int rgb,int a,double x,double y,double rx,double ry){ for(int k=-1;k<=1;k++){ using(var gp=new GraphicsPath()){ gp.AddEllipse((float)(x-rx+k*W),(float)(y-ry),(float)(2*rx),(float)(2*ry)); using(var b=new PathGradientBrush(gp)){ b.CenterColor=C(rgb,a); b.SurroundColors=new[]{C(rgb,0)}; g.FillPath(b,gp);} } } }
  void VGrad(int c1,int a1,int c2,int a2,int y1,int y2){ using(var b=new LinearGradientBrush(new Rectangle(-20,y1-1,W+40,y2-y1+2),C(c1,a1),C(c2,a2),90f)) { g.SmoothingMode=SmoothingMode.None; g.FillRectangle(b,-20,y1,W+40,y2-y1); g.SmoothingMode=SmoothingMode.AntiAlias; } }
  void Leaves(Color c,double x,double y,double rad,int n,double size){ for(int i=0;i<n;i++){ double a=R(0,6.283),d=Math.Sqrt(r.NextDouble())*rad; double s=R(.5,1.3)*size; Dot(c,x+Math.Cos(a)*d*1.35,y+Math.Sin(a)*d*.75,s*1.3,s*.8);} }
  void Branch(Color c,double x,double y,double ang,double len,double w,int depth,double leaf,double straight=0){
    int n=(int)Math.Max(5,len/9); double step=len/n, bend=R(-.05,.05), w0=w;
    for(int i=0;i<n;i++){ if(i%5==0) bend=R(-.16,.16); if(i*step<straight) bend*=.15; ang+=bend; ang+=(-Math.PI/2-ang)*.02;
      double nx=x+Math.Cos(ang)*step, ny=y+Math.Sin(ang)*step; w=w0*(1-.62*i/(double)n); Seg(c,x,y,nx,ny,w); x=nx;y=ny;
      if(depth>0 && i*step>=straight && i>n*.35 && r.NextDouble()<.2){ double side=r.NextDouble()<.5?-1:1; Branch(c,x,y,ang+side*R(.5,1.15),len*R(.35,.6),w*.62,depth-1,leaf);} }
    if(depth>0){ Branch(c,x,y,ang-R(.3,.8),len*R(.45,.65),w*.8,depth-1,leaf); Branch(c,x,y,ang+R(.3,.8),len*R(.45,.65),w*.8,depth-1,leaf);} 
    else if(leaf>0) Leaves(c,x,y,leaf*R(9,17),(int)(leaf*9),leaf*1.15);
  }
  void Tree(Color c,double x,double h,double w,int depth,double leaf){
    double y=GROUND+10; // корни
    for(int i=0;i<7;i++){ double s=(i-3)/3.0, ex=x+s*w*R(1.3,1.9), top=y-w*(1.25-.55*Math.Abs(s)); using(var br=new SolidBrush(c)) for(int k=-1;k<=1;k++) using(var gp=new GraphicsPath()){
      float a=(float)(x+s*w*.22+k*W), e=(float)(ex+k*W); // корень: от ствола плавно вниз и в сторону
      gp.AddBezier(a-(float)(w*.16),(float)top,a-(float)(w*.1),(float)(y-w*.45),e-(float)(w*.12),(float)(y-w*.28),e-(float)(w*.1),(float)(y+4)); gp.AddLine(e-(float)(w*.1),(float)(y+4),e+(float)(w*.1),(float)(y+4));
      gp.AddBezier(e+(float)(w*.1),(float)(y+4),e+(float)(w*.12),(float)(y-w*.28),a+(float)(w*.1),(float)(y-w*.45),a+(float)(w*.16),(float)top); gp.CloseFigure(); g.FillPath(br,gp);} }
    Branch(c,x,y,-Math.PI/2+R(-.08,.08),h,w,depth,leaf,w*1.3); }
  void Bush(Color c,double x,double w,double h,double leaf){ for(int i=0;i<9;i++){ double t=i/8.0*2-1; double hh=h*Math.Sqrt(1-t*t*.8)*R(.75,1.05); Dot(c,x+t*w,GROUND-hh*.35,w*.34,hh*.65);} Leaves(c,x,GROUND-h*.55,h*.72,(int)(w*1.1),leaf); Dot(c,x,GROUND+8,w*1.2,h*.35); }
  void Ground(Color c,double amp,int baseY){ int N=W/8+10; var p=new PointF[N+2]; double a=R(0,6),b2=R(0,6); for(int i=0;i<N;i++){ double t=(i-5)*8/(double)W*Math.PI*2; p[i]=new PointF((i-5)*8,(float)(baseY+Math.Sin(t*2+a)*amp+Math.Sin(t*5+b2)*amp*.45)); } p[N]=new PointF(W+40,H+20); p[N+1]=new PointF(-40,H+20); using(var br=new SolidBrush(c)) g.FillPolygon(br,p); }
  void Grass(Color c,int n,double hmin,double hmax,int baseY){ for(int i=0;i<n;i++){ double x=R(0,W),h=R(hmin,hmax),l=R(-.35,.35); double px=x,py=baseY; for(int j=1;j<=4;j++){ double t=j/4.0,nx=x+l*h*t*t,ny=baseY-h*t; Seg(c,px,py,nx,ny,2.6*(1-t)+.6); px=nx;py=ny; } } }
  void Shroom(Color c,double x,double h){ Seg(c,x,GROUND+4,x+h*.06,GROUND-h,h*.13); using(var br=new SolidBrush(c)) for(int k=-1;k<=1;k++) g.FillPie(br,(float)(x-h*.42+k*W),(float)(GROUND-h*1.35),(float)(h*.96),(float)(h*.8),180,180); }
  void Save(string p){ g.Dispose(); bmp.Save(p,ImageFormat.Png); bmp.Dispose(); }
  public static void Run(string dir){
    ForestGenerator f; int fog=0x86a9b4;
    f=new ForestGenerator(1); f.VGrad(0x0f1c33,255,0x2f5068,255,0,480); f.VGrad(0x2f5068,255,0x9dc0c4,255,480,H);
    for(int i=0;i<150;i++){ double z=f.R(.4,1.3); f.Dot(C(0xdfeeff,(int)f.R(40,170)),f.R(0,W),f.R(240,560),z,z);} 
f.Save(dir+"/layer_00.png");
    f=new ForestGenerator(3);
    f.Glow(0xbfe6f5,150,900,375,330,330); f.Glow(0xe8fbff,190,900,375,110,110); f.Dot(C(0xeaf8fb,255),900,375,58,58); f.Dot(C(0xc3dde4,120),882,360,13,11); f.Dot(C(0xc3dde4,110),918,391,18,14); f.Dot(C(0xc3dde4,100),910,350,8,7); f.Save(dir+"/moon.png");
    f=new ForestGenerator(2); f.Ground(C(0x7ba0ac,255),34,735); for(int i=0;i<60;i++) f.Leaves(C(0x7ba0ac,255),f.R(0,W),f.R(700,745),26,34,5); f.VGrad(fog,0,fog,150,740,H); f.Save(dir+"/layer_01.png");
    int[] cnt={10,8,0,5,4,0,3,2}; int[] col={0x66899a,0x50717f+0x000006,0,0x3a5869,0x2a4456,0,0x1c3241,0x101f2b}; double[] ht={120,145,0,165,185,0,205,225}; double[] wd={9,13,0,20,28,0,38,52};
    for(int L=0;L<8;L++){ f=new ForestGenerator(20+L*7); Color c=C(col[L],255);
      if(L==2||L==5){ // слои света: лучи луны и туман — гаснут днём вместе с bg_lights
        for(int i=0;i<5;i++){ double x=f.R(0,W),w=f.R(30,80); for(int k=-1;k<=1;k++) using(var b=new LinearGradientBrush(new Rectangle(0,190,W,760),C(0xcdf2ff,L==2?58:34),C(0xcdf2ff,0),90f)) f.g.FillPolygon(b,new[]{new PointF((float)(x+k*W),195),new PointF((float)(x+w+k*W),195),new PointF((float)(x-190+w*1.9+k*W),945),new PointF((float)(x-250+k*W),945)}); }
        for(int i=0;i<(L==5?34:14);i++){ double x=f.R(0,W),y=f.R(560,890); f.Glow(L==5?0xb8ff9a:0xc8f4ff,110,x,y,11,11); f.Dot(C(0xf2ffe0,230),x,y,1.7,1.7);} 
      } else { for(int i=0;i<cnt[L];i++) f.Tree(c,(i+f.R(.15,.85))*W/cnt[L],ht[L]*f.R(.85,1.15),wd[L]*f.R(.8,1.2),L<2?3:3,L<2?1.5:(L<5?2.0:2.4));
        int bushes=L<2?7:(L<5?6:5); for(int i=0;i<bushes;i++) f.Bush(c,f.R(0,W),f.R(40,85)*(1+L*.06),f.R(38,70)*(1+L*.09),3+L*.25);
        if(L>=3) for(int i=0;i<4;i++) f.Shroom(c,f.R(0,W),f.R(22,48)); f.Ground(c,7,GROUND-10); f.VGrad(fog,0,fog,L<2?120:(L<5?75:24),700,H); }
      f.Save(dir+"/layer_0"+(L+2)+".png"); }
    f=new ForestGenerator(90); Color n=C(0x0a151d,255); f.Ground(n,6,GROUND-2); f.Grass(n,420,8,30,GROUND+4); for(int i=0;i<4;i++) f.Bush(n,f.R(0,W),f.R(40,70),f.R(26,46),3.6); f.Shroom(n,300,30); f.Shroom(n,322,20); f.Save(dir+"/layer_10.png");
    f=new ForestGenerator(101); Color back=C(0x2c5a3c,255), mid=C(0x1b3d2b,255), front=C(0x0c1d17,255);
    for(int i=0;i<46;i++){ double x=f.R(0,W),w=f.R(14,34); for(int j=0;j<9;j++){ double gx=x+f.R(-w,w),gh=f.R(10,25),l=f.R(-.4,.4); f.Seg(i%2==0?back:mid,gx,GROUND+8,gx+l*gh*.4,GROUND+8-gh*.6,2.6); f.Seg(i%2==0?back:mid,gx+l*gh*.4,GROUND+8-gh*.6,gx+l*gh,GROUND+8-gh,1.3);} }
    f.Grass(back,520,6,17,GROUND+8); f.Grass(mid,620,5,14,GROUND+10);
    for(int i=0;i<26;i++) f.Dot(mid,f.R(0,W),GROUND+13,f.R(18,46),f.R(5,10)); // кочки
    f.Ground(mid,2.5,GROUND+9); f.Grass(front,700,6,15,GROUND+21); f.Ground(front,3.5,GROUND+17);
    for(int i=0;i<60;i++) f.Dot(C(0x1a3328,200),f.R(0,W),f.R(GROUND+28,H-4),f.R(2,7),f.R(1.2,3)); // камешки
    // ветки сверху игра больше не показывает: вместо них облака из clouds_generator.py
    n=C(0x04080c,255);
    for(int i=0;i<7;i++){ double x=(i+f.R(.1,.9))*W/7; f.Branch(n,x,236,f.R(.9,2.2),f.R(45,90),f.R(7,12),2,2.0);} f.Save(dir+"/layer_11.png");
  }
}