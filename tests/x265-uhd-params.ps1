# x265 Optimize preset (UHD) -x265-params merge - regression tests (upstream issue #94 leftover)
#
# FFmpeg/libx265 keeps only the last -x265-params option on the command line.
# A second -x265-params emitted by the Optimize section (UHD preset) used to
# replace the one built from the quality options and dropped crf= / pass= /
# lossless=1. The preset values must be merged into a single -x265-params and
# must never override rate control keys.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\x265-uhd-params.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\x265-uhd-params.ps1 -Exe <path\to\Axiom.exe>

param(
    [string]$Exe = (Join-Path $PSScriptRoot '..\source\Axiom\Axiom\bin\Release\Axiom.exe')
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Exe)) {
    Write-Host "Axiom.exe not found at '$Exe'. Build the solution first."
    exit 1
}

$Exe = (Resolve-Path -LiteralPath $Exe).Path
$asm = [Reflection.Assembly]::LoadFrom($Exe)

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

function Get-X265ParamsValues([string]$Command) {
    $values = @()
    foreach ($m in [regex]::Matches($Command, '-x265-params\s+"([^"]*)"')) {
        $values += (($m.Groups[1].Value -replace '\s+', ' ').Trim())
    }
    return $values
}

function Reset-State(
    [string]$Quality,
    [string]$Pass,
    [string]$CRF,
    [string]$BitRate,
    [string]$Optimize,
    [string]$PixelFormat,
    [string]$ColorMatrix
) {
    $VM::MainView.Input_Text = 'D:\videos\sample.mp4'
    $VM::MainView.Output_Text = 'D:\out\sample.mp4'
    $VM::MainView.Batch_IsChecked = $false
    $VM::FormatView.Format_Container_SelectedItem = 'mp4'
    $VM::FormatView.Format_MediaType_SelectedItem = 'Video'
    $VM::FormatView.Format_Cut_SelectedItem = 'No'

    $x265 = New-Object Controls.Video.Codec.x265
    $VM::VideoView.Video_Codec_SelectedItem = 'x265'
    $VM::VideoView.Video_Codec = '-c:v libx265'
    $VM::VideoView.Video_EncodeSpeed_Items = $x265.encodeSpeed
    $VM::VideoView.Video_PixelFormat_Items = $x265.pixelFormat
    $VM::VideoView.Video_Quality_Items = $x265.quality
    $VM::VideoView.Video_Optimize_Items = $x265.optimize
    $VM::VideoView.Video_Optimize_Tune_Items = $x265.tune

    $optItem = @($x265.optimize | Where-Object { $_.Name -eq $Optimize })[0]

    $VM::VideoView.Video_EncodeSpeed_SelectedItem = 'none'
    $VM::VideoView.Video_Quality_SelectedItem = $Quality
    $VM::VideoView.Video_Pass_SelectedItem = $Pass
    $VM::VideoView.Video_CRF_Text = $CRF
    $VM::VideoView.Video_BitRate_Text = $BitRate
    $VM::VideoView.Video_MinRate_Text = ''
    $VM::VideoView.Video_MaxRate_Text = ''
    $VM::VideoView.Video_BufSize_Text = ''
    $VM::VideoView.Video_VBR_IsChecked = $false
    $VM::VideoView.Video_HWAccel_SelectedItem = 'Off'
    $VM::VideoView.Video_HWAccel_Transcode_SelectedItem = 'auto'
    $VM::VideoView.Video_HWAccel_Decode_SelectedItem = 'off'
    $VM::VideoView.Video_Vsync_SelectedItem = 'off'
    $VM::VideoView.Video_Optimize_SelectedItem = $Optimize
    $VM::VideoView.Video_Optimize_Tune_SelectedItem = $optItem.Tune
    $VM::VideoView.Video_Optimize_Profile_SelectedItem = $optItem.Profile
    $VM::VideoView.Video_Optimize_Level_SelectedItem = $optItem.Level
    $VM::VideoView.Video_PixelFormat_SelectedItem = $PixelFormat
    $VM::VideoView.Video_FPS_SelectedItem = 'auto'
    $VM::VideoView.Video_FPS_Text = ''
    $VM::VideoView.Video_AspectRatio_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Space_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_TransferCharacteristics_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Primaries_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Range_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Matrix_SelectedItem = $ColorMatrix
    $VM::VideoView.Video_Scale_SelectedItem = 'Source'
    $VM::VideoView.Video_Width_Text = ''
    $VM::VideoView.Video_Height_Text = ''
    $VM::VideoView.Video_ScalingAlgorithm_SelectedItem = 'auto'
    $VM::VideoView.Video_Crop_Width_Text = ''
    $VM::VideoView.Video_Crop_Height_Text = ''
    $VM::VideoView.Video_Crop_X_Text = ''
    $VM::VideoView.Video_Crop_Y_Text = ''
    $VM::VideoView.Video_CropClear_Text = ''
    $VM::VideoView.Video_Speed_SelectedItem = 'none'
    $VM::VideoView.Video_Speed_Text = ''

    $VM::AudioView.Audio_Codec_SelectedItem = 'None'
    $VM::AudioView.Audio_Stream_SelectedItem = 'none'
    $VM::AudioView.Audio_Quality_SelectedItem = 'None'
    $VM::SubtitleView.Subtitle_Codec_SelectedItem = 'None'
    $VM::SubtitleView.Subtitle_Stream_SelectedItem = 'none'

    # Clear x265 -x265-params list between scenarios
    $paramsType = $asm.GetType('Generate.Video.Params')
    $paramsList = $paramsType.GetField('vParamsList').GetValue($null)
    $paramsList.Clear()
    $paramsList.TrimExcess()
}

function Get-Args([string]$PassType) {
    $genType = $asm.GetType("Generate.FFmpeg+_$PassType")
    return $genType.GetMethod('Arguments').Invoke($null, @())
}

# ------------------------- 2 Pass + UHD -------------------------
Reset-State 'Medium' '2 Pass' '' '1500K' 'UHD' 'yuv420p' 'auto'
$cmd2p = Get-Args '2_Pass'
$passParts = $cmd2p -split '&&'
Assert-Equal '2 Pass has two passes' ([string]$passParts.Count) '2'

if ($passParts.Count -eq 2) {
    $p1 = $passParts[0]
    $p2 = $passParts[1]
    $v1 = @(Get-X265ParamsValues $p1)
    $v2 = @(Get-X265ParamsValues $p2)

    Assert-Equal '2 Pass pass 1: single -x265-params' ([string]$v1.Count) '1'
    Assert-Equal '2 Pass pass 2: single -x265-params' ([string]$v2.Count) '1'
    Assert-Contains '2 Pass pass 1: keeps pass=1' $v1[0] 'pass=1'
    Assert-Contains '2 Pass pass 2: keeps pass=2' $v2[0] 'pass=2'
    Assert-Contains '2 Pass pass 1: keeps colorprim' $v1[0] 'colorprim=bt2020'
    Assert-Contains '2 Pass pass 1: keeps transfer' $v1[0] 'transfer=bt2020-10'
    Assert-Contains '2 Pass pass 1: keeps colormatrix' $v1[0] 'colormatrix=bt2020nc'
    Assert-Contains '2 Pass pass 2: keeps colorprim' $v2[0] 'colorprim=bt2020'
    Assert-Contains '2 Pass pass 2: keeps colormatrix' $v2[0] 'colormatrix=bt2020nc'
    Assert-Contains '2 Pass keeps bit rate' $p2 '-b:v 1500K'
}

# ------------------------- CRF preset + UHD -------------------------
Reset-State 'Medium' 'CRF' '25' '' 'UHD' 'yuv420p' 'auto'
$cmdCrf = Get-Args '1_Pass'
$vCrf = @(Get-X265ParamsValues $cmdCrf)
Assert-Equal 'CRF + UHD: single -x265-params' ([string]$vCrf.Count) '1'
Assert-Contains 'CRF + UHD: keeps crf=25 in x265-params' $vCrf[0] 'crf=25'
Assert-Contains 'CRF + UHD: keeps colorprim' $vCrf[0] 'colorprim=bt2020'
Assert-Contains 'CRF + UHD: keeps transfer' $vCrf[0] 'transfer=bt2020-10'
Assert-Contains 'CRF + UHD: keeps colormatrix' $vCrf[0] 'colormatrix=bt2020nc'
Assert-Contains 'CRF + UHD: keeps -crf 25' $cmdCrf '-crf 25'
Assert-Contains 'CRF + UHD: keeps profile main10' $cmdCrf '-profile:v main10'
Assert-Contains 'CRF + UHD: keeps level 5.1' $cmdCrf '-level 5.1'

# ------------------------- CRF + UHD + Color Matrix (UI wins) -------------------------
Reset-State 'Medium' 'CRF' '25' '' 'UHD' 'yuv420p' 'BT.709'
$cmdCm = Get-Args '1_Pass'
$vCm = @(Get-X265ParamsValues $cmdCm)
Assert-Equal 'CRF + UHD + Color Matrix: single -x265-params' ([string]$vCm.Count) '1'
Assert-Contains 'CRF + UHD + Color Matrix: UI colormatrix wins' $vCm[0] 'colormatrix=bt709'
Assert-NotContains 'CRF + UHD + Color Matrix: preset colormatrix dropped' $vCm[0] 'colormatrix=bt2020nc'
Assert-Contains 'CRF + UHD + Color Matrix: keeps colorprim' $vCm[0] 'colorprim=bt2020'
Assert-Contains 'CRF + UHD + Color Matrix: keeps crf=25' $vCm[0] 'crf=25'

# ------------------------- Lossless + UHD -------------------------
Reset-State 'Lossless' '1 Pass' '' '' 'UHD' 'yuv444p' 'auto'
$cmdLossless = Get-Args '1_Pass'
$vLossless = @(Get-X265ParamsValues $cmdLossless)
Assert-Equal 'Lossless + UHD: single -x265-params' ([string]$vLossless.Count) '1'
Assert-Contains 'Lossless + UHD: lossless=1 kept' $vLossless[0] 'lossless=1'
Assert-Contains 'Lossless + UHD: keeps colorprim' $vLossless[0] 'colorprim=bt2020'
Assert-Contains 'Lossless + UHD: keeps colormatrix' $vLossless[0] 'colormatrix=bt2020nc'

# ------------------------- CRF Custom + UHD (no other x265 params) -------------------------
Reset-State 'Custom' 'CRF' '23' '' 'UHD' 'yuv420p' 'auto'
$cmdCustom = Get-Args '1_Pass'
$vCustom = @(Get-X265ParamsValues $cmdCustom)
Assert-Equal 'CRF Custom + UHD: single -x265-params' ([string]$vCustom.Count) '1'
Assert-Contains 'CRF Custom + UHD: keeps colorprim' $vCustom[0] 'colorprim=bt2020'
Assert-Contains 'CRF Custom + UHD: keeps transfer' $vCustom[0] 'transfer=bt2020-10'
Assert-Contains 'CRF Custom + UHD: keeps colormatrix' $vCustom[0] 'colormatrix=bt2020nc'
Assert-Contains 'CRF Custom + UHD: keeps -crf 23' $cmdCustom '-crf 23'

# ------------------------- CRF preset, Optimize None (unchanged) -------------------------
Reset-State 'Medium' 'CRF' '25' '' 'None' 'yuv420p' 'auto'
$cmdNone = Get-Args '1_Pass'
$vNone = @(Get-X265ParamsValues $cmdNone)
Assert-Equal 'CRF + None: single -x265-params' ([string]$vNone.Count) '1'
Assert-Equal 'CRF + None: crf=25 only' $vNone[0] 'crf=25'

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0