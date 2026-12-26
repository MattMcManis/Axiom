# VVC (H.266 / libvvenc) support - regression tests (upstream issue #85)
#
# libvvenc encodes VVC (H.266) into MKV and MP4. The codec must be selectable in
# those containers, use libvvenc with -preset / -qp / yuv420p10le, and not emit
# the libx264/libx265-style -crf option that libvvenc does not use as its QP knob.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\vvc-support.ps1
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\vvc-support.ps1 -Exe <path\to\Axiom.exe>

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

# ------------------------- Codec class defaults -------------------------
$codec = [Controls.Video.Codec.VVC]::new()
Assert-Equal 'VVC encoder is libvvenc' $codec.codec[0].Codec 'libvvenc'
Assert-Equal 'VVC default quality is High' $codec.controls_Selected[0].Quality 'High'
Assert-Equal 'VVC default encode speed is Medium' $codec.controls_Selected[0].EncodeSpeed 'Medium'
Assert-Equal 'VVC default pixel format is yuv420p10le' $codec.controls_Selected[0].PixelFormat 'yuv420p10le'
Assert-True 'VVC pixel format list offers yuv420p10le' (@($codec.pixelFormat) -contains 'yuv420p10le') ("(pixelFormat: $($codec.pixelFormat -join ', '))")
Assert-Equal 'VVC pixel format list only auto and yuv420p10le' (@($codec.pixelFormat) -join ',') 'auto,yuv420p10le'
$qualityNames = @($codec.quality | ForEach-Object { $_.Name }) -join ','
Assert-Equal 'VVC quality presets are available' $qualityNames 'Auto,Ultra,High,Medium,Low,Sub,Custom'
Assert-Equal 'VVC High preset maps to QP 27' (($codec.quality | Where-Object { $_.Name -eq 'High' }).CRF) '27'
Assert-Equal 'VVC Ultra preset maps to QP 22' (($codec.quality | Where-Object { $_.Name -eq 'Ultra' }).CRF) '22'
Assert-Equal 'VVC Sub preset maps to QP 42' (($codec.quality | Where-Object { $_.Name -eq 'Sub' }).CRF) '42'
$speed = @($codec.encodeSpeed | ForEach-Object { $_.Name }) -join ','
Assert-Equal 'VVC encode speeds cover libvvenc presets' $speed 'none,Faster,Fast,Medium,Slow,Slower'
Assert-Equal 'VVC Medium speed emits -preset medium' (($codec.encodeSpeed | Where-Object { $_.Name -eq 'Medium' }).Command) '-preset medium'
Assert-Equal 'VVC Slower speed emits -preset slower' (($codec.encodeSpeed | Where-Object { $_.Name -eq 'Slower' }).Command) '-preset slower'
Assert-Equal 'VVC has no optimize profile list entries' (@($codec.profile) -join ',') 'none'
Assert-Equal 'VVC has no tune list entries' (@($codec.tune) -join ',') 'none'
Assert-Equal 'VVC has no level list entries' (@($codec.level) -join ',') 'none'
Assert-True 'VVC is registered in codecClasses' ([Controls.Video.Controls]::codecClasses.ContainsKey('VVC')) ''

# ------------------------- Container codec lists -------------------------
$mp4List = @([Controls.Containers+MP4]::video)
$mp4HwList = @([Controls.Containers+MP4]::video_HWAccel)
$mkvList = @([Controls.Containers+MKV]::video)
$mkvHwList = @([Controls.Containers+MKV]::video_HWAccel)
$webmList = @([Controls.Containers+WebM]::video)
$aviList = @([Controls.Containers+AVI]::video)
Assert-True 'MP4 offers VVC' ($mp4List -contains 'VVC') ("(video: $($mp4List -join ', '))")
Assert-True 'MP4 HW Accel list offers VVC' ($mp4HwList -contains 'VVC') ("(video_HWAccel: $($mp4HwList -join ', '))")
Assert-True 'MKV offers VVC' ($mkvList -contains 'VVC') ("(video: $($mkvList -join ', '))")
Assert-True 'MKV HW Accel list offers VVC' ($mkvHwList -contains 'VVC') ("(video_HWAccel: $($mkvHwList -join ', '))")
Assert-True 'WebM does not offer VVC' ($webmList -notcontains 'VVC') ("(video: $($webmList -join ', '))")
Assert-True 'AVI does not offer VVC' ($aviList -notcontains 'VVC') ("(video: $($aviList -join ', '))")
Assert-Equal 'MP4 VVC appears once' ([string](@($mp4List | Where-Object { $_ -eq 'VVC' }).Count)) '1'
Assert-Equal 'MP4 HW Accel VVC appears once' ([string](@($mp4HwList | Where-Object { $_ -eq 'VVC' }).Count)) '1'
Assert-Equal 'MKV VVC appears once' ([string](@($mkvList | Where-Object { $_ -eq 'VVC' }).Count)) '1'
Assert-Equal 'MKV HW Accel VVC appears once' ([string](@($mkvHwList | Where-Object { $_ -eq 'VVC' }).Count)) '1'
Assert-True 'MP4 keeps Copy last' ($mp4List[-1] -eq 'Copy') ''
Assert-True 'MKV keeps Copy last' ($mkvList[-1] -eq 'Copy') ''

# ------------------------- Format controls wiring -------------------------
[Controls.Format.Controls]::FormatControls('mp4')
Assert-True 'FormatControls(mp4) populates VVC in codec dropdown' (@($VM::VideoView.Video_Codec_Items) -contains 'VVC') ("(items: $(@($VM::VideoView.Video_Codec_Items) -join ', '))")
Assert-Equal 'FormatControls(mp4) keeps x264 default' $VM::VideoView.Video_Codec_SelectedItem 'x264'

[Controls.Format.Controls]::FormatControls('mkv')
Assert-True 'FormatControls(mkv) populates VVC in codec dropdown' (@($VM::VideoView.Video_Codec_Items) -contains 'VVC') ("(items: $(@($VM::VideoView.Video_Codec_Items) -join ', '))")
Assert-Equal 'FormatControls(mkv) keeps x264 default' $VM::VideoView.Video_Codec_SelectedItem 'x264'

$VM::FormatView.Format_Container_SelectedItem = 'mp4'
$VM::VideoView.Video_HWAccel_SelectedItem = 'On'
[Axiom.MainWindow]::SetHWAccelVideoCodecs()
Assert-True 'HW Accel On (mp4) keeps VVC available' (@($VM::VideoView.Video_Codec_Items) -contains 'VVC') ''
$VM::VideoView.Video_HWAccel_SelectedItem = 'Off'
[Axiom.MainWindow]::SetHWAccelVideoCodecs()
Assert-True 'HW Accel Off (mp4) keeps VVC available' (@($VM::VideoView.Video_Codec_Items) -contains 'VVC') ''

# ------------------------- Size auto even dimensions -------------------------
Assert-Equal 'VVC auto width uses even -2 scale' ([Generate.Video.Size]::SizeWidthAuto('VVC')) '-2'
Assert-Equal 'VVC auto height uses even -2 scale' ([Generate.Video.Size]::SizeHeightAuto('VVC')) '-2'

# ------------------------- Generated FFmpeg command -------------------------
function Get-VvcArgs([string]$Container, [string]$Quality, [string]$CrfText) {
    $ext = '.' + $Container
    $VM::MainView.Input_Text = 'D:\videos\sample.mkv'
    $VM::MainView.Output_Text = 'D:\out\sample' + $ext
    $VM::MainView.Batch_IsChecked = $false
    $VM::MainView.AutoSortScript_IsChecked = $false
    $VM::FormatView.Format_Container_SelectedItem = $Container
    [Controls.Format.Controls]::FormatControls($Container)

    $VM::VideoView.Video_Codec_SelectedItem = 'VVC'
    [Controls.Video.Controls]::CodecControls('VVC')
    $VM::VideoView.Video_Quality_SelectedItem = $Quality
    [Controls.Video.Controls]::EncodingPassControls()
    $VM::VideoView.Video_Pass_SelectedItem = 'CRF'
    $VM::VideoView.Video_CRF_Text = $CrfText
    $VM::VideoView.Video_BitRate_Text = ''
    $VM::VideoView.Video_VBR_IsChecked = $false
    $VM::VideoView.Video_EncodeSpeed_SelectedItem = 'Medium'
    $VM::VideoView.Video_PixelFormat_SelectedItem = 'yuv420p10le'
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

$mp4Args = Get-VvcArgs 'mp4' 'High' '27'
Assert-Contains 'MP4 VVC command uses libvvenc' $mp4Args '-c:v libvvenc'
Assert-Contains 'MP4 VVC High preset emits QP 27' $mp4Args '-qp 27'
Assert-Contains 'MP4 VVC command applies libvvenc medium preset' $mp4Args '-preset medium'
Assert-Contains 'MP4 VVC command sets 10-bit pixel format' $mp4Args '-pix_fmt yuv420p10le'
Assert-Contains 'MP4 VVC command uses mp4 muxer' $mp4Args '-f mp4'
Assert-Contains 'MP4 VVC command writes .mp4' $mp4Args '"D:\out\sample.mp4"'
Assert-NotContains 'MP4 VVC command does not use -crf' $mp4Args '-crf'
Assert-NotContains 'MP4 VVC command has no x264 fallback' $mp4Args 'libx264'
Assert-NotContains 'MP4 VVC command has no x265 fallback' $mp4Args 'libx265'

$mkvArgs = Get-VvcArgs 'mkv' 'Custom' '30'
Assert-Contains 'MKV VVC command uses libvvenc' $mkvArgs '-c:v libvvenc'
Assert-Contains 'MKV VVC Custom emits QP 30' $mkvArgs '-qp 30'
Assert-Contains 'MKV VVC command applies libvvenc medium preset' $mkvArgs '-preset medium'
Assert-Contains 'MKV VVC command writes .mkv' $mkvArgs '"D:\out\sample.mkv"'
Assert-NotContains 'MKV VVC command does not use -crf' $mkvArgs '-crf'

$autoArgs = Get-VvcArgs 'mkv' 'Auto' ''
Assert-Contains 'MKV VVC Auto command uses libvvenc' $autoArgs '-c:v libvvenc'
Assert-Contains 'MKV VVC Auto command uses bitrate mode' $autoArgs '-b:v'
Assert-NotContains 'MKV VVC Auto command does not use -crf' $autoArgs '-crf'

$VM::VideoView.Video_Quality_SelectedItem = 'High'
[Controls.Video.Controls]::VideoBitRateDisplay($VM::VideoView.Video_Quality_Items, 'High', 'CRF')
Assert-Equal 'UI displays VVC High preset QP in numeric field' $VM::VideoView.Video_CRF_Text '27'

# UI pass controls: VVC only offers CRF/QP pass, no generic 2-pass
$VM::VideoView.Video_Codec_SelectedItem = 'VVC'
$VM::VideoView.Video_Quality_SelectedItem = 'Custom'
[Controls.Video.Controls]::EncodingPassControls()
Assert-Equal 'VVC Custom pass list only has CRF' (@($VM::VideoView.Video_Pass_Items) -join ',') 'CRF'
Assert-True 'VVC Custom leaves QP field editable' ([bool]$VM::VideoView.Video_CRF_IsEnabled) ''
Assert-True 'VVC Custom disables pass selector' (-not [bool]$VM::VideoView.Video_Pass_IsEnabled) ''
$VM::VideoView.Video_Quality_SelectedItem = 'High'
[Controls.Video.Controls]::EncodingPassControls()
Assert-True 'VVC preset keeps QP field read-only' (-not [bool]$VM::VideoView.Video_CRF_IsEnabled) ''

# ------------------------- Optional real encode (when ffmpeg is on PATH) -------------------------
$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
$ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
if ($ffmpeg -and $ffprobe) {
    $encoders = (& $ffmpeg.Source -hide_banner -encoders 2>&1) -join "`n"
    if ($encoders -notmatch 'libvvenc') {
        Write-Host 'SKIP  real encode (this ffmpeg has no libvvenc encoder)'
    }
    else {
        $dir = Join-Path $env:TEMP ("axiom-vvc-test-" + [Guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        try {
            $src = Join-Path $dir 'source.mp4'
            & $ffmpeg.Source -hide_banner -loglevel error -y -f lavfi -i 'color=c=black:s=64x64:r=5:d=0.4' -c:v libx264 -pix_fmt yuv420p -an $src
            foreach ($container in @('mp4', 'mkv')) {
                $dst = Join-Path $dir ("sample.$container")
                if ($container -eq 'mp4') {
                    $mux = @('-f', 'mp4')
                } else {
                    $mux = @()
                }
                & $ffmpeg.Source -hide_banner -loglevel error -y -i $src -c:v libvvenc -preset faster -qp 32 -pix_fmt yuv420p10le -an @mux $dst
                Assert-True ("ffmpeg encodes VVC $container exit code 0") ($LASTEXITCODE -eq 0) ''
                $probe = (& $ffprobe.Source -hide_banner -v error -select_streams v:0 -show_entries stream=codec_name,pix_fmt -of default=nw=1 $dst) -join "`n"
                Assert-Contains ("$container stream is vvc") $probe 'codec_name=vvc'
                Assert-Contains ("$container VVC pixel format is yuv420p10le") $probe 'pix_fmt=yuv420p10le'
            }
        } catch {
            $script:failures++
            Write-Host ("FAIL  real encode threw: {0}" -f $_.Exception.Message)
        } finally {
            Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
        }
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