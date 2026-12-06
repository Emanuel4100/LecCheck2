# Builds the Windows setup's wizard images (app/windows/installer/images) from
# the app icon: the tall image on the setup's first and last pages (the icon's
# blue-to-purple gradient with its check mark) and the small one at the top
# right of the other pages (the rounded icon on white).
#
# One file per display scale (100-200 %); Inno Setup picks the closest. 24-bit
# BMPs, which every Inno Setup 6 reads. Windows only (System.Drawing):
#
#   pwsh design/make_installer_images.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = Split-Path $PSScriptRoot -Parent
$icon = Join-Path $root 'design\app-icon'
$out = Join-Path $root 'app\windows\installer\images'
New-Item -ItemType Directory -Force $out | Out-Null

$foreground = [System.Drawing.Image]::FromFile((Join-Path $icon 'foreground.png'))
$rounded = [System.Drawing.Image]::FromFile((Join-Path $icon 'icon_rounded.png'))
$from = [System.Drawing.ColorTranslator]::FromHtml('#2A7BCC')
$to = [System.Drawing.ColorTranslator]::FromHtml('#7B4FD6')

function New-Canvas([int]$w, [int]$h) {
  $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  return $bmp, $g
}

function Save-Bmp($bmp, $g, [string]$name) {
  $g.Dispose()
  $bmp.Save((Join-Path $out $name), [System.Drawing.Imaging.ImageFormat]::Bmp)
  $bmp.Dispose()
}

foreach ($pct in 100, 125, 150, 175, 200) {
  $s = $pct / 100

  # Tall image: 164 x 314 at 100 %.
  $w = [int][math]::Round(164 * $s); $h = [int][math]::Round(314 * $s)
  $bmp, $g = New-Canvas $w $h
  $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
  $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $from, $to, 60.0)
  $g.FillRectangle($brush, $rect)
  $brush.Dispose()
  # The foreground keeps the adaptive icon's padding: its mark is the middle
  # two thirds, so drawn this wide the mark is about 0.7 of the image's width.
  $side = [int][math]::Round($w * 1.05)
  $g.DrawImage($foreground, [int](($w - $side) / 2), [int]($h * 0.40 - $side / 2), $side, $side)
  Save-Bmp $bmp $g "wizard-$pct.bmp"

  # Small image: 55 x 55 at 100 %.
  $n = [int][math]::Round(55 * $s)
  $bmp, $g = New-Canvas $n $n
  $g.Clear([System.Drawing.Color]::White)
  $g.DrawImage($rounded, 0, 0, $n, $n)
  Save-Bmp $bmp $g "small-$pct.bmp"
}

$foreground.Dispose()
$rounded.Dispose()
Get-ChildItem $out | ForEach-Object { "$($_.Name): $($_.Length) bytes" }
