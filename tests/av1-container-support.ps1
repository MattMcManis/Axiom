# AV1 in MP4 and WebM containers - regression tests (upstream issue #86)
#
# AV1 was only offered by the mkv container even though libaom-av1 works in
# MP4 and WebM. The container codec lists must offer AV1 and the generated
# FFmpeg command must select libaom-av1 (-strict -2) with the right muxer.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\av1-container-support.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\av1-container-support.ps1 -Exe <path\to\Axiom.exe>

param(
    [string]$Exe = (Join-Path $PSScriptRoot '..\source\Axiom\Axiom\bin\Release\Axiom.exe')
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Exe)) {
    Write-Host "Axiom.exe not found at '$Exe'. Build the solution first."
    exit 1
}

$Exe = (Resolve-Path -LiteralPath $Exe).Path
$asm = [Reflection.Assembly]::LoadFrom($Exe)

$script:failures = 0
$script:total = 0
$VM = [ViewModel.VM]

function Assert-Equal([string]$Name, [string]$Actual, [string]$Expected) {
    $script:total++
    if ($Actual -ceq $Expected) { Write-Host ("PASS  {0}" -f $Name) }
    else { $script:failures++; Write-Host ("FAIL  {0}" -f $Name); Write-Host ("      expected: {0}" -f $Expected); Write-Host ("      actual  : {0}" -f $Actual) }
}
function Assert-True([string]$Name, [bool]$Condition, [string]$Detail) {
    $script:total++
    if ($Condition) { Write-Host ("PASS  {0}" -f $Name) }
    else { $script:failures++; Write-Host ("FAIL  {0} {1}" -f $Name, $Detail) }
}
function Assert-Contains([string]$Name, [string]$Haystack, [string]$Needle) {
    Assert-True $Name ($Haystack.IndexOf($Needle, [StringComparison]::Ordinal) -ge 0) ("(missing '$Needle' in: $Haystack)")
}
function Assert-NotContains([string]$Name, [string]$Haystack, [string]$Needle) {
    Assert-True $Name ($Haystack.IndexOf($Needle, [StringComparison]::Ordinal) -lt 0) ("(unexpected '$Needle' in: $Haystack)")
}

# ------------------------- Container codec lists -------------------------
$webmList = @([Controls.Containers+WebM]::video)
$mp4List = @([Controls.Containers+MP4]::video)
$mp4HwList = @([Controls.Containers+MP4]::video_HWAccel)
$mkvList = @([Controls.Containers+MKV]::video)

Assert-True 'WebM offers AV1' ($webmList -contains 'AV1') ("(video: $($webmList -join ', '))")
Assert-True 'MP4 offers AV1' ($mp4List -contains 'AV1') ("(video: $($mp4List -join ', '))")
Assert-True 'MP4 HW Accel list offers AV1' ($mp4HwList -contains 'AV1') ("(video_HWAccel: $($mp4HwList -join ', '))")
Assert-True 'MKV still offers AV1' ($mkvList -contains 'AV1') ("(video: $($mkvList -join ', '))")
Assert-Equal 'WebM AV1 appears once' ([string](@($webmList | Where-Object { $_ -eq 'AV1' }).Count)) '1'
Assert-Equal 'MP4 AV1 appears once' ([string](@($mp4List | Where-Object { $_ -eq 'AV1' }).Count)) '1'
Assert-Equal 'MP4 HW Accel AV1 appears once' ([string](@($mp4HwList | Where-Object { $_ -eq 'AV1' }).Count)) '1'
Assert-True 'WebM keeps Copy last' ($webmList[-1] -eq 'Copy') ''
Assert-True 'MP4 keeps Copy last' ($mp4List[-1] -eq 'Copy') ''

# ------------------------- Format controls wiring -------------------------
[Controls.Format.Controls]::FormatControls('webm')
Assert-True 'FormatControls(webm) populates AV1 in codec dropdown' (@($VM::VideoView.Video_Codec_Items) -contains 'AV1') ("(items: $(@($VM::VideoView.Video_Codec_Items) -join ', '))")
Assert-Equal 'FormatControls(webm) keeps VP8 default' $VM::VideoView.Video_Codec_SelectedItem 'VP8'

[Controls.Format.Controls]::FormatControls('mp4')
Assert-True 'FormatControls(mp4) populates AV1 in codec dropdown' (@($VM::VideoView.Video_Codec_Items) -contains 'AV1') ("(items: $(@($VM::VideoView.Video_Codec_Items) -join ', '))")
Assert-Equal 'FormatControls(mp4) keeps x264 default' $VM::VideoView.Video_Codec_SelectedItem 'x264'

$VM::FormatView.Format_Container_SelectedItem = 'mp4'
$VM::VideoView.Video_HWAccel_SelectedItem = 'On'
[Axiom.MainWindow]::SetHWAccelVideoCodecs()
Assert-True 'HW Accel On (mp4) keeps AV1 available' (@($VM::VideoView.Video_Codec_Items) -contains 'AV1') ''
$VM::VideoView.Video_HWAccel_SelectedItem = 'Off'
[Axiom.MainWindow]::SetHWAccelVideoCodecs()
Assert-True 'HW Accel Off (mp4) keeps AV1 available' (@($VM::VideoView.Video_Codec_Items) -contains 'AV1') ''

# ------------------------- Generated FFmpeg command -------------------------
function Get-Av1Args([string]$Container) {
    $ext = '.' + $Container
    $VM::MainView.Input_Text = 'D:\videos\sample.mkv'
    $VM::MainView.Output_Text = 'D:\out\sample' + $ext
    $VM::MainView.Batch_IsChecked = $false
    $VM::MainView.AutoSortScript_IsChecked = $false
    $VM::FormatView.Format_Container_SelectedItem = $Container
    [Controls.Format.Controls]::FormatControls($Container)

    $VM::VideoView.Video_Codec_SelectedItem = 'AV1'
    [Controls.Video.Controls]::CodecControls('AV1')
    $VM::VideoView.Video_Quality_SelectedItem = 'High'
    $VM::VideoView.Video_Pass_SelectedItem = 'CRF'
    $VM::VideoView.Video_CRF_Text = '20'
    $VM::VideoView.Video_BitRate_Text = ''
    $VM::VideoView.Video_VBR_IsChecked = $false
    $VM::VideoView.Video_EncodeSpeed_SelectedItem = 'Super Fast'
    $VM::VideoView.Video_HWAccel_SelectedItem = 'Off'
    $VM::VideoView.Video_HWAccel_Transcode_SelectedItem = 'auto'
    $VM::VideoView.Video_HWAccel_Decode_SelectedItem = 'off'
    $VM::VideoView.Video_Vsync_SelectedItem = 'off'
    $VM::VideoView.Video_Optimize_SelectedItem = 'None'
    $VM::VideoView.Video_FPS_SelectedItem = 'auto'
    $VM::VideoView.Video_Scale_SelectedItem = 'Source'
    $VM::VideoView.Video_Color_Space_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_TransferCharacteristics_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Primaries_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Range_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Matrix_SelectedItem = 'auto'
    $VM::VideoView.Video_Speed_SelectedItem = 'none'
    $VM::VideoView.Video_AspectRatio_SelectedItem = 'auto'
    $VM::AudioView.Audio_Codec_SelectedItem = 'None'
    $VM::AudioView.Audio_Stream_SelectedItem = 'none'
    $VM::AudioView.Audio_Quality_SelectedItem = 'None'
    $VM::SubtitleView.Subtitle_Codec_SelectedItem = 'None'
    $VM::SubtitleView.Subtitle_Stream_SelectedItem = 'none'

    [Axiom.MainWindow]::inputExt = '.mkv'
    [Axiom.MainWindow]::outputFileName_Original = 'sample'
    [Controls.Format.Controls]::OutputFormatExt()
    return [Generate.FFmpeg]::Generate_SingleArgs()
}

$mp4Args = Get-Av1Args 'mp4'
Assert-Contains 'MP4 AV1 command uses libaom-av1' $mp4Args '-c:v libaom-av1 -strict -2'
Assert-Contains 'MP4 AV1 command keeps CRF' $mp4Args '-crf 20'
Assert-Contains 'MP4 AV1 command applies CPU speed' $mp4Args '-cpu-used 4'
Assert-Contains 'MP4 AV1 command uses mp4 muxer' $mp4Args '-f mp4'
Assert-Contains 'MP4 AV1 command writes .mp4' $mp4Args '"D:\out\sample.mp4"'
Assert-NotContains 'MP4 AV1 command has no x264 fallback' $mp4Args 'libx264'
Assert-NotContains 'MP4 AV1 command has no x265 fallback' $mp4Args 'libx265'

$webmArgs = Get-Av1Args 'webm'
Assert-Contains 'WebM AV1 command uses libaom-av1' $webmArgs '-c:v libaom-av1 -strict -2'
Assert-Contains 'WebM AV1 command keeps CRF' $webmArgs '-crf 20'
Assert-Contains 'WebM AV1 command applies CPU speed' $webmArgs '-cpu-used 4'
Assert-Contains 'WebM AV1 command uses webm muxer' $webmArgs '-f webm'
Assert-Contains 'WebM AV1 command writes .webm' $webmArgs '"D:\out\sample.webm"'
Assert-NotContains 'WebM AV1 command has no VP8 fallback' $webmArgs 'libvpx'
Assert-NotContains 'WebM AV1 command has no VP9 fallback' $webmArgs 'libvpx-vp9'

# ------------------------- Optional real encode (when ffmpeg is on PATH) -------------------------
$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
$ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
if ($ffmpeg -and $ffprobe) {
    $dir = Join-Path $env:TEMP ("axiom-av1-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    try {
        foreach ($container in @('mp4', 'webm')) {
            $dst = Join-Path $dir ("sample.$container")
            & $ffmpeg.Source -hide_banner -loglevel error -y -f lavfi -i 'color=c=black:s=32x32:r=5:d=0.4' -c:v libaom-av1 -strict -2 -cpu-used 6 -crf 40 -an -f $container $dst
            Assert-True ("ffmpeg encodes AV1 $container exit code 0") ($LASTEXITCODE -eq 0) ''
            $probe = (& $ffprobe.Source -hide_banner -v error -select_streams v:0 -show_entries stream=codec_name -of default=nw=1 $dst) -join "`n"
            Assert-Contains ("$container stream is av1") $probe 'codec_name=av1'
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