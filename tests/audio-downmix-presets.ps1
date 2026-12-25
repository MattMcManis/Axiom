# Multichannel audio downmix presets: Filters -> Audio -> Downmix (upstream issue #70)
#
# Covers the 7.1 -> 5.1 fold and the 5.1 -> stereo mix presets (Balanced,
# Dialogue, Mid, DPLII), their generated -af expressions, ordering with other
# audio filters, and real AAC encodes when ffmpeg is on PATH.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\audio-downmix-presets.ps1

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
$FA = [ViewModel.VM]::FilterAudioView
$FV = [ViewModel.VM]::FilterVideoView

$downmix71 = 'pan=5.1|c0=c0|c1=c1|c2=c2|c3=c3|c4=0.5*c4+0.5*c6|c5=0.5*c5+0.5*c7'

$stereoPresets = [ordered]@{
    'Balanced' = 'pan=stereo|c0=0.3694*c0+0.2612*c2+0.3694*c4|c1=0.3694*c1+0.2612*c2+0.3694*c5,aformat=channel_layouts=stereo'
    'Dialogue' = 'pan=stereo|c0=0.5*c0+0.5*c2|c1=0.5*c1+0.5*c2,aformat=channel_layouts=stereo'
    'Mid'      = 'pan=stereo|c0=0.5*c0+0.4*c2+0.1*c4|c1=0.5*c1+0.4*c2+0.1*c5,aformat=channel_layouts=stereo'
    'DPLII'    = 'pan=stereo|c0=0.3254*c0+0.2301*c2+0.2818*c4+0.1627*c5|c1=0.3254*c1+0.2301*c2-0.1627*c4-0.2818*c5,aformat=channel_layouts=stereo'
}

# ------------------------- ViewModel lists and defaults -------------------------
$dmItems = @($FA.FilterAudio_Downmix71_Items)

Assert-Equal 'Downmix 7.1 to 5.1 list' ($dmItems -join ',') 'disabled,enabled'
Assert-Equal 'Downmix 7.1 to 5.1 defaults to disabled' $FA.FilterAudio_Downmix71_SelectedItem 'disabled'
Assert-True 'Downmix 7.1 to 5.1 is enabled by default' ($FA.FilterAudio_Downmix71_IsEnabled -eq $true) ''

$mixItems = @($FA.FilterAudio_StereoMix_Items)
Assert-Equal 'Stereo Mix list' ($mixItems -join ',') 'disabled,Balanced,Dialogue,Mid,DPLII'
Assert-Equal 'Stereo Mix defaults to disabled' $FA.FilterAudio_StereoMix_SelectedItem 'disabled'
Assert-True 'Stereo Mix is enabled by default' ($FA.FilterAudio_StereoMix_IsEnabled -eq $true) ''

# ------------------------- Filter generation -------------------------
[Filters.Audio]::aFiltersList.Clear()
$FA.FilterAudio_Downmix71_SelectedItem = 'disabled'
$FA.FilterAudio_StereoMix_SelectedItem = 'disabled'
[Filters.Audio]::Downmix71_Filter()
[Filters.Audio]::StereoMix_Filter()
Assert-Equal 'disabled presets add no filter' ([string]@([Filters.Audio]::aFiltersList).Count) '0'

[Filters.Audio]::aFiltersList.Clear()
$FA.FilterAudio_Downmix71_SelectedItem = 'enabled'
[Filters.Audio]::Downmix71_Filter()
$downmixList = @([Filters.Audio]::aFiltersList)
Assert-Equal '7.1 to 5.1 adds one filter' ([string]$downmixList.Count) '1'
Assert-Equal '7.1 to 5.1 expression' ([string]$downmixList[0]) $downmix71
$FA.FilterAudio_Downmix71_SelectedItem = 'disabled'

foreach ($name in $stereoPresets.Keys) {
    [Filters.Audio]::aFiltersList.Clear()
    $FA.FilterAudio_StereoMix_SelectedItem = $name
    [Filters.Audio]::StereoMix_Filter()
    $mixList = @([Filters.Audio]::aFiltersList)
    Assert-Equal ("{0} adds one filter" -f $name) ([string]$mixList.Count) '1'
    Assert-Equal ("{0} expression" -f $name) ([string]$mixList[0]) $stereoPresets[$name]
}
$FA.FilterAudio_StereoMix_SelectedItem = 'disabled'

[Filters.Audio]::aFiltersList.Clear()
$FA.FilterAudio_Downmix71_SelectedItem = 'enabled'
$FA.FilterAudio_StereoMix_SelectedItem = 'DPLII'
[Filters.Audio]::Downmix71_Filter()
[Filters.Audio]::StereoMix_Filter()
$bothList = @([Filters.Audio]::aFiltersList)
Assert-Equal '7.1 to 5.1 + Stereo Mix adds two filters' ([string]$bothList.Count) '2'
Assert-Equal '7.1 to 5.1 runs before Stereo Mix' ([string]$bothList[0]) $downmix71
Assert-Equal 'Stereo Mix follows 7.1 to 5.1' ([string]$bothList[1]) $stereoPresets['DPLII']

function Reset-FilterAudioDefaults {
    [Filters.Audio]::aFiltersList.Clear()
    [Filters.Audio]::AudioFilters_EnableAll()
    [Filters.Audio]::AudioFilters_ControlsSelectDefaults()
    $A.Audio_Volume_Text = '100%'
    $A.Audio_HardLimiter_Value = 0
    $A.Audio_HardLimiter_IsEnabled = $false
}

function Set-VideoVmState([string]$InputPath, [string]$OutputPath) {
    $M.Batch_IsChecked = $false
    $M.AutoSortScript_IsChecked = $false
    $M.Input_Text = $InputPath
    $M.Output_Text = $OutputPath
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
    Reset-FilterAudioDefaults

    [Axiom.MainWindow]::ClearGlobalVariables()
    [Axiom.MainWindow]::inputExt = [IO.Path]::GetExtension($InputPath)
    [Axiom.MainWindow]::outputFileName_Original = [IO.Path]::GetFileNameWithoutExtension($OutputPath)
}

# ------------------------- Full generated command -------------------------
Set-VideoVmState 'D:\videos\sample.mkv' 'D:\out\sample.mp4'
$defaultArgs = [Generate.FFmpeg]::Generate_SingleArgs()
Assert-Contains 'default command keeps AAC audio' $defaultArgs '-c:a aac'
Assert-Contains 'default command keeps 192k bit rate' $defaultArgs '-b:a 192k'
Assert-Contains 'default command maps input audio' $defaultArgs '-map 0:a?'
Assert-NotContains 'default command has no downmix filter' $defaultArgs 'pan='

foreach ($name in $stereoPresets.Keys) {
    Set-VideoVmState 'D:\videos\sample.mkv' 'D:\out\sample.mp4'
    $FA.FilterAudio_StereoMix_SelectedItem = $name
    $args = [Generate.FFmpeg]::Generate_SingleArgs()
    Assert-Contains ("{0} command includes -af" -f $name) $args '-af "'
    Assert-Contains ("{0} command includes expression" -f $name) $args $stereoPresets[$name]
    Assert-NotContains ("{0} command has no 7.1 fold" -f $name) $args 'pan=5.1'
}

Set-VideoVmState 'D:\videos\sample.mkv' 'D:\out\sample.mp4'
$FA.FilterAudio_Downmix71_SelectedItem = 'enabled'
$dmOnlyArgs = [Generate.FFmpeg]::Generate_SingleArgs()
Assert-Contains '7.1 to 5.1 command includes -af' $dmOnlyArgs '-af "'
Assert-Contains '7.1 to 5.1 command includes expression' $dmOnlyArgs $downmix71
Assert-NotContains '7.1 to 5.1 only command has no stereo pan' $dmOnlyArgs 'pan=stereo'

Set-VideoVmState 'D:\videos\sample.mkv' 'D:\out\sample.mp4'
$FA.FilterAudio_Downmix71_SelectedItem = 'enabled'
$FA.FilterAudio_StereoMix_SelectedItem = 'Balanced'
$combinedArgs = [Generate.FFmpeg]::Generate_SingleArgs()
$iDm = $combinedArgs.IndexOf($downmix71, [StringComparison]::Ordinal)
$iMix = $combinedArgs.IndexOf($stereoPresets['Balanced'], [StringComparison]::Ordinal)
Assert-True 'combined command contains 7.1 to 5.1' ($iDm -ge 0) ''
Assert-True 'combined command contains Balanced stereo mix' ($iMix -ge 0) ''
Assert-True 'combined command runs 7.1 to 5.1 before Stereo Mix' ($iDm -ge 0 -and $iMix -gt $iDm) "downmix at $iDm, mix at $iMix"
Assert-Contains 'combined command keeps one -af for both' $combinedArgs '-af "'

# Existing audio filters still chain after downmix in the same -af.
Set-VideoVmState 'D:\videos\sample.mkv' 'D:\out\sample.mp4'
$FA.FilterAudio_Lowpass_SelectedItem = 'enabled'
$FA.FilterAudio_Downmix71_SelectedItem = 'enabled'
$FA.FilterAudio_StereoMix_SelectedItem = 'Dialogue'
$chainArgs = [Generate.FFmpeg]::Generate_SingleArgs()
$iChainDm = $chainArgs.IndexOf('pan=5.1', [StringComparison]::Ordinal)
$iChainMix = $chainArgs.IndexOf('pan=stereo|c0=0.5*c0+0.5*c2', [StringComparison]::Ordinal)
$iChainLp = $chainArgs.IndexOf('lowpass', [StringComparison]::Ordinal)
Assert-True 'chained audio filters keep downmix then stereo mix then lowpass' ($iChainDm -ge 0 -and $iChainMix -gt $iChainDm -and $iChainLp -gt $iChainMix) "dm=$iChainDm mix=$iChainMix lp=$iChainLp"

# ------------------------- Optional real encode (when ffmpeg is on PATH) -------------------------
$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
$ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
if ($ffmpeg -and $ffprobe) {
    $dir = Join-Path $env:TEMP ("axiom-downmix-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    try {
        $in51 = Join-Path $dir 'in51.mkv'
        $in71 = Join-Path $dir 'in71.mkv'
        $a51 = 'aevalsrc=0.08*sin(2*PI*440*t)|0.08*sin(2*PI*554*t)|0.08*sin(2*PI*659*t)|0.04*sin(2*PI*80*t)|0.08*sin(2*PI*330*t)|0.08*sin(2*PI*392*t):s=48000:d=0.4:c=5.1'
        $a71 = 'aevalsrc=0.08*sin(2*PI*440*t)|0.08*sin(2*PI*554*t)|0.08*sin(2*PI*659*t)|0.04*sin(2*PI*80*t)|0.08*sin(2*PI*330*t)|0.08*sin(2*PI*392*t)|0.08*sin(2*PI*494*t)|0.08*sin(2*PI*587*t):s=48000:d=0.4:c=7.1'
        & $ffmpeg.Source -hide_banner -loglevel error -y -f lavfi -i 'testsrc2=size=64x64:rate=10:duration=0.4' -f lavfi -i $a51 -c:v libx264 -pix_fmt yuv420p -c:a pcm_s16le $in51
        if ($LASTEXITCODE -ne 0) { throw 'ffmpeg failed to create the 5.1 test source' }
        & $ffmpeg.Source -hide_banner -loglevel error -y -f lavfi -i 'testsrc2=size=64x64:rate=10:duration=0.4' -f lavfi -i $a71 -c:v libx264 -pix_fmt yuv420p -c:a pcm_s16le $in71
        if ($LASTEXITCODE -ne 0) { throw 'ffmpeg failed to create the 7.1 test source' }

        $cases = @(
            @{ Name='5.1 Balanced'; In=$in51; Downmix=$false; Mix='Balanced'; Probe='aac,2,stereo' },
            @{ Name='5.1 Dialogue'; In=$in51; Downmix=$false; Mix='Dialogue'; Probe='aac,2,stereo' },
            @{ Name='5.1 Mid';      In=$in51; Downmix=$false; Mix='Mid';      Probe='aac,2,stereo' },
            @{ Name='5.1 DPLII';    In=$in51; Downmix=$false; Mix='DPLII';    Probe='aac,2,stereo' },
            @{ Name='7.1 to 5.1';   In=$in71; Downmix=$true;  Mix='disabled'; Probe='aac,6,5.1' },
            @{ Name='7.1 Balanced'; In=$in71; Downmix=$true;  Mix='Balanced'; Probe='aac,2,stereo' }
        )

        foreach ($case in $cases) {
            $slug = $case.Name.Replace(' ', '-').Replace('.', '')
            $out = Join-Path $dir ("out-$slug.mp4")
            Set-VideoVmState $case.In $out
            $FA.FilterAudio_Downmix71_SelectedItem = if ($case.Downmix) { 'enabled' } else { 'disabled' }
            $FA.FilterAudio_StereoMix_SelectedItem = $case.Mix
            $cmd = [Generate.FFmpeg]::Generate_SingleArgs()
            & cmd.exe /d /s /c $cmd
            Assert-True ("{0} ffmpeg exit code 0" -f $case.Name) ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $out)) ''
            if (Test-Path -LiteralPath $out) {
                $probe = (& $ffprobe.Source -hide_banner -v error -select_streams a:0 -show_entries stream=codec_name,channels,channel_layout -of csv=p=0 $out) -join "`n"
                Assert-Equal ("{0} output audio" -f $case.Name) $probe.Trim() $case.Probe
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