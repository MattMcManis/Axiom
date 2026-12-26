# Hardware encoder Profile lists and x265 Lossless + UHD profile conflict - regression tests
#
# Profile dropdown lists are checked against the encoder profile enums reported by
# `ffmpeg -h encoder=<enc>` (and validated with real encodes where available):
#   h264_qsv : unknown, baseline (66), main (77), high (100)
#              main10 / mainsp / rext are HEVC profiles and are rejected by h264_qsv
#              (`Unable to parse "profile" option value`, exit -22).
#   hevc_amf : unknown, main (1), main10 (2); `high` is an H.264 profile / AMF
#              profile_tier value and is rejected by hevc_amf (exit -22).
#   h264_nvenc / hevc_nvenc / h264_amf / hevc_qsv / libx264 / libx265 lists match
#              their own enums (hevc_qsv adds scc; h264_nvenc adds high10/high422;
#              hevc_nvenc mv is intentionally omitted, see color-ycgco-and-profiles.ps1).
#
# x265 Lossless encodes 4:4:4 (yuv444p). The UHD preset forces main10, which
# x265 rejects: "main10 profile not compatible with i444 input chroma subsampling"
# (exit -22). Lossless wins: the preset profile is dropped so x265 selects Rext;
# the lossless=1 x265-params and the single merged params string are unchanged.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Real FFmpeg encodes run when ffmpeg is on PATH or -FFmpeg is supplied.
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\qsv-profile-list.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\qsv-profile-list.ps1 -Exe <path\to\Axiom.exe> -FFmpeg <path\to\ffmpeg.exe>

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

function Get-CodecObject([string]$Codec) {
    switch ($Codec) {
        'H264 QSV'    { New-Object Controls.Video.Codec.H264_QSV }
        'HEVC QSV'    { New-Object Controls.Video.Codec.HEVC_QSV }
        'H264 AMF'    { New-Object Controls.Video.Codec.H264_AMF }
        'HEVC AMF'    { New-Object Controls.Video.Codec.HEVC_AMF }
        'H264 NVENC'  { New-Object Controls.Video.Codec.H264_NVENC }
        'HEVC NVENC'  { New-Object Controls.Video.Codec.HEVC_NVENC }
        'x264'        { New-Object Controls.Video.Codec.x264 }
        'x265'        { New-Object Controls.Video.Codec.x265 }
    }
}

# Expected profile lists per `ffmpeg -h encoder=<enc>`.
$expectedProfile = @{
    'H264 QSV'   = @('none', 'baseline', 'main', 'high')
    'HEVC QSV'   = @('none', 'main', 'main10', 'mainsp', 'rext', 'scc')
    'H264 AMF'   = @('none', 'main', 'high', 'constrained_baseline', 'constrained_high')
    'HEVC AMF'   = @('none', 'main', 'main10')
    'H264 NVENC' = @('none', 'baseline', 'main', 'high', 'high10', 'high422', 'high444p')
    'HEVC NVENC' = @('none', 'main', 'main10', 'rext')
    'x264'       = @('none', 'baseline', 'main', 'high')
    'x265'       = @('none', 'main', 'mainstillpicture', 'main444-8', 'main444-stillpicture', 'main10', 'main422-10', 'main444-10', 'main12', 'main422-12', 'main444-12')
}

function Reset-State(
    [string]$Codec,
    [string]$CodecFlag,
    [string]$Optimize,
    [string]$Quality,
    [string]$PixelFormat,
    [string]$ColorMatrix = 'auto'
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

    # Clear cached color option strings between scenarios.
    $colorType = $asm.GetType('Generate.Video.Color')
    foreach ($prop in @('colorPrimaries', 'colorTransferCharacteristics', 'colorSpace', 'colorRange', 'colorMatrix')) {
        $colorType.GetProperty($prop).SetValue($null, '')
    }

    $paramsType = $asm.GetType('Generate.Video.Params')
    $paramsList = $paramsType.GetField('vParamsList').GetValue($null)
    $paramsList.Clear()
    $paramsList.TrimExcess()

    return $codecObj
}

function Get-Args([string]$PassType = '1_Pass') {
    return $asm.GetType("Generate.FFmpeg+_$PassType").GetMethod('Arguments').Invoke($null, @())
}

# ------------------------- A. Profile dropdown lists match the encoder enums -------------------------
foreach ($codec in $expectedProfile.Keys) {
    $obj = Get-CodecObject $codec
    $actual = ($obj.profile -join ',')
    $want = ($expectedProfile[$codec] -join ',')
    Assert-Equal ("$codec profile list") $actual $want
}

# Explicit illegal-value checks for the two fixed encoders.
$qsv = Get-CodecObject 'H264 QSV'
foreach ($bad in @('main10', 'mainsp', 'rext')) {
    Assert-True ("H264 QSV list does not contain '$bad'") (-not ($qsv.profile -contains $bad)) ''
}
$amf = Get-CodecObject 'HEVC AMF'
Assert-True 'HEVC AMF list does not contain high' (-not ($amf.profile -contains 'high')) ''

# ------------------------- B. H264 QSV preset profiles map to valid h264_qsv profiles -------------------------
$qsvObj = Reset-State 'H264 QSV' '-c:v h264_qsv' 'PC HD' 'Medium' 'yuv420p'
foreach ($p in $qsvObj.optimize) {
    if ($p.Profile -ne 'none') {
        Assert-True ("QSV preset '{0}' profile '{1}' is supported" -f $p.Name, $p.Profile) ($qsv.profile -contains $p.Profile) ''
    }
}

$cmd = Get-Args '1_Pass'
Assert-Equal 'QSV PC HD: profile high' ((@(Get-OptionValues $cmd '-profile:v')) -join ',') 'high'
Assert-Equal 'QSV PC HD: level 42' ((@(Get-OptionValues $cmd '-level')) -join ',') '42'
Assert-NotContains 'QSV PC HD: no main10' $cmd '-profile:v main10'

Reset-State 'H264 QSV' '-c:v h264_qsv' 'PS4' 'Medium' 'yuv420p' | Out-Null
$cmd = Get-Args '1_Pass'
Assert-Equal 'QSV PS4: profile high' ((@(Get-OptionValues $cmd '-profile:v')) -join ',') 'high'

Reset-State 'H264 QSV' '-c:v h264_qsv' 'Xbox One' 'Medium' 'yuv420p' | Out-Null
$cmd = Get-Args '1_Pass'
Assert-Equal 'QSV Xbox One: profile high' ((@(Get-OptionValues $cmd '-profile:v')) -join ',') 'high'

# Blu-ray preset still carries high via its Command string (round 13 regression).
Reset-State 'H264 QSV' '-c:v h264_qsv' 'Blu-ray' 'Medium' 'yuv420p' | Out-Null
$cmd = Get-Args '1_Pass'
Assert-Contains 'QSV Blu-ray: -profile:v high kept' $cmd '-profile:v high'
Assert-Contains 'QSV Blu-ray: level 41 kept' $cmd '-level 41'

# ------------------------- C. x265 Lossless + UHD: main10 dropped, lossless kept -------------------------
Reset-State 'x265' '-c:v libx265' 'UHD' 'Lossless' 'yuv444p' | Out-Null
$cmdLl = Get-Args '1_Pass'
Assert-NotContains 'x265 Lossless + UHD: no -profile:v main10' $cmdLl '-profile:v main10'
Assert-Equal 'x265 Lossless + UHD: single -x265-params' ([string]([regex]::Matches($cmdLl, '(?<![\w-])-x265-params\s').Count)) '1'
$llParams = [regex]::Match($cmdLl, '-x265-params\s+"([^"]*)"').Groups[1].Value
Assert-Contains 'x265 Lossless + UHD: lossless=1 kept' $llParams 'lossless=1'
Assert-Contains 'x265 Lossless + UHD: preset colorprim kept' $llParams 'colorprim=bt2020'
Assert-Contains 'x265 Lossless + UHD: preset colormatrix kept' $llParams 'colormatrix=bt2020nc'
Assert-Contains 'x265 Lossless + UHD: pix_fmt yuv444p kept' $cmdLl '-pix_fmt yuv444p'

# Non-Lossless x265 + UHD keeps main10 (gate must not leak to other scenarios).
Reset-State 'x265' '-c:v libx265' 'UHD' 'Medium' 'yuv420p' | Out-Null
$cmdCrf = Get-Args '1_Pass'
Assert-Contains 'x265 CRF + UHD: -profile:v main10 kept' $cmdCrf '-profile:v main10'
Assert-Equal 'x265 CRF + UHD: single -x265-params' ([string]([regex]::Matches($cmdCrf, '(?<![\w-])-x265-params\s').Count)) '1'

# ------------------------- D. Real FFmpeg encodes (optional) -------------------------
$ffmpegPath = $FFmpeg
if ([string]::IsNullOrWhiteSpace($ffmpegPath)) {
    $found = Get-Command ffmpeg -ErrorAction SilentlyContinue
    if ($found) { $ffmpegPath = $found.Source }
}

if ([string]::IsNullOrWhiteSpace($ffmpegPath) -or -not (Test-Path -LiteralPath $ffmpegPath)) {
    Write-Host 'SKIP  real FFmpeg encodes (ffmpeg not found; command assertions above still ran)'
    $script:skipped++
} else {
    $work = Join-Path $env:TEMP ("axiom-profile-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $work | Out-Null

    function Run-Ffmpeg([string]$Tag, [string]$Encoder, [string[]]$ExtraArgs, [string]$OutName) {
        $outFile = Join-Path $work $OutName
        $logFile = Join-Path $work ($Tag + '.log')
        $argList = @('-hide_banner', '-v', 'error', '-f', 'lavfi', '-i', 'testsrc2=320x240:25', '-frames:v', '2', '-c:v', $Encoder)
        $argList += $ExtraArgs
        $argList += @('-y', $outFile)
        $proc = Start-Process -FilePath $ffmpegPath -ArgumentList $argList -NoNewWindow -PassThru -Wait -RedirectStandardError $logFile
        $log = ''
        if (Test-Path -LiteralPath $logFile) { $log = [System.IO.File]::ReadAllText($logFile) }
        return @{ Exit = $proc.ExitCode; Log = $log }
    }

    foreach ($p in @('baseline', 'main', 'high')) {
        $r = Run-Ffmpeg ("qsv_" + $p) 'h264_qsv' @('-pix_fmt', 'nv12', '-profile:v', $p) ("qsv_" + $p + '.mp4')
        Assert-True ("FFmpeg h264_qsv profile=${p}: exit 0") ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))
    }

    # x265 Lossless + UHD equivalent: 4:4:4, no forced profile (Rext selected by x265).
    $rLl = Run-Ffmpeg 'x265_lossless_uhd' 'libx265' @('-pix_fmt', 'yuv444p', '-x265-params', 'lossless=1:colorprim=bt2020:transfer=bt2020-10:colormatrix=bt2020nc') 'x265_lossless.mp4'
    Assert-True 'FFmpeg x265 Lossless + UHD: exit 0' ($rLl.Exit -eq 0) ("exit=" + $rLl.Exit + " " + (($rLl.Log -split "`n" | Select-Object -Last 3) -join ' | '))

    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
if ($script:skipped -gt 0) {
    Write-Host ("OK: {0} checks passed ({1} skipped)" -f $script:total, $script:skipped)
} else {
    Write-Host ("OK: {0} checks passed" -f $script:total)
}
exit 0
