# Animated GIF output support - regression tests (upstream issue #90)
#
# Axiom listed "gif" in its video format list but had no GIF container wiring:
# FormatControls("gif") fell through, so the previous container's codec (for
# example libx264) was kept and FFmpeg failed to write the GIF output.
# GIF is now a Video container backed by FFmpeg's built-in "gif" encoder with
# audio/subtitles disabled, using only encoder-compatible pixel formats.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\gif-animation-support.ps1
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\gif-animation-support.ps1 -FFmpeg C:\ffmpeg\bin\ffmpeg.exe

param(
    [string]$Exe = (Join-Path $PSScriptRoot '..\source\Axiom\Axiom\bin\Release\Axiom.exe'),
    [string]$FFmpeg = ''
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

# ------------------------- Container list -------------------------
$containerItems = @($VM::FormatView.Format_Container_Items | ForEach-Object { $_.Name })
Assert-True 'Container list offers gif' ($containerItems -contains 'gif') ("(items: $($containerItems -join ', '))")
Assert-Equal 'Container list offers gif once' ([string](@($containerItems | Where-Object { $_ -eq 'gif' }).Count)) '1'
Assert-True 'gif appears after ogv in container list' ($containerItems.IndexOf('gif') -gt $containerItems.IndexOf('ogv')) ("(items: $($containerItems -join ', '))")
Assert-True 'gif is listed before the Audio category' ($containerItems.IndexOf('gif') -lt $containerItems.IndexOf('mp3')) ("(items: $($containerItems -join ', '))")
Assert-Equal 'GIF container media type is Video only' (@([Controls.Containers+GIF]::media) -join ',') 'Video'
Assert-Equal 'GIF container offers GIF codec only' (@([Controls.Containers+GIF]::video) -join ',') 'GIF'
Assert-Equal 'GIF container audio is None only' (@([Controls.Containers+GIF]::audio) -join ',') 'None'
Assert-Equal 'GIF container subtitle is None only' (@([Controls.Containers+GIF]::subtitle) -join ',') 'None'

# ------------------------- Codec class defaults -------------------------
Assert-True 'GIF is registered in codecClasses' ([Controls.Video.Controls]::codecClasses.ContainsKey('GIF')) ''
$codec = [Controls.Video.Image.Codec.GIF]::new()
Assert-Equal 'GIF encoder is gif' $codec.codec[0].Codec 'gif'
Assert-Equal 'GIF encoder has no extra parameters' $codec.codec[0].Parameters ''
Assert-Equal 'GIF default quality is Auto' $codec.controls_Selected[0].Quality 'Auto'
Assert-Equal 'GIF quality list has only Auto' (@($codec.quality | ForEach-Object { $_.Name }) -join ',') 'Auto'
Assert-True 'GIF quality emits no CRF' ([string]::IsNullOrEmpty($codec.quality[0].CRF)) ''
Assert-True 'GIF quality emits no CBR mode' ([string]::IsNullOrEmpty($codec.quality[0].CBR_BitMode)) ''
Assert-True 'GIF quality emits no VBR mode' ([string]::IsNullOrEmpty($codec.quality[0].VBR_BitMode)) ''
Assert-Equal 'GIF encode speed list is none only' (@($codec.encodeSpeed | ForEach-Object { $_.Name }) -join ',') 'none'
Assert-Equal 'GIF pixel format list is gif-encoder compatible' (@($codec.pixelFormat) -join ',') 'auto,rgb8,bgr8,gray'
Assert-Equal 'GIF default pixel format is auto' $codec.controls_Selected[0].PixelFormat 'auto'
Assert-Equal 'GIF optimize list is None only' (@($codec.optimize | ForEach-Object { $_.Name }) -join ',') 'None'
Assert-Equal 'GIF tune list is none only' (@($codec.tune) -join ',') 'none'
Assert-Equal 'GIF profile list is none only' (@($codec.profile) -join ',') 'none'
Assert-Equal 'GIF level list is none only' (@($codec.level) -join ',') 'none'

# ------------------------- Format controls wiring -------------------------
[Controls.Format.Controls]::FormatControls('gif')
$VM::FormatView.Format_Container_SelectedItem = 'gif'
Assert-Equal 'FormatControls(gif) selects Video media type' $VM::FormatView.Format_MediaType_SelectedItem 'Video'
Assert-True 'FormatControls(gif) locks media type' (-not [bool]$VM::FormatView.Format_MediaType_IsEnabled) ''
Assert-Equal 'FormatControls(gif) selects GIF codec' $VM::VideoView.Video_Codec_SelectedItem 'GIF'
Assert-Equal 'FormatControls(gif) codec list is GIF only' (@($VM::VideoView.Video_Codec_Items) -join ',') 'GIF'
Assert-Equal 'FormatControls(gif) selects None audio' $VM::AudioView.Audio_Codec_SelectedItem 'None'
Assert-Equal 'FormatControls(gif) audio list is None only' (@($VM::AudioView.Audio_Codec_Items) -join ',') 'None'
Assert-Equal 'FormatControls(gif) selects None subtitles' $VM::SubtitleView.Subtitle_Codec_SelectedItem 'None'
Assert-Equal 'FormatControls(gif) subtitle list is None only' (@($VM::SubtitleView.Subtitle_Codec_Items) -join ',') 'None'

[Controls.Format.Controls]::AudioStreamControls()
Assert-Equal 'AudioStreamControls(gif) disables audio streams' $VM::AudioView.Audio_Stream_SelectedItem 'none'

Assert-Equal 'GIF auto width uses -1' ([Generate.Video.Size]::SizeWidthAuto('GIF')) '-1'
Assert-Equal 'GIF auto height uses -1' ([Generate.Video.Size]::SizeHeightAuto('GIF')) '-1'
Assert-Equal 'GIF forces the gif muxer' ([Generate.Format]::ForceFormat('gif')) '-f gif'

# ------------------------- Generated FFmpeg command -------------------------
function Get-GifArgs([string]$Quality = 'Auto', [string]$PixelFormat = 'auto') {
    $VM::MainView.Input_Text = 'D:\videos\sample.mp4'
    $VM::MainView.Output_Text = 'D:\out\sample.gif'
    $VM::MainView.Batch_IsChecked = $false
    $VM::MainView.AutoSortScript_IsChecked = $false
    $VM::FormatView.Format_Container_SelectedItem = 'gif'
    [Controls.Format.Controls]::FormatControls('gif')

    $VM::VideoView.Video_Codec_SelectedItem = 'GIF'
    [Controls.Video.Controls]::CodecControls('GIF')
    $VM::VideoView.Video_Quality_SelectedItem = $Quality
    [Controls.Video.Controls]::EncodingPassControls()
    $VM::VideoView.Video_Pass_SelectedItem = '1 Pass'
    $VM::VideoView.Video_CRF_Text = ''
    $VM::VideoView.Video_BitRate_Text = ''
    $VM::VideoView.Video_VBR_IsChecked = $false
    $VM::VideoView.Video_EncodeSpeed_SelectedItem = 'none'
    $VM::VideoView.Video_PixelFormat_SelectedItem = $PixelFormat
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
    [Axiom.MainWindow]::ClearGlobalVariables()
    [Axiom.MainWindow]::inputExt = '.mp4'
    [Axiom.MainWindow]::outputFileName_Original = 'sample'
    [Controls.Format.Controls]::OutputFormatExt()
    return [Generate.FFmpeg]::Generate_SingleArgs()
}

$gifArgs = Get-GifArgs 'Auto' 'auto'
Assert-Contains 'GIF command uses the gif encoder' $gifArgs '-c:v gif'
Assert-Contains 'GIF command uses the gif muxer' $gifArgs '-f gif'
Assert-Contains 'GIF command writes .gif' $gifArgs '"D:\out\sample.gif"'
Assert-Contains 'GIF command maps first video stream' $gifArgs '-map 0:v:0?'
Assert-Contains 'GIF command disables audio' $gifArgs '-an'
Assert-Contains 'GIF command disables subtitles' $gifArgs '-sn'
Assert-NotContains 'GIF command has no CRF' $gifArgs '-crf'
Assert-NotContains 'GIF command has no bitrate' $gifArgs '-b:v'
Assert-NotContains 'GIF command has no quality flag' $gifArgs '-q:v'
Assert-NotContains 'GIF command has no audio codec' $gifArgs '-c:a'
Assert-NotContains 'GIF command has no libx264 fallback' $gifArgs 'libx264'
Assert-NotContains 'GIF command has no libx265 fallback' $gifArgs 'libx265'
Assert-NotContains 'GIF command has no x264 preset' $gifArgs '-preset'
Assert-NotContains 'GIF command has no profile' $gifArgs '-profile:v'
Assert-NotContains 'GIF command omits auto pixel format' $gifArgs 'pix_fmt'

$gifRgb8Args = Get-GifArgs 'Auto' 'rgb8'
Assert-Contains 'GIF rgb8 pixel format is emitted' $gifRgb8Args '-pix_fmt rgb8'
Assert-Contains 'GIF rgb8 keeps the gif encoder' $gifRgb8Args '-c:v gif'

# ------------------------- Optional real encode (when ffmpeg is found) -------------------------
$ffmpegPath = ''
if (-not [string]::IsNullOrWhiteSpace($FFmpeg)) {
    $candidate = $FFmpeg
    if ((Test-Path -LiteralPath $candidate -PathType Container)) {
        $candidate = Join-Path $candidate 'ffmpeg.exe'
    }
    if (Test-Path -LiteralPath $candidate) { $ffmpegPath = (Resolve-Path -LiteralPath $candidate).Path }
    else { Write-Host "ffmpeg not found at '$FFmpeg'." }
} else {
    $cmd = Get-Command ffmpeg -ErrorAction SilentlyContinue
    if ($cmd) { $ffmpegPath = $cmd.Source }
}
$ffprobePath = ''
if ($ffmpegPath) {
    $ffprobeCandidate = Join-Path (Split-Path -Parent $ffmpegPath) 'ffprobe.exe'
    if (Test-Path -LiteralPath $ffprobeCandidate) { $ffprobePath = $ffprobeCandidate }
}
if ($ffmpegPath -and $ffprobePath) {
    $encoders = (& $ffmpegPath -hide_banner -encoders 2>&1) -join "`n"
    if ($encoders -notmatch '(?m)^\s*V\S*\s+gif\s') {
        Write-Host 'SKIP  real encode (this ffmpeg has no gif encoder)'
    }
    else {
        $dir = Join-Path $env:TEMP ("axiom-gif-test-" + [Guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        try {
            $src = Join-Path $dir 'source.mp4'
            & $ffmpegPath -hide_banner -loglevel error -y -f lavfi -i 'testsrc=duration=1:size=160x120:rate=10' -c:v libx264 -pix_fmt yuv420p -an $src
            Assert-True 'ffmpeg creates the test source clip' ($LASTEXITCODE -eq 0) ''

            $m = [regex]::Match($gifArgs, '^ffmpeg\s+(?:-\S+\s+)*-i\s+"[^"]+"\s+(.*?)\s+"[^"]+"\s*$')
            Assert-True 'GIF command can be split into reusable options' $m.Success ("(args: $gifArgs)")
            $optTokens = @($m.Groups[1].Value -split '\s+' | Where-Object { $_ })
            $dst = Join-Path $dir 'sample.gif'
            & $ffmpegPath -hide_banner -loglevel error -y -i $src @optTokens $dst
            Assert-Equal 'FFmpeg accepts the generated GIF command' ([string]$LASTEXITCODE) '0'
            Assert-True 'GIF output file is not empty' ((Test-Path -LiteralPath $dst) -and ((Get-Item -LiteralPath $dst).Length -gt 0)) ''
            if (Test-Path -LiteralPath $dst) {
                $probe = (& $ffprobePath -hide_banner -v error -select_streams v:0 -show_entries stream=codec_name,avg_frame_rate,nb_frames -of default=nw=1 $dst) -join "`n"
                Assert-Contains 'GIF output stream is gif' $probe 'codec_name=gif'
                Assert-Contains 'GIF output preserves 10 fps' $probe 'avg_frame_rate=10/1'
                Assert-Contains 'GIF output has 10 frames' $probe 'nb_frames=10'
                $probeFormat = (& $ffprobePath -hide_banner -v error -show_entries format=format_name -of default=nw=1 $dst) -join "`n"
                Assert-Contains 'GIF output container is gif' $probeFormat 'format_name=gif'
            }

            $mRgb = [regex]::Match($gifRgb8Args, '^ffmpeg\s+(?:-\S+\s+)*-i\s+"[^"]+"\s+(.*?)\s+"[^"]+"\s*$')
            $optRgb = @($mRgb.Groups[1].Value -split '\s+' | Where-Object { $_ })
            $dstRgb = Join-Path $dir 'sample-rgb8.gif'
            & $ffmpegPath -hide_banner -loglevel error -y -i $src @optRgb $dstRgb
            Assert-Equal 'FFmpeg accepts GIF with rgb8 pixel format' ([string]$LASTEXITCODE) '0'
            Assert-True 'GIF rgb8 output file is not empty' ((Test-Path -LiteralPath $dstRgb) -and ((Get-Item -LiteralPath $dstRgb).Length -gt 0)) ''
        } catch {
            $script:failures++
            Write-Host ("FAIL  real encode threw: {0}" -f $_.Exception.Message)
        } finally {
            Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
} else {
    Write-Host 'SKIP  real encode (ffmpeg / ffprobe not found)'
}

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0