# Sinko Online - Windows 一键零依赖安装脚本
# 调用 Windows 10/11 出厂自带的 .NET Framework csc.exe 本地编译原生 ~25KB EXE
# 自动生成白底圆角像素「马身牛头」图标 + 桌面 Sinko Online.lnk 快捷方式并启动
param(
    [switch]$NoLaunch
)

$ErrorActionPreference = "Stop"
$RepoDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$InstallDir = Join-Path $env:LOCALAPPDATA "SinkoOnline"
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

$SrcFile = Join-Path $RepoDir "win\SinkoOnline.cs"
$ExePath = Join-Path $InstallDir "SinkoOnline.exe"
$IcoPath = Join-Path $InstallDir "SinkoOnline.ico"

# 1. 查找 Windows 内置 csc.exe（零额外依赖）
$CscCandidates = @(
    "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe",
    "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe"
)
$CscPath = $CscCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $CscPath) {
    throw "未找到 Windows 内置 .NET Framework 4.x 编译器 (csc.exe)。"
}

# 2. 用 System.Drawing 生成白底圆角 + 像素马身牛头 SinkoOnline.ico
Add-Type -AssemblyName System.Drawing
$W = 256; $H = 256
$bmp = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::Transparent)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias

# 圆角白底卡片
$pad = 22; $rad = 46
$gp = New-Object System.Drawing.Drawing2D.GraphicsPath
$d = $rad * 2
$gp.AddArc($pad, $pad, $d, $d, 180, 90)
$gp.AddArc($W - $pad - $d, $pad, $d, $d, 270, 90)
$gp.AddArc($W - $pad - $d, $H - $pad - $d, $d, $d, 0, 90)
$gp.AddArc($pad, $H - $pad - $d, $d, $d, 90, 90)
$gp.CloseFigure()

$bgBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(248, 255, 255, 255))
$borderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(78, 51, 65, 85), 4)
$g.FillPath($bgBrush, $gp)
$g.DrawPath($borderPen, $gp)

# 像素风马身牛头图标
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
$slate = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 51, 65, 85))
$white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
$sc = 8; $ox = 44; $oy = 64
$rects = @(
    @(12,0,1,2), @(13,1,1,1), @(18,0,1,2), @(17,1,1,1),
    @(13,2,5,4), @(18,3,2,3), @(11,4,3,3), @(4,6,9,4),
    @(2,6,2,1), @(1,7,2,2), @(0,9,2,2), @(4,10,2,4), @(11,10,2,4)
)
foreach ($r in $rects) {
    $g.FillRectangle($slate, $ox + $r[0]*$sc, $oy + $r[1]*$sc, $r[2]*$sc, $r[3]*$sc)
}
$g.FillRectangle($white, $ox + 16*$sc, $oy + 3*$sc, $sc, $sc)

$ms = New-Object System.IO.MemoryStream
$bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
$pngBytes = $ms.ToArray()
$g.Dispose(); $bmp.Dispose(); $bgBrush.Dispose(); $borderPen.Dispose(); $slate.Dispose(); $white.Dispose(); $gp.Dispose()

# 打包为标准 PNG-in-ICO 格式（Win10/11 原生高清支持）
$fs = [System.IO.File]::Create($IcoPath)
$bw = New-Object System.IO.BinaryWriter($fs)
$bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]1)
$bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([byte]0)
$bw.Write([uint16]1); $bw.Write([uint16]32)
$bw.Write([uint32]$pngBytes.Length); $bw.Write([uint32]22)
$bw.Write($pngBytes)
$bw.Close(); $fs.Close()

# 3. 结束旧进程（避免覆盖 exe 时文件被占用）
Get-Process -Name "SinkoOnline" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 150

# 4. 编译原生 WinForms 透明 EXE（带自定义图标，无黑框）
Write-Host "[Sinko Online] 正在编译原生 Windows 应用..."
& $CscPath /nologo /optimize+ /target:winexe /codepage:65001 "/win32icon:$IcoPath" "/out:$ExePath" /r:System.Drawing.dll /r:System.Windows.Forms.dll $SrcFile
if ($LASTEXITCODE -ne 0) {
    throw "csc.exe 编译失败，退出码: $LASTEXITCODE"
}

# 5. 创建 Windows 桌面快捷方式 Sinko Online.lnk
$DesktopPath = [Environment]::GetFolderPath("Desktop")
$ShortcutPath = Join-Path $DesktopPath "Sinko Online.lnk"
$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut($ShortcutPath)
$Shortcut.TargetPath = $ExePath
$Shortcut.WorkingDirectory = $InstallDir
$Shortcut.IconLocation = "$IcoPath,0"
$Shortcut.Description = "Sinko Online - 桌面极简透明像素解压微件"
$Shortcut.Save()

Write-Host "[Sinko Online] 安装完成！"
Write-Host "  可执行文件: $ExePath"
Write-Host "  桌面快捷方式: $ShortcutPath"

if (-not $NoLaunch) {
    Start-Process -FilePath $ExePath
}
