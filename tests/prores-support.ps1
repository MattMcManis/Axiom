# ProRes (prores_ks) + MOV container support - regression tests (upstream issue #62)
#
# Axiom can encode ProRes through FFmpeg's prores_ks encoder into a MOV container.
# ProRes quality is chosen by profile (proxy/lt/standard/hq/4444/4444xq), not by
# -crf or bitrate modes, so Axiom must not pass -crf or -b:v for ProRes.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\prores-support.ps1
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\prores-support.ps1 -Exe <path\to\Axiom.exe>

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
$codec = [Controls.Video.Codec.ProRes]::new()
Assert-Equal 'ProRes encoder is prores_ks' $codec.codec[0].Codec 'prores_ks'
Assert-Equal 'ProRes default quality is HQ' $codec.controls_Selected[0].Quality 'HQ'
Assert-Equal 'ProRes default encode speed is none' $codec.controls_Selected[0].EncodeSpeed 'none'
Assert-Equal 'ProRes default pixel format is auto' $codec.controls_Selected[0].PixelFormat 'auto'
Assert-True 'ProRes pixel format list offers yuv422p10le' (@($codec.pixelFormat) -contains 'yuv422p10le') ("(pixelFormat: $($codec.pixelFormat -join ', '))")
Assert-True 'ProRes pixel format list offers yuv444p10le' (@($codec.pixelFormat) -contains 'yuv444p10le') ("(pixelFormat: $($codec.pixelFormat -join ', '))")
Assert-True 'ProRes pixel format list offers yuva444p10le' (@($codec.pixelFormat) -contains 'yuva444p10le') ("(pixelFormat: $($codec.pixelFormat -join ', '))")
Assert-Equal 'ProRes pixel format list is auto + three 10-bit formats' (@($codec.pixelFormat) -join ',') 'auto,yuv422p10le,yuv444p10le,yuva444p10le'
$qualityNames = @($codec.quality | ForEach-Object { $_.Name }) -join ','
Assert-Equal 'ProRes quality profiles are available' $qualityNames 'Proxy,LT,Standard,HQ,4444,4444xq'
Assert-True 'ProRes quality presets have no generic CRF values' (@($codec.quality | Where-Object { $_.CRF -ne '' }).Count -eq 0) ''
Assert-Equal 'ProRes encode speeds have only none' (@($codec.encodeSpeed | ForEach-Object { $_.Name }) -join ',') 'none'
Assert-Equal 'ProRes has no optimize profile list entries' (@($codec.profile) -join ',') 'none'
Assert-True 'ProRes is registered in codecClasses' ([Controls.Video.Controls]::codecClasses.ContainsKey('ProRes')) ''

# Pass controls: ProRes is profile-driven, so the pass UI must be locked to CRF placeholder
$VM::VideoView.Video_Codec_SelectedItem = 'ProRes'
$VM::VideoView.Video_Quality_SelectedItem = 'HQ'
[Controls.Video.Controls]::EncodingPassControls()
Assert-Equal 'ProRes pass list only has CRF' (@($VM::VideoView.Video_Pass_Items) -join ',') 'CRF'
Assert-Equal 'ProRes pass selection is CRF' $VM::VideoView.Video_Pass_SelectedItem 'CRF'
Assert-True 'ProRes disables pass selector' (-not [bool]$VM::VideoView.Video_Pass_IsEnabled) ''
Assert-True 'ProRes disables CRF field' (-not [bool]$VM::VideoView.Video_CRF_IsEnabled) ''
Assert-Equal 'ProRes clears CRF text' $VM::VideoView.Video_CRF_Text ''

# ------------------------- MOV container codec lists -------------------------
$movList = @([Controls.Containers+MOV]::video)
$movHwList = @([Controls.Containers+MOV]::video_HWAccel)
$movAudioList = @([Controls.Containers+MOV]::audio)
$movSubtitleList = @([Controls.Containers+MOV]::subtitle)
$mp4List = @([Controls.Containers+MP4]::video)
Assert-True 'MOV offers ProRes' ($movList -contains 'ProRes') ("(video: $($movList -join ', '))")
Assert-True 'MOV HW Accel list offers ProRes' ($movHwList -contains 'ProRes') ("(video_HWAccel: $($movHwList -join ', '))")
Assert-Equal 'MOV ProRes appears once' ([string](@($movList | Where-Object { $_ -eq 'ProRes' }).Count)) '1'
Assert-Equal 'MOV HW Accel ProRes appears once' ([string](@($movHwList | Where-Object { $_ -eq 'ProRes' }).Count)) '1'
Assert-True 'MOV keeps Copy last' ($movList[-1] -eq 'Copy') ("(video: $($movList -join ', '))")
Assert-True 'MOV offers AAC audio' ($movAudioList -contains 'AAC') ("(audio: $($movAudioList -join ', '))")
Assert-True 'MOV offers MOV Text subtitles' ($movSubtitleList -contains 'MOV Text') ("(subtitle: $($movSubtitleList -join ', '))")
Assert-True 'MP4 does not offer ProRes' ($mp4List -notcontains 'ProRes') ("(video: $($mp4List -join ', '))")
Assert-True 'MOV media type is Video only' (@([Controls.Containers+MOV]::media) -join ',' -eq 'Video') ("(media: $(@([Controls.Containers+MOV]::media) -join ', '))")

# ------------------------- Format controls wiring -------------------------
[Controls.Format.Controls]::FormatControls('mov')
Assert-Equal 'FormatControls(mov) selects Video media type' $VM::FormatView.Format_MediaType_SelectedItem 'Video'
Assert-True 'FormatControls(mov) locks media type' (-not [bool]$VM::FormatView.Format_MediaType_IsEnabled) ''
Assert-True 'FormatControls(mov) populates ProRes in codec dropdown' (@($VM::VideoView.Video_Codec_Items) -contains 'ProRes') ("(items: $(@($VM::VideoView.Video_Codec_Items) -join ', '))")
Assert-Equal 'FormatControls(mov) keeps x264 default' $VM::VideoView.Video_Codec_SelectedItem 'x264'
Assert-Equal 'FormatControls(mov) selects AAC audio' $VM::AudioView.Audio_Codec_SelectedItem 'AAC'
Assert-Equal 'FormatControls(mov) selects MOV Text subtitles' $VM::SubtitleView.Subtitle_Codec_SelectedItem 'MOV Text'
Assert-True 'FormatControls(mov) populates MOV Text subtitle list' (@($VM::SubtitleView.Subtitle_Codec_Items) -contains 'MOV Text') ''

$VM::FormatView.Format_Container_SelectedItem = 'mov'
$VM::VideoView.Video_HWAccel_SelectedItem = 'On'
$VM::VideoView.Video_Codec_SelectedItem = 'ProRes'
[Axiom.MainWindow]::SetHWAccelVideoCodecs()
Assert-True 'HW Accel On (mov) keeps ProRes available' (@($VM::VideoView.Video_Codec_Items) -contains 'ProRes') ''
Assert-Equal 'HW Accel On (mov) preserves ProRes selection' $VM::VideoView.Video_Codec_SelectedItem 'ProRes'
$VM::VideoView.Video_HWAccel_SelectedItem = 'Off'
[Axiom.MainWindow]::SetHWAccelVideoCodecs()
Assert-True 'HW Accel Off (mov) keeps ProRes available' (@($VM::VideoView.Video_Codec_Items) -contains 'ProRes') ''
Assert-Equal 'HW Accel Off (mov) preserves ProRes selection' $VM::VideoView.Video_Codec_SelectedItem 'ProRes'

# ------------------------- Size auto even dimensions -------------------------
Assert-Equal 'ProRes auto width uses even -2 scale' ([Generate.Video.Size]::SizeWidthAuto('ProRes')) '-2'
Assert-Equal 'ProRes auto height uses even -2 scale' ([Generate.Video.Size]::SizeHeightAuto('ProRes')) '-2'

# ------------------------- Generated FFmpeg command -------------------------
function Get-ProResArgs([string]$Quality, [string]$PixelFormat, [string]$Audio = 'None') {
    $VM::MainView.Input_Text = 'D:\videos\sample.mov'
    $VM::MainView.Output_Text = 'D:\out\sample.mov'
    $VM::MainView.Batch_IsChecked = $false
    $VM::MainView.AutoSortScript_IsChecked = $false
    $VM::FormatView.Format_Container_SelectedItem = 'mov'
    [Controls.Format.Controls]::FormatControls('mov')

    $VM::VideoView.Video_Codec_SelectedItem = 'ProRes'
    [Controls.Video.Controls]::CodecControls('ProRes')
    $VM::VideoView.Video_Quality_SelectedItem = $Quality
    [Controls.Video.Controls]::EncodingPassControls()
    $VM::VideoView.Video_Pass_SelectedItem = 'CRF'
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
    if ($Audio -eq 'None') {
        $VM::AudioView.Audio_Codec_SelectedItem = 'None'
        $VM::AudioView.Audio_Stream_SelectedItem = 'none'
        $VM::AudioView.Audio_Quality_SelectedItem = 'None'
    } else {
        $VM::AudioView.Audio_Codec_SelectedItem = 'AAC'
        [Controls.Audio.Controls]::CodecControls('AAC')
        $VM::AudioView.Audio_Stream_SelectedItem = 'all'
        $VM::AudioView.Audio_Channel_SelectedItem = 'Source'
        $VM::AudioView.Audio_VBR_IsChecked = $false
        $VM::AudioView.Audio_Quality_SelectedItem = '192'
        [Controls.Audio.Controls]::AudioBitRateDisplay($VM::AudioView.Audio_Quality_Items, $VM::AudioView.Audio_Quality_SelectedItem)
        $VM::AudioView.Audio_CompressionLevel_SelectedItem = 'auto'
        $VM::AudioView.Audio_SampleRate_SelectedItem = 'auto'
        $VM::AudioView.Audio_BitDepth_SelectedItem = 'auto'
        $VM::AudioView.Audio_Volume_Text = '100%'
    }
    $VM::SubtitleView.Subtitle_Codec_SelectedItem = 'None'
    $VM::SubtitleView.Subtitle_Stream_SelectedItem = 'none'
    [Axiom.MainWindow]::ClearGlobalVariables()
    [Axiom.MainWindow]::inputExt = '.mov'
    [Axiom.MainWindow]::outputFileName_Original = 'sample'
    [Controls.Format.Controls]::OutputFormatExt()
    return [Generate.FFmpeg]::Generate_SingleArgs()
}

$hqArgs = Get-ProResArgs 'HQ' 'auto'
Assert-Contains 'MOV ProRes command uses prores_ks' $hqArgs '-c:v prores_ks'
Assert-Contains 'MOV ProRes HQ emits profile hq' $hqArgs '-profile:v hq'
Assert-Contains 'MOV ProRes command uses mov muxer' $hqArgs '-f mov'
Assert-Contains 'MOV ProRes command writes .mov' $hqArgs '"D:\out\sample.mov"'
Assert-Contains 'MOV ProRes command maps first video stream' $hqArgs '-map 0:v:0?'
Assert-NotContains 'MOV ProRes command does not use -crf' $hqArgs '-crf'
Assert-NotContains 'MOV ProRes command does not use -b:v' $hqArgs '-b:v'
Assert-NotContains 'MOV ProRes command omits auto pixel format' $hqArgs 'pix_fmt'
Assert-NotContains 'MOV ProRes command has no x264 fallback' $hqArgs 'libx264'
Assert-NotContains 'MOV ProRes command has no x265 fallback' $hqArgs 'libx265'

$profiles = @(
    @('Proxy', 'proxy'),
    @('LT', 'lt'),
    @('Standard', 'standard'),
    @('4444', '4444'),
    @('4444xq', '4444xq')
)
foreach ($pair in $profiles) {
    $args = Get-ProResArgs $pair[0] 'auto'
    Assert-Contains ("ProRes {0} emits profile {1}" -f $pair[0], $pair[1]) $args ("-profile:v " + $pair[1])
    Assert-NotContains ("ProRes {0} does not emit -crf" -f $pair[0]) $args '-crf'
}

$pixArgs = Get-ProResArgs 'HQ' 'yuv422p10le'
Assert-Contains 'MOV ProRes HQ sets yuv422p10le pixel format' $pixArgs '-pix_fmt yuv422p10le'
$fourArgs = Get-ProResArgs '4444' 'yuv444p10le'
Assert-Contains 'MOV ProRes 4444 sets yuv444p10le pixel format' $fourArgs '-pix_fmt yuv444p10le'
Assert-Contains 'MOV ProRes 4444 emits profile 4444' $fourArgs '-profile:v 4444'
Assert-Contains 'MOV ProRes 4444 sets mov muxer' $fourArgs '-f mov'
Assert-NotContains 'MOV ProRes 4444 does not emit -crf' $fourArgs '-crf'
$alphaArgs = Get-ProResArgs '4444xq' 'yuva444p10le'
Assert-Contains 'MOV ProRes 4444xq sets yuva444p10le pixel format' $alphaArgs '-pix_fmt yuva444p10le'
Assert-Contains 'MOV ProRes 4444xq emits profile 4444xq' $alphaArgs '-profile:v 4444xq'

$audioArgs = Get-ProResArgs 'HQ' 'auto' 'AAC'
Assert-Contains 'MOV ProRes with AAC keeps prores_ks' $audioArgs '-c:v prores_ks'
Assert-Contains 'MOV ProRes with AAC encodes audio' $audioArgs '-c:a aac'
Assert-Contains 'MOV ProRes with AAC maps audio stream' $audioArgs '-map 0:a?'
Assert-NotContains 'MOV ProRes with AAC does not use -crf' $audioArgs '-crf'

# ------------------------- Optional real encode (when ffmpeg is on PATH) -------------------------
$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
$ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
if ($ffmpeg -and $ffprobe) {
    $encoders = (& $ffmpeg.Source -hide_banner -encoders 2>&1) -join "`n"
    if ($encoders -notmatch 'prores_ks') {
        Write-Host 'SKIP  real encode (this ffmpeg has no prores_ks encoder)'
    }
    else {
        $dir = Join-Path $env:TEMP ("axiom-prores-test-" + [Guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        try {
            $src = Join-Path $dir 'source.mov'
            & $ffmpeg.Source -hide_banner -loglevel error -y -f lavfi -i 'color=c=black:s=64x64:r=5:d=0.4' -c:v libx264 -pix_fmt yuv420p -an $src
            $dst = Join-Path $dir 'sample.mov'
            & $ffmpeg.Source -hide_banner -loglevel error -y -i $src -c:v prores_ks -profile:v hq -pix_fmt yuv422p10le -an -f mov $dst
            Assert-True 'ffmpeg encodes ProRes HQ exit code 0' ($LASTEXITCODE -eq 0) ''
            $probe = (& $ffprobe.Source -hide_banner -v error -select_streams v:0 -show_entries stream=codec_name,profile,pix_fmt -of default=nw=1 $dst) -join "`n"
            Assert-Contains 'MOV stream is prores' $probe 'codec_name=prores'
            Assert-Contains 'MOV ProRes HQ profile is written' $probe 'profile=HQ'
            Assert-Contains 'MOV ProRes HQ pixel format is yuv422p10le' $probe 'pix_fmt=yuv422p10le'

            $dst4444 = Join-Path $dir 'sample4444.mov'
            & $ffmpeg.Source -hide_banner -loglevel error -y -i $src -c:v prores_ks -profile:v 4444 -pix_fmt yuv444p10le -an -f mov $dst4444
            Assert-True 'ffmpeg encodes ProRes 4444 exit code 0' ($LASTEXITCODE -eq 0) ''
            $probe4444 = (& $ffprobe.Source -hide_banner -v error -select_streams v:0 -show_entries stream=codec_name,profile,pix_fmt -of default=nw=1 $dst4444) -join "`n"
            Assert-Contains 'MOV ProRes 4444 profile is written' $probe4444 'profile=4444'
            Assert-True 'MOV ProRes 4444 writes a 444 pixel format' ($probe4444 -match 'pix_fmt=yuv(?:a)?444p') ("(probe: $probe4444)")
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