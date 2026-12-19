# Draws the app icon (a BMI gauge with a heart) and writes every Android and
# iOS size. The navy circuit-board backdrop is tool\icon_background.png (1024 px).
# Uses only System.Drawing. Run from anywhere: powershell -File tool\make_icons.ps1
Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot -Parent
$backdrop = [System.Drawing.Image]::FromFile((Join-Path $PSScriptRoot 'icon_background.png'))

# Draws the backdrop over the whole square; mirrored edges avoid a faint border.
function Add-Backdrop($g, [int]$size) {
    $g.InterpolationMode = 'HighQualityBicubic'
    $attr = New-Object System.Drawing.Imaging.ImageAttributes
    $attr.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
    $rect = New-Object System.Drawing.Rectangle 0, 0, $size, $size
    $g.DrawImage($backdrop, $rect, 0, 0, $backdrop.Width, $backdrop.Height, [System.Drawing.GraphicsUnit]::Pixel, $attr)
    $attr.Dispose()
}

function New-Icon([int]$size, [string]$path, [bool]$foreground) {
    $bmp = New-Object System.Drawing.Bitmap $size, $size, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    # iOS rejects icons with an alpha channel.
    if ($path -like '*AppIcon*') { $bmp = New-Object System.Drawing.Bitmap $size, $size, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb) }
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.PixelOffsetMode = 'HighQuality'
    if (-not $foreground) { Add-Backdrop $g $size }
    # Artwork lives in a 100 unit box; adaptive icons keep it in the safe zone.
    $scale = if ($foreground) { $size * 0.62 / 100 } else { $size * 0.86 / 100 }
    $g.TranslateTransform($size / 2, $size / 2)
    $g.ScaleTransform($scale, $scale)
    $g.TranslateTransform(-50, -50)
    $arcs = @(@(160, 48, '#FBB315'), @(218, 64, '#7BE38A'), @(292, 42, '#FBB315'), @(344, 36, '#F0645C'))
    foreach ($a in $arcs) {
        $pen = New-Object System.Drawing.Pen ([System.Drawing.ColorTranslator]::FromHtml($a[2])), 11
        $g.DrawArc($pen, 10, 12, 80, 80, $a[0], $a[1])
    }
    $heart = New-Object System.Drawing.Drawing2D.GraphicsPath
    $heart.AddBezier(50, 80, 18, 58, 24, 34, 38, 34)
    $heart.AddBezier(38, 34, 45, 34, 49, 39, 50, 43)
    $heart.AddBezier(50, 43, 51, 39, 55, 34, 62, 34)
    $heart.AddBezier(62, 34, 76, 34, 82, 58, 50, 80)
    $g.FillPath([System.Drawing.Brushes]::White, $heart)
    $g.Dispose()
    New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

$res = Join-Path $root 'android\app\src\main\res'
$densities = @{ mdpi = 1; hdpi = 1.5; xhdpi = 2; xxhdpi = 3; xxxhdpi = 4 }
foreach ($d in $densities.Keys) {
    New-Icon ([int](48 * $densities[$d])) "$res\mipmap-$d\ic_launcher.png" $false
    New-Icon ([int](108 * $densities[$d])) "$res\mipmap-$d\ic_launcher_foreground.png" $true
    $px = [int](108 * $densities[$d])
    $layer = New-Object System.Drawing.Bitmap $px, $px, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $lg = [System.Drawing.Graphics]::FromImage($layer)
    Add-Backdrop $lg $px
    $layer.Save("$res\mipmap-$d\ic_launcher_background.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $lg.Dispose(); $layer.Dispose()
}
$ios = Join-Path $root 'ios\Runner\Assets.xcassets\AppIcon.appiconset'
foreach ($f in Get-ChildItem $ios -Filter '*.png') {
    if ($f.Name -match '-([\d.]+)x[\d.]+@(\d)x') {
        $px = [int]([double]::Parse($Matches[1], [cultureinfo]::InvariantCulture) * [int]$Matches[2])
        New-Icon $px $f.FullName $false
    }
}

# Google Play listing: 512 px icon and 1024 x 500 feature graphic (no alpha).
$play = Join-Path $root 'store\play'
New-Icon 512 "$play\icon-512.png" $false
$bmp = New-Object System.Drawing.Bitmap 1024, 500, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.InterpolationMode = 'HighQualityBicubic'
$g.TextRenderingHint = 'AntiAlias'
$rect = New-Object System.Drawing.Rectangle 0, 0, 1024, 500
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, ([System.Drawing.Color]::FromArgb(255, 28, 79, 145)), ([System.Drawing.Color]::FromArgb(255, 13, 31, 58)), 30
$g.FillRectangle($bg, $rect)
$art = [System.Drawing.Image]::FromFile("$res\mipmap-xxxhdpi\ic_launcher_foreground.png")
$g.DrawImage($art, 90, 15, 470, 470)
$font = New-Object System.Drawing.Font 'Segoe UI', 150, ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
$g.DrawString('Viki', $font, [System.Drawing.Brushes]::White, 520, 140)
$bmp.Save("$play\feature-graphic.png", [System.Drawing.Imaging.ImageFormat]::Png)
$art.Dispose(); $g.Dispose(); $bmp.Dispose(); $backdrop.Dispose()
