# Английская вывеска: берёт готовые картинки лавки, стирает с доски «ЛАВКА» и пишет SHOP.
# Запуск после shop_levels.py:  .\sign_en.ps1
# Размеры и цвета — оттуда же, из front() и light(). Другой язык: -Word 'LADEN' -Suffix 'de'
param([string]$Word = 'SHOP', [string]$Suffix = 'en')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Drawing.Text; using System.Runtime.InteropServices;
public static class SignArt {
	const string OLD = "\u041B\u0410\u0412\u041A\u0410";
	static readonly float[] SIZE = {27,28,30,31,32,33}, EAVE = {-206,-210,-224,-232,-238,-240};
	static readonly int[] INKED = {0xb5a486,0xc9b48a,0xd8a860,0xe8b060,0xf0b85a,0xffd070}, LIT = {0,0,0,0xf0b868,0xffc670,0xffdc8a};
	static Color Rgb(int c) { return Color.FromArgb(255, (c>>16)&255, (c>>8)&255, c&255); }

	static GraphicsPath Letters(FontFamily font, string word, float size) {
		var path = new GraphicsPath(FillMode.Winding);
		path.AddString(word, font, 0, size, new PointF(0, 0), StringFormat.GenericTypographic);
		float ascent = size * font.GetCellAscent(FontStyle.Regular) / font.GetEmHeight(FontStyle.Regular);
		var box = path.GetBounds();
		var move = new Matrix(); move.Translate(-box.X - box.Width / 2, 11 - ascent); path.Transform(move);
		return path;
	}
	static Matrix Place(int n) {   // от доски к точкам картинки
		var m = new Matrix(); m.Scale(2, 2); m.Translate(300, 530); m.Translate(0, EAVE[n] - (n == 0 ? 10 : 12));
		if (n == 0) { m.Translate(12, 4); m.Rotate(-7); }
		if (n == 1) m.Rotate(1.5f);
		return m;
	}
	static byte[] Read(Bitmap b, out int stride) {
		var d = b.LockBits(new Rectangle(0,0,b.Width,b.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
		var p = new byte[d.Stride*b.Height]; Marshal.Copy(d.Scan0, p, 0, p.Length); stride = d.Stride; b.UnlockBits(d); return p;
	}
	static void Write(Bitmap b, byte[] p) {
		var d = b.LockBits(new Rectangle(0,0,b.Width,b.Height), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
		Marshal.Copy(p, 0, d.Scan0, p.Length); b.UnlockBits(d);
	}
	public static void Make(string source, string target, string fontFile, string word, int n, bool light) {
		var fonts = new PrivateFontCollection(); fonts.AddFontFile(fontFile); var font = fonts.Families[0];
		Bitmap art; using (var file = new Bitmap(source)) art = new Bitmap(file).Clone(new Rectangle(0,0,file.Width,file.Height), PixelFormat.Format32bppArgb);
		var place = Place(n); var old = Letters(font, OLD, SIZE[n]);
		// Где были старые буквы, с запасом на обводку
		var mask = new Bitmap(art.Width, art.Height, PixelFormat.Format32bppArgb);
		using (var g = Graphics.FromImage(mask)) { g.Transform = place; g.FillPath(Brushes.White, old); using (var pen = new Pen(Color.White, light ? 6f : 7f)) { pen.LineJoin = LineJoin.Round; g.DrawPath(pen, old); } }
		int stride; var p = Read(art, out stride); int ms; var m = Read(mask, out ms); int w = art.Width, h = art.Height;
		if (light) {   // свечение гладкое: затягиваем дыру соседями
			var spots = new System.Collections.Generic.List<int>();
			for (int y=1;y<h-1;y++) for (int x=1;x<w-1;x++) if (m[y*ms+x*4+3] > 0) spots.Add(y*stride+x*4);
			var v = new float[p.Length]; for (int i=0;i<p.Length;i+=4) { float a=p[i+3]; v[i+3]=a; for (int c=0;c<3;c++) v[i+c]=p[i+c]*a/255f; }
			foreach (int i in spots) for (int c=0;c<4;c++) v[i+c]=0;
			for (int k=0;k<4000;k++) foreach (int i in spots) for (int c=0;c<4;c++) v[i+c]=(v[i+c-4]+v[i+c+4]+v[i+c-stride]+v[i+c+stride])/4f;
			foreach (int i in spots) { float a=v[i+3]; p[i+3]=(byte)Math.Round(a); for (int c=0;c<3;c++) p[i+c]=(byte)Math.Min(255, a<0.5f?0:v[i+c]*255f/a); }
		} else {       // дерево: тянем волокна вдоль доски от чистых краёв
			var box = old.GetBounds(); float half = box.Width/2 + 6; var back = place.Clone(); back.Invert(); var copy = (byte[])p.Clone();
			for (int y=0;y<h;y++) for (int x=0;x<w;x++) {
				if (m[y*ms+x*4+3] == 0) continue;
				var at = new[]{ new PointF(x,y) }; back.TransformPoints(at); float t = (at[0].X+half)/(2*half);
				var ends = new[]{ new PointF(-half,at[0].Y), new PointF(half,at[0].Y) }; place.TransformPoints(ends);
				int l = (int)Math.Round(ends[0].Y)*stride+(int)Math.Round(ends[0].X)*4, r = (int)Math.Round(ends[1].Y)*stride+(int)Math.Round(ends[1].X)*4;
				for (int c=0;c<4;c++) p[y*stride+x*4+c] = (byte)(copy[l+c]*(1-t)+copy[r+c]*t);
			}
		}
		Write(art, p);
		using (var g = Graphics.FromImage(art)) {
			g.SmoothingMode = SmoothingMode.AntiAlias; g.PixelOffsetMode = PixelOffsetMode.HighQuality; g.Transform = place; var fresh = Letters(font, word, SIZE[n]);
			if (!light) using (var pen = new Pen(Rgb(0x0e0806), 4f)) { pen.LineJoin = LineJoin.Round; g.DrawPath(pen, fresh); }
			using (var brush = new SolidBrush(Rgb(light ? LIT[n] : INKED[n]))) g.FillPath(brush, fresh);
		}
		art.Save(target, ImageFormat.Png); art.Dispose(); mask.Dispose();
	}
}
'@
$art = "$root\Assets\World\Shop"; $font = "$root\UI\Wood\fonts\RuslanDisplay-Regular.ttf"
foreach ($n in 0..5) {
	[SignArt]::Make("$art\shop${n}_front.png", "$art\shop${n}_front_$Suffix.png", $font, $Word, $n, $false)
	if ($n -ge 3) { [SignArt]::Make("$art\shop${n}_light.png", "$art\shop${n}_light_$Suffix.png", $font, $Word, $n, $true) }
}
