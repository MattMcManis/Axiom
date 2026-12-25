# Burn embedded subtitles: Subtitle Codec Burn -> Stream "embedded 0".."embedded 9" (upstream issue #98)
#
# Covers the new Burn stream entries, generated subtitles filter with :si=N,
# unchanged external burn, single-file guard, and real FFmpeg encodes that burn
# two different internal subtitle tracks and check the rendered frame positions.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\subtitle-burn-embedded.ps1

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

# ------------------------- Burn stream list -------------------------
$S.Subtitle_Codec_SelectedItem = 'Burn'
[Controls.Subtitles.Controls]::CodecControls('Burn')
$streams = @($S.Subtitle_Stream_Items)
Assert-Equal 'Burn stream list count' ([string]$streams.Count) '12'
Assert-Equal 'Burn stream 0 is none' ([string]$streams[0]) 'none'
Assert-Equal 'Burn stream 1 is external' ([string]$streams[1]) 'external'
Assert-Equal 'Burn stream 2 is embedded 0' ([string]$streams[2]) 'embedded 0'
Assert-Equal 'Burn stream 11 is embedded 9' ([string]$streams[11]) 'embedded 9'
for ($i = 0; $i -le 9; $i++) {
    Assert-True ("Burn stream list contains embedded {0}" -f $i) ($streams -contains ("embedded {0}" -f $i)) ($streams -join ' | ')
}
Assert-Equal 'Burn codec keeps external as default stream' $S.Subtitle_Stream_SelectedItem 'external'
Assert-True 'Burn stream selector is enabled' ($S.Subtitle_Stream_IsEnabled -eq $true) ''
Assert-True 'Burn adds no -c:s codec' ([string]::IsNullOrEmpty($S.Subtitle_Codec)) "codec=[$($S.Subtitle_Codec)]"

function Set-VideoState([string]$InputPath, [string]$OutputPath, [string]$Stream, [string]$ExternalFile = '') {
    [Axiom.MainWindow]::ClearGlobalVariables()
    $M.Batch_IsChecked = $false
    $M.AutoSortScript_IsChecked = $false
    $M.Input_Text = $InputPath
    $M.Output_Text = $OutputPath
    $F.Format_MediaType_SelectedItem = 'Video'
    $F.Format_Container_SelectedItem = 'mkv'
    [Controls.Format.Controls]::FormatControls('mkv')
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
    [Controls.Audio.Controls]::CodecControls('None')
    $A.Audio_Stream_SelectedItem = 'none'
    $A.Audio_Quality_SelectedItem = 'None'

    $S.Subtitle_Codec_SelectedItem = 'Burn'
    [Controls.Subtitles.Controls]::CodecControls('Burn')
    $S.Subtitle_Stream_SelectedItem = $Stream

    [Generate.Subtitle.Subtitle]::subtitleFilePathsList.Clear()
    [Generate.Subtitle.Subtitle]::subtitleFileNamesList.Clear()
    $S.Subtitle_ListView_Items.Clear()
    $S.Subtitle_ListView_SelectedItems.Clear()
    if (-not [string]::IsNullOrEmpty($ExternalFile)) {
        [Generate.Subtitle.Subtitle]::subtitleFilePathsList.Add([Axiom.MainWindow]::WrapWithQuotes($ExternalFile))
        [Generate.Subtitle.Subtitle]::subtitleFileNamesList.Add([IO.Path]::GetFileName($ExternalFile))
        $S.Subtitle_ListView_Items.Add([IO.Path]::GetFileName($ExternalFile))
    }

    [Filters.Video]::vFiltersList.Clear()
    [Axiom.MainWindow]::inputExt = [IO.Path]::GetExtension($InputPath)
    [Axiom.MainWindow]::outputFileName_Original = [IO.Path]::GetFileNameWithoutExtension($OutputPath)
}

# ------------------------- Generated FFmpeg command -------------------------
Set-VideoState 'D:\videos\multi.mkv' 'D:\out\burn.mkv' 'embedded 0'
$args0 = ([Generate.FFmpeg]::Generate_SingleArgs() -replace '\s+', ' ').Trim()
Assert-Contains 'embedded 0 emits subtitles filter' $args0 "subtitles='D\:\\videos\\multi.mkv':si=0"
Assert-Contains 'embedded burn keeps -vf' $args0 '-vf "'
Assert-NotContains 'embedded 0 does not add subtitle input' $args0 '-i "D:\subs'
Assert-NotContains 'burn adds no subtitle codec' $args0 '-c:s'
Assert-NotContains 'burn adds no subtitle map' $args0 '-map 0:s?'

Set-VideoState 'D:\videos\multi.mkv' 'D:\out\burn.mkv' 'embedded 1'
$args1 = ([Generate.FFmpeg]::Generate_SingleArgs() -replace '\s+', ' ').Trim()
Assert-Contains 'embedded 1 emits si=1' $args1 "subtitles='D\:\\videos\\multi.mkv':si=1"
Assert-Contains 'embedded burn keeps -vf quotes' $args1 '-vf "'

Set-VideoState 'D:\videos\multi.mkv' 'D:\out\burn.mkv' 'embedded 9'
$args9 = ([Generate.FFmpeg]::Generate_SingleArgs() -replace '\s+', ' ').Trim()
Assert-Contains 'embedded 9 emits si=9' $args9 "subtitles='D\:\\videos\\multi.mkv':si=9"

# External burn is unchanged
Set-VideoState 'D:\videos\multi.mkv' 'D:\out\burn.mkv' 'external' 'D:\subs\english.srt'
$argsExt = ([Generate.FFmpeg]::Generate_SingleArgs() -replace '\s+', ' ').Trim()
Assert-Contains 'external burn keeps external subtitle path' $argsExt "subtitles='D\:\\subs\\english.srt'"
Assert-NotContains 'external burn does not use embedded si' $argsExt ':si='

# External burn without files adds no filter (baseline behavior)
Set-VideoState 'D:\videos\multi.mkv' 'D:\out\burn.mkv' 'external'
$argsExtEmpty = ([Generate.FFmpeg]::Generate_SingleArgs() -replace '\s+', ' ').Trim()
Assert-NotContains 'external burn without files adds no subtitles filter' $argsExtEmpty 'subtitles='

# Embedded burn is single-file only: batch mode emits no embedded filter
Set-VideoState 'D:\videos' 'D:\out\burn.mkv' 'embedded 1'
$M.Batch_IsChecked = $true
[Filters.Video]::vFiltersList.Clear()
[Filters.Video]::SubtitlesBurn_Filter()
Assert-Equal 'batch mode ignores embedded burn' ([string]@([Filters.Video]::vFiltersList).Count) '0'
$M.Batch_IsChecked = $false

# Different stream indices share the rest of the command
Set-VideoState 'D:\videos\multi.mkv' 'D:\out\burn.mkv' 'embedded 0'
$cmdA = ([Generate.FFmpeg]::Generate_SingleArgs() -replace '\s+', ' ').Trim()
Set-VideoState 'D:\videos\multi.mkv' 'D:\out\burn.mkv' 'embedded 1'
$cmdB = ([Generate.FFmpeg]::Generate_SingleArgs() -replace '\s+', ' ').Trim()
Assert-True 'si=0 and si=1 commands differ only by si index' (($cmdA.Replace(':si=0', ':si=N') -ceq $cmdB.Replace(':si=1', ':si=N'))) ''

# ------------------------- Optional real encode (when ffmpeg is on PATH) -------------------------
$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
$ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
if ($ffmpeg -and $ffprobe) {
    Add-Type -AssemblyName System.Drawing
    $dir = Join-Path $env:TEMP ("axiom-embedsub-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    try {
        $ass0 = Join-Path $dir 'top.ass'
        $ass1 = Join-Path $dir 'bottom.ass'
        $assHeader = @'
[Script Info]
ScriptType: v4.00+
PlayResX: 640
PlayResY: 360

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Default,Arial,48,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,2,0,ALIGN,10,10,10,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
'@
        [IO.File]::WriteAllText($ass0, ($assHeader.Replace('ALIGN', '7') + "`nDialogue: 0,0:00:00.00,0:00:02.00,Default,,0,0,0,,TOP TRACK ZERO`n"), (New-Object Text.UTF8Encoding($false)))
        [IO.File]::WriteAllText($ass1, ($assHeader.Replace('ALIGN', '3') + "`nDialogue: 0,0:00:00.00,0:00:02.00,Default,,0,0,0,,BOTTOM TRACK ONE`n"), (New-Object Text.UTF8Encoding($false)))

        $in = Join-Path $dir 'multi.mkv'
        & $ffmpeg.Source -hide_banner -loglevel error -y -f lavfi -i 'color=c=black:size=640x360:rate=10:duration=1' -i $ass0 -i $ass1 -map 0:v -map 1:s -map 2:s -c:v libx264 -pix_fmt yuv420p -c:s ass $in
        if ($LASTEXITCODE -ne 0) { throw 'ffmpeg failed to create the two-subtitle test source' }

        $inStreams = (& $ffprobe.Source -hide_banner -v error -show_entries stream=codec_type -of csv=p=0 $in) -join ','
        Assert-Equal 'test source has video + two subtitle streams' $inStreams 'video,subtitle,subtitle'

        function Measure-BrightPixels([string]$ImagePath, [int]$Y0, [int]$Y1) {
            $bmp = [System.Drawing.Bitmap]::FromFile($ImagePath)
            $count = 0
            try {
                for ($y = $Y0; $y -lt $Y1; $y++) {
                    for ($x = 0; $x -lt $bmp.Width; $x++) {
                        $c = $bmp.GetPixel($x, $y)
                        if ($c.R -gt 180 -and $c.G -gt 180 -and $c.B -gt 180) { $count++ }
                    }
                }
            } finally {
                $bmp.Dispose()
            }
            return $count
        }

        foreach ($case in @(
            @{ Stream = 'embedded 0'; Slug = 'zero'; TopHasText = $true;  BottomHasText = $false },
            @{ Stream = 'embedded 1'; Slug = 'one';  TopHasText = $false; BottomHasText = $true }
        )) {
            $out = Join-Path $dir ("out-" + $case.Slug + ".mkv")
            Set-VideoState $in $out $case.Stream
            $cmd = [Generate.FFmpeg]::Generate_SingleArgs()
            & cmd.exe /d /s /c $cmd
            Assert-True ("{0} ffmpeg exit code 0" -f $case.Stream) ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $out)) ''
            if (Test-Path -LiteralPath $out) {
                $outStreams = (& $ffprobe.Source -hide_banner -v error -show_entries stream=codec_type -of csv=p=0 $out) -join ','
                Assert-Equal ("{0} output has video only" -f $case.Stream) $outStreams 'video'

                $png = Join-Path $dir ("frame-" + $case.Slug + ".png")
                & $ffmpeg.Source -hide_banner -loglevel error -y -ss 0.5 -i $out -frames:v 1 $png
                Assert-True ("{0} frame extracted" -f $case.Stream) (Test-Path -LiteralPath $png) ''
                if (Test-Path -LiteralPath $png) {
                    $top = Measure-BrightPixels $png 0 120
                    $bottom = Measure-BrightPixels $png 240 360
                    if ($case.TopHasText) {
                        Assert-True ("{0} renders top subtitle" -f $case.Stream) ($top -gt 100) "top bright pixels: $top"
                    } else {
                        Assert-Equal ("{0} has no top subtitle" -f $case.Stream) ([string]$top) '0'
                    }
                    if ($case.BottomHasText) {
                        Assert-True ("{0} renders bottom subtitle" -f $case.Stream) ($bottom -gt 100) "bottom bright pixels: $bottom"
                    } else {
                        Assert-Equal ("{0} has no bottom subtitle" -f $case.Stream) ([string]$bottom) '0'
                    }
                }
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