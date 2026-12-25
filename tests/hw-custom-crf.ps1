# Hardware encoder Custom quality with CRF - regression tests (upstream issue #77)
#
# HEVC/H264 NVENC and QSV with Quality=Custom and Pass=CRF read the empty
# CRF_HWAccel_* / CBR fields of the "Custom" preset row instead of the CRF and
# Bit Rate text boxes. That generated malformed options such as
# `-rc:v vbr -qmin 0 -cq:v -b:v` (HEVC NVENC, #77) or `-global_quality `
# (QSV). Custom CRF must use the user's CRF text (and optional Bit Rate text),
# while built-in Ultra/High/... presets keep using their per-encoder values.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\hw-custom-crf.ps1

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
$asm = [Reflection.Assembly]::LoadFrom($Exe)
$VM = [ViewModel.VM]
$M = $VM::MainView
$F = $VM::FormatView
$V = $VM::VideoView
$A = $VM::AudioView
$S = $VM::SubtitleView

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
    Assert-True $Name ($Text.IndexOf($Needle, [StringComparison]::Ordinal) -ge 0) "missing: '$Needle' in $Text"
}

function Assert-NotContains([string]$Name, [string]$Text, [string]$Needle) {
    Assert-True $Name ($Text.IndexOf($Needle, [StringComparison]::Ordinal) -lt 0) "unexpected: '$Needle' in $Text"
}

function Get-OptionCount([string]$Text, [string]$Option) {
    return [regex]::Matches($Text, '(?<![\w-])' + [regex]::Escape($Option) + '(?=\s|$)').Count
}

function Assert-NoEmptyOption([string]$Name, [string]$Text) {
    $bad = [regex]::IsMatch($Text, '-(?:cq:v|global_quality|b:v)\s+(?:-|$)')
    Assert-True $Name (-not $bad) "malformed option value in: $Text"
}

function Set-State([string]$CodecName, [string]$CodecType, [string]$Flag, [string]$Transcode,
                    [string]$Quality, [string]$Pass, [string]$CRF, [string]$BitRate, [bool]$VBR = $false) {
    $codecObj = New-Object ("Controls.Video.Codec." + $CodecType)

    $M.Input_Text = 'D:\videos\sample.mp4'
    $M.Output_Text = 'D:\out\sample.mp4'
    $M.Batch_IsChecked = $false
    $M.AutoSortScript_IsChecked = $false
    $F.Format_Container_SelectedItem = 'mp4'
    $F.Format_MediaType_SelectedItem = 'Video'
    $F.Format_Cut_SelectedItem = 'No'

    $V.Video_Codec_SelectedItem = $CodecName
    $V.Video_Codec = $Flag
    $V.Video_EncodeSpeed_Items = $codecObj.encodeSpeed
    $V.Video_EncodeSpeed_SelectedItem = 'none'
    $V.Video_PixelFormat_Items = $codecObj.pixelFormat
    $V.Video_PixelFormat_SelectedItem = 'auto'
    $V.Video_Quality_Items = $codecObj.quality
    $V.Video_Quality_SelectedItem = $Quality
    $V.Video_Pass_SelectedItem = $Pass
    $V.Video_CRF_Text = $CRF
    $V.Video_BitRate_Text = $BitRate
    $V.Video_MinRate_Text = ''
    $V.Video_MaxRate_Text = ''
    $V.Video_BufSize_Text = ''
    $V.Video_VBR_IsChecked = $VBR
    $V.Video_Optimize_Items = $codecObj.optimize
    $V.Video_Optimize_SelectedItem = 'None'
    $V.Video_Optimize_Tune_Items = $codecObj.tune
    $V.Video_Optimize_Tune_SelectedItem = 'none'
    $V.Video_Optimize_Profile_SelectedItem = 'none'
    $V.Video_Optimize_Level_SelectedItem = 'none'
    $V.Video_HWAccel_SelectedItem = 'On'
    $V.Video_HWAccel_Transcode_SelectedItem = $Transcode
    $V.Video_HWAccel_Decode_SelectedItem = 'off'
    $V.Video_Vsync_SelectedItem = 'off'
    $V.Video_FPS_SelectedItem = 'auto'
    $V.Video_FPS_Text = ''
    $V.Video_AspectRatio_SelectedItem = 'auto'
    $V.Video_Color_Primaries_SelectedItem = 'auto'
    $V.Video_Color_TransferCharacteristics_SelectedItem = 'auto'
    $V.Video_Color_Space_SelectedItem = 'auto'
    $V.Video_Color_Range_SelectedItem = 'auto'
    $V.Video_Color_Matrix_SelectedItem = 'auto'
    $V.Video_Scale_SelectedItem = 'Source'
    $V.Video_Width_Text = ''
    $V.Video_Height_Text = ''
    $V.Video_ScalingAlgorithm_SelectedItem = 'auto'
    $V.Video_Crop_Width_Text = ''
    $V.Video_Crop_Height_Text = ''
    $V.Video_Crop_X_Text = ''
    $V.Video_Crop_Y_Text = ''
    $V.Video_CropClear_Text = ''
    $V.Video_Speed_SelectedItem = 'none'
    $V.Video_Speed_Text = ''

    $A.Audio_Codec_SelectedItem = 'None'
    $A.Audio_Stream_SelectedItem = 'none'
    $A.Audio_Quality_SelectedItem = 'None'
    $S.Subtitle_Codec_SelectedItem = 'None'
    $S.Subtitle_Stream_SelectedItem = 'none'

    [Axiom.MainWindow]::ClearGlobalVariables()
}

function Get-CommandLine() {
    return ([Generate.FFmpeg]::Generate_SingleArgs() -replace '\s+', ' ').Trim()
}

# ------------------------- HEVC NVENC: issue #77 reproduction -------------------------
Set-State 'HEVC NVENC' 'HEVC_NVENC' '-c:v hevc_nvenc' 'NVIDIA NVENC' 'Custom' 'CRF' '20' ''
$cmd = Get-CommandLine
Assert-Contains 'HEVC NVENC Custom CRF 20: uses entered CQ' $cmd '-rc:v vbr -qmin 0 -cq:v 20'
Assert-NotContains 'HEVC NVENC Custom CRF 20 blank bitrate: no malformed -cq:v -b:v' $cmd '-cq:v -b:v'
Assert-Equal 'HEVC NVENC Custom CRF 20 blank bitrate: no -b:v' ([string](Get-OptionCount $cmd '-b:v')) '0'
Assert-NoEmptyOption 'HEVC NVENC Custom CRF 20: no empty option values' $cmd

# ------------------------- HEVC NVENC: optional bitrate cap -------------------------
Set-State 'HEVC NVENC' 'HEVC_NVENC' '-c:v hevc_nvenc' 'NVIDIA NVENC' 'Custom' 'CRF' '21' '5000K' $true
$cmd = Get-CommandLine
Assert-Contains 'HEVC NVENC Custom CRF 21 + bitrate: CQ and bitrate cap' $cmd '-rc:v vbr -qmin 0 -cq:v 21 -b:v 5000K'
Assert-Equal 'HEVC NVENC Custom CRF + bitrate: one -b:v' ([string](Get-OptionCount $cmd '-b:v')) '1'
Assert-NoEmptyOption 'HEVC NVENC Custom CRF + bitrate: no empty option values' $cmd

# ------------------------- H264 NVENC: same root cause -------------------------
Set-State 'H264 NVENC' 'H264_NVENC' '-c:v h264_nvenc' 'NVIDIA NVENC' 'Custom' 'CRF' '23' ''
$cmd = Get-CommandLine
Assert-Contains 'H264 NVENC Custom CRF 23: uses entered CQ' $cmd '-rc:v vbr -qmin 0 -cq:v 23'
Assert-Equal 'H264 NVENC Custom CRF 23 blank bitrate: no -b:v' ([string](Get-OptionCount $cmd '-b:v')) '0'
Assert-NoEmptyOption 'H264 NVENC Custom CRF 23: no empty option values' $cmd

Set-State 'H264 NVENC' 'H264_NVENC' '-c:v h264_nvenc' 'NVIDIA NVENC' 'Custom' 'CRF' '24' '3000K'
$cmd = Get-CommandLine
Assert-Contains 'H264 NVENC Custom CRF 24 + bitrate: CQ and bitrate cap' $cmd '-rc:v vbr -qmin 0 -cq:v 24 -b:v 3000K'
Assert-Equal 'H264 NVENC Custom CRF + bitrate: one -b:v' ([string](Get-OptionCount $cmd '-b:v')) '1'
Assert-NoEmptyOption 'H264 NVENC Custom CRF + bitrate: no empty option values' $cmd

# ------------------------- QSV: same Custom CRF root cause -------------------------
Set-State 'H264 QSV' 'H264_QSV' '-c:v h264_qsv' 'Intel QSV' 'Custom' 'CRF' '20' ''
$cmd = Get-CommandLine
Assert-Contains 'H264 QSV Custom CRF 20: uses entered global_quality' $cmd '-global_quality 20'
Assert-Contains 'H264 QSV Custom CRF 20: keeps look_ahead' $cmd '-look_ahead 1'
Assert-NotContains 'H264 QSV Custom CRF 20: no invalid -crf' $cmd '-crf '
Assert-NoEmptyOption 'H264 QSV Custom CRF 20: no empty option values' $cmd

Set-State 'HEVC QSV' 'HEVC_QSV' '-c:v hevc_qsv' 'Intel QSV' 'Custom' 'CRF' '22' ''
$cmd = Get-CommandLine
Assert-Contains 'HEVC QSV Custom CRF 22: uses entered global_quality' $cmd '-global_quality 22'
Assert-NotContains 'HEVC QSV Custom CRF 22: no look_ahead' $cmd '-look_ahead'
Assert-NotContains 'HEVC QSV Custom CRF 22: no invalid -crf' $cmd '-crf '
Assert-NoEmptyOption 'HEVC QSV Custom CRF 22: no empty option values' $cmd

# ------------------------- Custom with bitrate only (blank CRF) -------------------------
Set-State 'HEVC NVENC' 'HEVC_NVENC' '-c:v hevc_nvenc' 'NVIDIA NVENC' 'Custom' 'CRF' '' '4000K'
$cmd = Get-CommandLine
Assert-Contains 'HEVC NVENC Custom blank CRF + bitrate: keeps bitrate' $cmd '-b:v 4000K'
Assert-NotContains 'HEVC NVENC Custom blank CRF + bitrate: no -cq:v' $cmd '-cq:v'
Assert-NoEmptyOption 'HEVC NVENC Custom blank CRF + bitrate: no empty option values' $cmd

# ------------------------- Presets keep their per-encoder values -------------------------
Set-State 'HEVC NVENC' 'HEVC_NVENC' '-c:v hevc_nvenc' 'NVIDIA NVENC' 'High' 'CRF' '20' ''
$cmd = Get-CommandLine
Assert-Contains 'HEVC NVENC High preset: keeps preset CQ and bitrate' $cmd '-rc:v vbr -qmin 0 -cq:v 22 -b:v 2800K'
Assert-Equal 'HEVC NVENC High preset: one -b:v' ([string](Get-OptionCount $cmd '-b:v')) '1'
Assert-NoEmptyOption 'HEVC NVENC High preset: no empty option values' $cmd

Set-State 'H264 NVENC' 'H264_NVENC' '-c:v h264_nvenc' 'NVIDIA NVENC' 'High' 'CRF' '20' ''
$cmd = Get-CommandLine
Assert-Contains 'H264 NVENC High preset: keeps preset CQ and bitrate' $cmd '-rc:v vbr -qmin 0 -cq:v 23 -b:v 2500K'
Assert-NoEmptyOption 'H264 NVENC High preset: no empty option values' $cmd

Set-State 'H264 QSV' 'H264_QSV' '-c:v h264_qsv' 'Intel QSV' 'High' 'CRF' '20' ''
$cmd = Get-CommandLine
Assert-Contains 'H264 QSV High preset: keeps preset global_quality' $cmd '-global_quality 22 -look_ahead 1'
Assert-NotContains 'H264 QSV High preset: no invalid -crf' $cmd '-crf '
Assert-NoEmptyOption 'H264 QSV High preset: no empty option values' $cmd

Set-State 'HEVC QSV' 'HEVC_QSV' '-c:v hevc_qsv' 'Intel QSV' 'High' 'CRF' '20' ''
$cmd = Get-CommandLine
Assert-Contains 'HEVC QSV High preset: keeps preset global_quality' $cmd '-global_quality 22'
Assert-NotContains 'HEVC QSV High preset: no invalid -crf' $cmd '-crf '
Assert-NoEmptyOption 'HEVC QSV High preset: no empty option values' $cmd

Write-Host ("`n{0} passed, {1} failed, {2} total" -f ($script:total - $script:failures), $script:failures, $script:total)
if ($script:failures -gt 0) { exit 1 }
exit 0