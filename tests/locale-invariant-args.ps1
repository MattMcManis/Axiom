# Locale-invariant FFmpeg arguments (upstream issue #58)
#
# Verifies that FFmpeg arguments keep '.' decimal separators when the current
# culture uses ',' (tested under de-DE): Speed/setpts, frame cut offsets,
# audio/video filters, audio/video bitrate calculators, CRF event handlers,
# and a real ffmpeg encode of the generated command.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\locale-invariant-args.ps1
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\locale-invariant-args.ps1 -FFmpeg C:\ffmpeg\bin\ffmpeg.exe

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

# Resolve ffmpeg: explicit -FFmpeg wins, otherwise look on PATH.
$ffmpegPath = ''
if (-not [string]::IsNullOrWhiteSpace($FFmpeg)) {
    $candidate = $FFmpeg
    if (Test-Path -LiteralPath $candidate -PathType Container) {
        $candidate = Join-Path $candidate 'ffmpeg.exe'
    }
    if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) {
        Write-Host "ffmpeg not found at '$FFmpeg'."
        exit 1
    }
    $ffmpegPath = (Resolve-Path -LiteralPath $candidate).Path
} else {
    $ffmpegCmd = Get-Command ffmpeg -ErrorAction SilentlyContinue
    if ($ffmpegCmd) { $ffmpegPath = $ffmpegCmd.Source }
}
$ffprobePath = ''
if ($ffmpegPath) {
    $sibling = Join-Path ([IO.Path]::GetDirectoryName($ffmpegPath)) 'ffprobe.exe'
    if (Test-Path -LiteralPath $sibling -PathType Leaf) { $ffprobePath = $sibling }
}

# Exercise command generation with decimal-comma regional settings.
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::GetCultureInfo('de-DE')
[Threading.Thread]::CurrentThread.CurrentUICulture = [Globalization.CultureInfo]::GetCultureInfo('de-DE')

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

function Assert-Contains([string]$Name, [string]$Text, [string]$Needle) {
    Assert-True $Name ($Text.IndexOf($Needle, [StringComparison]::Ordinal) -ge 0) "missing: $Needle"
}

function Assert-NotContains([string]$Name, [string]$Text, [string]$Needle) {
    Assert-True $Name ($Text.IndexOf($Needle, [StringComparison]::Ordinal) -lt 0) "unexpected: $Needle"
}

$M = [ViewModel.VM]::MainView
$F = [ViewModel.VM]::FormatView
$V = [ViewModel.VM]::VideoView
$A = [ViewModel.VM]::AudioView
$S = [ViewModel.VM]::SubtitleView
$FA = [ViewModel.VM]::FilterAudioView
$FV = [ViewModel.VM]::FilterVideoView
$C = [ViewModel.VM]::ConfigureView

function Set-VideoVmState([string]$InputPath, [string]$OutputPath) {
    $M.Batch_IsChecked = $false
    $M.AutoSortScript_IsChecked = $false
    $M.Input_Text = $InputPath
    $M.Output_Text = $OutputPath
    $C.FFmpegPath_Text = if ($ffmpegPath) { $ffmpegPath } else { 'ffmpeg' }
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
    $V.Video_Speed_Text = ''
    $V.Video_AspectRatio_SelectedItem = 'auto'

    $A.Audio_Codec_SelectedItem = 'AAC'
    [Controls.Audio.Controls]::CodecControls('AAC')
    $A.Audio_Stream_SelectedItem = 'all'
    $A.Audio_Channel_SelectedItem = 'Source'
    $A.Audio_VBR_IsChecked = $false
    $A.Audio_Quality_SelectedItem = '192'
    [Controls.Audio.Controls]::AudioBitRateDisplay($A.Audio_Quality_Items, $A.Audio_Quality_SelectedItem)
    $A.Audio_CompressionLevel_SelectedItem = 'auto'
    $A.Audio_SampleRate_SelectedItem = 'auto'
    $A.Audio_BitDepth_SelectedItem = 'auto'

    $S.Subtitle_Codec_SelectedItem = 'None'
    $S.Subtitle_Stream_SelectedItem = 'none'

    [Filters.Audio]::aFiltersList.Clear()
    [Filters.Audio]::AudioFilters_EnableAll()
    [Filters.Audio]::AudioFilters_ControlsSelectDefaults()
    [Filters.Video]::vFiltersList.Clear()
    [Filters.Video]::VideoFilters_EnableAll()
    [Filters.Video]::VideoFilters_ControlsSelectDefaults()
    [Axiom.MainWindow]::ClearGlobalVariables()
    [Axiom.MainWindow]::inputExt = [IO.Path]::GetExtension($InputPath)
    [Axiom.MainWindow]::outputFileName_Original = [IO.Path]::GetFileNameWithoutExtension($OutputPath)
}

function Set-LocaleSensitiveFilters {
    $V.Video_Speed_SelectedItem = '150%'
    $V.Video_Speed_Text = '150%'
    $F.Format_Cut_SelectedItem = 'Yes'
    $F.Format_FrameStart_Text = '10'
    $F.Format_FrameEnd_Text = '20'

    $A.Audio_Volume_Text = '75.5'
    $FA.FilterAudio_Contrast_Value = 12.5
    $FA.FilterAudio_ExtraStereo_Value = 30
    $FA.FilterAudio_Tempo_Value = 125

    $FV.FilterVideo_EQ_Brightness_Value = 25
    $FV.FilterVideo_EQ_Contrast_Value = -20
    $FV.FilterVideo_EQ_Saturation_Value = 15
    $FV.FilterVideo_EQ_Gamma_Value = 10
    $FV.FilterVideo_SelectiveColor_Reds_Cyan_Value = 25
}

# ------------------------- Culture precondition -------------------------
Assert-Equal 'test thread culture is de-DE' ([Threading.Thread]::CurrentThread.CurrentCulture.Name) 'de-DE'

# ------------------------- Full generated command -------------------------
Set-VideoVmState 'D:\videos\sample.mp4' 'D:\out\sample.mp4'
[Analyze.FFprobe]::inputFrameRate = '30000/1001'
[Analyze.FFprobe]::inputDuration = '1.500000'
[Analyze.FFprobe]::inputSize = '123456'
[Analyze.FFprobe]::inputAudioBitRate = '192000'
Set-LocaleSensitiveFilters
[Filters.Video]::vFiltersList.Clear()
[Filters.Audio]::aFiltersList.Clear()
$cmd = [Generate.FFmpeg]::Generate_SingleArgs()

Assert-Contains 'Speed setpts uses dot decimal' $cmd 'setpts=0.66667*PTS'
Assert-Contains 'Frame start cut uses invariant decimal' $cmd '-ss 0.333667000333667'
Assert-Contains 'Frame end cut uses invariant decimal' $cmd '-to 0.667334000667334'
Assert-NotContains 'Frame cut has no comma decimal' $cmd '0,333667'
Assert-Contains 'Audio volume uses dot decimal' $cmd 'volume=0.76'
Assert-NotContains 'Audio volume is not misparsed as 7.55' $cmd 'volume=7.55'
Assert-Contains 'Audio contrast uses dot decimal' $cmd 'acontrast=12.5'
Assert-Contains 'Audio extra stereo uses dot decimal' $cmd 'extrastereo=4.75'
Assert-Contains 'Audio tempo uses dot decimal' $cmd 'atempo=1.25'
Assert-Contains 'Video EQ brightness uses dot decimal' $cmd 'brightness=0.25'
Assert-Contains 'Video EQ contrast uses dot decimal' $cmd 'contrast=0.4'
Assert-Contains 'Video EQ saturation uses dot decimal' $cmd 'saturation=1.3'
Assert-Contains 'Video EQ gamma uses dot decimal' $cmd 'gamma=1.9'
Assert-Contains 'Selective color uses dot decimal' $cmd 'reds=0.25 0 0'
Assert-True 'Full command has no comma decimal tokens' ($cmd -notmatch '[0-9],[0-9]') ("command: $cmd")

# ------------------------- Frame conversion & filter helpers -------------------------
Assert-Equal 'FramesToDecimal formats invariant decimal' ([Generate.Video.Video]::FramesToDecimal('10')) '0.333667000333667'
Assert-Equal 'SelectiveColor_Normalize(50) uses dot decimal' ([Filters.Video]::SelectiveColor_Normalize(50)) '0.5'
Assert-Equal 'SelectiveColor_Normalize(-50) uses dot decimal' ([Filters.Video]::SelectiveColor_Normalize(-50)) '-0.5'

$FV.FilterVideo_EQ_Brightness_Value = -50
$eqBrightness = [Filters.Video]::Video_EQ_Brightness_Filter()
Assert-Equal 'Negative EQ brightness uses dot decimal' $eqBrightness 'brightness=-0.5'

# ------------------------- Audio / video quality calculators -------------------------
[Analyze.FFprobe]::inputAudioBitRate = '123456'
$audioKbps = [Generate.Audio.Quality]::AudioBitRateCalculator('ALAC', 'Audio', '123456')
Assert-Equal 'AudioBitRateCalculator formats fractional kbps invariant' $audioKbps '123.5'

$vbrDot = [Generate.Audio.Quality]::AudioVBRCalculator($true, 'Vorbis', $A.Audio_Quality_Items, 'Custom', '192.5')
Assert-Equal 'AudioVBRCalculator parses dot input invariant' $vbrDot '6.01562'
$vbrComma = [Generate.Audio.Quality]::AudioVBRCalculator($true, 'Vorbis', $A.Audio_Quality_Items, 'Custom', '192,5')
Assert-Equal 'AudioVBRCalculator keeps de-DE comma input working' $vbrComma '6.01562'

[Analyze.FFprobe]::inputSize = '123456'
[Analyze.FFprobe]::inputDuration = '1.500000'
$autoVideoKbps = [Generate.Video.Quality]::VideoBitRateCalculator('mp4', 'Video', 'x264', 'video', 'N/A')
Assert-Equal 'VideoBitRateCalculator parses decimal duration invariant' $autoVideoKbps '658K'

# ------------------------- CRF textbox / slider handlers -------------------------
$mAxiom = [System.Runtime.Serialization.FormatterServices]::GetUninitializedObject([Axiom.MainWindow])
$textChanged = [Axiom.MainWindow].GetMethod('tbxVideo_CRF_TextChanged', [Reflection.BindingFlags]'Instance,NonPublic')
$sliderChanged = [Axiom.MainWindow].GetMethod('slVideo_CRF_ValueChanged', [Reflection.BindingFlags]'Instance,NonPublic')

$V.Video_CRF_Text = '23.5'
$V.Video_CRF_Value = $null
$textChanged.Invoke($mAxiom, [object[]]@($null, $null))
Assert-True 'CRF textbox parses dot input under de-DE' ($null -ne $V.Video_CRF_Value -and [Math]::Abs([double]$V.Video_CRF_Value - 23.5) -lt 0.0001) ("value: $($V.Video_CRF_Value)")

$V.Video_CRF_Text = '23,5'
$V.Video_CRF_Value = $null
$textChanged.Invoke($mAxiom, [object[]]@($null, $null))
Assert-True 'CRF textbox still accepts comma input under de-DE' ($null -ne $V.Video_CRF_Value -and [Math]::Abs([double]$V.Video_CRF_Value - 23.5) -lt 0.0001) ("value: $($V.Video_CRF_Value)")

$V.Video_CRF_Value = 23.5
$crfArgs = [System.Windows.RoutedPropertyChangedEventArgs[double]]::new(0, 23.5)
$sliderChanged.Invoke($mAxiom, [object[]]@($null, $crfArgs))
Assert-Equal 'CRF slider writes dot decimal to textbox' $V.Video_CRF_Text '23.5'

# ------------------------- Optional real encode -------------------------
if ($ffmpegPath) {
    $dir = Join-Path $env:TEMP ("axiom-locale-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    try {
        $in = Join-Path $dir 'source.mp4'
        $out = Join-Path $dir 'out.mp4'

        & $ffmpegPath -hide_banner -loglevel error -y -f lavfi -i 'testsrc2=size=96x64:rate=10:duration=1.5' -f lavfi -i 'sine=frequency=440:sample_rate=48000:duration=1.5' -c:v libx264 -pix_fmt yuv420p -c:a aac -b:a 128k $in
        if ($LASTEXITCODE -ne 0) { throw 'ffmpeg failed to create the locale test source' }

        Set-VideoVmState $in $out
        [Analyze.FFprobe]::inputFrameRate = '30000/1001'
        [Analyze.FFprobe]::inputDuration = '1.500000'
        [Analyze.FFprobe]::inputSize = '123456'
        [Analyze.FFprobe]::inputAudioBitRate = '192000'
        Set-LocaleSensitiveFilters
        [Filters.Video]::vFiltersList.Clear()
        [Filters.Audio]::aFiltersList.Clear()

        $realArgs = [Generate.FFmpeg]::Generate_SingleArgs()
        Assert-True 'Real encode command has no comma decimal tokens' ($realArgs -notmatch '[0-9],[0-9]') ("command: $realArgs")

        $cmdFile = Join-Path $dir 'run.cmd'
        $logFile = Join-Path $dir 'ffmpeg.log'
        [IO.File]::WriteAllText($cmdFile, "@echo off`r`n" + $realArgs + " > `"$logFile`" 2>&1`r`n", [Text.Encoding]::Default)
        $p = Start-Process -FilePath 'cmd.exe' -ArgumentList @('/d','/s','/c',"`"$cmdFile`"") -Wait -PassThru -NoNewWindow
        $logTail = ''
        if (Test-Path -LiteralPath $logFile) {
            $logTail = (Get-Content -LiteralPath $logFile -Encoding Default | Select-Object -Last 5) -join ' | '
        }
        Assert-True 'Real ffmpeg encode exits 0 under de-DE' ($p.ExitCode -eq 0 -and (Test-Path -LiteralPath $out)) ("exit=$($p.ExitCode); log=$logTail")

        if ((Test-Path -LiteralPath $out) -and $ffprobePath) {
            $probe = (& $ffprobePath -hide_banner -v error -show_entries stream=codec_name -of csv=p=0 $out) -join "`n"
            Assert-True 'Encoded output contains h264 and aac streams' ($probe -match 'h264' -and $probe -match 'aac') ("probe=$probe")
        }
    } catch {
        $script:failures++
        Write-Host ("FAIL  real encode threw: {0}" -f $_.Exception.Message)
    } finally {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
} else {
    Write-Host 'SKIP  real ffmpeg encode (ffmpeg not found; pass -FFmpeg or add it to PATH)'
}

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0