# Hardware encoder Color Matrix -> generic -colorspace - regression tests
#
# FFmpeg's -x264-params / -x265-params are private options of libx264 / libx265
# only. Hardware encoders (NVENC / QSV / AMF) ignore them (FFmpeg logs
# "Codec AVOption ... has not been used for any stream"), so a non-auto UI
# Color Matrix used to be silently dropped. For the six hardware encoders the
# Color Matrix is now mapped to the generic FFmpeg output option -colorspace
# (bt709, fcc, bt470bg, smpte170m, smpte240m).
#
# Rules:
#   - an explicit UI Color Space (-colorspace) wins over Color Matrix; only
#     one -colorspace is ever emitted
#   - the HEVC QSV / AMF UHD preset -colorspace (bt2020nc) is dropped when the
#     UI selects Color Space or Color Matrix (UI value wins)
#   - libx264 / libx265 keep -x264-params / -x265-params "colormatrix=..."
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\hw-color-matrix.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\hw-color-matrix.ps1 -Exe <path\to\Axiom.exe>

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
    foreach ($m in [regex]::Matches($Command, '(?<![\w-])' + [regex]::Escape($Option) + '\s+([^\s"]+)')) {
        $values += $m.Groups[1].Value
    }
    return $values
}

function Get-OptionCount([string]$Command, [string]$Option) {
    return [regex]::Matches($Command, '(?<![\w-])' + [regex]::Escape($Option) + '\s').Count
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
    [string]$PixelFormat,
    [string]$ColorMatrix = 'auto',
    [string]$ColorSpace = 'auto',
    [string]$Pass = '1 Pass',
    [string]$Quality = 'Medium'
) {
    $codecObj = Get-CodecObject $Codec

    $VM::MainView.Input_Text = 'D:\videos\sample.mp4'
    $VM::MainView.Output_Text = 'D:\out\sample.mp4'
    $VM::MainView.Batch_IsChecked = $false
    $VM::FormatView.Format_Container_SelectedItem = 'mp4'
    $VM::FormatView.Format_MediaType_SelectedItem = 'Video'
    $VM::FormatView.Format_Cut_SelectedItem = 'No'
    $VM::ConfigureView.Shell_SelectedItem = 'CMD'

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
    $VM::VideoView.Video_Color_Space_SelectedItem = $ColorSpace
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

    # 2 Pass reuses the cached Color option strings for pass 2, and the
    # Color_*() generators leave them untouched on 'auto'; clear them so
    # values from an earlier Reset-State in the same process cannot leak.
    $colorType = $asm.GetType('Generate.Video.Color')
    foreach ($prop in @('colorPrimaries', 'colorTransferCharacteristics', 'colorSpace', 'colorRange', 'colorMatrix')) {
        $colorType.GetProperty($prop).SetValue($null, '')
    }

    $paramsType = $asm.GetType('Generate.Video.Params')
    $paramsList = $paramsType.GetField('vParamsList').GetValue($null)
    $paramsList.Clear()
    $paramsList.TrimExcess()
}

function Get-Args([string]$PassType = '1_Pass') {
    $genType = $asm.GetType("Generate.FFmpeg+_$PassType")
    return $genType.GetMethod('Arguments').Invoke($null, @())
}

# ------------------------- mapping helper -------------------------
$paramsType = $asm.GetType('Generate.Video.Params')
$mapMethod = $paramsType.GetMethod('ColorMatrixToColorSpace')

foreach ($pair in @(
    @('BT.709', 'bt709'),
    @('FCC', 'fcc'),
    @('BT.470BG', 'bt470bg'),
    @('SMPTE-170M', 'smpte170m'),
    @('SMPTE-240M', 'smpte240m'),
    @('auto', '')
)) {
    $actual = [string]$mapMethod.Invoke($null, @($pair[0]))
    Assert-Equal ("ColorMatrixToColorSpace '{0}'" -f $pair[0]) $actual $pair[1]
}

# ------------------------- hardware encoders: -colorspace, never x264/x265 params -------------------------
$hwCodecs = @(
    @('H264 NVENC', '-c:v h264_nvenc', 'None',      'yuv420p'),
    @('HEVC NVENC', '-c:v hevc_nvenc', 'UHD',       'yuv420p'),
    @('H264 QSV',   '-c:v h264_qsv',   'None',      'yuv420p'),
    @('HEVC QSV',   '-c:v hevc_qsv',   'UHD',       'p010le'),
    @('H264 AMF',   '-c:v h264_amf',   'None',      'yuv420p'),
    @('HEVC AMF',   '-c:v hevc_amf',   'UHD',       'auto')
)

foreach ($h in $hwCodecs) {
    $name = $h[0]

    Reset-State $name $h[1] $h[2] $h[3] 'BT.709' 'auto'
    $cmd = Get-Args '1_Pass'
    Assert-Equal ("{0} Color Matrix BT.709: single -colorspace bt709" -f $name) ((@(Get-OptionValues $cmd '-colorspace')) -join ',') 'bt709'
    Assert-Equal ("{0} Color Matrix BT.709: one -colorspace" -f $name) ([string](Get-OptionCount $cmd '-colorspace')) '1'
    Assert-NotContains ("{0}: no -x264-params" -f $name) $cmd '-x264-params'
    Assert-NotContains ("{0}: no -x265-params" -f $name) $cmd '-x265-params'
    Assert-NotContains ("{0}: no colormatrix=" -f $name) $cmd 'colormatrix='
    Assert-Contains ("{0}: codec flag kept" -f $name) $cmd $h[1]
}

# ------------------------- matrix value mapping in generated commands -------------------------
foreach ($m in @(
    @('FCC', 'fcc'),
    @('BT.470BG', 'bt470bg'),
    @('SMPTE-170M', 'smpte170m'),
    @('SMPTE-240M', 'smpte240m')
)) {
    Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'None' 'yuv420p' $m[0] 'auto'
    $cmd = Get-Args '1_Pass'
    Assert-Equal ("H264 NVENC Color Matrix {0} -> -colorspace {1}" -f $m[0], $m[1]) ((@(Get-OptionValues $cmd '-colorspace')) -join ',') $m[1]
    Assert-NotContains ("H264 NVENC Color Matrix {0}: no -x264-params" -f $m[0]) $cmd '-x264-params'
}

Reset-State 'HEVC AMF' '-c:v hevc_amf' 'UHD' 'auto' 'SMPTE-170M' 'auto'
$cmd = Get-Args '1_Pass'
Assert-Equal 'HEVC AMF Color Matrix SMPTE-170M -> -colorspace smpte170m' ((@(Get-OptionValues $cmd '-colorspace')) -join ',') 'smpte170m'
Assert-Equal 'HEVC AMF Color Matrix SMPTE-170M: one -colorspace' ([string](Get-OptionCount $cmd '-colorspace')) '1'

# ------------------------- auto Color Matrix: nothing emitted -------------------------
Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'None' 'yuv420p' 'auto' 'auto'
$cmd = Get-Args '1_Pass'
Assert-Equal 'H264 NVENC Color Matrix auto: no -colorspace' ([string](Get-OptionCount $cmd '-colorspace')) '0'
Assert-NotContains 'H264 NVENC Color Matrix auto: no -x264-params' $cmd '-x264-params'

# ------------------------- Color Space UI wins over Color Matrix -------------------------
Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'None' 'yuv420p' 'BT.709' 'BT.709'
$cmd = Get-Args '1_Pass'
Assert-Equal 'NVENC Color Matrix + Color Space: single -colorspace' ([string](Get-OptionCount $cmd '-colorspace')) '1'
Assert-Equal 'NVENC Color Matrix + Color Space: value bt709' ((@(Get-OptionValues $cmd '-colorspace')) -join ',') 'bt709'

Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'None' 'yuv420p' 'BT.709' 'BT.2020 NCL'
$cmd = Get-Args '1_Pass'
Assert-Equal 'NVENC Color Matrix BT.709 + Color Space BT.2020 NCL: single -colorspace' ([string](Get-OptionCount $cmd '-colorspace')) '1'
Assert-Equal 'NVENC Color Matrix BT.709 + Color Space BT.2020 NCL: Color Space wins' ((@(Get-OptionValues $cmd '-colorspace')) -join ',') 'bt2020nc'
Assert-NotContains 'NVENC Color Matrix BT.709 + Color Space BT.2020 NCL: no x264-params' $cmd '-x264-params'

Reset-State 'H264 QSV' '-c:v h264_qsv' 'None' 'yuv420p' 'BT.470BG' 'BT.709'
$cmd = Get-Args '1_Pass'
Assert-Equal 'QSV Color Matrix BT.470BG + Color Space BT.709: Color Space wins' ((@(Get-OptionValues $cmd '-colorspace')) -join ',') 'bt709'
Assert-Equal 'QSV Color Matrix BT.470BG + Color Space BT.709: single -colorspace' ([string](Get-OptionCount $cmd '-colorspace')) '1'

Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'None' 'yuv420p' 'auto' 'BT.709'
$cmd = Get-Args '1_Pass'
Assert-Equal 'NVENC Color Matrix auto + Color Space BT.709: single -colorspace bt709' ((@(Get-OptionValues $cmd '-colorspace')) -join ',') 'bt709'

# ------------------------- HEVC QSV / AMF UHD preset: UI Color Matrix beats preset bt2020nc -------------------------
Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'UHD' 'p010le' 'BT.709' 'auto'
$cmd = Get-Args '1_Pass'
Assert-Equal 'HEVC QSV UHD + Color Matrix BT.709: single -colorspace' ([string](Get-OptionCount $cmd '-colorspace')) '1'
Assert-Equal 'HEVC QSV UHD + Color Matrix BT.709: UI bt709 wins' ((@(Get-OptionValues $cmd '-colorspace')) -join ',') 'bt709'
Assert-NotContains 'HEVC QSV UHD + Color Matrix BT.709: preset bt2020nc dropped' $cmd '-colorspace bt2020nc'
Assert-Contains 'HEVC QSV UHD + Color Matrix BT.709: preset primaries kept' $cmd '-color_primaries bt2020'
Assert-Contains 'HEVC QSV UHD + Color Matrix BT.709: preset transfer kept' $cmd '-color_trc bt2020-10'
Assert-Contains 'HEVC QSV UHD + Color Matrix BT.709: level 51 kept' $cmd '-level 51'
Assert-Contains 'HEVC QSV UHD + Color Matrix BT.709: p010le kept' $cmd '-pix_fmt p010le'
Assert-NotContains 'HEVC QSV UHD + Color Matrix BT.709: no -x265-params' $cmd '-x265-params'

Reset-State 'HEVC AMF' '-c:v hevc_amf' 'UHD' 'auto' 'BT.709' 'auto'
$cmd = Get-Args '1_Pass'
Assert-Equal 'HEVC AMF UHD + Color Matrix BT.709: single -colorspace' ([string](Get-OptionCount $cmd '-colorspace')) '1'
Assert-Equal 'HEVC AMF UHD + Color Matrix BT.709: UI bt709 wins' ((@(Get-OptionValues $cmd '-colorspace')) -join ',') 'bt709'
Assert-NotContains 'HEVC AMF UHD + Color Matrix BT.709: preset bt2020nc dropped' $cmd '-colorspace bt2020nc'
Assert-Contains 'HEVC AMF UHD + Color Matrix BT.709: preset primaries kept' $cmd '-color_primaries bt2020'
Assert-Contains 'HEVC AMF UHD + Color Matrix BT.709: -bitdepth 10 kept' $cmd '-bitdepth 10'

Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'UHD' 'p010le' 'BT.709' 'BT.2020 NCL'
$cmd = Get-Args '1_Pass'
Assert-Equal 'HEVC QSV UHD + Color Matrix BT.709 + Color Space BT.2020 NCL: single -colorspace' ([string](Get-OptionCount $cmd '-colorspace')) '1'
Assert-Equal 'HEVC QSV UHD + Color Matrix BT.709 + Color Space BT.2020 NCL: Color Space wins' ((@(Get-OptionValues $cmd '-colorspace')) -join ',') 'bt2020nc'

# HEVC QSV UHD, Color Matrix auto: preset bt2020nc still emitted
Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'UHD' 'p010le' 'auto' 'auto'
$cmd = Get-Args '1_Pass'
Assert-Equal 'HEVC QSV UHD Color Matrix auto: preset -colorspace bt2020nc kept' ((@(Get-OptionValues $cmd '-colorspace')) -join ',') 'bt2020nc'
Assert-Equal 'HEVC QSV UHD Color Matrix auto: single -colorspace' ([string](Get-OptionCount $cmd '-colorspace')) '1'

# ------------------------- 2 Pass: both passes carry -colorspace once -------------------------
Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'None' 'yuv420p' 'BT.709' 'auto' '2 Pass'
$cmd = Get-Args '2_Pass'
$parts = $cmd -split '&&'
Assert-Equal 'NVENC 2 Pass: two pass commands' ([string]$parts.Count) '2'
Assert-Equal 'NVENC 2 Pass: pass 1 single -colorspace bt709' ((@(Get-OptionValues $parts[0] '-colorspace')) -join ',') 'bt709'
Assert-Equal 'NVENC 2 Pass: pass 2 single -colorspace bt709' ((@(Get-OptionValues $parts[1] '-colorspace')) -join ',') 'bt709'
Assert-Equal 'NVENC 2 Pass: pass 1 one -colorspace' ([string](Get-OptionCount $parts[0] '-colorspace')) '1'
Assert-Equal 'NVENC 2 Pass: pass 2 one -colorspace' ([string](Get-OptionCount $parts[1] '-colorspace')) '1'
Assert-NotContains 'NVENC 2 Pass: no colormatrix=' $cmd 'colormatrix='

# ------------------------- libx264 / libx265 regression: private params unchanged -------------------------
Reset-State 'x264' '-c:v libx264' 'None' 'yuv420p' 'BT.709' 'auto'
$cmd = Get-Args '1_Pass'
Assert-Contains 'x264 Color Matrix BT.709: -x264-params colormatrix kept' $cmd '-x264-params "colormatrix=bt709"'
Assert-Equal 'x264 Color Matrix BT.709: no -colorspace' ([string](Get-OptionCount $cmd '-colorspace')) '0'

Reset-State 'x264' '-c:v libx264' 'None' 'yuv420p' 'auto' 'auto'
$cmd = Get-Args '1_Pass'
Assert-NotContains 'x264 Color Matrix auto: no -x264-params' $cmd '-x264-params'

Reset-State 'x265' '-c:v libx265' 'UHD' 'yuv420p' 'BT.709' 'auto'
$cmd = Get-Args '1_Pass'
Assert-Equal 'x265 UHD + Color Matrix BT.709: single -x265-params' ([string](Get-OptionCount $cmd '-x265-params')) '1'
Assert-Contains 'x265 UHD + Color Matrix BT.709: UI colormatrix merged' $cmd 'colormatrix=bt709'
Assert-Contains 'x265 UHD + Color Matrix BT.709: preset colorprim kept' $cmd 'colorprim=bt2020'
Assert-NotContains 'x265 UHD + Color Matrix BT.709: preset colormatrix dropped' $cmd 'colormatrix=bt2020nc'
Assert-Equal 'x265 UHD + Color Matrix BT.709: no -colorspace' ([string](Get-OptionCount $cmd '-colorspace')) '0'

Reset-State 'x265' '-c:v libx265' 'UHD' 'yuv420p' 'auto' 'auto'
$cmd = Get-Args '1_Pass'
Assert-Equal 'x265 UHD Color Matrix auto: single -x265-params' ([string](Get-OptionCount $cmd '-x265-params')) '1'
Assert-Contains 'x265 UHD Color Matrix auto: preset colormatrix kept' $cmd 'colormatrix=bt2020nc'

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0
