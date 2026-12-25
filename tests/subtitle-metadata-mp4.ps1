# Subtitle metadata with MP4/MOV Text - regression tests (upstream issue #76)
#
# Muxing external subtitles into MP4 used stream-specific "-map_metadata:s:v 0"
# maps, which copy input global metadata into stream metadata and drop the
# original video/audio language and title. Subtitle/audio language choices were
# also emitted as 2-letter codes, which the MP4 muxer ignores (needs ISO 639-2).
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\subtitle-metadata-mp4.ps1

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

# ------------------------- Language metadata lists -------------------------
foreach ($entry in $S.Subtitle_Metadata_Language_Items) {
    if ($entry.Name -ne 'none') {
        Assert-True ("subtitle language {0} uses ISO 639-2 ({1})" -f $entry.Name, $entry.Param) ($entry.Param -match '^[a-z]{3}$') ("Param: $($entry.Param)")
    }
}
foreach ($entry in $A.Audio_Metadata_Language_Items) {
    if ($entry.Name -ne 'none') {
        Assert-True ("audio language {0} uses ISO 639-2 ({1})" -f $entry.Name, $entry.Param) ($entry.Param -match '^[a-z]{3}$') ("Param: $($entry.Param)")
    }
}
Assert-Equal 'subtitle English param' (($S.Subtitle_Metadata_Language_Items | Where-Object { $_.Name -eq 'English' }).Param) 'eng'
Assert-Equal 'subtitle Dutch param' (($S.Subtitle_Metadata_Language_Items | Where-Object { $_.Name -eq 'Dutch' }).Param) 'nld'
Assert-Equal 'audio English param' (($A.Audio_Metadata_Language_Items | Where-Object { $_.Name -eq 'English' }).Param) 'eng'
Assert-Equal 'audio Dutch param' (($A.Audio_Metadata_Language_Items | Where-Object { $_.Name -eq 'Dutch' }).Param) 'nld'

# ------------------------- Generated FFmpeg command -------------------------
function Set-SubtitleMuxState([string]$InputPath, [string]$OutputPath, [string]$Sub1, [string]$Sub2) {
    $asm.GetType('Axiom.MainWindow').GetMethod('ClearGlobalVariables').Invoke($null, @())
    $M.Batch_IsChecked = $false
    $M.AutoSortScript_IsChecked = $false
    $M.Input_Text = $InputPath
    $M.Output_Text = $OutputPath
    $F.Format_Container_SelectedItem = 'mp4'
    [Controls.Format.Controls]::FormatControls('mp4')

    $V.Video_Codec_SelectedItem = 'Copy'
    [Controls.Video.Controls]::CodecControls('Copy')
    $V.Video_Quality_SelectedItem = 'Auto'
    $V.Video_HWAccel_SelectedItem = 'Off'

    $A.Audio_Codec_SelectedItem = 'Copy'
    [Controls.Audio.Controls]::CodecControls('Copy')
    $A.Audio_Quality_SelectedItem = 'Auto'
    $A.Audio_Stream_SelectedItem = 'all'

    $S.Subtitle_Codec_SelectedItem = 'MOV Text'
    [Controls.Subtitles.Controls]::CodecControls('MOV Text')
    $S.Subtitle_Stream_SelectedItem = 'mux'

    [Generate.Subtitle.Subtitle]::subtitleFilePathsList.Clear()
    [Generate.Subtitle.Subtitle]::subtitleFilePathsList.Add([Axiom.MainWindow]::WrapWithQuotes($Sub1))
    [Generate.Subtitle.Subtitle]::subtitleFilePathsList.Add([Axiom.MainWindow]::WrapWithQuotes($Sub2))

    $S.Subtitle_ListView_Items.Clear()
    $S.Subtitle_ListView_Items.Add((Split-Path $Sub1 -Leaf))
    $S.Subtitle_ListView_Items.Add((Split-Path $Sub2 -Leaf))
    $S.Subtitle_ListView_SelectedItems.Clear()
    $S.Subtitle_ListView_SelectedItems.Add((Split-Path $Sub2 -Leaf))

    [Generate.Subtitle.Metadata]::titleList.Clear()
    [Generate.Subtitle.Metadata]::titleList.Add('English')
    [Generate.Subtitle.Metadata]::titleList.Add('Nederlands')
    [Generate.Subtitle.Metadata]::languageList.Clear()
    [Generate.Subtitle.Metadata]::languageList.Add('English')
    [Generate.Subtitle.Metadata]::languageList.Add('Dutch')

    [Axiom.MainWindow]::inputExt = '.mkv'
    [Axiom.MainWindow]::outputFileName_Original = [IO.Path]::GetFileNameWithoutExtension($OutputPath)
    return [Generate.FFmpeg]::Generate_SingleArgs()
}

$argsText = Set-SubtitleMuxState 'D:\in\video.mkv' 'D:\out\video.mp4' 'D:\subs\sub1.srt' 'D:\subs\sub2.srt'
$flat = ($argsText -replace '\s+', ' ').Trim()

Assert-Contains 'mux keeps container metadata' $flat '-map_metadata 0'
Assert-NotContains 'no broken video stream metadata map' $flat '-map_metadata:s:v'
Assert-NotContains 'no broken audio stream metadata map' $flat '-map_metadata:s:a'
Assert-NotContains 'no broken subtitle stream metadata map' $flat '-map_metadata:s:s'
Assert-Contains 'video codec is copy' $flat '-c:v copy'
Assert-Contains 'audio codec is copy' $flat '-c:a copy'
Assert-Contains 'subtitle codec is mov_text' $flat '-c:s mov_text'
Assert-Contains 'subtitle input 1' $flat '-i "D:\subs\sub1.srt"'
Assert-Contains 'subtitle input 2' $flat '-i "D:\subs\sub2.srt"'
Assert-Contains 'subtitle map 1' $flat '-map 1:s?'
Assert-Contains 'subtitle map 2' $flat '-map 2:s?'
Assert-Contains 'subtitle maps separated' $flat '-map 1:s? -map 2:s?'
Assert-Contains 'subtitle 0 metadata separated' $flat '-metadata:s:s:0 title="English" -metadata:s:s:0 language="eng"'
Assert-Contains 'subtitle 1 metadata separated' $flat '-metadata:s:s:1 title="Nederlands" -metadata:s:s:1 language="nld"'
Assert-Contains 'default subtitle flag' $flat '-disposition:s:1 default'
Assert-Contains 'subtitle 0 title' $flat '-metadata:s:s:0 title="English"'
Assert-Contains 'subtitle 0 language eng' $flat '-metadata:s:s:0 language="eng"'
Assert-Contains 'subtitle 1 title' $flat '-metadata:s:s:1 title="Nederlands"'
Assert-Contains 'subtitle 1 language nld' $flat '-metadata:s:s:1 language="nld"'
Assert-NotContains 'no 2-letter subtitle English code' $flat 'language="en"'
Assert-NotContains 'no 2-letter subtitle Dutch code' $flat 'language="nl"'

# MKV still uses -map_metadata 0 for subtitle mux
$F.Format_Container_SelectedItem = 'mkv'
[Controls.Format.Controls]::FormatControls('mkv')
$S.Subtitle_Codec_SelectedItem = 'SRT'
[Controls.Subtitles.Controls]::CodecControls('SRT')
$M.Output_Text = 'D:\out\video.mkv'
$mkvText = [Generate.FFmpeg]::Generate_SingleArgs()
Assert-Contains 'mkv subtitle mux uses map_metadata 0' ($mkvText -replace '\s+',' ') '-map_metadata 0'

# Audio mux still uses -map_metadata 0 and no broken stream-specific maps
$asm.GetType('Axiom.MainWindow').GetMethod('ClearGlobalVariables').Invoke($null, @())
$M.Batch_IsChecked = $false
$M.Input_Text = 'D:\in\video.mkv'
$M.Output_Text = 'D:\out\video.mp4'
$F.Format_Container_SelectedItem = 'mp4'
[Controls.Format.Controls]::FormatControls('mp4')
$V.Video_Codec_SelectedItem = 'Copy'
[Controls.Video.Controls]::CodecControls('Copy')
$V.Video_Quality_SelectedItem = 'Auto'
$V.Video_HWAccel_SelectedItem = 'Off'
$A.Audio_Codec_SelectedItem = 'Copy'
[Controls.Audio.Controls]::CodecControls('Copy')
$A.Audio_Quality_SelectedItem = 'Auto'
$A.Audio_Stream_SelectedItem = 'mux'
$S.Subtitle_Stream_SelectedItem = 'none'
$S.Subtitle_Codec_SelectedItem = 'None'
[Generate.Audio.Audio]::audioFilePathsList.Clear()
[Generate.Audio.Audio]::audioFilePathsList.Add([Axiom.MainWindow]::WrapWithQuotes('D:\in\extra.aac'))
[Axiom.MainWindow]::inputExt = '.mkv'
[Axiom.MainWindow]::outputFileName_Original = 'video'
$audioMuxFlat = ([Generate.FFmpeg]::Generate_SingleArgs() -replace '\s+',' ').Trim()
Assert-Contains 'audio mux uses map_metadata 0' $audioMuxFlat '-map_metadata 0'
Assert-NotContains 'audio mux has no broken stream map' $audioMuxFlat '-map_metadata:s:'

# ------------------------- Optional real encode (when ffmpeg is on PATH) -------------------------
$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
$ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
if ($ffmpeg -and $ffprobe) {
    $dir = Join-Path $env:TEMP ("axiom-submeta-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    try {
        $src = Join-Path $dir 'sample.mkv'
        $sub1 = Join-Path $dir 'sub1.srt'
        $sub2 = Join-Path $dir 'sub2.srt'
        $out = Join-Path $dir 'out.mp4'
        & $ffmpeg.Source -hide_banner -loglevel error -y -f lavfi -i 'color=c=black:s=64x64:r=5:d=0.4' -f lavfi -i 'sine=frequency=440:duration=0.4:sample_rate=48000' -map 0:v -map 1:a -c:v libx264 -c:a aac -metadata:s:v:0 language=eng -metadata:s:v:0 title="Video Title" -metadata:s:a:0 language=eng -metadata:s:a:0 title="Audio Title" -metadata title="Container Title" $src
        if ($LASTEXITCODE -ne 0) { throw 'ffmpeg failed to create sample mkv' }
        "[Script Info]`nTitle: one`n`n1`n00:00:00,000 --> 00:00:01,000`nHello`n" | Set-Content -Encoding ASCII $sub1
        "[Script Info]`nTitle: two`n`n1`n00:00:00,000 --> 00:00:01,000`nWereld`n" | Set-Content -Encoding ASCII $sub2

        $cmd = Set-SubtitleMuxState $src $out $sub1 $sub2
        & cmd.exe /d /s /c $cmd
        Assert-True 'ffmpeg muxed subtitles exit code 0' ($LASTEXITCODE -eq 0) ''
        if ($LASTEXITCODE -eq 0) {
            $probe = (& $ffprobe.Source -hide_banner -v error -show_entries format_tags:stream=index,codec_type:stream_tags -of default=nw=1 $out) -join "`n"
            Assert-Contains 'output has container title' $probe 'TAG:title=Container Title'
            $vLang = (& $ffprobe.Source -hide_banner -v error -select_streams v:0 -show_entries stream_tags=language -of default=nw=1:nk=1 $out | Out-String).Trim()
            $aLang = (& $ffprobe.Source -hide_banner -v error -select_streams a:0 -show_entries stream_tags=language -of default=nw=1:nk=1 $out | Out-String).Trim()
            $s0Lang = (& $ffprobe.Source -hide_banner -v error -select_streams s:0 -show_entries stream_tags=language -of default=nw=1:nk=1 $out | Out-String).Trim()
            Assert-Equal 'video stream language preserved' $vLang 'eng'
            Assert-Equal 'audio stream language preserved' $aLang 'eng'
            Assert-Equal 'subtitle 0 language eng' $s0Lang 'eng'
            Assert-Contains 'video stream title preserved' $probe 'TAG:name=Video Title'
            Assert-Contains 'audio stream title preserved' $probe 'TAG:name=Audio Title'
            Assert-Contains 'audio stream language tag present' $probe 'TAG:language=eng'
            Assert-Contains 'subtitle 0 title' $probe 'TAG:name=English'
            Assert-Contains 'subtitle 1 title' $probe 'TAG:name=Nederlands'
            Assert-Contains 'subtitle 1 language nld' $probe 'TAG:language=nld'
            $streams = (& $ffprobe.Source -hide_banner -v error -show_entries stream=codec_type -of csv=p=0 $out) -join ','
            Assert-Equal 'output stream types' $streams 'video,audio,subtitle,subtitle'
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