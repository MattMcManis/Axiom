# HEVC QSV / HEVC AMF Optimize preset (UHD) color options - regression tests
#
# The UHD preset used to emit -HEVC_QSV-params / -HEVC_AMF-params with
# libx265-style keys (colorprim / transfer / colormatrix / colorspace).
# Neither ffmpeg option exists ('Unrecognized option ... Option not found')
# and neither encoder has private color options. BT.2020 10-bit metadata must
# be set with FFmpeg generic output options:
#   -color_primaries bt2020 -color_trc bt2020-10 -colorspace bt2020nc
# Explicit UI color selections win over the preset defaults, matching the
# x265 UHD preset merge (#94).
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\hevc-qsv-amf-uhd-color.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\hevc-qsv-amf-uhd-color.ps1 -Exe <path\to\Axiom.exe>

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

function Get-OptionValues([string]$Command, [string]$Option) {
    $values = @()
    foreach ($m in [regex]::Matches($Command, [regex]::Escape($Option) + '\s+([^\s"]+)')) {
        $values += $m.Groups[1].Value
    }
    return $values
}

function Reset-State(
    [string]$Codec,
    [string]$CodecFlag,
    [string]$Quality,
    [string]$Pass,
    [string]$BitRate,
    [string]$Optimize,
    [string]$PixelFormat,
    [string]$ColorPrimaries,
    [string]$ColorTransfer,
    [string]$ColorSpace
) {
    $codecObj = switch ($Codec) {
        'HEVC QSV' { New-Object Controls.Video.Codec.HEVC_QSV }
        'HEVC AMF' { New-Object Controls.Video.Codec.HEVC_AMF }
        'H264 QSV' { New-Object Controls.Video.Codec.H264_QSV }
        'H264 AMF' { New-Object Controls.Video.Codec.H264_AMF }
        'x265'     { New-Object Controls.Video.Codec.x265 }
    }

    $VM::MainView.Input_Text = 'D:\videos\sample.mp4'
    $VM::MainView.Output_Text = 'D:\out\sample.mp4'
    $VM::MainView.Batch_IsChecked = $false
    $VM::FormatView.Format_Container_SelectedItem = 'mp4'
    $VM::FormatView.Format_MediaType_SelectedItem = 'Video'
    $VM::FormatView.Format_Cut_SelectedItem = 'No'

    $VM::VideoView.Video_Codec_SelectedItem = $Codec
    $VM::VideoView.Video_Codec = $CodecFlag
    $VM::VideoView.Video_EncodeSpeed_Items = $codecObj.encodeSpeed
    $VM::VideoView.Video_PixelFormat_Items = $codecObj.pixelFormat
    $VM::VideoView.Video_Quality_Items = $codecObj.quality
    $VM::VideoView.Video_Optimize_Items = $codecObj.optimize
    $VM::VideoView.Video_Optimize_Tune_Items = $codecObj.tune

    $optItem = @($codecObj.optimize | Where-Object { $_.Name -eq $Optimize })[0]

    $VM::VideoView.Video_EncodeSpeed_SelectedItem = 'none'
    $VM::VideoView.Video_Quality_SelectedItem = $Quality
    $VM::VideoView.Video_Pass_SelectedItem = $Pass
    $VM::VideoView.Video_CRF_Text = '25'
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
    $VM::VideoView.Video_Color_Primaries_SelectedItem = $ColorPrimaries
    $VM::VideoView.Video_Color_TransferCharacteristics_SelectedItem = $ColorTransfer
    $VM::VideoView.Video_Color_Space_SelectedItem = $ColorSpace
    $VM::VideoView.Video_Color_Range_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Matrix_SelectedItem = 'auto'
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

    # Clear params list between scenarios
    $paramsType = $asm.GetType('Generate.Video.Params')
    $paramsList = $paramsType.GetField('vParamsList').GetValue($null)
    $paramsList.Clear()
    $paramsList.TrimExcess()
}

function Get-Args([string]$PassType) {
    $genType = $asm.GetType("Generate.FFmpeg+_$PassType")
    return $genType.GetMethod('Arguments').Invoke($null, @())
}

$expectedUhd = '-color_primaries bt2020 -color_trc bt2020-10 -colorspace bt2020nc'

# ------------------------- Preset catalog: HEVC QSV -------------------------
$qsv = New-Object Controls.Video.Codec.HEVC_QSV
$qsvUhd = @($qsv.optimize | Where-Object { $_.Name -eq 'UHD' })[0]
Assert-Equal 'HEVC QSV UHD Command' $qsvUhd.Command $expectedUhd
foreach ($o in $qsv.optimize) {
    Assert-NotContains ("HEVC QSV optimize '{0}' has no -HEVC_QSV-params" -f $o.Name) $o.Command '-HEVC_QSV-params'
    Assert-NotContains ("HEVC QSV optimize '{0}' has no x265 params" -f $o.Name) $o.Command '-x265-params'
    Assert-NotContains ("HEVC QSV optimize '{0}' has no param-style color keys" -f $o.Name) $o.Command 'colormatrix='
}

# ------------------------- Preset catalog: HEVC AMF -------------------------
$amf = New-Object Controls.Video.Codec.HEVC_AMF
$amfUhd = @($amf.optimize | Where-Object { $_.Name -eq 'UHD' })[0]
Assert-Equal 'HEVC AMF UHD Command' $amfUhd.Command $expectedUhd
foreach ($o in $amf.optimize) {
    Assert-NotContains ("HEVC AMF optimize '{0}' has no -HEVC_AMF-params" -f $o.Name) $o.Command '-HEVC_AMF-params'
    Assert-NotContains ("HEVC AMF optimize '{0}' has no x265 params" -f $o.Name) $o.Command '-x265-params'
    Assert-NotContains ("HEVC AMF optimize '{0}' has no param-style color keys" -f $o.Name) $o.Command 'colormatrix='
}

# ------------------------- H.264 QSV / AMF have no UHD preset -------------------------
$h264Qsv = New-Object Controls.Video.Codec.H264_QSV
$h264Amf = New-Object Controls.Video.Codec.H264_AMF
Assert-Equal 'H264 QSV has no UHD optimize preset' ([string]@($h264Qsv.optimize | Where-Object { $_.Name -eq 'UHD' }).Count) '0'
Assert-Equal 'H264 AMF has no UHD optimize preset' ([string]@($h264Amf.optimize | Where-Object { $_.Name -eq 'UHD' }).Count) '0'

# ------------------------- Generated command: HEVC QSV + UHD -------------------------
Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'Medium' '1 Pass' '1500K' 'UHD' 'p010le' 'auto' 'auto' 'auto'
$cmdQsv = Get-Args '1_Pass'
Assert-Contains 'HEVC QSV UHD: codec' $cmdQsv '-c:v hevc_qsv'
Assert-Contains 'HEVC QSV UHD: profile main10' $cmdQsv '-profile:v main10'
Assert-Contains 'HEVC QSV UHD: level 51 (QSV int code)' $cmdQsv '-level 51'
Assert-NotContains 'HEVC QSV UHD: no truncated level 5' $cmdQsv '-level 5 '
Assert-Contains 'HEVC QSV UHD: color_primaries bt2020' $cmdQsv '-color_primaries bt2020'
Assert-Contains 'HEVC QSV UHD: color_trc bt2020-10' $cmdQsv '-color_trc bt2020-10'
Assert-Contains 'HEVC QSV UHD: colorspace bt2020nc' $cmdQsv '-colorspace bt2020nc'
Assert-NotContains 'HEVC QSV UHD: no -HEVC_QSV-params' $cmdQsv '-HEVC_QSV-params'
Assert-NotContains 'HEVC QSV UHD: no -x265-params' $cmdQsv '-x265-params'
Assert-NotContains 'HEVC QSV UHD: no libx265 key syntax' $cmdQsv 'colormatrix='
Assert-Equal 'HEVC QSV UHD: single -color_primaries' ([string]@(Get-OptionValues $cmdQsv '-color_primaries').Count) '1'
Assert-Equal 'HEVC QSV UHD: single -color_trc' ([string]@(Get-OptionValues $cmdQsv '-color_trc').Count) '1'
Assert-Equal 'HEVC QSV UHD: single -colorspace' ([string]@(Get-OptionValues $cmdQsv '-colorspace').Count) '1'

# ------------------------- Generated command: HEVC AMF + UHD -------------------------
Reset-State 'HEVC AMF' '-c:v hevc_amf' 'Medium' '1 Pass' '1500K' 'UHD' 'auto' 'auto' 'auto' 'auto'
$cmdAmf = Get-Args '1_Pass'
Assert-Contains 'HEVC AMF UHD: codec' $cmdAmf '-c:v hevc_amf'
Assert-Contains 'HEVC AMF UHD: profile main10' $cmdAmf '-profile:v main10'
Assert-Contains 'HEVC AMF UHD: level 5.1 (enum name)' $cmdAmf '-level 5.1'
Assert-Contains 'HEVC AMF UHD: bitdepth 10' $cmdAmf '-bitdepth 10'
Assert-Contains 'HEVC AMF UHD: color_primaries bt2020' $cmdAmf '-color_primaries bt2020'
Assert-Contains 'HEVC AMF UHD: color_trc bt2020-10' $cmdAmf '-color_trc bt2020-10'
Assert-Contains 'HEVC AMF UHD: colorspace bt2020nc' $cmdAmf '-colorspace bt2020nc'
Assert-NotContains 'HEVC AMF UHD: no -HEVC_AMF-params' $cmdAmf '-HEVC_AMF-params'
Assert-NotContains 'HEVC AMF UHD: no -x265-params' $cmdAmf '-x265-params'
Assert-NotContains 'HEVC AMF UHD: no libx265 key syntax' $cmdAmf 'colormatrix='
Assert-Equal 'HEVC AMF UHD: single -color_primaries' ([string]@(Get-OptionValues $cmdAmf '-color_primaries').Count) '1'
Assert-Equal 'HEVC AMF UHD: single -color_trc' ([string]@(Get-OptionValues $cmdAmf '-color_trc').Count) '1'
Assert-Equal 'HEVC AMF UHD: single -colorspace' ([string]@(Get-OptionValues $cmdAmf '-colorspace').Count) '1'

# ------------------------- UI color selection wins: HEVC QSV -------------------------
Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'Medium' '1 Pass' '1500K' 'UHD' 'p010le' 'BT.709' 'auto' 'auto'
$cmdPrim = Get-Args '1_Pass'
Assert-Equal 'HEVC QSV UHD + UI Primaries: UI wins' ((@(Get-OptionValues $cmdPrim '-color_primaries')) -join ',') 'bt709'
Assert-Contains 'HEVC QSV UHD + UI Primaries: preset trc kept' $cmdPrim '-color_trc bt2020-10'
Assert-Contains 'HEVC QSV UHD + UI Primaries: preset colorspace kept' $cmdPrim '-colorspace bt2020nc'

Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'Medium' '1 Pass' '1500K' 'UHD' 'p010le' 'auto' 'BT.709' 'auto'
$cmdTrc = Get-Args '1_Pass'
Assert-Equal 'HEVC QSV UHD + UI Transfer: UI wins' ((@(Get-OptionValues $cmdTrc '-color_trc')) -join ',') 'bt709'
Assert-Contains 'HEVC QSV UHD + UI Transfer: preset primaries kept' $cmdTrc '-color_primaries bt2020'
Assert-Contains 'HEVC QSV UHD + UI Transfer: preset colorspace kept' $cmdTrc '-colorspace bt2020nc'

Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'Medium' '1 Pass' '1500K' 'UHD' 'p010le' 'auto' 'auto' 'BT.709'
$cmdSpace = Get-Args '1_Pass'
Assert-Equal 'HEVC QSV UHD + UI Space: UI wins' ((@(Get-OptionValues $cmdSpace '-colorspace')) -join ',') 'bt709'
Assert-Contains 'HEVC QSV UHD + UI Space: preset primaries kept' $cmdSpace '-color_primaries bt2020'
Assert-Contains 'HEVC QSV UHD + UI Space: preset trc kept' $cmdSpace '-color_trc bt2020-10'

# ------------------------- UI color selection wins: HEVC AMF -------------------------
Reset-State 'HEVC AMF' '-c:v hevc_amf' 'Medium' '1 Pass' '1500K' 'UHD' 'auto' 'BT.709' 'BT.709' 'BT.709'
$cmdAmfUi = Get-Args '1_Pass'
Assert-Equal 'HEVC AMF UHD + UI colors: Primaries UI wins' ((@(Get-OptionValues $cmdAmfUi '-color_primaries')) -join ',') 'bt709'
Assert-Equal 'HEVC AMF UHD + UI colors: Transfer UI wins' ((@(Get-OptionValues $cmdAmfUi '-color_trc')) -join ',') 'bt709'
Assert-Equal 'HEVC AMF UHD + UI colors: Space UI wins' ((@(Get-OptionValues $cmdAmfUi '-colorspace')) -join ',') 'bt709'

# ------------------------- x265 UHD still uses single -x265-params -------------------------
Reset-State 'x265' '-c:v libx265' 'Medium' '1 Pass' '1500K' 'UHD' 'yuv420p' 'auto' 'auto' 'auto'
$cmdX265 = Get-Args '1_Pass'
Assert-Contains 'x265 UHD: still emits -x265-params' $cmdX265 '-x265-params'
Assert-Contains 'x265 UHD: colorprim in x265-params' $cmdX265 'colorprim=bt2020'
Assert-NotContains 'x265 UHD: no generic color_primaries from preset' $cmdX265 '-color_primaries bt2020'
Assert-Equal 'x265 UHD: single -x265-params' ([string][regex]::Matches($cmdX265, '(?<![\w-])-x265-params\s').Count) '1'

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0