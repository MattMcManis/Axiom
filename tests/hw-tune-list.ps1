# Hardware encoder Tune lists and -tune output - regression tests
#
# The six hardware encoders (H264/HEVC NVENC, QSV, AMF) used the libx264/x265
# Tune list (film/animation/grain/stillimage/fastdecode/zerolatency/psnr/ssim),
# and `Quality.Optimize` emitted `-tune <value>` for any non-"none" selection.
# Per `ffmpeg -h encoder=...`:
#   h264_nvenc : private -tune accepts hq, ll, ull, lossless (1..4)
#   hevc_nvenc : private -tune accepts hq, uhq, ll, ull, lossless (1..5)
#   h264_qsv / hevc_qsv / h264_amf / hevc_amf : no private -tune option
# The libx264-style tunes are rejected by NVENC (`Unable to parse "tune" option
# value ...` / `Error setting option tune to value ...`, exit -22), and the QSV/AMF
# options are only logged as unused (`Codec AVOption tune ... has not been used`).
# The HW Tune lists now match the encoder enums; TuneArgument() drops -tune for
# QSV/AMF and for any value NVENC rejects. libx264/libx265 behaviour is unchanged.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Real FFmpeg encodes run when ffmpeg is on PATH or -FFmpeg is supplied.
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\hw-tune-list.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\hw-tune-list.ps1 -Exe <path\to\Axiom.exe> -FFmpeg <path\to\ffmpeg.exe>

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

$codecs = [ordered]@{
    'H264 NVENC' = @{ Type='H264_NVENC'; Flag='-c:v h264_nvenc'; Enc='h264_nvenc' }
    'HEVC NVENC' = @{ Type='HEVC_NVENC'; Flag='-c:v hevc_nvenc'; Enc='hevc_nvenc' }
    'H264 QSV'   = @{ Type='H264_QSV';   Flag='-c:v h264_qsv'; Enc='h264_qsv' }
    'HEVC QSV'   = @{ Type='HEVC_QSV';   Flag='-c:v hevc_qsv'; Enc='hevc_qsv' }
    'H264 AMF'   = @{ Type='H264_AMF';   Flag='-c:v h264_amf'; Enc='h264_amf' }
    'HEVC AMF'   = @{ Type='HEVC_AMF';   Flag='-c:v hevc_amf'; Enc='hevc_amf' }
    'x264'       = @{ Type='x264';       Flag='-c:v libx264';  Enc='libx264' }
    'x265'       = @{ Type='x265';       Flag='-c:v libx265';  Enc='libx265' }
}

$expectedTune = @{
    'H264 NVENC' = @('none','hq','ll','ull','lossless')
    'HEVC NVENC' = @('none','hq','ll','ull','lossless','uhq')
    'H264 QSV'   = @('none')
    'HEVC QSV'   = @('none')
    'H264 AMF'   = @('none')
    'HEVC AMF'   = @('none')
    'x264'       = @('none','film','animation','grain','stillimage','fastdecode','zerolatency')
    'x265'       = @('none','animation','psnr','ssim','grain','fastdecode','zerolatency')
}

$nvencAllowed = @{
    'H264 NVENC' = @('hq','ll','ull','lossless')
    'HEVC NVENC' = @('hq','uhq','ll','ull','lossless')
}
$hwInvalidTunes = @('film','animation','grain','stillimage','fastdecode','zerolatency','psnr','ssim')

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

function Assert-Equal([string]$Name, [string]$Actual, [string]$Expected) {
    Assert-True $Name ($Actual -ceq $Expected) ("expected: '$Expected', actual: '$Actual'")
}

function Get-CodecObject([string]$Codec) {
    $c = $codecs[$Codec]
    return New-Object ("Controls.Video.Codec." + $c.Type)
}

function Reset-State([string]$Codec, [string]$Optimize, [string]$TuneOverride, [string]$PixelFormat = 'auto', [string]$Pass = '1 Pass', [switch]$NoClear) {
    $c = $codecs[$Codec]
    $codecObj = Get-CodecObject $Codec
    $optItem = @($codecObj.optimize | Where-Object { $_.Name -eq $Optimize })[0]
    if ($null -eq $optItem) { throw "no Optimize item '$Optimize' for $Codec" }

    $VM::MainView.Input_Text = 'D:\videos\sample.mp4'
    $VM::MainView.Output_Text = 'D:\out\sample.mp4'
    $VM::MainView.Batch_IsChecked = $false
    $VM::FormatView.Format_Container_SelectedItem = 'mp4'
    $VM::FormatView.Format_MediaType_SelectedItem = 'Video'
    $VM::FormatView.Format_Cut_SelectedItem = 'No'

    $VM::VideoView.Video_Codec_SelectedItem = $Codec
    $VM::VideoView.Video_Codec = $c.Flag
    $VM::VideoView.Video_EncodeSpeed_Items = $codecObj.encodeSpeed
    $VM::VideoView.Video_PixelFormat_Items = $codecObj.pixelFormat
    $VM::VideoView.Video_Quality_Items = $codecObj.quality
    $VM::VideoView.Video_Optimize_Items = $codecObj.optimize
    $VM::VideoView.Video_Optimize_Tune_Items = $codecObj.tune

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
    $tune = if ($TuneOverride) { $TuneOverride } else { $optItem.Tune }
    $VM::VideoView.Video_Optimize_Tune_SelectedItem = $tune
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

    if (-not $NoClear) {
        $asm.GetType('Axiom.MainWindow').GetMethod('ClearGlobalVariables').Invoke($null, @())
    }
}

function Get-Args([string]$PassType) {
    return $asm.GetType("Generate.FFmpeg+_$PassType").GetMethod('Arguments').Invoke($null, @())
}

function Get-TuneMatches([string]$cmd) {
    $ms = [regex]::Matches($cmd, '(?<![\w-])-tune\s+(\S+)')
    $vals = @()
    foreach ($m in $ms) { $vals += $m.Groups[1].Value }
    return [string[]]$vals
}

# ============================================================
# A. Reflect codec .tune exact sequences
# ============================================================
foreach ($codec in $codecs.Keys) {
    $obj = Get-CodecObject $codec
    $actual = @($obj.tune)
    $expected = $expectedTune[$codec]
    Assert-Equal ("${codec}: tune list exact") ($actual -join ',') ($expected -join ',')
}

$hwCodecs = @('H264 NVENC','HEVC NVENC','H264 QSV','HEVC QSV','H264 AMF','HEVC AMF')
foreach ($codec in $hwCodecs) {
    $obj = Get-CodecObject $codec
    foreach ($bad in $hwInvalidTunes) {
        Assert-True ("${codec}: tune list excludes '$bad'") (@($obj.tune) -notcontains $bad)
    }
}
Assert-True 'H264 NVENC: tune list excludes uhq' (@((Get-CodecObject 'H264 NVENC').tune) -notcontains 'uhq')

# ============================================================
# B. Optimize preset Tune values are valid
# ============================================================
foreach ($codec in $codecs.Keys) {
    $obj = Get-CodecObject $codec
    $allowed = $expectedTune[$codec]
    foreach ($opt in $obj.optimize) {
        $t = $opt.Tune
        $ok = [string]::IsNullOrWhiteSpace($t) -or ($allowed -contains $t)
        Assert-True ("${codec}: Optimize '$($opt.Name)' Tune='$t' valid") $ok
    }
}
Assert-Equal 'H264 NVENC: Animation preset Tune=none' ((Get-CodecObject 'H264 NVENC').optimize | Where-Object { $_.Name -eq 'Animation' }).Tune 'none'
Assert-Equal 'H264 QSV: Animation preset Tune=none'   ((Get-CodecObject 'H264 QSV').optimize   | Where-Object { $_.Name -eq 'Animation' }).Tune 'none'
Assert-Equal 'H264 AMF: Animation preset Tune=none'   ((Get-CodecObject 'H264 AMF').optimize   | Where-Object { $_.Name -eq 'Animation' }).Tune 'none'
Assert-Equal 'x264: Animation preset Tune=animation'   ((Get-CodecObject 'x264').optimize       | Where-Object { $_.Name -eq 'Animation' }).Tune 'animation'

# ============================================================
# C. TuneArgument() direct reflection
# ============================================================
$qualityType = $asm.GetType('Generate.Video.Quality')
function Invoke-TuneArgument([string]$codec, [string]$tune) {
    return [string]$qualityType.GetMethod('TuneArgument').Invoke($null, @($codec, $tune))
}

# x264 / x265: original behaviour kept
foreach ($codec in @('x264','x265')) {
    foreach ($t in $expectedTune[$codec]) {
        if ($t -eq 'none') { continue }
        Assert-Equal ("$codec TuneArgument('$t')") (Invoke-TuneArgument $codec $t) ("-tune " + $t)
    }
    Assert-Equal "$codec TuneArgument('none')" (Invoke-TuneArgument $codec 'none') ''
    Assert-Equal "$codec TuneArgument('')"    (Invoke-TuneArgument $codec '') ''
}

# NVENC valid enums -> -tune <v>; invalid -> ''
foreach ($codec in @('H264 NVENC','HEVC NVENC')) {
    foreach ($t in $nvencAllowed[$codec]) {
        Assert-Equal ("$codec TuneArgument('$t')") (Invoke-TuneArgument $codec $t) ("-tune " + $t)
    }
    $invalid = if ($codec -eq 'H264 NVENC') { @('uhq') + $hwInvalidTunes } else { $hwInvalidTunes }
    foreach ($t in $invalid) {
        Assert-Equal ("$codec TuneArgument('$t') -> ''") (Invoke-TuneArgument $codec $t) ''
    }
}
# NVENC case-insensitive: HQ -> -tune hq
Assert-Equal 'H264 NVENC TuneArgument(''HQ'')' (Invoke-TuneArgument 'H264 NVENC' 'HQ') '-tune hq'

# QSV / AMF: any value -> ''
foreach ($codec in @('H264 QSV','HEVC QSV','H264 AMF','HEVC AMF')) {
    foreach ($t in @('hq','animation','film','ll')) {
        Assert-Equal ("$codec TuneArgument('$t') -> ''") (Invoke-TuneArgument $codec $t) ''
    }
}

# ============================================================
# D. Generated command line assertions
# ============================================================
# Each HW codec: every tune in its list -> exactly one matching -tune (none -> 0)
foreach ($codec in $hwCodecs) {
    $obj = Get-CodecObject $codec
    foreach ($t in $obj.tune) {
        Reset-State $codec 'Custom' $t
        $cmd = Get-Args '1_Pass'
        $vals = @(Get-TuneMatches $cmd)
        if ($t -eq 'none') {
            Assert-Equal ("$codec Custom tune=none: no -tune") ($vals.Count.ToString()) '0'
        } else {
            Assert-Equal ("$codec Custom tune=${t}: -tune count") ($vals.Count.ToString()) '1'
            Assert-Equal ("$codec Custom tune=${t}: value") $vals[0] $t
        }
    }
}

# QSV / AMF forced to a libx264-style tune: no -tune emitted
foreach ($codec in @('H264 QSV','HEVC QSV','H264 AMF','HEVC AMF')) {
    foreach ($t in @('animation','film')) {
        Reset-State $codec 'Custom' $t
        $cmd = Get-Args '1_Pass'
        Assert-Equal ("$codec forced tune=${t}: no -tune") (@(Get-TuneMatches $cmd).Count.ToString()) '0'
    }
}
# H264 NVENC forced to rejected tunes: no -tune
foreach ($t in @('animation','uhq')) {
    Reset-State 'H264 NVENC' 'Custom' $t
    $cmd = Get-Args '1_Pass'
    Assert-Equal ("H264 NVENC forced tune=${t}: no -tune") (@(Get-TuneMatches $cmd).Count.ToString()) '0'
}

# x264 / x265 regression: each tune -> one -tune <v>
foreach ($codec in @('x264','x265')) {
    foreach ($t in $expectedTune[$codec]) {
        if ($t -eq 'none') { continue }
        Reset-State $codec 'Custom' $t
        $cmd = Get-Args '1_Pass'
        $vals = @(Get-TuneMatches $cmd)
        Assert-Equal ("$codec Custom tune=${t}: -tune count") ($vals.Count.ToString()) '1'
        Assert-Equal ("$codec Custom tune=${t}: value") $vals[0] $t
    }
}

# 2 Pass: H264 NVENC tune=hq, pass 1 and pass 2 both carry -tune hq
Reset-State 'H264 NVENC' 'Custom' 'hq' -Pass '2 Pass'
$raw2 = Get-Args '2_Pass'
$parts = @($raw2 -split '\s*&&\s*')
Assert-True 'H264 NVENC 2 Pass: two passes' ($parts.Count -eq 2) ("passes: " + $parts.Count)
Assert-Equal 'H264 NVENC 2 Pass pass1: -tune hq' (@(Get-TuneMatches $parts[0]) -join ',') 'hq'
Assert-Equal 'H264 NVENC 2 Pass pass2: -tune hq' (@(Get-TuneMatches $parts[1]) -join ',') 'hq'

# Static cache: tune=hq generated, then switched to none without ClearGlobalVariables -> no -tune
Reset-State 'H264 NVENC' 'Custom' 'hq'
$cmd1 = Get-Args '1_Pass'
Assert-Equal 'static cache: first cmd -tune hq' (@(Get-TuneMatches $cmd1) -join ',') 'hq'
$VM::VideoView.Video_Optimize_Tune_SelectedItem = 'none'
$cmd2 = Get-Args '1_Pass'
Assert-Equal 'static cache: second cmd (tune=none, no Clear) no -tune' (@(Get-TuneMatches $cmd2).Count.ToString()) '0'

# ============================================================
# E. Real FFmpeg checks (when ffmpeg is available)
# ============================================================
$ffmpegPath = $FFmpeg
if ([string]::IsNullOrWhiteSpace($ffmpegPath)) {
    $found = Get-Command ffmpeg -ErrorAction SilentlyContinue
    if ($found) { $ffmpegPath = $found.Source }
}

if ([string]::IsNullOrWhiteSpace($ffmpegPath) -or -not (Test-Path -LiteralPath $ffmpegPath)) {
    Write-Host 'SKIP  real FFmpeg encodes (ffmpeg not found; command assertions above still ran)'
} else {
    $work = Join-Path $env:TEMP ("axiom-tune-test-" + [Guid]::NewGuid().ToString('N'))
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

    function Run-Ffmpeg([string]$name, [string]$encoder, [string]$tune, [int]$frames = 1) {
        $out = Join-Path $work ($name + '.mp4')
        if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }
        $ffArgs = @('-hide_banner', '-y', '-f', 'lavfi', '-i', 'testsrc2=size=320x240:r=25:d=0.2', '-frames:v', "$frames", '-c:v', $encoder)
        if ($tune) { $ffArgs += @('-tune', $tune) }
        $ffArgs += @('-an', '-f', 'mp4', $out)
        $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        $log = & $ffmpegPath @ffArgs 2>&1 | Out-String
        $code = $LASTEXITCODE
        $ErrorActionPreference = $prev
        return @{ Exit = $code; Log = $log; Out = $out; Name = $name }
    }

    function Parse-Ok([string]$log) {
        return ($log -notmatch 'Unrecognized option|Option not found|Unable to parse|Error setting option tune|Codec AVOption tune')
    }

    try {
        # h264_nvenc valid tunes exit 0
        foreach ($t in @('hq','ll','ull','lossless')) {
            $r = Run-Ffmpeg ("h264_nvenc_" + $t) 'h264_nvenc' $t
            Assert-True ("FFmpeg h264_nvenc tune=${t}: exit 0") ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))
        }
        # hevc_nvenc valid tunes exit 0
        foreach ($t in @('hq','uhq','ll','ull','lossless')) {
            $r = Run-Ffmpeg ("hevc_nvenc_" + $t) 'hevc_nvenc' $t
            Assert-True ("FFmpeg hevc_nvenc tune=${t}: exit 0") ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))
        }
        # QSV: generated command (no -tune) exit 0, no unused-option tune warning
        foreach ($codec in @('H264 QSV','HEVC QSV')) {
            $c = $codecs[$codec]
            Reset-State $codec 'Custom' 'none'
            $cmd = Get-Args '1_Pass'
            $m = [regex]::Match((($cmd -replace '\s+', ' ')), '(-c:v\s+\S+\s+.*?)\s+-vf\s')
            $opts = $m.Groups[1].Value
            $out = Join-Path $work ($c.Enc + '_none.mp4')
            if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }
            $tok = Tokenize $opts
            $ffArgs = @('-hide_banner', '-y', '-f', 'lavfi', '-i', 'testsrc2=size=320x240:r=25:d=0.2', '-frames:v', '1') + $tok + @('-an', '-f', 'mp4', $out)
            $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
            $log = & $ffmpegPath @ffArgs 2>&1 | Out-String; $code = $LASTEXITCODE
            $ErrorActionPreference = $prev
            Assert-True ("FFmpeg $($c.Enc) generated cmd: exit 0") ($code -eq 0) ("exit=" + $code + " " + (($log -split "`n" | Select-Object -Last 3) -join ' | '))
            Assert-True ("FFmpeg $($c.Enc) generated cmd: no unused tune option") ($log -notmatch 'Codec AVOption tune')
        }
        # AMF: option parsing must pass; runtime (amfrt64.dll) may be missing
        foreach ($codec in @('H264 AMF','HEVC AMF')) {
            $c = $codecs[$codec]
            Reset-State $codec 'Custom' 'none'
            $cmd = Get-Args '1_Pass'
            $m = [regex]::Match((($cmd -replace '\s+', ' ')), '(-c:v\s+\S+\s+.*?)\s+-vf\s')
            $opts = $m.Groups[1].Value
            $out = Join-Path $work ($c.Enc + '_none.mp4')
            if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }
            $tok = Tokenize $opts
            $ffArgs = @('-hide_banner', '-y', '-f', 'lavfi', '-i', 'testsrc2=size=320x240:r=25:d=0.2', '-frames:v', '1') + $tok + @('-an', '-f', 'mp4', $out)
            $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
            $log = & $ffmpegPath @ffArgs 2>&1 | Out-String; $code = $LASTEXITCODE
            $ErrorActionPreference = $prev
            Assert-True ("FFmpeg $($c.Enc) generated cmd: parse ok") (Parse-Ok $log) (($log -split "`n" | Select-Object -Last 3) -join ' | ')
            if ($code -ne 0) {
                $hwUnavailable = ($log -match 'DLL amfrt64\.dll failed to open|Cannot load |Error initializing|Device creation failed|MFX session|No capable devices|Function not implemented|not supported by the driver|Failed to open')
                if ($hwUnavailable) { $script:skipped++; Write-Host ("SKIP  FFmpeg $($c.Enc): runtime unavailable (option parsing passed)") }
            }
        }
        # libx264 / libx265: every listed tune exit 0
        foreach ($codec in @('x264','x265')) {
            $c = $codecs[$codec]
            foreach ($t in $expectedTune[$codec]) {
                if ($t -eq 'none') { continue }
                $r = Run-Ffmpeg ($c.Enc + '_' + $t) $c.Enc $t
                Assert-True ("FFmpeg $($c.Enc) tune=${t}: exit 0") ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))
            }
        }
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
