# Color option static cache reset - regression tests
#
# Generate.Video.Color.Color_Primaries / Color_TransferCharacteristics /
# Color_Space / Color_Range cache the generated option string in static
# fields. 2 Pass (Arguments/2_Pass.cs) reads those cached fields directly for
# pass 2. The 'auto' branch used to return early without clearing the cache,
# so a color option selected in an earlier generation in the same process
# leaked into pass 2 of a later 2 Pass command after switching back to auto.
#
# These tests run several generations in the same process WITHOUT clearing
# the Color statics between runs (that is the scenario under test):
#   - non-auto selections map to the right options and pass 1 -> pass 2
#     reuse inside one 2 Pass generation still works
#   - switching a color option back to auto clears its cached value
#   - an all-auto 2 Pass command emits no -color_range / -colorspace /
#     -color_primaries / -color_trc in either pass
#   - a partial switch (some auto, some non-auto) only emits the non-auto ones
#   - 1 Pass with auto after non-auto emits nothing
#   - hardware encoder Color Matrix mapping (H264 NVENC) and the HEVC QSV UHD
#     preset -colorspace are never duplicated by stale cached values
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\color-cache-reset.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\color-cache-reset.ps1 -Exe <path\to\Axiom.exe>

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

$colorType = $asm.GetType('Generate.Video.Color')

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

function Assert-Option([string]$Name, [string]$Command, [string]$Option, [string]$ExpectedValue, [int]$ExpectedCount = 1) {
    Assert-Equal ("{0}: {1} count" -f $Name, $Option) ([string](Get-OptionCount $Command $Option)) ([string]$ExpectedCount)
    if ($ExpectedCount -gt 0) {
        Assert-Equal ("{0}: {1} value" -f $Name, $Option) ((@(Get-OptionValues $Command $Option)) -join ',') $ExpectedValue
    }
}

function Get-CodecObject([string]$Codec) {
    switch ($Codec) {
        'x264'        { New-Object Controls.Video.Codec.x264 }
        'H264 NVENC'  { New-Object Controls.Video.Codec.H264_NVENC }
        'HEVC QSV'    { New-Object Controls.Video.Codec.HEVC_QSV }
    }
}

function Set-State(
    [string]$Codec = 'x264',
    [string]$CodecFlag = '-c:v libx264',
    [string]$Optimize = 'None',
    [string]$PixelFormat = 'yuv420p',
    [string]$ColorMatrix = 'auto',
    [string]$ColorSpace = 'auto',
    [string]$ColorPrimaries = 'auto',
    [string]$ColorTransfer = 'auto',
    [string]$ColorRange = 'auto',
    [string]$Pass = '2 Pass'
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
    $VM::VideoView.Video_Quality_SelectedItem = 'Medium'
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
    $VM::VideoView.Video_Color_Primaries_SelectedItem = $ColorPrimaries
    $VM::VideoView.Video_Color_TransferCharacteristics_SelectedItem = $ColorTransfer
    $VM::VideoView.Video_Color_Space_SelectedItem = $ColorSpace
    $VM::VideoView.Video_Color_Range_SelectedItem = $ColorRange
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

    # NOTE: the Color static cache is deliberately NOT cleared here. The
    # generators themselves must reset it.
    $paramsType = $asm.GetType('Generate.Video.Params')
    $paramsList = $paramsType.GetField('vParamsList').GetValue($null)
    $paramsList.Clear()
    $paramsList.TrimExcess()
}

function Get-Args([string]$PassType = '2_Pass') {
    $genType = $asm.GetType("Generate.FFmpeg+_$PassType")
    return $genType.GetMethod('Arguments').Invoke($null, @())
}

function Get-ColorStatic([string]$Name) {
    return [string]$colorType.GetProperty($Name).GetValue($null)
}

function Invoke-ColorMethod([string]$Method, [string]$Item) {
    return [string]$colorType.GetMethod($Method).Invoke($null, @($Item))
}

function Clear-ColorStatics {
    foreach ($prop in @('colorPrimaries', 'colorTransferCharacteristics', 'colorSpace', 'colorRange', 'colorMatrix')) {
        $colorType.GetProperty($prop).SetValue($null, '')
    }
}

# ------------------------- direct method checks: set, then auto clears -------------------------
Clear-ColorStatics

Assert-Equal 'Color_Space BT.709 return' (Invoke-ColorMethod 'Color_Space' 'BT.709') '-colorspace bt709'
Assert-Equal 'Color_Space BT.709 cache' (Get-ColorStatic 'colorSpace') '-colorspace bt709'
Assert-Equal 'Color_Space auto return' (Invoke-ColorMethod 'Color_Space' 'auto') ''
Assert-Equal 'Color_Space auto clears cache' (Get-ColorStatic 'colorSpace') ''

Assert-Equal 'Color_Primaries BT.2020 return' (Invoke-ColorMethod 'Color_Primaries' 'BT.2020') '-color_primaries bt2020'
Assert-Equal 'Color_Primaries BT.2020 cache' (Get-ColorStatic 'colorPrimaries') '-color_primaries bt2020'
Assert-Equal 'Color_Primaries auto return' (Invoke-ColorMethod 'Color_Primaries' 'auto') ''
Assert-Equal 'Color_Primaries auto clears cache' (Get-ColorStatic 'colorPrimaries') ''

Assert-Equal 'Color_TransferCharacteristics SRGB return' (Invoke-ColorMethod 'Color_TransferCharacteristics' 'SRGB') '-color_trc iec61966-2-1'
Assert-Equal 'Color_TransferCharacteristics SRGB cache' (Get-ColorStatic 'colorTransferCharacteristics') '-color_trc iec61966-2-1'
Assert-Equal 'Color_TransferCharacteristics auto return' (Invoke-ColorMethod 'Color_TransferCharacteristics' 'auto') ''
Assert-Equal 'Color_TransferCharacteristics auto clears cache' (Get-ColorStatic 'colorTransferCharacteristics') ''

foreach ($r in @(@('TV', 'tv'), @('PC', 'pc'), @('MPEG', 'mpeg'), @('JPEG', 'jpeg'))) {
    Assert-Equal ("Color_Range {0} return" -f $r[0]) (Invoke-ColorMethod 'Color_Range' $r[0]) ('-color_range ' + $r[1])
    Assert-Equal ("Color_Range {0} cache" -f $r[0]) (Get-ColorStatic 'colorRange') ('-color_range ' + $r[1])
}
Assert-Equal 'Color_Range auto return' (Invoke-ColorMethod 'Color_Range' 'auto') ''
Assert-Equal 'Color_Range auto clears cache' (Get-ColorStatic 'colorRange') ''

# per-field independence: auto on one field leaves the other cached fields alone
Clear-ColorStatics
Invoke-ColorMethod 'Color_Primaries' 'BT.709' | Out-Null
Invoke-ColorMethod 'Color_TransferCharacteristics' 'BT.709' | Out-Null
Invoke-ColorMethod 'Color_Space' 'BT.709' | Out-Null
Invoke-ColorMethod 'Color_Range' 'TV' | Out-Null
Invoke-ColorMethod 'Color_Space' 'auto' | Out-Null
Assert-Equal 'auto Color_Space leaves colorPrimaries cache' (Get-ColorStatic 'colorPrimaries') '-color_primaries bt709'
Assert-Equal 'auto Color_Space leaves colorTransferCharacteristics cache' (Get-ColorStatic 'colorTransferCharacteristics') '-color_trc bt709'
Assert-Equal 'auto Color_Space leaves colorRange cache' (Get-ColorStatic 'colorRange') '-color_range tv'

# colorMatrix is a legacy static that no generator assigns; it stays empty
Assert-Equal 'colorMatrix legacy static remains empty' (Get-ColorStatic 'colorMatrix') ''

# ------------------------- 2 Pass: non-auto -> auto in the same process -------------------------
Clear-ColorStatics

# run 1: all four non-auto
Set-State -Codec 'x264' -CodecFlag '-c:v libx264' -Pass '2 Pass' `
    -ColorSpace 'BT.709' -ColorPrimaries 'BT.2020' -ColorTransfer 'BT.2020 10-bit' -ColorRange 'TV'
$cmd = Get-Args '2_Pass'
$parts = $cmd -split '&&'
Assert-Equal 'x264 2 Pass run1: two pass commands' ([string]$parts.Count) '2'
Assert-Option 'x264 2 Pass run1 pass1' $parts[0] '-colorspace' 'bt709'
Assert-Option 'x264 2 Pass run1 pass1' $parts[0] '-color_primaries' 'bt2020'
Assert-Option 'x264 2 Pass run1 pass1' $parts[0] '-color_trc' 'bt2020-10'
Assert-Option 'x264 2 Pass run1 pass1' $parts[0] '-color_range' 'tv'
Assert-Option 'x264 2 Pass run1 pass2 (pass1 -> pass2 reuse)' $parts[1] '-colorspace' 'bt709'
Assert-Option 'x264 2 Pass run1 pass2 (pass1 -> pass2 reuse)' $parts[1] '-color_primaries' 'bt2020'
Assert-Option 'x264 2 Pass run1 pass2 (pass1 -> pass2 reuse)' $parts[1] '-color_trc' 'bt2020-10'
Assert-Option 'x264 2 Pass run1 pass2 (pass1 -> pass2 reuse)' $parts[1] '-color_range' 'tv'

# run 2: switch everything back to auto - statics are NOT cleared by the test
Set-State -Codec 'x264' -CodecFlag '-c:v libx264' -Pass '2 Pass'
$cmd = Get-Args '2_Pass'
$parts = $cmd -split '&&'
Assert-Equal 'x264 2 Pass run2: two pass commands' ([string]$parts.Count) '2'
Assert-Option 'x264 2 Pass run2 auto pass1' $parts[0] '-colorspace' 'bt709' 0
Assert-Option 'x264 2 Pass run2 auto pass1' $parts[0] '-color_primaries' 'bt2020' 0
Assert-Option 'x264 2 Pass run2 auto pass1' $parts[0] '-color_trc' 'bt2020-10' 0
Assert-Option 'x264 2 Pass run2 auto pass1' $parts[0] '-color_range' 'tv' 0
Assert-Option 'x264 2 Pass run2 auto pass2 (no stale cache)' $parts[1] '-colorspace' 'bt709' 0
Assert-Option 'x264 2 Pass run2 auto pass2 (no stale cache)' $parts[1] '-color_primaries' 'bt2020' 0
Assert-Option 'x264 2 Pass run2 auto pass2 (no stale cache)' $parts[1] '-color_trc' 'bt2020-10' 0
Assert-Option 'x264 2 Pass run2 auto pass2 (no stale cache)' $parts[1] '-color_range' 'tv' 0
Assert-Equal 'x264 2 Pass run2 auto: colorSpace cache cleared' (Get-ColorStatic 'colorSpace') ''
Assert-Equal 'x264 2 Pass run2 auto: colorPrimaries cache cleared' (Get-ColorStatic 'colorPrimaries') ''
Assert-Equal 'x264 2 Pass run2 auto: colorTransferCharacteristics cache cleared' (Get-ColorStatic 'colorTransferCharacteristics') ''
Assert-Equal 'x264 2 Pass run2 auto: colorRange cache cleared' (Get-ColorStatic 'colorRange') ''

# run 3: partial switch - only Color Space + Color Primaries non-auto
Set-State -Codec 'x264' -CodecFlag '-c:v libx264' -Pass '2 Pass' `
    -ColorSpace 'BT.2020 NCL' -ColorPrimaries 'BT.709'
$cmd = Get-Args '2_Pass'
$parts = $cmd -split '&&'
Assert-Option 'x264 2 Pass run3 partial pass1' $parts[0] '-colorspace' 'bt2020nc'
Assert-Option 'x264 2 Pass run3 partial pass1' $parts[0] '-color_primaries' 'bt709'
Assert-Option 'x264 2 Pass run3 partial pass1' $parts[0] '-color_trc' 'bt2020-10' 0
Assert-Option 'x264 2 Pass run3 partial pass1' $parts[0] '-color_range' 'tv' 0
Assert-Option 'x264 2 Pass run3 partial pass2' $parts[1] '-colorspace' 'bt2020nc'
Assert-Option 'x264 2 Pass run3 partial pass2' $parts[1] '-color_primaries' 'bt709'
Assert-Option 'x264 2 Pass run3 partial pass2' $parts[1] '-color_trc' 'bt2020-10' 0
Assert-Option 'x264 2 Pass run3 partial pass2' $parts[1] '-color_range' 'tv' 0

# run 4: only Color Primaries non-auto - Color Space must be cleared from run 3
Set-State -Codec 'x264' -CodecFlag '-c:v libx264' -Pass '2 Pass' -ColorPrimaries 'BT.709'
$cmd = Get-Args '2_Pass'
$parts = $cmd -split '&&'
Assert-Option 'x264 2 Pass run4 pass1' $parts[0] '-colorspace' 'bt2020nc' 0
Assert-Option 'x264 2 Pass run4 pass1' $parts[0] '-color_primaries' 'bt709'
Assert-Option 'x264 2 Pass run4 pass2' $parts[1] '-colorspace' 'bt2020nc' 0
Assert-Option 'x264 2 Pass run4 pass2' $parts[1] '-color_primaries' 'bt709'

# run 5: back to auto - nothing stale in pass 2
Set-State -Codec 'x264' -CodecFlag '-c:v libx264' -Pass '2 Pass'
$cmd = Get-Args '2_Pass'
$parts = $cmd -split '&&'
Assert-Option 'x264 2 Pass run5 auto pass2' $parts[1] '-colorspace' 'bt2020nc' 0
Assert-Option 'x264 2 Pass run5 auto pass2' $parts[1] '-color_primaries' 'bt709' 0

# ------------------------- 1 Pass: non-auto -> auto -------------------------
Set-State -Codec 'x264' -CodecFlag '-c:v libx264' -Pass '1 Pass' `
    -ColorSpace 'BT.709' -ColorPrimaries 'BT.2020' -ColorTransfer 'BT.2020 10-bit' -ColorRange 'TV'
$cmd = Get-Args '1_Pass'
Assert-Option 'x264 1 Pass non-auto' $cmd '-colorspace' 'bt709'
Assert-Option 'x264 1 Pass non-auto' $cmd '-color_primaries' 'bt2020'
Assert-Option 'x264 1 Pass non-auto' $cmd '-color_trc' 'bt2020-10'
Assert-Option 'x264 1 Pass non-auto' $cmd '-color_range' 'tv'

Set-State -Codec 'x264' -CodecFlag '-c:v libx264' -Pass '1 Pass'
$cmd = Get-Args '1_Pass'
Assert-Option 'x264 1 Pass auto' $cmd '-colorspace' 'bt709' 0
Assert-Option 'x264 1 Pass auto' $cmd '-color_primaries' 'bt2020' 0
Assert-Option 'x264 1 Pass auto' $cmd '-color_trc' 'bt2020-10' 0
Assert-Option 'x264 1 Pass auto' $cmd '-color_range' 'tv' 0

# ------------------------- H264 NVENC: Color Space <-> Color Matrix <-> auto -------------------------
# 2 Pass reads the cached Color fields for pass 2; the hardware Color Matrix
# mapping is emitted by Params.HardwareColorMatrixOption in both passes. A
# stale cached -colorspace would duplicate it in pass 2.
Set-State -Codec 'H264 NVENC' -CodecFlag '-c:v h264_nvenc' -Pass '2 Pass' -ColorSpace 'BT.709'
$cmd = Get-Args '2_Pass'
$parts = $cmd -split '&&'
Assert-Option 'NVENC 2 Pass Color Space BT.709 pass1' $parts[0] '-colorspace' 'bt709'
Assert-Option 'NVENC 2 Pass Color Space BT.709 pass2' $parts[1] '-colorspace' 'bt709'

Set-State -Codec 'H264 NVENC' -CodecFlag '-c:v h264_nvenc' -Pass '2 Pass' -ColorMatrix 'BT.709'
$cmd = Get-Args '2_Pass'
$parts = $cmd -split '&&'
Assert-Option 'NVENC 2 Pass Color Matrix BT.709 (after Color Space) pass1' $parts[0] '-colorspace' 'bt709'
Assert-Option 'NVENC 2 Pass Color Matrix BT.709 (after Color Space) pass2' $parts[1] '-colorspace' 'bt709'
Assert-NotContains 'NVENC 2 Pass Color Matrix BT.709: no -x264-params' $cmd '-x264-params'

Set-State -Codec 'H264 NVENC' -CodecFlag '-c:v h264_nvenc' -Pass '2 Pass'
$cmd = Get-Args '2_Pass'
$parts = $cmd -split '&&'
Assert-Option 'NVENC 2 Pass auto (after Color Matrix) pass1' $parts[0] '-colorspace' 'bt709' 0
Assert-Option 'NVENC 2 Pass auto (after Color Matrix) pass2' $parts[1] '-colorspace' 'bt709' 0

# ------------------------- HEVC QSV UHD preset: Color Space -> auto -------------------------
Set-State -Codec 'HEVC QSV' -CodecFlag '-c:v hevc_qsv' -Optimize 'UHD' -PixelFormat 'p010le' -Pass '2 Pass' -ColorSpace 'BT.709'
$cmd = Get-Args '2_Pass'
$parts = $cmd -split '&&'
Assert-Option 'HEVC QSV UHD + Color Space BT.709 pass1' $parts[0] '-colorspace' 'bt709'
Assert-Option 'HEVC QSV UHD + Color Space BT.709 pass2' $parts[1] '-colorspace' 'bt709'

Set-State -Codec 'HEVC QSV' -CodecFlag '-c:v hevc_qsv' -Optimize 'UHD' -PixelFormat 'p010le' -Pass '2 Pass'
$cmd = Get-Args '2_Pass'
$parts = $cmd -split '&&'
Assert-Option 'HEVC QSV UHD auto pass1: preset -colorspace bt2020nc only' $parts[0] '-colorspace' 'bt2020nc'
Assert-Option 'HEVC QSV UHD auto pass2: preset -colorspace bt2020nc only' $parts[1] '-colorspace' 'bt2020nc'
Assert-Option 'HEVC QSV UHD auto pass2: no stale -color_range' $parts[1] '-color_range' 'tv' 0
Assert-Option 'HEVC QSV UHD auto pass2: single preset -color_primaries' $parts[1] '-color_primaries' 'bt2020'
Assert-Option 'HEVC QSV UHD auto pass2: single preset -color_trc' $parts[1] '-color_trc' 'bt2020-10'

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0