# MP2 audio output - regression tests (upstream issue #104)
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\mp2-audio-output.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\mp2-audio-output.ps1 -Exe <path\to\Axiom.exe>

param(
    [string]$Exe = (Join-Path $PSScriptRoot '..\source\Axiom\Axiom\bin\Release\Axiom.exe')
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Exe)) {
    Write-Host "Axiom.exe not found at '$Exe'. Build the solution first."
    exit 1
}

$Exe = (Resolve-Path -LiteralPath $Exe).Path
[void][Reflection.Assembly]::LoadFrom($Exe)

$script:failures = 0
$script:total = 0
$VM = [ViewModel.VM]

function Assert-Equal([string]$Name, [string]$Actual, [string]$Expected) {
    $script:total++
    if ($Actual -ceq $Expected) {
        Write-Host ("PASS  {0}" -f $Name)
    } else {
        $script:failures++
        Write-Host ("FAIL  {0}" -f $Name)
        Write-Host ("      expected: {0}" -f $Expected)
        Write-Host ("      actual  : {0}" -f $Actual)
    }
}

function Assert-True([string]$Name, [bool]$Condition, [string]$Detail) {
    $script:total++
    if ($Condition) {
        Write-Host ("PASS  {0}" -f $Name)
    } else {
        $script:failures++
        Write-Host ("FAIL  {0} {1}" -f $Name, $Detail)
    }
}

function Assert-Contains([string]$Name, [string]$Haystack, [string]$Needle) {
    Assert-True $Name ($Haystack.IndexOf($Needle, [StringComparison]::Ordinal) -ge 0) ("(missing '$Needle' in: $Haystack)")
}

function Assert-NotContains([string]$Name, [string]$Haystack, [string]$Needle) {
    Assert-True $Name ($Haystack.IndexOf($Needle, [StringComparison]::Ordinal) -lt 0) ("(unexpected '$Needle' in: $Haystack)")
}

# ------------------------- Container list -------------------------
$containers = @($VM::FormatView.Format_Container_Items | Where-Object { -not $_.Category } | ForEach-Object { $_.Name })
Assert-True 'mp2 is listed as an audio container' ($containers -contains 'mp2') ("(containers: $($containers -join ', '))")

# ------------------------- Selecting the mp2 container -------------------------
$VM::FormatView.Format_Container_SelectedItem = 'mp2'
[Controls.Format.Controls]::FormatControls('mp2')

Assert-Equal 'mp2 forces Media Type to Audio' $VM::FormatView.Format_MediaType_SelectedItem 'Audio'
Assert-Equal 'mp2 uses no video codec' $VM::VideoView.Video_Codec_SelectedItem 'None'
Assert-Equal 'mp2 audio codec defaults to MP2' $VM::AudioView.Audio_Codec_SelectedItem 'MP2'
Assert-Equal 'mp2 audio codec list' (@($VM::AudioView.Audio_Codec_Items) -join ',') 'MP2,Copy'
Assert-Equal 'mp2 subtitle codec list' (@($VM::SubtitleView.Subtitle_Codec_Items) -join ',') 'None'

# ------------------------- MP2 codec controls -------------------------
[Controls.Audio.Controls]::CodecControls('MP2')

Assert-Equal 'MP2 codec argument' $VM::AudioView.Audio_Codec '-c:a mp2'
Assert-True 'MP2 quality presets are offered' (@($VM::AudioView.Audio_Quality_Items).Count -ge 10) ''
Assert-True 'MP2 quality list has 384 (max bit rate)' (@($VM::AudioView.Audio_Quality_Items | Where-Object { $_.Name -eq '384' }).Count -eq 1) ''
Assert-True 'MP2 disables the VBR checkbox' ($VM::AudioView.Audio_VBR_IsEnabled -eq $false) ''
Assert-True 'MP2 VBR is unchecked' ($VM::AudioView.Audio_VBR_IsChecked -eq $false) ''
$vbrItems = @($VM::AudioView.Audio_Quality_Items | Where-Object { -not [string]::IsNullOrEmpty($_.VBR_BitMode) })
Assert-Equal 'MP2 quality entries have no VBR mode' $vbrItems.Count '0'

# ------------------------- Format helpers -------------------------
Assert-Equal 'ForceFormat mp2' ([Generate.Format]::ForceFormat('mp2')) '-f mp2'
Assert-True 'AudioFormats contains mp2' (@([Generate.Format]::AudioFormats | Where-Object { $_ -eq 'mp2' }).Count -ge 1) ''
Assert-True 'AudioExtensions contains .mp2' (@([Generate.Format]::AudioExtensions | Where-Object { $_ -eq '.mp2' }).Count -eq 1) ''
Assert-True 'AVI still offers MP2 audio' (@([Controls.Containers+AVI]::audio | Where-Object { $_ -eq 'MP2' }).Count -eq 1) ''
Assert-True 'MPG still offers MP2 audio' (@([Controls.Containers+MPG]::audio | Where-Object { $_ -eq 'MP2' }).Count -eq 1) ''

[Controls.Format.Controls]::OutputFormatExt()
Assert-Equal 'output extension' ([Axiom.MainWindow]::outputExt) '.mp2'
Assert-Equal 'Save dialog filter' ([Axiom.MainWindow]::Output_SaveFileDialog_Filter()) 'MP2 (*.mp2)|*.mp2'

# ------------------------- FFmpeg arguments -------------------------
$VM::VideoView.Video_Pass_SelectedItem = 'auto'
$VM::MainView.Batch_IsChecked = $false
$VM::MainView.Input_Text = 'D:\videos\song.m4a'
$VM::MainView.Output_Text = 'D:\out\song.mp2'
[Axiom.MainWindow]::inputExt = 'm4a'
[Axiom.MainWindow]::inputFileName = 'song'
[Axiom.MainWindow]::outputFileName_Original = 'song'
[Controls.Format.Controls]::OutputFormatExt()
[Controls.Format.Controls]::MediaTypeControls()
[Controls.Format.Controls]::AudioStreamControls()
[Controls.Audio.Controls]::QualityControls()

Assert-Equal 'single file OutputPath' ([Axiom.MainWindow]::OutputPath()) 'D:\out\song.mp2'

# Preset bit rate
$VM::AudioView.Audio_Quality_SelectedItem = '192'
[Controls.Audio.Controls]::AudioBitRateDisplay($VM::AudioView.Audio_Quality_Items, $VM::AudioView.Audio_Quality_SelectedItem)
$args192 = [Generate.FFmpeg]::Generate_SingleArgs()

Assert-Contains 'args: audio codec mp2' $args192 '-c:a mp2'
Assert-Contains 'args: 192k bit rate' $args192 '-b:a 192k'
Assert-Contains 'args: no video stream' $args192 '-vn'
Assert-Contains 'args: mp2 muxer' $args192 '-f mp2'
Assert-Contains 'args: output file' $args192 '"D:\out\song.mp2"'
Assert-NotContains 'args: no VBR flag' $args192 '-q:a'

# Custom bit rate
$VM::AudioView.Audio_Quality_SelectedItem = 'Custom'
[Controls.Audio.Controls]::QualityControls()
$VM::AudioView.Audio_BitRate_Text = '160'
$args160 = [Generate.FFmpeg]::Generate_SingleArgs()
Assert-Contains 'custom bit rate: 160k' $args160 '-b:a 160k'

# Copy codec in mp2 container
$VM::AudioView.Audio_Codec_SelectedItem = 'Copy'
[Controls.Audio.Controls]::CodecControls('Copy')
$argsCopy = [Generate.FFmpeg]::Generate_SingleArgs()
Assert-Contains 'copy: stream copy' $argsCopy '-c:a copy'

# ------------------------- Optional real encode (when ffmpeg is on PATH) -------------------------
$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
$ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
if ($ffmpeg -and $ffprobe) {
    $dir = Join-Path $env:TEMP ("axiom-mp2-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    try {
        $src = Join-Path $dir 'song.m4a'
        $dst = Join-Path $dir 'song.mp2'
        & $ffmpeg.Source -hide_banner -loglevel error -y -f lavfi -i 'sine=frequency=440:duration=1:sample_rate=48000' -ac 2 $src
        if ($LASTEXITCODE -ne 0) { throw 'ffmpeg failed to create the test source' }
        & $ffmpeg.Source -hide_banner -loglevel error -y -i $src -vn -c:a mp2 -b:a 192k -map '0:a:0?' -sn -map_chapters 0 -map_metadata 0 -f mp2 -threads 0 $dst
        Assert-True 'ffmpeg encode exit code 0' ($LASTEXITCODE -eq 0) ''
        $probe = & $ffprobe.Source -hide_banner -v error -select_streams a:0 -show_entries stream=codec_name,channels:format=bit_rate -of default=nw=1 $dst
        $probeText = ($probe -join "`n")
        Assert-Contains 'encoded stream is mp2' $probeText 'codec_name=mp2'
        Assert-Contains 'encoded bit rate 192000' $probeText 'bit_rate=192000'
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