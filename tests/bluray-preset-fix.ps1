# Hardware encoder Blu-ray Optimize presets + x264 Blu-ray -x264-params merge - regression tests
#
# The Blu-ray Optimize preset used to emit libx264 private syntax for every
# H.264 codec: "-deblock 0:0 -H264_NVENC-params ..." / "-H264_QSV-params ..." /
# "-H264_AMF-params ...". FFmpeg rejects the -H264_*-params options at argument
# parsing ("Unrecognized option ... Option not found") and the hardware encoders
# do not support the libx264 keys. The hardware presets now only use options the
# FFmpeg encoders actually define (high profile, level, AUD, VBV via
# -maxrate/-bufsize, generic BT.709 color tags, -bluray-compat for NVENC).
#
# libx264 keeps the original -deblock 0:0 -x264-params "..." preset, but the
# preset params are merged into the single -x264-params built by
# Params.QualityParams (like the x265 UHD preset): FFmpeg keeps only the last
# -x264-params, so the old second option replaced the UI Color Matrix / CRF /
# pass / lossless values.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Real FFmpeg encodes run when ffmpeg is on PATH or -FFmpeg is supplied;
# hardware encoders fall back to option-parse assertions when no device exists.
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\bluray-preset-fix.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\bluray-preset-fix.ps1 -Exe <path\to\Axiom.exe> -FFmpeg <path\to\ffmpeg.exe>

param(
    [string]$Exe = (Join-Path $PSScriptRoot '..\source\Axiom\Axiom\bin\Release\Axiom.exe'),
    [string]$FFmpeg = ''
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
$script:skipped = 0
$VM = [ViewModel.VM]

function Assert-True([string]$Name, [bool]$Condition, [string]$Detail = '') {
    $script:total++
    if ($Condition) {
        Write-Host ("PASS  {0}" -f $Name)
    } else {
        $script:failures++
        Write-Host ("FAIL  {0}" -f $Name)
        if ($Detail) { Write-Host ("      {0}" -f $Detail) }
    }
}

function Assert-Contains([string]$Name, [string]$Actual, [string]$Expected) {
    Assert-True $Name ($Actual.IndexOf($Expected, [StringComparison]::OrdinalIgnoreCase) -ge 0) ("missing '{0}' in: {1}" -f $Expected, $Actual)
}

function Assert-NotContains([string]$Name, [string]$Actual, [string]$Forbidden) {
    Assert-True $Name ($Actual.IndexOf($Forbidden, [StringComparison]::OrdinalIgnoreCase) -lt 0) ("unexpected '{0}' in: {1}" -f $Forbidden, $Actual)
}

function Assert-Count([string]$Name, [string]$Actual, [string]$Pattern, [int]$Expected) {
    $n = ([regex]::Matches($Actual, [regex]::Escape($Pattern))).Count
    Assert-True $Name ($n -eq $Expected) ("expected {0} x '{1}', got {2} in: {3}" -f $Expected, $Pattern, $n, $Actual)
}

function Reset-State([string]$Codec, [string]$CodecFlag, [string]$TypeName, [string]$Quality, [string]$Pass, [string]$BitRate, [string]$Optimize,
                     [string]$ColorMatrix = 'auto', [string]$ColorSpace = 'auto', [string]$ColorPrimaries = 'auto',
                     [string]$LevelOverride = '', [string]$MaxRate = '', [string]$BufSize = '') {
    if ([string]::IsNullOrEmpty($ColorMatrix)) { $ColorMatrix = 'auto' }
    if ([string]::IsNullOrEmpty($ColorSpace)) { $ColorSpace = 'auto' }
    if ([string]::IsNullOrEmpty($ColorPrimaries)) { $ColorPrimaries = 'auto' }
    $codecObj = New-Object ("Controls.Video.Codec." + $TypeName)
    $optItem = @($codecObj.optimize | Where-Object { $_.Name -eq $Optimize })[0]
    if ($null -eq $optItem) { throw "no Optimize item '$Optimize' for $Codec" }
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
    $VM::VideoView.Video_EncodeSpeed_SelectedItem = 'none'
    $VM::VideoView.Video_Quality_SelectedItem = $Quality
    $VM::VideoView.Video_Pass_SelectedItem = $Pass
    $VM::VideoView.Video_CRF_Text = '25'
    $VM::VideoView.Video_BitRate_Text = $BitRate
    $VM::VideoView.Video_MinRate_Text = ''
    $VM::VideoView.Video_MaxRate_Text = $MaxRate
    $VM::VideoView.Video_BufSize_Text = $BufSize
    $VM::VideoView.Video_VBR_IsChecked = $false
    $VM::VideoView.Video_HWAccel_SelectedItem = 'Off'
    $VM::VideoView.Video_HWAccel_Transcode_SelectedItem = 'auto'
    $VM::VideoView.Video_HWAccel_Decode_SelectedItem = 'off'
    $VM::VideoView.Video_Vsync_SelectedItem = 'off'
    $VM::VideoView.Video_Optimize_SelectedItem = $Optimize
    $VM::VideoView.Video_Optimize_Tune_SelectedItem = $optItem.Tune
    $VM::VideoView.Video_Optimize_Profile_SelectedItem = $optItem.Profile
    if ($LevelOverride) { $VM::VideoView.Video_Optimize_Level_SelectedItem = $LevelOverride } else { $VM::VideoView.Video_Optimize_Level_SelectedItem = $optItem.Level }
    $VM::VideoView.Video_PixelFormat_SelectedItem = 'auto'
    $VM::VideoView.Video_FPS_SelectedItem = 'auto'
    $VM::VideoView.Video_FPS_Text = ''
    $VM::VideoView.Video_AspectRatio_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Space_SelectedItem = $ColorSpace
    $VM::VideoView.Video_Color_TransferCharacteristics_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Primaries_SelectedItem = $ColorPrimaries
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
    # Reset all static generator fields (vParamsList, Color cache, Quality cache, vFilter)
    $asm.GetType('Axiom.MainWindow').GetMethod('ClearGlobalVariables').Invoke($null, @())
}

function Get-Args([string]$PassType) {
    return $asm.GetType("Generate.FFmpeg+_$PassType").GetMethod('Arguments').Invoke($null, @())
}

function Flatten([string]$s) {
    return ($s -replace '\s+', ' ').Trim()
}

function Extract-Opts([string]$cmd) {
    $m = [regex]::Match((Flatten $cmd), '(-c:v\s+\S+\s+.*?)\s+-vf\s')
    return $m.Groups[1].Value
}

# ============================================================
# 1. Command generation assertions (no FFmpeg required)
# ============================================================

# ---------------- x264 Blu-ray (libx264 private params kept) ----------------
Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray'
$cmd = Flatten (Get-Args '1_Pass')
Assert-Count 'x264 Blu-ray auto: single -x264-params' $cmd '-x264-params' 1
Assert-Contains 'x264 Blu-ray auto: -deblock 0:0 kept' $cmd '-deblock 0:0'
Assert-Contains 'x264 Blu-ray auto: bluray-compat' $cmd 'bluray-compat=1'
Assert-Contains 'x264 Blu-ray auto: level=4.1' $cmd 'level=4.1'
Assert-Contains 'x264 Blu-ray auto: open-gop=1' $cmd 'open-gop=1'
Assert-Contains 'x264 Blu-ray auto: slices=4' $cmd 'slices=4'
Assert-Contains 'x264 Blu-ray auto: colorprim/colormatrix bt709' $cmd 'colorprim=bt709:colormatrix=bt709'
Assert-Contains 'x264 Blu-ray auto: vbv-maxrate/vbv-bufsize' $cmd 'vbv-maxrate=40000:vbv-bufsize=30000'
Assert-Contains 'x264 Blu-ray auto: me=umh:ref=4' $cmd 'me=umh:ref=4'
Assert-Contains 'x264 Blu-ray auto: nal-hrd=vbr' $cmd 'nal-hrd=vbr'
Assert-Contains 'x264 Blu-ray auto: aud=1:b-pyramid=strict' $cmd 'aud=1:b-pyramid=strict'
Assert-NotContains 'x264 Blu-ray auto: no hardware params' $cmd '-H264_'

# ---------------- x264 Blu-ray + UI Color Matrix ----------------
Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray' 'SMPTE-170M'
$cmdCm = Flatten (Get-Args '1_Pass')
Assert-Count 'x264 Blu-ray + ColorMatrix: single -x264-params' $cmdCm '-x264-params' 1
Assert-Contains 'x264 Blu-ray + ColorMatrix: UI colormatrix merged' $cmdCm 'colormatrix=smpte170m'
Assert-NotContains 'x264 Blu-ray + ColorMatrix: preset bt709 matrix dropped' $cmdCm 'colormatrix=bt709'
Assert-Contains 'x264 Blu-ray + ColorMatrix: preset keys kept (bluray-compat)' $cmdCm 'bluray-compat=1'
Assert-Contains 'x264 Blu-ray + ColorMatrix: preset keys kept (colorprim)' $cmdCm 'colorprim=bt709'
Assert-Contains 'x264 Blu-ray + ColorMatrix: preset keys kept (vbv)' $cmdCm 'vbv-maxrate=40000:vbv-bufsize=30000'
Assert-Contains 'x264 Blu-ray + ColorMatrix: preset keys kept (nal-hrd)' $cmdCm 'nal-hrd=vbr'

Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray' 'BT.709'
$cmdCm709 = Flatten (Get-Args '1_Pass')
Assert-Count 'x264 Blu-ray + ColorMatrix BT.709: single -x264-params' $cmdCm709 '-x264-params' 1
Assert-Contains 'x264 Blu-ray + ColorMatrix BT.709: colormatrix present' $cmdCm709 'colormatrix=bt709'
Assert-Contains 'x264 Blu-ray + ColorMatrix BT.709: preset keys kept' $cmdCm709 'bluray-compat=1'

# ---------------- x264 Blu-ray + Color Space / Color Primaries / Level ----------------
Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray' '' 'BT.2020 NCL'
$cmdCs = Flatten (Get-Args '1_Pass')
Assert-Contains 'x264 Blu-ray + ColorSpace: -colorspace emitted' $cmdCs '-colorspace bt2020nc'
Assert-NotContains 'x264 Blu-ray + ColorSpace: preset colormatrix dropped' $cmdCs 'colormatrix='
Assert-Contains 'x264 Blu-ray + ColorSpace: preset colorprim kept' $cmdCs 'colorprim=bt709'

Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray' '' '' 'BT.709'
$cmdCp = Flatten (Get-Args '1_Pass')
Assert-Contains 'x264 Blu-ray + ColorPrimaries: -color_primaries emitted' $cmdCp '-color_primaries bt709'
Assert-NotContains 'x264 Blu-ray + ColorPrimaries: preset colorprim dropped' $cmdCp 'colorprim='
Assert-Contains 'x264 Blu-ray + ColorPrimaries: preset colormatrix kept' $cmdCp 'colormatrix=bt709'

Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray' '' '' '' '5.0'
$cmdLv = Flatten (Get-Args '1_Pass')
Assert-Contains 'x264 Blu-ray + Level: -level 5.0 emitted' $cmdLv '-level 5.0'
Assert-NotContains 'x264 Blu-ray + Level: preset level dropped' $cmdLv 'level=4.1'

Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray' '' '' '' '' '20000K' '15000K'
$cmdVbv = Flatten (Get-Args '1_Pass')
Assert-Contains 'x264 Blu-ray + UI MaxRate/BufSize: UI maxrate kept' $cmdVbv '-maxrate 20000K'
Assert-Contains 'x264 Blu-ray + UI MaxRate/BufSize: UI bufsize kept' $cmdVbv '-bufsize 15000K'
Assert-NotContains 'x264 Blu-ray + UI MaxRate/BufSize: preset vbv-maxrate dropped' $cmdVbv 'vbv-maxrate'
Assert-NotContains 'x264 Blu-ray + UI MaxRate/BufSize: preset vbv-bufsize dropped' $cmdVbv 'vbv-bufsize'
Assert-Contains 'x264 Blu-ray + UI MaxRate/BufSize: nal-hrd kept' $cmdVbv 'nal-hrd=vbr'

# ---------------- x264 Blu-ray 2 Pass + UI Color Matrix ----------------
Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '2 Pass' '1500K' 'Blu-ray' 'SMPTE-170M'
$raw2 = Get-Args '2_Pass'
$parts = @($raw2 -split '\s*&&\s*')
Assert-True 'x264 Blu-ray 2 Pass: two passes' ($parts.Count -eq 2) ("passes: " + $parts.Count)
$p1 = Flatten $parts[0]; $p2 = Flatten $parts[1]
Assert-Count 'x264 Blu-ray 2 Pass: pass 1 single -x264-params' $p1 '-x264-params' 1
Assert-Count 'x264 Blu-ray 2 Pass: pass 2 single -x264-params' $p2 '-x264-params' 1
Assert-Contains 'x264 Blu-ray 2 Pass: pass 1 UI colormatrix' $p1 'colormatrix=smpte170m'
Assert-Contains 'x264 Blu-ray 2 Pass: pass 2 UI colormatrix' $p2 'colormatrix=smpte170m'
Assert-NotContains 'x264 Blu-ray 2 Pass: preset bt709 matrix dropped (pass 1)' $p1 'colormatrix=bt709'
Assert-Contains 'x264 Blu-ray 2 Pass: bluray-compat kept (pass 2)' $p2 'bluray-compat=1'
Assert-Contains 'x264 Blu-ray 2 Pass: -pass 1 kept' $p1 '-pass 1'
Assert-Contains 'x264 Blu-ray 2 Pass: -pass 2 kept' $p2 '-pass 2'

# ---------------- x264 None regression ----------------
Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'None' 'BT.709'
$cmdNone = Flatten (Get-Args '1_Pass')
Assert-Contains 'x264 None + ColorMatrix: exact -x264-params "colormatrix=bt709"' $cmdNone '-x264-params "colormatrix=bt709"'
Assert-Count 'x264 None + ColorMatrix: single -x264-params' $cmdNone '-x264-params' 1

# ---------------- H264 NVENC Blu-ray ----------------
Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'H264_NVENC' 'Medium' '1 Pass' '1500K' 'Blu-ray'
$cmdNv = Flatten (Get-Args '1_Pass')
Assert-NotContains 'NVENC Blu-ray: no -H264_NVENC-params' $cmdNv '-H264_NVENC-params'
Assert-NotContains 'NVENC Blu-ray: no -deblock' $cmdNv '-deblock'
Assert-Contains 'NVENC Blu-ray: -profile:v high' $cmdNv '-profile:v high'
Assert-Contains 'NVENC Blu-ray: -level 4.1' $cmdNv '-level 4.1'
Assert-Contains 'NVENC Blu-ray: -bluray-compat 1' $cmdNv '-bluray-compat 1'
Assert-Contains 'NVENC Blu-ray: -aud 1' $cmdNv '-aud 1'
Assert-Contains 'NVENC Blu-ray: VBV -maxrate 40000K -bufsize 30000K' $cmdNv '-maxrate 40000K -bufsize 30000K'
Assert-Contains 'NVENC Blu-ray: -color_primaries bt709 -colorspace bt709' $cmdNv '-color_primaries bt709 -colorspace bt709'

Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'H264_NVENC' 'Medium' '1 Pass' '1500K' 'Blu-ray' 'BT.709'
$cmdNvCm = Flatten (Get-Args '1_Pass')
Assert-Count 'NVENC Blu-ray + ColorMatrix: single -colorspace' $cmdNvCm '-colorspace' 1
Assert-Contains 'NVENC Blu-ray + ColorMatrix: colorspace bt709' $cmdNvCm '-colorspace bt709'
Assert-NotContains 'NVENC Blu-ray + ColorMatrix: preset colorspace stripped before -profile' $cmdNvCm '-color_primaries bt709 -colorspace bt709'

Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'H264_NVENC' 'Medium' '1 Pass' '1500K' 'Blu-ray' '' 'BT.2020 NCL'
$cmdNvCs = Flatten (Get-Args '1_Pass')
Assert-Count 'NVENC Blu-ray + ColorSpace: single -colorspace' $cmdNvCs '-colorspace' 1
Assert-Contains 'NVENC Blu-ray + ColorSpace: colorspace bt2020nc' $cmdNvCs '-colorspace bt2020nc'
Assert-Contains 'NVENC Blu-ray + ColorSpace: preset colorprim kept' $cmdNvCs '-color_primaries bt709'

Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'H264_NVENC' 'Medium' '1 Pass' '1500K' 'Blu-ray' '' '' 'BT.709'
$cmdNvCp = Flatten (Get-Args '1_Pass')
Assert-Count 'NVENC Blu-ray + ColorPrimaries: single -color_primaries' $cmdNvCp '-color_primaries' 1
Assert-Count 'NVENC Blu-ray + ColorPrimaries: single -colorspace' $cmdNvCp '-colorspace' 1

# ---------------- H264 QSV Blu-ray ----------------
Reset-State 'H264 QSV' '-c:v h264_qsv' 'H264_QSV' 'Medium' '1 Pass' '1500K' 'Blu-ray'
$cmdQsv = Flatten (Get-Args '1_Pass')
Assert-NotContains 'QSV Blu-ray: no -H264_QSV-params' $cmdQsv '-H264_QSV-params'
Assert-NotContains 'QSV Blu-ray: no -deblock' $cmdQsv '-deblock'
Assert-Contains 'QSV Blu-ray: -profile:v high' $cmdQsv '-profile:v high'
Assert-Contains 'QSV Blu-ray: -level 41 (QSV int code)' $cmdQsv '-level 41'
Assert-NotContains 'QSV Blu-ray: no -level 4.1 string' $cmdQsv '-level 4.1'
Assert-Contains 'QSV Blu-ray: -aud 1' $cmdQsv '-aud 1'
Assert-Contains 'QSV Blu-ray: VBV -maxrate 40000K -bufsize 30000K' $cmdQsv '-maxrate 40000K -bufsize 30000K'
Assert-Contains 'QSV Blu-ray: -color_primaries bt709 -colorspace bt709' $cmdQsv '-color_primaries bt709 -colorspace bt709'

Reset-State 'H264 QSV' '-c:v h264_qsv' 'H264_QSV' 'Medium' '1 Pass' '1500K' 'Blu-ray' 'BT.709'
$cmdQsvCm = Flatten (Get-Args '1_Pass')
Assert-Count 'QSV Blu-ray + ColorMatrix: single -colorspace' $cmdQsvCm '-colorspace' 1
Assert-Contains 'QSV Blu-ray + ColorMatrix: colorspace bt709' $cmdQsvCm '-colorspace bt709'
Assert-NotContains 'QSV Blu-ray + ColorMatrix: preset colorspace stripped before -profile' $cmdQsvCm '-color_primaries bt709 -colorspace bt709'

Reset-State 'H264 QSV' '-c:v h264_qsv' 'H264_QSV' 'Medium' '1 Pass' '1500K' 'Blu-ray' '' 'BT.2020 NCL'
$cmdQsvCs = Flatten (Get-Args '1_Pass')
Assert-Count 'QSV Blu-ray + ColorSpace: single -colorspace' $cmdQsvCs '-colorspace' 1
Assert-Contains 'QSV Blu-ray + ColorSpace: colorspace bt2020nc' $cmdQsvCs '-colorspace bt2020nc'

# ---------------- H264 AMF Blu-ray ----------------
Reset-State 'H264 AMF' '-c:v h264_amf' 'H264_AMF' 'Medium' '1 Pass' '1500K' 'Blu-ray'
$cmdAmf = Flatten (Get-Args '1_Pass')
Assert-NotContains 'AMF Blu-ray: no -H264_AMF-params' $cmdAmf '-H264_AMF-params'
Assert-NotContains 'AMF Blu-ray: no -deblock' $cmdAmf '-deblock'
Assert-Contains 'AMF Blu-ray: -profile:v high' $cmdAmf '-profile:v high'
Assert-Contains 'AMF Blu-ray: -level 4.1' $cmdAmf '-level 4.1'
Assert-Contains 'AMF Blu-ray: -aud 1' $cmdAmf '-aud 1'
Assert-Contains 'AMF Blu-ray: VBV -maxrate 40000K -bufsize 30000K' $cmdAmf '-maxrate 40000K -bufsize 30000K'
Assert-Contains 'AMF Blu-ray: -color_primaries bt709 -colorspace bt709' $cmdAmf '-color_primaries bt709 -colorspace bt709'

Reset-State 'H264 AMF' '-c:v h264_amf' 'H264_AMF' 'Medium' '1 Pass' '1500K' 'Blu-ray' 'BT.709'
$cmdAmfCm = Flatten (Get-Args '1_Pass')
Assert-Count 'AMF Blu-ray + ColorMatrix: single -colorspace' $cmdAmfCm '-colorspace' 1
Assert-Contains 'AMF Blu-ray + ColorMatrix: colorspace bt709' $cmdAmfCm '-colorspace bt709'

# ---------------- Regressions: x265 UHD / HEVC QSV/AMF/NVENC UHD ----------------
Reset-State 'x265' '-c:v libx265' 'x265' 'Medium' '1 Pass' '1500K' 'UHD'
$cmdX265 = Flatten (Get-Args '1_Pass')
Assert-Count 'x265 UHD auto: single -x265-params' $cmdX265 '-x265-params' 1
Assert-Contains 'x265 UHD auto: preset colors kept' $cmdX265 'colorprim=bt2020:transfer=bt2020-10:colormatrix=bt2020nc'

Reset-State 'x265' '-c:v libx265' 'x265' 'Medium' '1 Pass' '1500K' 'UHD' 'BT.709'
$cmdX265Cm = Flatten (Get-Args '1_Pass')
Assert-Count 'x265 UHD + ColorMatrix: single -x265-params' $cmdX265Cm '-x265-params' 1
Assert-Contains 'x265 UHD + ColorMatrix: UI matrix wins' $cmdX265Cm 'colormatrix=bt709'
Assert-NotContains 'x265 UHD + ColorMatrix: preset bt2020nc dropped' $cmdX265Cm 'colormatrix=bt2020nc'
Assert-Contains 'x265 UHD + ColorMatrix: preset colorprim kept' $cmdX265Cm 'colorprim=bt2020'

Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'HEVC_QSV' 'Medium' '1 Pass' '1500K' 'UHD'
$cmdHQsv = Flatten (Get-Args '1_Pass')
Assert-NotContains 'HEVC QSV UHD auto: no -HEVC_QSV-params' $cmdHQsv '-HEVC_QSV-params'
Assert-Contains 'HEVC QSV UHD auto: generic color tags' $cmdHQsv '-color_primaries bt2020 -color_trc bt2020-10 -colorspace bt2020nc'

Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'HEVC_QSV' 'Medium' '1 Pass' '1500K' 'UHD' 'BT.709'
$cmdHQsvCm = Flatten (Get-Args '1_Pass')
Assert-Count 'HEVC QSV UHD + ColorMatrix: single -colorspace' $cmdHQsvCm '-colorspace' 1
Assert-Contains 'HEVC QSV UHD + ColorMatrix: colorspace bt709' $cmdHQsvCm '-colorspace bt709'

Reset-State 'HEVC AMF' '-c:v hevc_amf' 'HEVC_AMF' 'Medium' '1 Pass' '1500K' 'UHD'
$cmdHAmf = Flatten (Get-Args '1_Pass')
Assert-NotContains 'HEVC AMF UHD auto: no -HEVC_AMF-params' $cmdHAmf '-HEVC_AMF-params'
Assert-Contains 'HEVC AMF UHD auto: generic color tags' $cmdHAmf '-color_primaries bt2020 -color_trc bt2020-10 -colorspace bt2020nc'

# ============================================================
# 2. Real FFmpeg checks (when ffmpeg is available)
# ============================================================
$ffmpegPath = $FFmpeg
if ([string]::IsNullOrWhiteSpace($ffmpegPath)) {
    $found = Get-Command ffmpeg -ErrorAction SilentlyContinue
    if ($found) { $ffmpegPath = $found.Source }
}
$ffprobePath = ''
if (-not [string]::IsNullOrWhiteSpace($ffmpegPath) -and (Test-Path -LiteralPath $ffmpegPath)) {
    $sibling = Join-Path (Split-Path $ffmpegPath -Parent) 'ffprobe.exe'
    if (Test-Path -LiteralPath $sibling) { $ffprobePath = $sibling }
    else {
        $foundProbe = Get-Command ffprobe -ErrorAction SilentlyContinue
        if ($foundProbe) { $ffprobePath = $foundProbe.Source }
    }
}

if (-not $ffprobePath) {
    Write-Host 'SKIP  real FFmpeg encodes (ffmpeg / ffprobe not found; command assertions above still ran)'
} else {
    $work = Join-Path $env:TEMP ("axiom-bluray-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $work | Out-Null

    function Tokenize([string]$s) {
        $tokens = @()
        foreach ($m in [regex]::Matches($s, '"[^"]*"|\S+')) {
            $v = $m.Value
            if ($v.Length -ge 2 -and $v.StartsWith('"') -and $v.EndsWith('"')) { $v = $v.Substring(1, $v.Length - 2) }
            $tokens += $v
        }
        return ,$tokens
    }

    function Run-Ffmpeg([string]$name, [string]$opts, [string]$outExt = 'mp4', [int]$frames = 2) {
        $out = Join-Path $work ($name + '.' + $outExt)
        if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }
        $tok = Tokenize $opts
        $ffArgs = @('-hide_banner', '-y', '-f', 'lavfi', '-i', 'testsrc2=size=320x240:rate=25', '-frames:v', "$frames") + $tok + @($out)
        $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        $log = & $ffmpegPath @ffArgs 2>&1 | Out-String
        $code = $LASTEXITCODE
        $ErrorActionPreference = $prev
        return @{ Exit = $code; Log = $log; Out = $out; Name = $name }
    }

    function Probe([string]$file) {
        $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        $p = & $ffprobePath -v error -select_streams v:0 -show_entries stream=codec_name,profile,level,color_space,color_transfer,color_primaries,color_range,pix_fmt -of default=nw=1 $file 2>&1
        $ErrorActionPreference = $prev
        return (($p | Out-String) -replace "`r?`n", ' ').Trim()
    }

    function Assert-HwEncode([string]$label, $r) {
        Assert-True ($label + ': no Unrecognized option / Option not found') ($r.Log -notmatch 'Unrecognized option|Option not found') (($r.Log -split "`n" | Select-Object -Last 4) -join ' | ')
        Assert-True ($label + ': no unused-option warning') ($r.Log -notmatch 'has not been used') (($r.Log -split "`n" | Where-Object { $_ -match 'has not been used' } | Select-Object -First 3) -join ' | ')
        if ($r.Exit -eq 0) { return $true }
        $hwUnavailable = ($r.Log -match 'DLL amfrt64\.dll failed to open|Cannot load |Error initializing|Device creation failed|MFX session|No capable devices|Function not implemented|not supported by the driver|Failed to open')
        if ($hwUnavailable) {
            $script:skipped++
            Write-Host ("SKIP  {0}: hardware/runtime unavailable (option parsing passed)" -f $label)
            return $false
        }
        Assert-True ($label + ': exit 0') $false ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 5) -join ' | '))
        return $false
    }

    try {
        # ----- libx264 Blu-ray -----
        Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray'
        $r = Run-Ffmpeg 'x264_bluray' (Extract-Opts (Get-Args '1_Pass'))
        Assert-True 'FFmpeg libx264 Blu-ray auto: exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))
        $bp = Probe $r.Out
        Assert-Contains 'FFmpeg libx264 Blu-ray auto: profile High' $bp 'profile=High'
        Assert-Contains 'FFmpeg libx264 Blu-ray auto: level 41' $bp 'level=41'
        Assert-Contains 'FFmpeg libx264 Blu-ray auto: color_space bt709' $bp 'color_space=bt709'
        Assert-Contains 'FFmpeg libx264 Blu-ray auto: color_primaries bt709' $bp 'color_primaries=bt709'
        Assert-True 'FFmpeg libx264 Blu-ray auto: x264 options applied' ($r.Log -match 'bluray_compat=1' -and $r.Log -match 'vbv_maxrate=40000' -and $r.Log -match 'vbv_bufsize=30000' -and $r.Log -match 'nal_hrd=vbr' -and $r.Log -match 'open_gop=1' -and $r.Log -match 'slices=4' -and $r.Log -match 'deblock=1:0:0') 'x264 options missing from log'

        # ----- libx264 Blu-ray + UI Color Matrix SMPTE-170M -----
        Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray' 'SMPTE-170M'
        $r = Run-Ffmpeg 'x264_bluray_cm170' (Extract-Opts (Get-Args '1_Pass'))
        Assert-True 'FFmpeg libx264 Blu-ray + ColorMatrix SMPTE-170M: exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit)
        $bp = Probe $r.Out
        Assert-Contains 'FFmpeg libx264 Blu-ray + ColorMatrix SMPTE-170M: color_space smpte170m' $bp 'color_space=smpte170m'
        Assert-True 'FFmpeg libx264 Blu-ray + ColorMatrix: bluray options still active' ($r.Log -match 'bluray_compat=1' -and $r.Log -match 'nal_hrd=vbr' -and $r.Log -match 'vbv_maxrate=40000') 'preset options lost'

        # ----- libx264 Blu-ray CRF + UI Color Matrix BT.709 -----
        Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' 'CRF' '1500K' 'Blu-ray' 'BT.709'
        $r = Run-Ffmpeg 'x264_bluray_crf_cm709' (Extract-Opts (Get-Args '1_Pass'))
        Assert-True 'FFmpeg libx264 Blu-ray CRF + ColorMatrix BT.709: exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit)
        $bp = Probe $r.Out
        Assert-Contains 'FFmpeg libx264 Blu-ray CRF + ColorMatrix BT.709: color_space bt709' $bp 'color_space=bt709'

        # ----- libx264 Blu-ray 2 Pass + UI Color Matrix SMPTE-170M -----
        Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '2 Pass' '1500K' 'Blu-ray' 'SMPTE-170M'
        $parts = @((Get-Args '2_Pass') -split '\s*&&\s*')
        $o1 = (Extract-Opts $parts[0]) -replace ' -pass 1', ''
        $o2 = (Extract-Opts $parts[1]) -replace ' -pass 2', ''
        Push-Location $work
        try {
            Remove-Item -Force -ErrorAction SilentlyContinue ffmpeg2pass-0.log, ffmpeg2pass-0.log.mbtree
            $tok1 = Tokenize $o1
            $a1 = @('-hide_banner', '-y', '-f', 'lavfi', '-i', 'testsrc2=size=320x240:rate=25', '-frames:v', '12') + $tok1 + @('-pass', '1', '-an', '-f', 'mp4', (Join-Path $work 'p1.mp4'))
            $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
            $log1 = & $ffmpegPath @a1 2>&1 | Out-String; $e1 = $LASTEXITCODE
            $tok2 = Tokenize $o2
            $a2 = @('-hide_banner', '-y', '-f', 'lavfi', '-i', 'testsrc2=size=320x240:rate=25', '-frames:v', '12') + $tok2 + @('-pass', '2', '-an', (Join-Path $work 'p2.mp4'))
            $log2 = & $ffmpegPath @a2 2>&1 | Out-String; $e2 = $LASTEXITCODE
            $ErrorActionPreference = $prev
        } finally {
            Pop-Location
        }
        Assert-True 'FFmpeg libx264 Blu-ray 2 Pass + ColorMatrix: pass 1 exit 0' ($e1 -eq 0) ("exit=" + $e1)
        Assert-True 'FFmpeg libx264 Blu-ray 2 Pass + ColorMatrix: pass 2 exit 0' ($e2 -eq 0) ("exit=" + $e2)
        Assert-True 'FFmpeg libx264 Blu-ray 2 Pass + ColorMatrix: stats/mbtree files created' ((Test-Path (Join-Path $work 'ffmpeg2pass-0.log')) -and (Test-Path (Join-Path $work 'ffmpeg2pass-0.log.mbtree'))) 'no ffmpeg2pass-0.log(.mbtree)'
        $bp = Probe (Join-Path $work 'p2.mp4')
        Assert-Contains 'FFmpeg libx264 Blu-ray 2 Pass + ColorMatrix: color_space smpte170m' $bp 'color_space=smpte170m'

        # ----- libx264 Blu-ray + UI Color Space / Level / UI VBV -----
        Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray' '' 'BT.2020 NCL'
        $r = Run-Ffmpeg 'x264_bluray_cs2020' (Extract-Opts (Get-Args '1_Pass'))
        Assert-True 'FFmpeg libx264 Blu-ray + ColorSpace BT.2020NCL: exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit)
        $bp = Probe $r.Out
        Assert-Contains 'FFmpeg libx264 Blu-ray + ColorSpace BT.2020NCL: color_space bt2020nc' $bp 'color_space=bt2020nc'

        Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray' '' '' '' '5.0'
        $r = Run-Ffmpeg 'x264_bluray_lvl50' (Extract-Opts (Get-Args '1_Pass'))
        Assert-True 'FFmpeg libx264 Blu-ray + Level 5.0: exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit)
        $bp = Probe $r.Out
        Assert-Contains 'FFmpeg libx264 Blu-ray + Level 5.0: level 50' $bp 'level=50'

        Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'Blu-ray' '' '' '' '' '20000K' '15000K'
        $r = Run-Ffmpeg 'x264_bluray_vbvui' (Extract-Opts (Get-Args '1_Pass'))
        Assert-True 'FFmpeg libx264 Blu-ray + UI MaxRate/BufSize: exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))
        Assert-True 'FFmpeg libx264 Blu-ray + UI MaxRate/BufSize: UI VBV + nal_hrd applied' ($r.Log -match 'nal_hrd=vbr' -and $r.Log -match 'vbv_maxrate=20000' -and $r.Log -match 'vbv_bufsize=15000') 'x264 options missing'

        # ----- H264 NVENC Blu-ray -----
        Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'H264_NVENC' 'Medium' '1 Pass' '1500K' 'Blu-ray'
        $r = Run-Ffmpeg 'nvenc_bluray' (Extract-Opts (Get-Args '1_Pass'))
        if (Assert-HwEncode 'FFmpeg h264_nvenc Blu-ray auto' $r) {
            $bp = Probe $r.Out
            Assert-Contains 'FFmpeg h264_nvenc Blu-ray auto: profile High' $bp 'profile=High'
            Assert-Contains 'FFmpeg h264_nvenc Blu-ray auto: level 41' $bp 'level=41'
            Assert-Contains 'FFmpeg h264_nvenc Blu-ray auto: color_space bt709' $bp 'color_space=bt709'
            Assert-Contains 'FFmpeg h264_nvenc Blu-ray auto: CPB 40M/30M' ($r.Log -replace "`r?`n", ' ') 'bitrate max/min/avg: 40000000/0/1500000 buffer size: 30000000'
        }

        Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'H264_NVENC' 'Medium' '1 Pass' '1500K' 'Blu-ray' 'BT.709'
        $r = Run-Ffmpeg 'nvenc_bluray_cm709' (Extract-Opts (Get-Args '1_Pass'))
        if (Assert-HwEncode 'FFmpeg h264_nvenc Blu-ray + ColorMatrix BT.709' $r) {
            $bp = Probe $r.Out
            Assert-Contains 'FFmpeg h264_nvenc Blu-ray + ColorMatrix BT.709: color_space bt709' $bp 'color_space=bt709'
        }

        Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'H264_NVENC' 'Medium' '1 Pass' '1500K' 'Blu-ray' '' 'BT.2020 NCL'
        $r = Run-Ffmpeg 'nvenc_bluray_cs2020' (Extract-Opts (Get-Args '1_Pass'))
        if (Assert-HwEncode 'FFmpeg h264_nvenc Blu-ray + ColorSpace BT.2020NCL' $r) {
            $bp = Probe $r.Out
            Assert-Contains 'FFmpeg h264_nvenc Blu-ray + ColorSpace BT.2020NCL: color_space bt2020nc' $bp 'color_space=bt2020nc'
        }

        # ----- H264 QSV Blu-ray -----
        Reset-State 'H264 QSV' '-c:v h264_qsv' 'H264_QSV' 'Medium' '1 Pass' '1500K' 'Blu-ray'
        $r = Run-Ffmpeg 'qsv_bluray' (Extract-Opts (Get-Args '1_Pass'))
        if (Assert-HwEncode 'FFmpeg h264_qsv Blu-ray auto' $r) {
            $bp = Probe $r.Out
            Assert-Contains 'FFmpeg h264_qsv Blu-ray auto: profile High' $bp 'profile=High'
            Assert-Contains 'FFmpeg h264_qsv Blu-ray auto: level 41' $bp 'level=41'
            Assert-Contains 'FFmpeg h264_qsv Blu-ray auto: color_space bt709' $bp 'color_space=bt709'
            Assert-Contains 'FFmpeg h264_qsv Blu-ray auto: CPB 40M/30M' ($r.Log -replace "`r?`n", ' ') 'bitrate max/min/avg: 40000000/0/1500000 buffer size: 30000000'
        }

        Reset-State 'H264 QSV' '-c:v h264_qsv' 'H264_QSV' 'Medium' '1 Pass' '1500K' 'Blu-ray' 'BT.709'
        $r = Run-Ffmpeg 'qsv_bluray_cm709' (Extract-Opts (Get-Args '1_Pass'))
        if (Assert-HwEncode 'FFmpeg h264_qsv Blu-ray + ColorMatrix BT.709' $r) {
            $bp = Probe $r.Out
            Assert-Contains 'FFmpeg h264_qsv Blu-ray + ColorMatrix BT.709: color_space bt709' $bp 'color_space=bt709'
        }

        # ----- H264 AMF Blu-ray (AMF runtime needs amfrt64.dll; parse level is asserted) -----
        Reset-State 'H264 AMF' '-c:v h264_amf' 'H264_AMF' 'Medium' '1 Pass' '1500K' 'Blu-ray'
        $r = Run-Ffmpeg 'amf_bluray' (Extract-Opts (Get-Args '1_Pass'))
        [void](Assert-HwEncode 'FFmpeg h264_amf Blu-ray auto' $r)
        Assert-True 'FFmpeg h264_amf Blu-ray auto: options parsed (reached encoder init)' ($r.Log -match 'DLL amfrt64\.dll failed to open|Error initializing|Error while opening encoder|MFX|Device creation failed|No capable devices' -or $r.Exit -eq 0) (($r.Log -split "`n" | Select-Object -Last 4) -join ' | ')

        Reset-State 'H264 AMF' '-c:v h264_amf' 'H264_AMF' 'Medium' '1 Pass' '1500K' 'Blu-ray' 'BT.709'
        $r = Run-Ffmpeg 'amf_bluray_cm709' (Extract-Opts (Get-Args '1_Pass'))
        [void](Assert-HwEncode 'FFmpeg h264_amf Blu-ray + ColorMatrix BT.709' $r)

        # ----- Regression: HEVC UHD presets / x264 None -----
        Reset-State 'x265' '-c:v libx265' 'x265' 'Medium' '1 Pass' '1500K' 'UHD'
        $r = Run-Ffmpeg 'x265_uhd' (Extract-Opts (Get-Args '1_Pass'))
        Assert-True 'FFmpeg libx265 UHD auto: exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))
        $bp = Probe $r.Out
        Assert-Contains 'FFmpeg libx265 UHD auto: color_space bt2020nc' $bp 'color_space=bt2020nc'
        Assert-Contains 'FFmpeg libx265 UHD auto: color_primaries bt2020' $bp 'color_primaries=bt2020'

        Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'HEVC_QSV' 'Medium' '1 Pass' '1500K' 'UHD'
        $r = Run-Ffmpeg 'hevc_qsv_uhd' (Extract-Opts (Get-Args '1_Pass'))
        [void](Assert-HwEncode 'FFmpeg hevc_qsv UHD auto' $r)

        Reset-State 'HEVC NVENC' '-c:v hevc_nvenc' 'HEVC_NVENC' 'Medium' '1 Pass' '1500K' 'UHD'
        $r = Run-Ffmpeg 'hevc_nvenc_uhd' (Extract-Opts (Get-Args '1_Pass'))
        [void](Assert-HwEncode 'FFmpeg hevc_nvenc UHD auto' $r)

        Reset-State 'x264' '-c:v libx264' 'x264' 'Medium' '1 Pass' '1500K' 'None' 'BT.709'
        $r = Run-Ffmpeg 'x264_none_cm709' (Extract-Opts (Get-Args '1_Pass'))
        Assert-True 'FFmpeg libx264 None + ColorMatrix BT.709: exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit)
        $bp = Probe $r.Out
        Assert-Contains 'FFmpeg libx264 None + ColorMatrix BT.709: color_space bt709' $bp 'color_space=bt709'
    } finally {
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks ({2} skipped)" -f $script:failures, $script:total, $script:skipped)
    exit 1
}
Write-Host ("OK: {0} checks passed ({1} skipped)" -f $script:total, $script:skipped)
exit 0