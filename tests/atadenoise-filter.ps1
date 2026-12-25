# Denoise video filter: atadenoise presets (upstream issue #73)
#
# Upstream added nlmeans, hqdn3d, vaguedenoiser and removegrain to the Denoise
# box, but atadenoise from the original request was left out. These tests check
# the three new presets in the filter list, the generated -vf argument, and run
# a real FFmpeg encode when ffmpeg is on PATH.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\atadenoise-filter.ps1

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
    Assert-True $Name ($Actual -eq $Expected) "actual: [$Actual] expected: [$Expected]"
}

function Assert-Contains([string]$Name, [string]$Text, [string]$Needle) {
    Assert-True $Name ($Text.IndexOf($Needle, [StringComparison]::Ordinal) -ge 0) "missing: $Needle"
}

$M = [ViewModel.VM]::MainView
$F = [ViewModel.VM]::FormatView
$V = [ViewModel.VM]::VideoView
$A = [ViewModel.VM]::AudioView
$S = [ViewModel.VM]::SubtitleView
$FV = [ViewModel.VM]::FilterVideoView

$presets = [ordered]@{
    'atadenoise light'  = 'atadenoise=0a=0.01:0b=0.02:1a=0.01:1b=0.02:2a=0.01:2b=0.02:s=5'
    'atadenoise medium' = 'atadenoise=0a=0.02:0b=0.04:1a=0.02:1b=0.04:2a=0.02:2b=0.04:s=9'
    'atadenoise strong' = 'atadenoise=0a=0.04:0b=0.08:1a=0.04:1b=0.08:2a=0.04:2b=0.08:s=15'
}

# ------------------------- Filter list -------------------------
$items = @($FV.FilterVideo_Denoise_Items)
Assert-True 'Denoise list still starts with disabled' ($items[0] -eq 'disabled') ($items -join ' | ')
foreach ($name in $presets.Keys) {
    Assert-True ("Denoise list contains {0}" -f $name) ($items -contains $name) ($items -join ' | ')
}
Assert-True 'Denoise list keeps previous filter presets' (($items -contains 'nlmeans light') -and
    ($items -contains 'hqdn3d medium') -and ($items -contains 'vaguedenoiser strong') -and
    ($items -contains 'removegrain light')) ($items -join ' | ')

# ------------------------- Filter generation -------------------------
foreach ($name in $presets.Keys) {
    $expectedFilter = $presets[$name]
    if ($null -ne [Filters.Video]::vFiltersList) {
        [Filters.Video]::vFiltersList.Clear()
    }
    $FV.FilterVideo_Denoise_SelectedItem = $name
    [Filters.Video]::Denoise_Filter()
    $generated = @([Filters.Video]::vFiltersList)
    Assert-Equal ("{0} adds one filter" -f $name) ([string]$generated.Count) '1'
    Assert-Equal ("{0} generated expression" -f $name) ([string]$generated[0]) $expectedFilter
}

# Clear reset still turns the filter off.
[Filters.Video]::vFiltersList.Clear()
$FV.FilterVideo_Denoise_SelectedItem = 'disabled'
[Filters.Video]::Denoise_Filter()
Assert-Equal 'disabled adds no filter' ([string]@([Filters.Video]::vFiltersList).Count) '0'

function Set-VideoVmState([string]$InputPath, [string]$OutputPath) {
    $M.Batch_IsChecked = $false
    $M.AutoSortScript_IsChecked = $false
    $M.Input_Text = $InputPath
    $M.Output_Text = $OutputPath
    $F.Format_MediaType_SelectedItem = 'Video'
    $F.Format_Container_SelectedItem = 'mp4'
    [Controls.Format.Controls]::FormatControls('mp4')
    [Controls.Format.Controls]::OutputFormatExt()
    $F.Format_Cut_SelectedItem = 'No'

    $V.Video_Codec_SelectedItem = 'x264'
    [Controls.Video.Controls]::CodecControls('x264')
    $V.Video_Quality_SelectedItem = 'High'
    $V.Video_Pass_SelectedItem = 'CRF'
    $V.Video_CRF_Text = '28'
    $V.Video_BitRate_Text = ''
    $V.Video_VBR_IsChecked = $false
    $V.Video_EncodeSpeed_SelectedItem = 'Super Fast'
    $V.Video_HWAccel_SelectedItem = 'Off'
    $V.Video_HWAccel_Transcode_SelectedItem = 'auto'
    $V.Video_HWAccel_Decode_SelectedItem = 'off'
    $V.Video_Vsync_SelectedItem = 'off'
    $V.Video_Optimize_SelectedItem = 'None'
    $V.Video_FPS_SelectedItem = 'auto'
    $V.Video_Scale_SelectedItem = 'Source'
    $V.Video_Color_Space_SelectedItem = 'auto'
    $V.Video_Color_TransferCharacteristics_SelectedItem = 'auto'
    $V.Video_Color_Primaries_SelectedItem = 'auto'
    $V.Video_Color_Range_SelectedItem = 'auto'
    $V.Video_Color_Matrix_SelectedItem = 'auto'
    $V.Video_Speed_SelectedItem = 'none'
    $V.Video_AspectRatio_SelectedItem = 'auto'

    $A.Audio_Codec_SelectedItem = 'None'
    $A.Audio_Stream_SelectedItem = 'none'
    $A.Audio_Quality_SelectedItem = 'None'
    $S.Subtitle_Codec_SelectedItem = 'None'
    $S.Subtitle_Stream_SelectedItem = 'none'

    [Axiom.MainWindow]::ClearGlobalVariables()
    [Axiom.MainWindow]::inputExt = [IO.Path]::GetExtension($InputPath)
    [Axiom.MainWindow]::outputFileName_Original = [IO.Path]::GetFileNameWithoutExtension($OutputPath)
}

# ------------------------- Full generated command -------------------------
Set-VideoVmState 'D:\videos\sample.mp4' 'D:\out\sample.mp4'
$FV.FilterVideo_Denoise_SelectedItem = 'atadenoise medium'
$fullArgs = [Generate.FFmpeg]::Generate_SingleArgs()
Assert-Contains 'command includes atadenoise medium' $fullArgs 'atadenoise=0a=0.02:0b=0.04:1a=0.02:1b=0.04:2a=0.02:2b=0.04:s=9'
Assert-Contains 'command includes -vf' $fullArgs '-vf "'
Assert-Contains 'command keeps x264 CRF encode' $fullArgs '-c:v libx264'
Assert-Contains 'command writes requested output' $fullArgs '"D:\out\sample.mp4"'

# ------------------------- Optional real encode (when ffmpeg is on PATH) -------------------------
$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
$ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
if ($ffmpeg -and $ffprobe) {
    $dir = Join-Path $env:TEMP ("axiom-atadenoise-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    try {
        $input = Join-Path $dir 'noise.mp4'
        & $ffmpeg.Source -hide_banner -loglevel error -y -f lavfi -i 'testsrc2=size=64x64:rate=10:duration=1' -c:v libx264 -pix_fmt yuv420p $input
        Assert-True 'sample input created' ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $input)) ''

        foreach ($name in $presets.Keys) {
            $slug = $name.Split(' ')[1]
            $out = Join-Path $dir ("out-$slug.mp4")
            Set-VideoVmState $input $out
            $FV.FilterVideo_Denoise_SelectedItem = $name
            $cmd = [Generate.FFmpeg]::Generate_SingleArgs()
            Assert-Contains ("{0} command uses atadenoise" -f $name) $cmd $presets[$name]
            & cmd.exe /d /s /c $cmd
            Assert-True ("{0} ffmpeg exit code 0" -f $name) ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $out)) ''
            if (Test-Path -LiteralPath $out) {
                $probe = (& $ffprobe.Source -hide_banner -v error -select_streams v:0 -show_entries stream=codec_name -of default=nw=1 $out) -join "`n"
                Assert-Contains ("{0} output is h264" -f $name) $probe 'codec_name=h264'
            }
        }
    } catch {
        $script:failures++
        Write-Host ("FAIL  real encode threw: {0}" -f $_.Exception.Message)
    } finally {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
} else {
    Write-Host 'SKIP  real encode (ffmpeg / ffprobe not found on PATH)'
}

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0