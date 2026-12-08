# WhatsApp/Facebook preview image (1200x630) banane ke liye:
#   powershell -ExecutionPolicy Bypass -File make-og.ps1 -FamilyHi "शर्मा परिवार" -FamilyEn "Sharma Pariwar" -Url "sharma-parivar.github.io"
# Windows par chalta hai (System.Drawing). Bani hui og.png ko site ke saath upload karein.
param(
  [string]$FamilyHi = 'परिवार वंशावली',
  [string]$FamilyEn = 'Family Tree',
  [string]$Url = '',
  [string]$Out = (Join-Path $PSScriptRoot 'og.png')
)
Add-Type -AssemblyName System.Drawing
$W = 1200; $H = 630
$bmp = New-Object System.Drawing.Bitmap $W, $H
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
# background
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point $W,$H), [System.Drawing.Color]::FromArgb(255,250,244,230), [System.Drawing.Color]::FromArgb(255,236,226,200))
$g.FillRectangle($bg, 0, 0, $W, $H)
$border = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255,47,111,79)), 14
$g.DrawRectangle($border, 7, 7, $W-14, $H-14)
# simple family tree drawing on the right
$line = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255,201,185,143)), 6
$green = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255,47,111,79))
$gold = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255,224,161,0))
$light = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255,232,242,236))
$cx = 930
$nodes = @(
  @($cx,140,0), @(($cx-130),290,1), @(($cx+130),290,1),
  @(($cx-200),440,2), @(($cx-60),440,2), @(($cx+60),440,2), @(($cx+200),440,2)
)
$edges = @(@(0,1),@(0,2),@(1,3),@(1,4),@(2,5),@(2,6))
foreach ($e in $edges) { $a=$nodes[$e[0]]; $b=$nodes[$e[1]]; $my=($a[1]+$b[1])/2
  $g.DrawLine($line, $a[0], $a[1], $a[0], $my); $g.DrawLine($line, $a[0], $my, $b[0], $my); $g.DrawLine($line, $b[0], $my, $b[0], $b[1]) }
foreach ($n in $nodes) { $r = @(46,40,34)[$n[2]]; $br = @($gold,$green,$light)[$n[2]]
  $g.FillEllipse($br, $n[0]-$r, $n[1]-$r, 2*$r, 2*$r)
  $g.DrawEllipse((New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255,47,111,79)), 4), $n[0]-$r, $n[1]-$r, 2*$r, 2*$r) }
# text
$ink = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255,38,35,31))
$muted = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255,95,90,82))
$f1 = New-Object System.Drawing.Font 'Nirmala UI', 74, ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
$f2 = New-Object System.Drawing.Font 'Segoe UI', 56, ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
$f3 = New-Object System.Drawing.Font 'Nirmala UI', 34, ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)
$g.DrawString($FamilyHi, $f1, $green, 70, 150)
$g.DrawString($FamilyEn, $f2, $ink, 74, 262)
$g.DrawString('वंशावली · Family tree', $f3, $muted, 76, 360)
$g.DrawString('नाम खोजें · रिश्ता देखें', $f3, $muted, 76, 412)
$g.DrawString($Url, (New-Object System.Drawing.Font 'Segoe UI', 28, ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)), $green, 76, 520)
$out = $Out
$bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
(Get-Item $out).Length
