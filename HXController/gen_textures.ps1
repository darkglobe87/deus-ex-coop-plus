param(
    [string]$AssetsDir = "",
    [string]$OutDir = ""
)
$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $AssetsDir) { $AssetsDir = Join-Path $scriptDir "assets" }
if (-not $OutDir)    { $OutDir    = Join-Path $scriptDir "Textures" }
New-Item -ItemType Directory -Force $OutDir | Out-Null

$cs = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class PcxGen
{
    private static void WritePcx8(string path, int w, int h, byte[] indices, byte[] palette768)
    {
        using (var ms = new MemoryStream(128 + w * h + 769))
        {
            byte[] hdr = new byte[128];
            hdr[0] = 10; // ZSoft PCX
            hdr[1] = 5;  // v3.0 (256-color palette)
            hdr[2] = 1;  // RLE
            hdr[3] = 8;  // 8 bpp
            hdr[8] = (byte)((w - 1) & 0xFF);
            hdr[9] = (byte)(((w - 1) >> 8) & 0xFF);
            hdr[10] = (byte)((h - 1) & 0xFF);
            hdr[11] = (byte)(((h - 1) >> 8) & 0xFF);
            hdr[12] = 72; hdr[14] = 72;
            hdr[65] = 1; // 1 plane
            int bpl = (w + 1) & ~1;
            hdr[66] = (byte)(bpl & 0xFF);
            hdr[67] = (byte)((bpl >> 8) & 0xFF);
            hdr[68] = 1; // color/BW palette
            ms.Write(hdr, 0, 128);

            for (int y = 0; y < h; y++)
            {
                int rowOff = y * w;
                int x = 0;
                while (x < bpl)
                {
                    byte val = (x < w) ? indices[rowOff + x] : (byte)0;
                    int run = 1;
                    while (x + run < bpl && run < 63)
                    {
                        byte next = (x + run < w) ? indices[rowOff + x + run] : (byte)0;
                        if (next != val) break;
                        run++;
                    }
                    if (run > 1 || val >= 0xC0)
                    {
                        ms.WriteByte((byte)(0xC0 | run));
                        ms.WriteByte(val);
                    }
                    else
                    {
                        ms.WriteByte(val);
                    }
                    x += run;
                }
            }
            ms.WriteByte(0x0C);
            ms.Write(palette768, 0, 768);
            File.WriteAllBytes(path, ms.ToArray());
        }
    }

    private static byte[] GreyPalette()
    {
        byte[] pal = new byte[768];
        for (int i = 0; i < 256; i++)
        {
            pal[i * 3] = (byte)i;
            pal[i * 3 + 1] = (byte)i;
            pal[i * 3 + 2] = (byte)i;
        }
        return pal;
    }

    private static double Smoothstep(double e0, double e1, double x)
    {
        double t = (x - e0) / (e1 - e0);
        if (t < 0.0) t = 0.0;
        if (t > 1.0) t = 1.0;
        return t * t * (3.0 - 2.0 * t);
    }

    public static void GenerateVeil(string outDir)
    {
        byte[] px = new byte[64];
        for (int i = 0; i < 64; i++) px[i] = 32;
        WritePcx8(Path.Combine(outDir, "Veil.pcx"), 8, 8, px, GreyPalette());
    }

    public static void GenerateWheel(string outDir)
    {
        const int n = 1024;
        const int slots = 10;
        const double lumFill = 50.0, lumFrame = 75.0, veilLum = 32.0;
        const double bandIn = 0.44, bandOut = 0.90, cellGap = 0.035, frameW = 0.011;
        const double roW = 0.28, roH = 0.12;
        const double wedgeSoft = 0.02, wedgeFalloff = 0.45;
        double r = n / 2.0;
        double c = (n - 1) / 2.0;
        double aa = 1.0 / r;
        double halfSeg = 180.0 / slots;

        byte[] plateIdx = new byte[n * n];
        byte[] veilIdx = new byte[n * n];
        byte[][] wedgeIdx = new byte[slots][];
        for (int s = 0; s < slots; s++) wedgeIdx[s] = new byte[n * n];

        // Masked black-key palette for WheelPlate: index 0 = (0,0,0), index 1..255 = grey 1..255
        byte[] platePal = GreyPalette();
        byte[] greyPal = GreyPalette();

        for (int y = 0; y < n; y++)
        {
            double dy = y - c;
            double roDy = Math.Abs(dy) / r;
            int row = y * n;
            for (int x = 0; x < n; x++)
            {
                double dx = x - c;
                double rad = Math.Sqrt(dx * dx + dy * dy) / r;
                double ang = Math.Atan2(dx, -dy) * (180.0 / Math.PI);
                if (ang < 0.0) ang += 360.0;

                double delta = (ang - halfSeg) % (2.0 * halfSeg);
                if (delta < 0.0) delta += 2.0 * halfSeg;
                double bdist = Math.Min(delta, 2.0 * halfSeg - delta);
                double dSide = rad * Math.Sin(bdist * (Math.PI / 180.0)) - cellGap * 0.5;
                double dRad = Math.Min(rad - bandIn, bandOut - rad);
                double cellIn = Math.Min(dSide, dRad);

                double roIn = Math.Min(roW - Math.Abs(dx) / r, roH - roDy);

                double cellCov = Smoothstep(-aa, aa, cellIn);
                double cellT = Smoothstep(frameW - aa, frameW + aa, cellIn);
                double cellVal = lumFrame * (1.0 - cellT) + lumFill * cellT;

                double roCov = Smoothstep(-aa, aa, roIn);
                double roT = Smoothstep(frameW - aa, frameW + aa, roIn);
                double roVal = lumFrame * (1.0 - roT) + lumFill * roT;

                double val = (cellCov >= roCov) ? cellVal : roVal;
                double cov = Math.Max(cellCov, roCov);

                int idx = row + x;
                if (cov * 255.0 >= 128.0)
                {
                    int g = (int)Math.Round(val);
                    if (g < 1) g = 1;
                    if (g > 255) g = 255;
                    plateIdx[idx] = (byte)g;
                }
                else
                {
                    plateIdx[idx] = 0; // black key
                }

                double v = 128.0 - (128.0 - veilLum) * cov;
                veilIdx[idx] = (byte)Math.Max(0, Math.Min(255, (int)Math.Round(v)));

                // Wedge glow for the single slot containing this angle
                if (cellIn > 0.0)
                {
                    int slot = (int)Math.Floor(((ang + halfSeg) % 360.0) / (2.0 * halfSeg));
                    if (slot >= 0 && slot < slots)
                    {
                        double wCov = Smoothstep(0.0, wedgeSoft, cellIn);
                        double t = (rad - bandIn) / (bandOut - bandIn);
                        if (t < 0.0) t = 0.0;
                        if (t > 1.0) t = 1.0;
                        double glow = (1.0 - wedgeFalloff) + wedgeFalloff * t;
                        int wg = (int)Math.Round(wCov * glow * 255.0);
                        wedgeIdx[slot][idx] = (byte)Math.Max(0, Math.Min(255, wg));
                    }
                }
            }
        }

        WritePcx8(Path.Combine(outDir, "WheelPlate.pcx"), n, n, plateIdx, platePal);
        WritePcx8(Path.Combine(outDir, "WheelVeil.pcx"), n, n, veilIdx, greyPal);
        for (int s = 0; s < slots; s++)
            WritePcx8(Path.Combine(outDir, "wedge" + s + ".pcx"), n, n, wedgeIdx[s], greyPal);
    }

    private static void GenerateMenuBgSet(string outDir, string prefix, int clientW, int clientH, int helpY, int rowY0, int[] rowCounts, bool singleSet)
    {
        int[] haloBoost = { 0, 48, 38, 30, 22, 16, 11, 7, 4, 2 };
        int cols = (clientW + 255) / 256;
        int rows = (clientH + 255) / 256;
        int W = cols * 256, H = rows * 256;
        byte[] greyPal = GreyPalette();

        foreach (int numRows in rowCounts)
        {
            byte[] img = new byte[W * H];
            bool[] isInterior = new bool[W * H];
            bool[] isBlack = new bool[W * H];
            for (int y = 0; y < H; y++)
            {
                byte c = (byte)((y % 2 == 0) ? 37 : 33);
                for (int x = 0; x < W; x++) img[y * W + x] = c;
            }
            for (int x = 0; x < clientW; x++)
            {
                img[x] = 0; isBlack[x] = true;
                img[(clientH - 1) * W + x] = 0; isBlack[(clientH - 1) * W + x] = true;
            }
            for (int y = 0; y < clientH; y++)
            {
                img[y * W] = 0; isBlack[y * W] = true;
                img[y * W + clientW - 1] = 0; isBlack[y * W + clientW - 1] = true;
            }

            var seeds = new Queue<int>();
            int[] dist = new int[W * H];

            Action<int, int, int, int, int, int> stamp = (x0, y0, w, h, ntl, nbr) =>
            {
                int x1 = x0 + w, y1 = y0 + h;
                var cur = new List<int>();
                for (int y = y0; y < y1; y++)
                {
                    int lx = (y - y0 < ntl) ? x0 + (ntl - (y - y0)) : x0;
                    int rx = (y1 - 1 - y < nbr) ? x1 - (nbr - (y1 - 1 - y)) : x1;
                    byte c = (byte)((y % 2 == 0) ? 22 : 18);
                    for (int x = lx; x < rx; x++)
                    {
                        int p = y * W + x;
                        isInterior[p] = true;
                        img[p] = c;
                        cur.Add(p);
                    }
                }
                var rim = new List<int>();
                int[] dx4 = { 1, -1, 0, 0 }, dy4 = { 0, 0, 1, -1 };
                foreach (int p in cur)
                {
                    int x = p % W, y = p / W;
                    for (int k = 0; k < 4; k++)
                    {
                        int nx = x + dx4[k], ny = y + dy4[k];
                        if (nx >= 0 && nx < W && ny >= 0 && ny < H)
                        {
                            int np = ny * W + nx;
                            if (!isInterior[np] && !isBlack[np])
                            {
                                isBlack[np] = true;
                                img[np] = 0;
                                rim.Add(np);
                            }
                        }
                    }
                }
                foreach (int p in rim)
                {
                    int x = p % W, y = p / W;
                    for (int k = 0; k < 4; k++)
                    {
                        int nx = x + dx4[k], ny = y + dy4[k];
                        if (nx >= 0 && nx < W && ny >= 0 && ny < H)
                        {
                            int np = ny * W + nx;
                            if (!isInterior[np] && !isBlack[np] && dist[np] == 0)
                            {
                                dist[np] = 1;
                                seeds.Enqueue(np);
                            }
                        }
                    }
                }
            };

            for (int r = 0; r < numRows; r++)
            {
                int y = rowY0 + r * 36;
                stamp(7, y, 243, 19, 3, 6);
                stamp(277, y, 77, 19, 3, 6);
            }
            stamp(7, helpY, clientW - 21, 27, 3, 6);

            int[] dx = { 1, -1, 0, 0 }, dy = { 0, 0, 1, -1 };
            while (seeds.Count > 0)
            {
                int p = seeds.Dequeue();
                int d = dist[p];
                if (d >= haloBoost.Length) continue;
                int x = p % W, y = p / W;
                if (!isBlack[p] && !isInterior[p])
                {
                    int b = (y % 2 == 0) ? 37 : 33;
                    int v = Math.Min(255, b + haloBoost[d]);
                    img[p] = (byte)v;
                }
                if (d == haloBoost.Length - 1) continue;
                for (int k = 0; k < 4; k++)
                {
                    int nx = x + dx[k], ny = y + dy[k];
                    if (nx >= 0 && nx < W && ny >= 0 && ny < H)
                    {
                        int np = ny * W + nx;
                        if (!isInterior[np] && !isBlack[np] && dist[np] == 0)
                        {
                            dist[np] = d + 1;
                            seeds.Enqueue(np);
                        }
                    }
                }
            }

            int idx = 1;
            for (int tr = 0; tr < rows; tr++)
            {
                for (int tc = 0; tc < cols; tc++)
                {
                    byte[] tile = new byte[256 * 256];
                    for (int ty = 0; ty < 256; ty++)
                        Array.Copy(img, (tr * 256 + ty) * W + tc * 256, tile, ty * 256, 256);
                    string name = singleSet ? (prefix + "_" + idx + ".pcx") : (prefix + "_" + numRows + "_" + idx + ".pcx");
                    WritePcx8(Path.Combine(outDir, name), 256, 256, tile, greyPal);
                    idx++;
                }
            }
        }
    }

    public static void GenerateMenuBgs(string outDir)
    {
        GenerateMenuBgSet(outDir, "MenuControllerBackground", 720, 480, 440, 20, new int[] { 6, 7, 8, 9, 10, 12 }, false);
        GenerateMenuBgSet(outDir, "MenuAutoSaveBackground", 400, 200, 160, 27, new int[] { 3 }, true);
    }

    public static void ConvertButtonPngs(string pngDir, string outDir)
    {
        // 6x6x6 RGB cube (indices 1..216) + 39-step greyscale ramp (217..255), index 0 = magenta key (255,0,255)
        byte[] pal = new byte[768];
        pal[0] = 255; pal[1] = 0; pal[2] = 255;
        int pi = 1;
        for (int r = 0; r < 6; r++)
            for (int g = 0; g < 6; g++)
                for (int b = 0; b < 6; b++)
                {
                    pal[pi * 3] = (byte)(r * 51);
                    pal[pi * 3 + 1] = (byte)(g * 51);
                    pal[pi * 3 + 2] = (byte)(b * 51);
                    pi++;
                }
        for (int i = 0; i < 39; i++)
        {
            byte v = (byte)Math.Round(i * 255.0 / 38.0);
            pal[pi * 3] = v; pal[pi * 3 + 1] = v; pal[pi * 3 + 2] = v;
            pi++;
        }

        foreach (string png in Directory.GetFiles(pngDir, "*.png"))
        {
            using (var src = new Bitmap(png))
            using (var bmp = new Bitmap(64, 64, PixelFormat.Format32bppArgb))
            {
                using (var g = Graphics.FromImage(bmp))
                {
                    g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                    g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                    g.Clear(Color.Transparent);
                    g.DrawImage(src, 0, 0, 64, 64);
                }
                byte[] indices = new byte[64 * 64];
                for (int y = 0; y < 64; y++)
                {
                    for (int x = 0; x < 64; x++)
                    {
                        Color col = bmp.GetPixel(x, y);
                        if (col.A < 128)
                        {
                            indices[y * 64 + x] = 0;
                        }
                        else
                        {
                            int best = 1;
                            int bestD = int.MaxValue;
                            for (int k = 1; k < 256; k++)
                            {
                                int dr = col.R - pal[k * 3];
                                int dg = col.G - pal[k * 3 + 1];
                                int db = col.B - pal[k * 3 + 2];
                                int d = dr * dr + dg * dg + db * db;
                                if (d < bestD) { bestD = d; best = k; if (d == 0) break; }
                            }
                            indices[y * 64 + x] = (byte)best;
                        }
                    }
                }
                string outName = Path.GetFileNameWithoutExtension(png) + ".pcx";
                WritePcx8(Path.Combine(outDir, outName), 64, 64, indices, pal);
            }
        }
    }
}
'@

Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Drawing
[PcxGen]::GenerateVeil($OutDir)
[PcxGen]::GenerateWheel($OutDir)
[PcxGen]::GenerateMenuBgs($OutDir)
[PcxGen]::ConvertButtonPngs((Join-Path $AssetsDir "XboxSeries"), $OutDir)
$count = (Get-ChildItem $OutDir -Filter "*.pcx").Count
Write-Host "Generated $count PCX textures in $OutDir"
