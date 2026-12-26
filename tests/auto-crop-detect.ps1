# Auto-detect crop borders (upstream issue #39)
#
# Covers the cropdetect output parser, FFmpeg path resolution, the new
# CropWindow Auto Detect handler and a real FFmpeg cropdetect run on a
# generated video with black borders.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\auto-crop-detect.ps1

param(
    [string]$Exe = (Join-Path $PSScriptRoot '..\source\Axiom\Axiom\bin\Release\Axiom.exe')
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Exe)) {
    Write-Host "Axiom.exe not found at '$Exe'. Build the solution first."
    exit 1
}

$Exe = (Resolve-Path -LiteralPath $Exe).Path
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
[void][Reflection.Assembly]::LoadFrom($Exe)

$script:failures = 0
$script:total = 0

function Assert-True([string]$Name, [bool]$Condition, [string]$Detail = '') {
    $script:total++
    if ($Condition) {
        Write-Host ("PASS  {0}" -f $Name)
    } else {
        $script:failures++
        Write-Host ("FAIL  {0} {1}" -f $Name, $Detail)
    }
}

function Assert-Equal([string]$Name, [string]$Actual, [string]$Expected) {
    Assert-True $Name ($Actual -ceq $Expected) "actual: [$Actual] expected: [$Expected]"
}

$cropWindowType = [Type]::GetType('Axiom.CropWindow')
if ($null -eq $cropWindowType) {
    $cropWindowType = [Axiom.CropWindow]
}

$parseMethod = $cropWindowType.GetMethod('ParseCropDetectOutput', [Reflection.BindingFlags]'Static,Public')
$detectMethod = $cropWindowType.GetMethod('DetectCrop', [Reflection.BindingFlags]'Static,Public')
$resolveMethod = $cropWindowType.GetMethod('ResolveFFmpegPath', [Reflection.BindingFlags]'Static,Public')
$handlerMethod = $cropWindowType.GetMethod('btnAuto_Click', [Reflection.BindingFlags]'Instance,Public,NonPublic')

Assert-True 'ParseCropDetectOutput method exists' ($null -ne $parseMethod) ''
Assert-True 'DetectCrop method exists' ($null -ne $detectMethod) ''
Assert-True 'ResolveFFmpegPath method exists' ($null -ne $resolveMethod) ''
Assert-True 'btnAuto_Click handler exists' ($null -ne $handlerMethod) ''

if ($null -eq $parseMethod -or $null -eq $detectMethod -or $null -eq $resolveMethod) {
    Write-Host ''
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}

# ------------------------- Parse cropdetect output -------------------------
$sample = @'
[Parsed_cropdetect_0 @ 000001] x1:0 x2:639 y1:0 y2:359 w:640 h:352 x:0 y:4 pts:0 t:0 limit:24.0
crop=640:352:0:4
[Parsed_cropdetect_0 @ 000001] x1:80 x2:559 y1:45 y2:314 w:480 h:268 x:80 y:46 pts:18432 t:1.8 limit:24.0
crop=480:268:80:46
'@
Assert-Equal 'parses the last crop line' ([Axiom.CropWindow]::ParseCropDetectOutput($sample)) 'crop=480:268:80:46'
Assert-Equal 'parses a single crop line' ([Axiom.CropWindow]::ParseCropDetectOutput('crop=1920:1080:0:0')) 'crop=1920:1080:0:0'
Assert-Equal 'parses crop line next to the summary fields' ([Axiom.CropWindow]::ParseCropDetectOutput('... x1:2 x2:300 y1:3 y2:200 limit:24.000000 crop=298:198:2:3')) 'crop=298:198:2:3'
Assert-Equal 'empty output returns empty' ([string][Axiom.CropWindow]::ParseCropDetectOutput('')) ''
Assert-Equal 'null output returns empty' ([string][Axiom.CropWindow]::ParseCropDetectOutput($null)) ''
Assert-Equal 'output without crop returns empty' ([string][Axiom.CropWindow]::ParseCropDetectOutput('Input #0, mov,mp4,m4a,3gp,3g2,mj2')) ''
Assert-Equal 'zero width crop is rejected' ([string][Axiom.CropWindow]::ParseCropDetectOutput('crop=0:1080:0:0')) ''
Assert-Equal 'zero height crop is rejected' ([string][Axiom.CropWindow]::ParseCropDetectOutput('crop=1920:0:0:0')) ''
Assert-Equal 'negative width does not parse' ([string][Axiom.CropWindow]::ParseCropDetectOutput('crop=-1920:1080:0:0')) ''

# ------------------------- Resolve FFmpeg path -------------------------
$C = [ViewModel.VM]::ConfigureView
$originalFFmpegPath = $C.FFmpegPath_Text
try {
    $C.FFmpegPath_Text = 'F:\Tools\ffmpeg\bin\ffmpeg.exe'
    Assert-Equal 'custom FFmpeg path is used as-is' ([Axiom.CropWindow]::ResolveFFmpegPath()) 'F:\Tools\ffmpeg\bin\ffmpeg.exe'

    $C.FFmpegPath_Text = '  "F:\Tools\ffmpeg\bin\ffmpeg.exe"  '
    Assert-Equal 'custom FFmpeg path is trimmed and unquoted' ([Axiom.CropWindow]::ResolveFFmpegPath()) 'F:\Tools\ffmpeg\bin\ffmpeg.exe'

    $C.FFmpegPath_Text = '<auto>'
    $autoPath = [Axiom.CropWindow]::ResolveFFmpegPath()
    $bundledPath = Join-Path ([Axiom.MainWindow]::appRootDir) 'ffmpeg\bin\ffmpeg.exe'
    if (Test-Path -LiteralPath $bundledPath) {
        Assert-Equal 'auto uses bundled ffmpeg when present' $autoPath $bundledPath
    } else {
        Assert-Equal 'auto falls back to ffmpeg on PATH' $autoPath 'ffmpeg'
    }
} finally {
    $C.FFmpegPath_Text = $originalFFmpegPath
}

# ------------------------- Optional real cropdetect (when ffmpeg is on PATH) -------------------------
$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
if ($ffmpeg) {
    $dir = Join-Path $env:TEMP ("axiom-autocrop-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    try {
        $input = Join-Path $dir 'bordered.mp4'
        & $ffmpeg.Source -hide_banner -loglevel error -y -f lavfi -i 'color=c=black:s=640x360:r=10:d=2,drawbox=x=80:y=45:w=480:h=270:color=white:t=fill' -c:v libx264 -pix_fmt yuv420p $input
        Assert-True 'sample video with black border created' ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $input)) ''

        $result = [Axiom.CropWindow]::DetectCrop($input, $ffmpeg.Source)
        Assert-True 'real cropdetect returns a crop string' (-not [string]::IsNullOrEmpty($result) -and $result.StartsWith('crop=')) "result: [$result]"

        if (-not [string]::IsNullOrEmpty($result)) {
            $m = [regex]::Match($result, '^crop=(\d+):(\d+):(\d+):(\d+)$')
            Assert-True 'crop string has four numeric fields' $m.Success "result: [$result]"
            if ($m.Success) {
                $w = [int]$m.Groups[1].Value
                $h = [int]$m.Groups[2].Value
                $x = [int]$m.Groups[3].Value
                $y = [int]$m.Groups[4].Value
                Assert-Equal 'detected width matches the white box' ([string]$w) '480'
                Assert-Equal 'detected x matches the white box' ([string]$x) '80'
                Assert-True 'detected height is near the white box and even' ($h -ge 264 -and $h -le 270 -and $h % 2 -eq 0) "h=$h"
                Assert-True 'detected y is near the white box' ($y -ge 44 -and $y -le 48) "y=$y"

                # The returned crop string is valid for the crop filter
                $frameOut = Join-Path $dir 'cropped.png'
                & $ffmpeg.Source -hide_banner -loglevel error -y -i $input -vf ("crop=" + $result.Substring('crop='.Length)) -frames:v 1 $frameOut
                Assert-True 'detected crop is accepted by the crop filter' ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $frameOut)) ''
            }
        }

        Assert-Equal 'missing input video returns empty' ([string][Axiom.CropWindow]::DetectCrop((Join-Path $dir 'missing.mp4'), $ffmpeg.Source)) ''
        Assert-Equal 'invalid FFmpeg path returns empty' ([string][Axiom.CropWindow]::DetectCrop($input, (Join-Path $dir 'missing-ffmpeg.exe'))) ''
    } catch {
        $script:failures++
        Write-Host ("FAIL  real cropdetect threw: {0}" -f $_.Exception.Message)
    } finally {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
} else {
    Write-Host 'SKIP  real cropdetect (ffmpeg not found on PATH)'
}

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0