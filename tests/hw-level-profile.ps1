# Hardware encoder level / profile / pixel-format compatibility - regression tests
#
# The generic FFmpeg `-level` option on AVCodecContext is a plain integer. QSV
# encoders expose no private -level option, so a UI level like "5.1" lands on
# that generic int and gets truncated to 5; the QSV encoder then rejects it
# ("Current codec level is unsupported"). QSV levels must be emitted as the
# integer code major*10+minor (5.1 -> 51, 4.1 -> 41).
#
# Other encoders keep the "M.m" string:
#   - libx264 / libx265: level is a string option
#   - NVENC: the wrapper parses "M.m" itself (4.0 -> 40, 5.0 -> 150)
#   - AMF: level is a private enum whose constants are named "1.0" ... "6.2"
#
# HEVC main10 also needs a 10-bit pixel path:
#   - hevc_qsv: force -pix_fmt p010le when the selected pixel format is not 10-bit
#   - hevc_amf: select 10-bit with the private -bitdepth 10 option
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\hw-level-profile.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\hw-level-profile.ps1 -Exe <path\to\Axiom.exe>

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

function Get-CodecObject([string]$Codec) {
    switch ($Codec) {
        'HEVC QSV'    { New-Object Controls.Video.Codec.HEVC_QSV }
        'HEVC AMF'    { New-Object Controls.Video.Codec.HEVC_AMF }
        'H264 QSV'    { New-Object Controls.Video.Codec.H264_QSV }
        'H264 AMF'    { New-Object Controls.Video.Codec.H264_AMF }
        'H264 NVENC'  { New-Object Controls.Video.Codec.H264_NVENC }
        'HEVC NVENC'  { New-Object Controls.Video.Codec.HEVC_NVENC }
        'x264'        { New-Object Controls.Video.Codec.x264 }
        'x265'        { New-Object Controls.Video.Codec.x265 }
    }
}

function Reset-State(
    [string]$Codec,
    [string]$CodecFlag,
    [string]$Optimize,
    [string]$PixelFormat
) {
    $codecObj = Get-CodecObject $Codec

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
    $VM::VideoView.Video_Quality_SelectedItem = 'Medium'
    $VM::VideoView.Video_Pass_SelectedItem = '1 Pass'
    $VM::VideoView.Video_CRF_Text = '25'
    $VM::VideoView.Video_BitRate_Text = '1500K'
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
    $VM::VideoView.Video_Color_Primaries_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_TransferCharacteristics_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Space_SelectedItem = 'auto'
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

    $paramsType = $asm.GetType('Generate.Video.Params')
    $paramsList = $paramsType.GetField('vParamsList').GetValue($null)
    $paramsList.Clear()
    $paramsList.TrimExcess()
}

function Get-Args([string]$PassType) {
    $genType = $asm.GetType("Generate.FFmpeg+_$PassType")
    return $genType.GetMethod('Arguments').Invoke($null, @())
}

# ------------------------- QSV: level converted to integer code -------------------------
# HEVC QSV UHD: profile main10, level 5.1 -> 51
Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'UHD' 'p010le'
$cmd = Get-Args '1_Pass'
Assert-Equal 'HEVC QSV UHD: level 51' ((@(Get-OptionValues $cmd '-level')) -join ',') '51'
Assert-NotContains 'HEVC QSV UHD: no decimal level' $cmd '-level 5.1'

# H264 QSV Animation: level 4.1 -> 41
Reset-State 'H264 QSV' '-c:v h264_qsv' 'Animation' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-Equal 'H264 QSV Animation: level 41' ((@(Get-OptionValues $cmd '-level')) -join ',') '41'

# H264 QSV Web: level 3.0 -> 30
Reset-State 'H264 QSV' '-c:v h264_qsv' 'Web' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-Equal 'H264 QSV Web: level 30' ((@(Get-OptionValues $cmd '-level')) -join ',') '30'

# HEVC QSV Web: level 3.1 -> 31
Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'Web' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-Equal 'HEVC QSV Web: level 31' ((@(Get-OptionValues $cmd '-level')) -join ',') '31'

# ------------------------- AMF: level enum name string kept -------------------------
Reset-State 'HEVC AMF' '-c:v hevc_amf' 'UHD' 'auto'
$cmd = Get-Args '1_Pass'
Assert-Equal 'HEVC AMF UHD: level 5.1 kept' ((@(Get-OptionValues $cmd '-level')) -join ',') '5.1'

Reset-State 'H264 AMF' '-c:v h264_amf' 'Animation' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-Equal 'H264 AMF Animation: level 4.1 kept' ((@(Get-OptionValues $cmd '-level')) -join ',') '4.1'

# ------------------------- NVENC: level string kept -------------------------
Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'Animation' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-Equal 'H264 NVENC Animation: level 4.1 kept' ((@(Get-OptionValues $cmd '-level')) -join ',') '4.1'

Reset-State 'HEVC NVENC' '-c:v hevc_nvenc' 'UHD' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-Equal 'HEVC NVENC UHD: level 5.1 kept' ((@(Get-OptionValues $cmd '-level')) -join ',') '5.1'

# ------------------------- x264 / x265: level string kept -------------------------
Reset-State 'x264' '-c:v libx264' 'Animation' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-Equal 'x264 Animation: level 4.1 kept' ((@(Get-OptionValues $cmd '-level')) -join ',') '4.1'

Reset-State 'x265' '-c:v libx265' 'UHD' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-Equal 'x265 UHD: level 5.1 kept' ((@(Get-OptionValues $cmd '-level')) -join ',') '5.1'

# ------------------------- HEVC QSV main10: 10-bit pix_fmt forced -------------------------
# Default 8-bit selection + main10: a forced -pix_fmt p010le is appended (last wins)
Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'UHD' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-Contains 'HEVC QSV main10: forced p010le' $cmd '-pix_fmt p010le'
Assert-Equal 'HEVC QSV main10: last pix_fmt is p010le' ((@(Get-OptionValues $cmd '-pix_fmt'))[-1]) 'p010le'

# Already 10-bit: no duplicate forced pix_fmt
Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'UHD' 'p010le'
$cmd = Get-Args '1_Pass'
Assert-Equal 'HEVC QSV main10: single p010le' ((@(Get-OptionValues $cmd '-pix_fmt')).Count.ToString()) '1'

# Non-main10 QSV preset: no forced 10-bit pix_fmt
Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'Web' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-NotContains 'HEVC QSV main: no forced p010le' $cmd '-pix_fmt p010le'

# ------------------------- HEVC AMF main10: -bitdepth 10 -------------------------
Reset-State 'HEVC AMF' '-c:v hevc_amf' 'UHD' 'auto'
$cmd = Get-Args '1_Pass'
Assert-Contains 'HEVC AMF main10: -bitdepth 10' $cmd '-bitdepth 10'

# AMF non-main10 preset: no -bitdepth 10
Reset-State 'H264 AMF' '-c:v h264_amf' 'Animation' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-NotContains 'H264 AMF: no -bitdepth 10' $cmd '-bitdepth 10'

# ------------------------- Regression: x265 UHD still single -x265-params -------------------------
Reset-State 'x265' '-c:v libx265' 'UHD' 'yuv420p'
$cmd = Get-Args '1_Pass'
Assert-Equal 'x265 UHD: single -x265-params' ([string][regex]::Matches($cmd, '(?<![\w-])-x265-params\s').Count) '1'

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0
