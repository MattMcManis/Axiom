# Stream copy cutting - regression tests (upstream issue #68)
#
# Axiom emitted output-side "-ss <start> -to <end>" for every codec. With
# "-c:v copy" on FFmpeg 8 that combination exits 0 but writes an empty file
# (262 bytes, duration N/A). Stream copy now seeks on the input ("-ss" before
# "-i") and passes "-t <end - start>" instead of output-side "-to".
# Re-encoding keeps the existing output-side "-ss/-to" behavior.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\cut-stream-copy.ps1
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\cut-stream-copy.ps1 -FFmpeg C:\ffmpeg\bin\ffmpeg.exe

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
$M = [ViewModel.VM]::MainView
$F = [ViewModel.VM]::FormatView
$V = [ViewModel.VM]::VideoView
$A = [ViewModel.VM]::AudioView
$S = [ViewModel.VM]::SubtitleView

function Assert-Equal([string]$Name, [string]$Actual, [string]$Expected) {
    $script:total++
    if ($Actual -ceq $Expected) { Write-Host ("PASS  {0}" -f $Name) }
    else { $script:failures++; Write-Host ("FAIL  {0}" -f $Name); Write-Host ("      expected: {0}" -f $Expected); Write-Host ("      actual  : {0}" -f $Actual) }
}
function Assert-True([string]$Name, [bool]$Condition, [string]$Detail = '') {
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

# ------------------------- Cut helper methods -------------------------
$cutStart = [Generate.Format]::CutStartInput('Yes', '00', '00', '02', '000', '')
Assert-Equal 'CutStartInput emits -ss' $cutStart '-ss 00:00:02.000'
Assert-Equal 'CutStartInput is empty when cut is off' ([Generate.Format]::CutStartInput('No', '00', '00', '02', '000', '')) ''

$cutDuration = [Generate.Format]::CutDuration('D:\videos\sample.mp4', $false, 'Video', 'Yes', '00', '00', '02', '000', '', '00', '00', '04', '000', '')
Assert-Equal 'CutDuration emits end minus start' $cutDuration '-t 2'
Assert-Equal 'CutDuration is empty when cut is off' ([Generate.Format]::CutDuration('D:\videos\sample.mp4', $false, 'Video', 'No', '00', '00', '02', '000', '', '00', '00', '04', '000', '')) ''
Assert-Equal 'CutDuration is empty when end is before start' ([Generate.Format]::CutDuration('D:\videos\sample.mp4', $false, 'Video', 'Yes', '00', '00', '04', '000', '', '00', '00', '02', '000', '')) ''
Assert-Equal 'CutDuration is empty for image media type' ([Generate.Format]::CutDuration('D:\videos\sample.mp4', $false, 'Image', 'Yes', '00', '00', '02', '000', '', '00', '00', '04', '000', '')) ''

# Output-side helpers stay unchanged for re-encoding
Assert-Equal 'CutStart still emits output -ss' ([Generate.Format]::CutStart('D:\in.mp4', $false, 'Yes', '00', '00', '02', '000', '')) '-ss 00:00:02.000'
Assert-Equal 'CutEnd still emits output -to' ([Generate.Format]::CutEnd('D:\in.mp4', $false, 'Video', 'Yes', '00', '00', '04', '000', '')) '-to 00:00:04.000'

# ------------------------- Generated FFmpeg command -------------------------
function Get-CutArgs([string]$Codec, [string]$InputPath, [string]$OutputPath, [bool]$CutEnabled = $true) {
    [Axiom.MainWindow]::ClearGlobalVariables()
    $M.Batch_IsChecked = $false
    $M.AutoSortScript_IsChecked = $false
    $M.Input_Text = $InputPath
    $M.Output_Text = $OutputPath

    $F.Format_Container_SelectedItem = 'mp4'
    [Controls.Format.Controls]::FormatControls('mp4')
    $V.Video_Codec_SelectedItem = $Codec
    [Controls.Video.Controls]::CodecControls($Codec)
    if ($Codec -eq 'Copy') {
        $V.Video_Quality_SelectedItem = 'Auto'
        $V.Video_Pass_SelectedItem = 'auto'
    } else {
        $V.Video_Quality_SelectedItem = 'High'
        [Controls.Video.Controls]::EncodingPassControls()
        $V.Video_Pass_SelectedItem = '1 Pass'
        $V.Video_CRF_Text = ''
        $V.Video_BitRate_Text = ''
        $V.Video_VBR_IsChecked = $false
    }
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

    $F.Format_Cut_SelectedItem = $(if ($CutEnabled) { 'Yes' } else { 'No' })
    $F.Format_MediaType_SelectedItem = 'Video'
    $F.Format_CutStart_Hours_Text = '00'
    $F.Format_CutStart_Minutes_Text = '00'
    $F.Format_CutStart_Seconds_Text = '02'
    $F.Format_CutStart_Milliseconds_Text = '000'
    $F.Format_FrameStart_Text = ''
    $F.Format_CutEnd_Hours_Text = '00'
    $F.Format_CutEnd_Minutes_Text = '00'
    $F.Format_CutEnd_Seconds_Text = '04'
    $F.Format_CutEnd_Milliseconds_Text = '000'
    $F.Format_FrameEnd_Text = ''

    [Axiom.MainWindow]::inputExt = '.mp4'
    [Axiom.MainWindow]::outputFileName_Original = [IO.Path]::GetFileNameWithoutExtension($OutputPath)
    [Controls.Format.Controls]::OutputFormatExt()
    return [Generate.FFmpeg]::Generate_SingleArgs()
}

$copyArgs = Get-CutArgs 'Copy' 'D:\videos\sample.mp4' 'D:\out\sample.mp4'
$iPos = $copyArgs.IndexOf('-i "D:\videos\sample.mp4"', [StringComparison]::Ordinal)
$ssPos = $copyArgs.IndexOf('-ss 00:00:02.000', [StringComparison]::Ordinal)
$ssLast = $copyArgs.LastIndexOf('-ss ', [StringComparison]::Ordinal)
Assert-Contains 'copy cut seeks on the input' $copyArgs '-ss 00:00:02.000'
Assert-True 'copy cut places -ss before -i' ($ssPos -ge 0 -and $iPos -ge 0 -and $ssPos -lt $iPos) ("(ss=$ssPos i=$iPos)")
Assert-True 'copy cut has no -ss after -i' ($ssLast -ge 0 -and $ssLast -lt $iPos) ("(ssLast=$ssLast i=$iPos)")
Assert-Contains 'copy cut uses -t duration' $copyArgs '-t 2'
Assert-NotContains 'copy cut has no output-side -to' $copyArgs '-to '
Assert-Contains 'copy cut still stream copies' $copyArgs '-c:v copy'

$reencodeArgs = Get-CutArgs 'x264' 'D:\videos\sample.mp4' 'D:\out\sample.mp4'
$iPosRe = $reencodeArgs.IndexOf('-i "D:\videos\sample.mp4"', [StringComparison]::Ordinal)
$ssPosRe = $reencodeArgs.IndexOf('-ss 00:00:02.000', [StringComparison]::Ordinal)
Assert-True 're-encode cut keeps -ss after -i' ($ssPosRe -gt $iPosRe) ("(ss=$ssPosRe i=$iPosRe)")
Assert-Contains 're-encode cut keeps -to end time' $reencodeArgs '-to 00:00:04.000'
Assert-NotContains 're-encode cut has no -t duration' $reencodeArgs '-t 2'

$noCutCopyArgs = Get-CutArgs 'Copy' 'D:\videos\sample.mp4' 'D:\out\sample.mp4' $false
Assert-NotContains 'copy without cut has no -ss' $noCutCopyArgs '-ss '
Assert-NotContains 'copy without cut has no -t' $noCutCopyArgs '-t '
Assert-NotContains 'copy without cut has no -to' $noCutCopyArgs '-to '

# ------------------------- Optional real ffmpeg run (when available) -------------------------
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
    $dir = Join-Path $env:TEMP ("axiom-cut-copy-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    try {
        $src = Join-Path $dir 'source.mp4'
        & $ffmpegPath -hide_banner -loglevel error -y -f lavfi -i 'testsrc=duration=10:size=160x120:rate=10' -c:v libx264 -g 50 -keyint_min 50 -sc_threshold 0 -pix_fmt yuv420p -an $src
        Assert-True 'ffmpeg creates the 10 second test source' ($LASTEXITCODE -eq 0) ''

        $copyDst = Join-Path $dir 'copy-cut.mp4'
        $copyCmd = Get-CutArgs 'Copy' $src $copyDst
        $tokens = @([regex]::Matches($copyCmd.Trim(), '"([^"]*)"|(\S+)') | ForEach-Object {
            if ($_.Groups[1].Success) { $_.Groups[1].Value } else { $_.Groups[2].Value }
        })
        $ffArgs = @($tokens | Select-Object -Skip 1)
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        & $ffmpegPath @ffArgs 2>$null | Out-Null
        $copyExit = $LASTEXITCODE
        $ErrorActionPreference = $prevEap
        Assert-Equal 'FFmpeg accepts the stream copy cut command' ([string]$copyExit) '0'
        Assert-True 'stream copy cut output exists and is not empty' ((Test-Path -LiteralPath $copyDst) -and ((Get-Item -LiteralPath $copyDst).Length -gt 1000)) ''
        if (Test-Path -LiteralPath $copyDst) {
            $copyDurationText = (& $ffprobePath -hide_banner -v error -show_entries format=duration -of default=nw=1:nk=1 $copyDst) -join ''
            $copyDuration = 0.0
            $parsed = [double]::TryParse($copyDurationText.Trim(), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$copyDuration)
            Assert-True 'stream copy cut has a valid duration' ($parsed -and $copyDuration -gt 1.5 -and $copyDuration -lt 3.5) ("(duration='$copyDurationText')")
            $copyProbe = (& $ffprobePath -hide_banner -v error -select_streams v:0 -show_entries stream=codec_name,nb_frames -of default=nw=1 $copyDst) -join "`n"
            Assert-Contains 'stream copy cut keeps the H.264 stream' $copyProbe 'codec_name=h264'
            Assert-True 'stream copy cut contains video frames' ($copyProbe -match 'nb_frames=\d+' -and $copyProbe -notmatch 'nb_frames=0(\s|$)') ("($copyProbe)")
        }

        $reencodeDst = Join-Path $dir 'reencode-cut.mp4'
        $reencodeCmd = Get-CutArgs 'x264' $src $reencodeDst
        $reencodeTokens = @([regex]::Matches($reencodeCmd.Trim(), '"([^"]*)"|(\S+)') | ForEach-Object {
            if ($_.Groups[1].Success) { $_.Groups[1].Value } else { $_.Groups[2].Value }
        })
        $reencodeFFArgs = @($reencodeTokens | Select-Object -Skip 1)
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        & $ffmpegPath @reencodeFFArgs 2>$null | Out-Null
        $reExit = $LASTEXITCODE
        $ErrorActionPreference = $prevEap
        Assert-Equal 'FFmpeg accepts the re-encode cut command' ([string]$reExit) '0'
        if (Test-Path -LiteralPath $reencodeDst) {
            $reDurationText = (& $ffprobePath -hide_banner -v error -show_entries format=duration -of default=nw=1:nk=1 $reencodeDst) -join ''
            $reDuration = 0.0
            $reParsed = [double]::TryParse($reDurationText.Trim(), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$reDuration)
            Assert-True 're-encode cut keeps the exact 2 second duration' ($reParsed -and $reDuration -gt 1.9 -and $reDuration -lt 2.1) ("(duration='$reDurationText')")
        }
    } catch {
        $script:failures++
        Write-Host ("FAIL  real ffmpeg run threw: {0}" -f $_.Exception.Message)
    } finally {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
} else {
    Write-Host 'SKIP  real ffmpeg run (ffmpeg / ffprobe not found)'
}

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0
