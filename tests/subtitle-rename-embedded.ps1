# Rename embedded subtitle titles - regression tests (upstream issue #63)
#
# Axiom can rename subtitle tracks already embedded in the input file while
# remuxing (Subtitle Codec Copy, Stream all) via -metadata:s:s:N title=...
# The Subtitle tab "Rename" box accepts one entry per line: INDEX=Title or
# INDEX=lang|Title (optional ISO 639-2 language code).
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\subtitle-rename-embedded.ps1
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\subtitle-rename-embedded.ps1 -Exe <path\to\Axiom.exe>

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
$asm = [Reflection.Assembly]::LoadFrom($Exe)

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

# ------------------------- ViewModel defaults -------------------------
Assert-Equal 'Rename text defaults to empty' $S.Subtitle_Metadata_Embedded_Titles_Text ''
Assert-True 'Rename box defaults to disabled' (-not [bool]$S.Subtitle_Metadata_Embedded_Titles_IsEnabled) ''

# ------------------------- Parser -------------------------
$Meta = [Generate.Subtitle.Metadata]
Assert-Equal 'empty spec emits nothing' ($Meta::Embedded('')) ''
Assert-Equal 'whitespace spec emits nothing' ($Meta::Embedded("   `n  `n")) ''
Assert-Equal 'single track title' ($Meta::Embedded('0=Spanish')) '-metadata:s:s:0 title="Spanish"'
Assert-Equal 'two tracks on separate lines' ($Meta::Embedded("0=Spanish`n1=English")) '-metadata:s:s:0 title="Spanish" -metadata:s:s:1 title="English"'
Assert-Equal 'tracks sorted by index' ($Meta::Embedded("2=Third`n0=First`n1=Second")) '-metadata:s:s:0 title="First" -metadata:s:s:1 title="Second" -metadata:s:s:2 title="Third"'
Assert-Equal 'blank, comment and malformed lines ignored' ($Meta::Embedded("`n# comment`n0=Spanish`nbad=No`n-1=Bad`n=NoIndex`n3=`n1=English`n")) '-metadata:s:s:0 title="Spanish" -metadata:s:s:1 title="English"'
Assert-Equal 'duplicate index keeps last title' ($Meta::Embedded("0=First`n0=Second")) '-metadata:s:s:0 title="Second"'
Assert-Equal 'optional ISO 639-2 language before pipe' ($Meta::Embedded('0=spa|Spanish')) '-metadata:s:s:0 title="Spanish" -metadata:s:s:0 language="spa"'
Assert-Equal 'spaces around index and language are trimmed' ($Meta::Embedded(' 0 = spa | Spanish Subs ')) '-metadata:s:s:0 title="Spanish Subs" -metadata:s:s:0 language="spa"'
Assert-Equal 'non-language pipe stays in title' ($Meta::Embedded('1=Spanish|Sub')) '-metadata:s:s:1 title="Spanish|Sub"'
Assert-Equal 'four-letter pipe prefix stays in title' ($Meta::Embedded('0=engx|Title')) '-metadata:s:s:0 title="engx|Title"'
Assert-Equal 'language code is lowercased' ($Meta::Embedded('0=SPA|Spanish')) '-metadata:s:s:0 title="Spanish" -metadata:s:s:0 language="spa"'
Assert-Equal 'quotes in title are replaced' ($Meta::Embedded('0=My "Best" Subs')) '-metadata:s:s:0 title="My ''Best'' Subs"'
Assert-Equal 'unicode title is preserved' ($Meta::Embedded('0=Español 字幕')) '-metadata:s:s:0 title="Español 字幕"'
Assert-Equal 'carriage return lines are parsed' ($Meta::Embedded("0=First`r`n1=Second`r`n")) '-metadata:s:s:0 title="First" -metadata:s:s:1 title="Second"'
Assert-Equal 'title containing equals sign is preserved' ($Meta::Embedded('0=Part=Two')) '-metadata:s:s:0 title="Part=Two"'

# ------------------------- UI enable state -------------------------
$updateEnabled = $asm.GetType('Axiom.MainWindow').GetMethod('UpdateEmbeddedTitleMetadataEnabled', [Reflection.BindingFlags]'Static,NonPublic')
Assert-True 'enable-state helper exists' ($null -ne $updateEnabled) ''

$S.Subtitle_Codec_SelectedItem = 'Copy'
$S.Subtitle_Stream_SelectedItem = 'all'
$updateEnabled.Invoke($null, @())
Assert-True 'Copy + all enables Rename box' ([bool]$S.Subtitle_Metadata_Embedded_Titles_IsEnabled) ''

$S.Subtitle_Stream_SelectedItem = 'mux'
$updateEnabled.Invoke($null, @())
Assert-True 'Copy + mux disables Rename box' (-not [bool]$S.Subtitle_Metadata_Embedded_Titles_IsEnabled) ''
$S.Subtitle_Stream_SelectedItem = 'none'
$updateEnabled.Invoke($null, @())
Assert-True 'Copy + none disables Rename box' (-not [bool]$S.Subtitle_Metadata_Embedded_Titles_IsEnabled) ''
$S.Subtitle_Stream_SelectedItem = 'all'
$S.Subtitle_Codec_SelectedItem = 'Burn'
$updateEnabled.Invoke($null, @())
Assert-True 'Burn + all disables Rename box' (-not [bool]$S.Subtitle_Metadata_Embedded_Titles_IsEnabled) ''
$S.Subtitle_Codec_SelectedItem = 'None'
$updateEnabled.Invoke($null, @())
Assert-True 'None + all disables Rename box' (-not [bool]$S.Subtitle_Metadata_Embedded_Titles_IsEnabled) ''
$S.Subtitle_Codec_SelectedItem = 'Copy'
$S.Subtitle_Stream_SelectedItem = 'all'
$updateEnabled.Invoke($null, @())
Assert-True 'returning to Copy + all re-enables Rename box' ([bool]$S.Subtitle_Metadata_Embedded_Titles_IsEnabled) ''

# ------------------------- Generated FFmpeg command -------------------------
function Set-SubtitleRenameState([string]$InputPath, [string]$OutputPath, [string]$Spec, [string]$Stream = 'all', [string]$Codec = 'Copy') {
    $asm.GetType('Axiom.MainWindow').GetMethod('ClearGlobalVariables').Invoke($null, @())
    $M.Batch_IsChecked = $false
    $M.AutoSortScript_IsChecked = $false
    $M.Input_Text = $InputPath
    $M.Output_Text = $OutputPath
    $F.Format_Container_SelectedItem = 'mkv'
    [Controls.Format.Controls]::FormatControls('mkv')

    $V.Video_Codec_SelectedItem = 'Copy'
    [Controls.Video.Controls]::CodecControls('Copy')
    $V.Video_Quality_SelectedItem = 'Auto'
    $V.Video_HWAccel_SelectedItem = 'Off'

    $A.Audio_Codec_SelectedItem = 'Copy'
    [Controls.Audio.Controls]::CodecControls('Copy')
    $A.Audio_Quality_SelectedItem = 'Auto'
    $A.Audio_Stream_SelectedItem = 'all'

    $S.Subtitle_Codec_SelectedItem = $Codec
    [Controls.Subtitles.Controls]::CodecControls($Codec)
    $S.Subtitle_Stream_SelectedItem = $Stream
    $S.Subtitle_Metadata_Embedded_Titles_Text = $Spec
    $updateEnabled.Invoke($null, @())

    [Axiom.MainWindow]::inputExt = '.mkv'
    [Axiom.MainWindow]::outputFileName_Original = [IO.Path]::GetFileNameWithoutExtension($OutputPath)
    return [Generate.FFmpeg]::Generate_SingleArgs()
}

$cmdText = Set-SubtitleRenameState 'D:\in\video.mkv' 'D:\out\video.mkv' "0=Spanish`n1=spa|English SDH"
$flat = ($cmdText -replace '\s+', ' ').Trim()

Assert-Contains 'remux copies video' $flat '-c:v copy'
Assert-Contains 'remux copies audio' $flat '-c:a copy'
Assert-Contains 'remux copies subtitles' $flat '-c:s copy'
Assert-Contains 'remux maps all embedded subtitles' $flat '-map 0:s?'
Assert-Contains 'remux keeps container metadata' $flat '-map_metadata 0'
Assert-Contains 'subtitle 0 renamed' $flat '-metadata:s:s:0 title="Spanish"'
Assert-Contains 'subtitle 1 renamed' $flat '-metadata:s:s:1 title="English SDH"'
Assert-Contains 'subtitle 1 language set' $flat '-metadata:s:s:1 language="spa"'
Assert-Contains 'subtitle metadata arguments are space separated' $flat '-metadata:s:s:0 title="Spanish" -metadata:s:s:1 title="English SDH" -metadata:s:s:1 language="spa"'
Assert-NotContains 'subtitle 0 language is not invented' $flat '-metadata:s:s:0 language='
Assert-NotContains 'no CRF option for copy remux' $flat '-crf'
Assert-Contains 'writes mkv output' $flat '"D:\out\video.mkv"'

$emptyCmd = Set-SubtitleRenameState 'D:\in\video.mkv' 'D:\out\video.mkv' ''
$emptyFlat = ($emptyCmd -replace '\s+', ' ').Trim()
Assert-NotContains 'empty Rename box emits no subtitle metadata' $emptyFlat '-metadata:s:s:'
Assert-Contains 'empty Rename box still copies subtitles' $emptyFlat '-c:s copy'

$noneCmd = Set-SubtitleRenameState 'D:\in\video.mkv' 'D:\out\video.mkv' '0=Spanish' 'none'
$noneFlat = ($noneCmd -replace '\s+', ' ').Trim()
Assert-NotContains 'Stream none ignores embedded title rename' $noneFlat '-metadata:s:s:'
Assert-Contains 'Stream none disables subtitles' $noneFlat '-sn'

# ------------------------- Optional real remux (when ffmpeg is on PATH) -------------------------
$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
$ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
if ($ffmpeg -and $ffprobe) {
    $dir = Join-Path $env:TEMP ("axiom-subrename-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    try {
        $src = Join-Path $dir 'source.mkv'
        $sub1 = Join-Path $dir 'sub1.srt'
        $sub2 = Join-Path $dir 'sub2.srt'
        "1`n00:00:00,000 --> 00:00:01,000`nHola`n" | Set-Content -Encoding ASCII $sub1
        "1`n00:00:00,000 --> 00:00:01,000`nHello`n" | Set-Content -Encoding ASCII $sub2
        & $ffmpeg.Source -hide_banner -loglevel error -y -f lavfi -i 'color=c=black:s=64x64:r=5:d=0.4' -f lavfi -i 'sine=frequency=440:duration=0.4:sample_rate=48000' -i $sub1 -i $sub2 -map 0:v -map 1:a -map 2:s -map 3:s -c:v libx264 -pix_fmt yuv420p -c:a aac -c:s srt -metadata:s:s:0 title="English" -metadata:s:s:0 language=eng -metadata:s:s:1 title="English" -metadata:s:s:1 language=eng $src
        Assert-True 'ffmpeg created sample mkv with two mislabeled subtitle tracks' ($LASTEXITCODE -eq 0) ''
        if ($LASTEXITCODE -eq 0) {
            $probeBefore = (& $ffprobe.Source -hide_banner -v error -select_streams s -show_entries stream=index:stream_tags=title,language -of default=nw=1 $src) -join "`n"
            Assert-True 'source starts with English title on both tracks' (($probeBefore -split "`n" | Where-Object { $_ -eq 'TAG:title=English' }).Count -eq 2) ("(probe: $probeBefore)")

            $out = Join-Path $dir 'renamed.mkv'
            $cmd = Set-SubtitleRenameState $src $out "0=Spanish`n1=spa|Spanish SDH"
            & cmd.exe /d /s /c $cmd
            Assert-True 'Axiom remux command exits 0' ($LASTEXITCODE -eq 0) ''
            if ($LASTEXITCODE -eq 0) {
                $s0 = (& $ffprobe.Source -hide_banner -v error -select_streams s:0 -show_entries stream=codec_name:stream_tags=title,language -of default=nw=1 $out) -join "`n"
                $s1 = (& $ffprobe.Source -hide_banner -v error -select_streams s:1 -show_entries stream=codec_name:stream_tags=title,language -of default=nw=1 $out) -join "`n"
                Assert-Contains 'subtitle 0 remains subrip' $s0 'codec_name=subrip'
                Assert-Contains 'subtitle 0 title is Spanish' $s0 'TAG:title=Spanish'
                Assert-Contains 'subtitle 0 original language preserved' $s0 'TAG:language=eng'
                Assert-Contains 'subtitle 1 remains subrip' $s1 'codec_name=subrip'
                Assert-Contains 'subtitle 1 title is Spanish SDH' $s1 'TAG:title=Spanish SDH'
                Assert-Contains 'subtitle 1 language is spa' $s1 'TAG:language=spa'
                Assert-NotContains 'subtitle 1 title no longer English' $s1 'TAG:title=English'
                $streams = (& $ffprobe.Source -hide_banner -v error -show_entries stream=codec_type -of csv=p=0 $out) -join ','
                Assert-Equal 'remux keeps video, audio and both subtitle streams' $streams 'video,audio,subtitle,subtitle'
            }
        }
    } catch {
        $script:failures++
        Write-Host ("FAIL  real remux threw: {0}" -f $_.Exception.Message)
    } finally {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
} else {
    Write-Host 'SKIP  real remux (ffmpeg / ffprobe not found on PATH)'
}

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0