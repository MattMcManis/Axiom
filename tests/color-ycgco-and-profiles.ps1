# Color Space YCgCo removal, hardware profile list additions, built-in preset audit - regression tests
#
# #12: FFmpeg swscale has no YCgCo output path, so "-colorspace ycgco" always fails on a
#      real encode (verified with FFmpeg 8.x). YCgCo was removed from the Color Space list
#      and Color.Color_Space() no longer maps it (or any unknown/legacy value) to an option.
#      Profiles.ImportPreset() falls back to "auto" when a profile carries a stale value.
# #22: Added legal, previously missing profile values: hevc_qsv "scc", h264_nvenc
#      "high10" / "high422". hevc_nvenc "mv" is intentionally NOT added: it encodes only
#      with 8-bit 4:2:0 (Main) content and fails with "Multiview encoding only works for
#      Main profile content" for the UI's p010le / yuv444p / yuv444p16le pixel formats.
# #23: Built-in presets using yuv420p10le + main10 + level 5.2 are HEVC Ultra / HEVC High
#      (x265), which FFmpeg accepts. The Blu-ray preset targets x264 but set yuv420p10le
#      (High 10), which is not Blu-ray compliant; it now uses yuv420p (8-bit 4:2:0 High).
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Real FFmpeg encodes run when ffmpeg is on PATH or -FFmpeg is supplied.
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\color-ycgco-and-profiles.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\color-ycgco-and-profiles.ps1 -Exe <path\to\Axiom.exe> -FFmpeg <path\to\ffmpeg.exe>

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
$VM = [ViewModel.VM]
$repoRoot = Split-Path -Parent $PSScriptRoot

$script:failures = 0
$script:total = 0
$script:skipped = 0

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

function Flatten([string]$s) {
    return ($s -replace '\s+', ' ').Trim()
}

function Get-Args([string]$PassType) {
    return $asm.GetType("Generate.FFmpeg+_$PassType").GetMethod('Arguments').Invoke($null, @())
}

function Clear-Globals() {
    $asm.GetType('Axiom.MainWindow').GetMethod('ClearGlobalVariables').Invoke($null, @())
}

function Tokenize([string]$s) {
    $tokens = @()
    foreach ($m in [regex]::Matches($s, '"[^"]*"|\S+')) {
        $v = $m.Value
        if ($v.Length -ge 2 -and $v.StartsWith('"') -and $v.EndsWith('"')) { $v = $v.Substring(1, $v.Length - 2) }
        $tokens += $v
    }
    return ,$tokens
}

function Get-CodecObject([string]$Codec) {
    switch ($Codec) {
        'x264'       { return New-Object 'Controls.Video.Codec.x264' }
        'x265'       { return New-Object 'Controls.Video.Codec.x265' }
        'H264 NVENC' { return New-Object 'Controls.Video.Codec.H264_NVENC' }
        'HEVC NVENC' { return New-Object 'Controls.Video.Codec.HEVC_NVENC' }
        'HEVC QSV'   { return New-Object 'Controls.Video.Codec.HEVC_QSV' }
        'H264 QSV'   { return New-Object 'Controls.Video.Codec.H264_QSV' }
    }
    throw "unknown codec $Codec"
}

function Reset-State([string]$Codec, [string]$CodecFlag, [string]$Optimize = 'None', [string]$Pass = '1 Pass') {
    $codecObj = Get-CodecObject $Codec
    $optItem = @($codecObj.optimize | Where-Object { $_.Name -eq $Optimize })[0]
    if ($null -eq $optItem) { throw "no Optimize item '$Optimize' for $Codec" }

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
    $VM::VideoView.Video_Optimize_Profile_Items = $codecObj.profile
    $VM::VideoView.Video_Optimize_Level_Items = $codecObj.level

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
    $VM::VideoView.Video_PixelFormat_SelectedItem = 'auto'
    $VM::VideoView.Video_FPS_SelectedItem = 'auto'
    $VM::VideoView.Video_FPS_Text = ''
    $VM::VideoView.Video_AspectRatio_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Space_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_TransferCharacteristics_SelectedItem = 'auto'
    $VM::VideoView.Video_Color_Primaries_SelectedItem = 'auto'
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
    Clear-Globals
}

function Invoke-Preset([string]$Name, [string]$Codec, [string]$CodecFlag) {
    # Simulate the UI: codec controls are already populated for the preset's target codec,
    # SetPreset() assigns all values, then the Optimize selection event runs OptimizeControls().
    Reset-State $Codec $CodecFlag 'None' '1 Pass'
    [Controls.Video.Controls]::CodecControls($Codec)
    $VM::MainView.Preset_SelectedItem = $Name
    $asm.GetType('Profiles.Presets').GetMethod('SetPreset').Invoke($null, @())
    [Controls.Video.Controls]::OptimizeControls()
    switch ($VM::VideoView.Video_Scale_SelectedItem) {
        '4K UHD' { $VM::VideoView.Video_Width_Text = '3840'; $VM::VideoView.Video_Height_Text = '2160' }
        '1080p'  { $VM::VideoView.Video_Width_Text = '1920'; $VM::VideoView.Video_Height_Text = '1080' }
    }
    Clear-Globals
}

# ============================================================
# A. #12 Color Space list / Color_Space() / legacy profile fallback
# ============================================================
$colorList = @($VM::VideoView.Video_Color_Space_Items)
Assert-Equal 'Color Space list: 9 items' ([string]$colorList.Count) '9'
Assert-Equal 'Color Space list: exact order' ($colorList -join ',') 'auto,BT.709,FCC,BT.470BG,BT.601-6 525,BT.601-6 625,SMPTE-170M,SMPTE-240M,BT.2020 NCL'
Assert-Equal 'Color Space list: YCgCo removed' ([string](@($colorList | Where-Object { $_ -match 'ycgco' }).Count)) '0'
Assert-Equal 'Color Space list: BT.2020 NCL index is last (8)' ([string]$colorList.IndexOf('BT.2020 NCL')) '8'

$colorType = $asm.GetType('Generate.Video.Color')
$colorSpaceMethod = $colorType.GetMethod('Color_Space')
$colorSpaceProp = $colorType.GetProperty('colorSpace')

$mapping = [ordered]@{
    'BT.709'       = '-colorspace bt709'
    'FCC'          = '-colorspace fcc'
    'BT.470BG'     = '-colorspace bt470bg'
    'BT.601-6 525' = '-colorspace smpte170m'
    'BT.601-6 625' = '-colorspace bt470bg'
    'SMPTE-170M'   = '-colorspace smpte170m'
    'SMPTE-240M'   = '-colorspace smpte240m'
    'BT.2020 NCL'  = '-colorspace bt2020nc'
}
foreach ($k in $mapping.Keys) {
    $r = [string]$colorSpaceMethod.Invoke($null, @($k))
    Assert-Equal "Color_Space('$k') still maps" $r $mapping[$k]
}
foreach ($legacy in @('YCgCo', 'ycgco', '', 'bogus')) {
    $r = [string]$colorSpaceMethod.Invoke($null, @($legacy))
    Assert-Equal "Color_Space('$legacy') returns empty" $r ''
    Assert-Equal "Color_Space('$legacy') leaves cache empty" ([string]$colorSpaceProp.GetValue($null, $null)) ''
}
Assert-Equal "Color_Space('auto') returns empty" ([string]$colorSpaceMethod.Invoke($null, @('auto'))) ''

# Runtime: a legacy/unknown Color Space selection can no longer emit -colorspace
Reset-State 'x264' '-c:v libx264' 'None' '1 Pass'
$VM::VideoView.Video_Color_Space_SelectedItem = 'YCgCo'
$legacy1 = Flatten (Get-Args '1_Pass')
Assert-Equal 'x264 1 Pass with legacy YCgCo: no -colorspace' ([string]([regex]::Matches($legacy1, '-colorspace')).Count) '0'
Assert-Equal 'x264 1 Pass with legacy YCgCo: Color.colorSpace cache empty' ([string]$colorSpaceProp.GetValue($null, $null)) ''
$VM::VideoView.Video_Pass_SelectedItem = '2 Pass'
Clear-Globals
$VM::VideoView.Video_Color_Space_SelectedItem = 'YCgCo'
$raw2 = Get-Args '2_Pass'
$parts2 = @($raw2 -split '\s*&&\s*')
Assert-Equal 'x264 2 Pass legacy YCgCo: two parts' ([string]$parts2.Count) '2'
Assert-Equal '2 Pass pass1 with legacy YCgCo: no -colorspace' ([string]([regex]::Matches((Flatten $parts2[0]), '-colorspace')).Count) '0'
Assert-Equal '2 Pass pass2 with legacy YCgCo: no -colorspace' ([string]([regex]::Matches((Flatten $parts2[1]), '-colorspace')).Count) '0'

# Cache reset: valid BT.709 followed by legacy YCgCo must not keep the old option
Reset-State 'x264' '-c:v libx264' 'None' '1 Pass'
$VM::VideoView.Video_Color_Space_SelectedItem = 'BT.709'
$cmd709 = Flatten (Get-Args '1_Pass')
Assert-Equal 'x264 BT.709: -colorspace bt709 emitted' ([string]([regex]::Matches($cmd709, '-colorspace bt709')).Count) '1'
$VM::VideoView.Video_Color_Space_SelectedItem = 'YCgCo'
$cmdYcg = Flatten (Get-Args '1_Pass')
Assert-Equal 'x264 BT.709 -> YCgCo without Clear: no stale -colorspace' ([string]([regex]::Matches($cmdYcg, '-colorspace')).Count) '0'
Assert-Equal 'x264 BT.709 -> YCgCo: no dangling "-colorspace "' ([string]([regex]::Matches($cmdYcg, '-colorspace\s')).Count) '0'

# Source-level guards for the UI list and the profile import fallback
$vmSrc = [IO.File]::ReadAllText((Join-Path $repoRoot 'source\Axiom\Axiom\ViewModel\VideoViewModel.cs'))
$listMatch = [regex]::Match($vmSrc, '_Video_Color_Space_Items\s*=\s*new ObservableCollection<string>\(\)\s*\{([^}]*)\}')
Assert-True 'VideoViewModel Color Space list found' $listMatch.Success
Assert-True 'VideoViewModel Color Space list has no YCgCo' ($listMatch.Groups[1].Value -notmatch 'YCgCo') $listMatch.Groups[1].Value

$colorSrc = [IO.File]::ReadAllText((Join-Path $repoRoot 'source\Axiom\Axiom\Generators\Video\Color.cs'))
Assert-True 'Color.cs has no case "YCgCo"' ($colorSrc -notmatch 'case\s+"YCgCo"')

$profSrc = [IO.File]::ReadAllText((Join-Path $repoRoot 'source\Axiom\Axiom\Presets\Profiles.cs'))
$fallbackMatch = [regex]::Match($profSrc, 'Video_Color_Space_Items\.Contains\(videoColorSpace\)[\s\S]{0,600}?listFailedImports\.Add\("Video: Color Space"\);[\s\S]{0,600}?VM\.VideoView\.Video_Color_Space_SelectedItem\s*=\s*"auto";')
Assert-True 'Profiles.ImportPreset: invalid/legacy Color Space falls back to auto' $fallbackMatch.Success

# ============================================================
# B. #22 hardware profile lists
# ============================================================
$qsvHevcProfiles = @((New-Object 'Controls.Video.Codec.HEVC_QSV').profile)
$nvencH264Profiles = @((New-Object 'Controls.Video.Codec.H264_NVENC').profile)
$nvencHevcProfiles = @((New-Object 'Controls.Video.Codec.HEVC_NVENC').profile)

Assert-Equal 'hevc_qsv profile list' ($qsvHevcProfiles -join ',') 'none,main,main10,mainsp,rext,scc'
Assert-Equal 'h264_nvenc profile list' ($nvencH264Profiles -join ',') 'none,baseline,main,high,high10,high422,high444p'
Assert-Equal 'hevc_nvenc profile list (mv intentionally excluded)' ($nvencHevcProfiles -join ',') 'none,main,main10,rext'
Assert-Equal 'hevc_qsv: no duplicate profile names' ([string]@($qsvHevcProfiles | Select-Object -Unique).Count) ([string]$qsvHevcProfiles.Count)
Assert-Equal 'h264_nvenc: no duplicate profile names' ([string]@($nvencH264Profiles | Select-Object -Unique).Count) ([string]$nvencH264Profiles.Count)

# Generated command: HEVC QSV scc
Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'Custom' '1 Pass'
[Controls.Video.Controls]::CodecControls('HEVC QSV')
$VM::VideoView.Video_Optimize_Profile_SelectedItem = 'scc'
$cmdScc = Flatten (Get-Args '1_Pass')
Assert-Equal 'HEVC QSV scc: single -profile:v scc' ([string]([regex]::Matches($cmdScc, '-profile:v scc')).Count) '1'

# Generated command: H264 NVENC high10 / high422
Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'Custom' '1 Pass'
[Controls.Video.Controls]::CodecControls('H264 NVENC')
$VM::VideoView.Video_Optimize_Profile_SelectedItem = 'high10'
$cmdHigh10 = Flatten (Get-Args '1_Pass')
Assert-Equal 'H264 NVENC high10: single -profile:v high10' ([string]([regex]::Matches($cmdHigh10, '-profile:v high10')).Count) '1'
$VM::VideoView.Video_Optimize_Profile_SelectedItem = 'high422'
$cmdHigh422 = Flatten (Get-Args '1_Pass')
Assert-Equal 'H264 NVENC high422: single -profile:v high422' ([string]([regex]::Matches($cmdHigh422, '-profile:v high422')).Count) '1'
Assert-Equal 'H264 NVENC high10 -> high422: no stale high10' ([string]([regex]::Matches($cmdHigh422, 'high10')).Count) '0'
$VM::VideoView.Video_Optimize_Profile_SelectedItem = 'none'
$cmdProfNone = Flatten (Get-Args '1_Pass')
Assert-Equal 'H264 NVENC profile none: no -profile:v' ([string]([regex]::Matches($cmdProfNone, '-profile:v')).Count) '0'

# ============================================================
# C. #23 built-in presets
# ============================================================
Invoke-Preset 'HEVC Ultra' 'x265' '-c:v libx265'
$ultra = Flatten (Get-Args '1_Pass')
Assert-Equal 'HEVC Ultra: codec x265' $VM::VideoView.Video_Codec_SelectedItem 'x265'
Assert-Equal 'HEVC Ultra: pixel yuv420p10le' $VM::VideoView.Video_PixelFormat_SelectedItem 'yuv420p10le'
Assert-Equal 'HEVC Ultra: profile main10' $VM::VideoView.Video_Optimize_Profile_SelectedItem 'main10'
Assert-Equal 'HEVC Ultra: level 5.2' $VM::VideoView.Video_Optimize_Level_SelectedItem '5.2'
Assert-True 'HEVC Ultra cmd: libx265 + yuv420p10le + main10 + level 5.2' ($ultra -match '-c:v libx265 .* -x265-params "crf=16" -pix_fmt yuv420p10le -profile:v main10 -level 5\.2 ') $ultra

Invoke-Preset 'HEVC High' 'x265' '-c:v libx265'
$high = Flatten (Get-Args '1_Pass')
Assert-True 'HEVC High cmd: libx265 + yuv420p10le + main10 + level 5.2 + crf=20' ($high -match '-c:v libx265 .* -x265-params "crf=20" -pix_fmt yuv420p10le -profile:v main10 -level 5\.2 ') $high

Invoke-Preset 'UHD' 'x265' '-c:v libx265'
$uhdRaw = Get-Args '2_Pass'
$uhdParts = @($uhdRaw -split '\s*&&\s*')
Assert-Equal 'UHD: two passes' ([string]$uhdParts.Count) '2'
$uhd1 = Flatten $uhdParts[0]
$uhd2 = Flatten $uhdParts[1]
Assert-True 'UHD pass1 cmd: libx265 + yuv420p10le + main10 + level 5.1 + bitrate' ($uhd1 -match '-c:v libx265 .* -preset slow -b:v 50M -maxrate 75M -bufsize 75M -pix_fmt yuv420p10le -profile:v main10 -level 5\.1 ') $uhd1
Assert-True 'UHD pass2 cmd: libx265 + yuv420p10le + main10 + level 5.1 + bitrate' ($uhd2 -match '-b:v 50M -maxrate 75M -bufsize 75M -pix_fmt yuv420p10le .* -profile:v main10 -level 5\.1 ') $uhd2

Invoke-Preset 'Blu-ray' 'x264' '-c:v libx264'
$bd = Flatten (Get-Args '1_Pass')
Assert-Equal 'Blu-ray: codec x264' $VM::VideoView.Video_Codec_SelectedItem 'x264'
Assert-Equal 'Blu-ray: pixel fmt yuv420p (Blu-ray 8-bit)' $VM::VideoView.Video_PixelFormat_SelectedItem 'yuv420p'
Assert-True 'Blu-ray cmd: -pix_fmt yuv420p' ($bd -match ' -pix_fmt yuv420p ') $bd
Assert-True 'Blu-ray cmd: no yuv420p10le / High 10' ($bd -notmatch 'yuv420p10le|high10') $bd
Assert-True 'Blu-ray cmd: bluray-compat/level=4.1 kept' ($bd -match 'bluray-compat=1' -and $bd -match 'level=4\.1') $bd

# ============================================================
# D. Real FFmpeg checks
# ============================================================
$ffmpegPath = $FFmpeg
if ([string]::IsNullOrWhiteSpace($ffmpegPath)) {
    $found = Get-Command ffmpeg -ErrorAction SilentlyContinue
    if ($found) { $ffmpegPath = $found.Source }
}

if ([string]::IsNullOrWhiteSpace($ffmpegPath) -or -not (Test-Path -LiteralPath $ffmpegPath)) {
    Write-Host 'SKIP  real FFmpeg encodes (ffmpeg not found; command assertions above still ran)'
} else {
    $work = Join-Path $env:TEMP ("axiom-ycgco-test-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $work | Out-Null

    function Get-VideoOpts([string]$cmd) {
        $m = [regex]::Match((Flatten $cmd), '(-c:v\s+\S+\s+.*?)\s+-vf\s')
        return $m.Groups[1].Value
    }

    function Invoke-FFmpegOpts([string]$name, [string]$opts, [int]$frames = 2, [string]$extra = '') {
        $out = Join-Path $work ($name + '.mp4')
        if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }
        $tok = Tokenize $opts
        $ffArgs = @('-hide_banner', '-loglevel', 'error', '-y', '-f', 'lavfi', '-i', 'testsrc2=size=320x240:r=25:d=0.2', '-frames:v', "$frames") + $tok
        if ($extra) { $ffArgs += (Tokenize $extra) }
        $ffArgs += @('-an', '-f', 'mp4', $out)
        $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        $log = & $ffmpegPath @ffArgs 2>&1 | Out-String
        $code = $LASTEXITCODE
        $ErrorActionPreference = $prev
        return @{ Exit = $code; Log = $log; Out = $out }
    }

    function Hw-Unavailable([string]$log) {
        return ($log -match 'Cannot load |DLL .* failed to open|No capable devices|Device creation failed|MFX session|Error initializing output stream|Function not implemented|not supported by the driver|Failed to open|No NVENC capable devices|OpenEncodeSessionEx failed')
    }

    try {
        # x264 command generated from a legacy YCgCo state has no -colorspace and encodes
        Reset-State 'x264' '-c:v libx264' 'None' '1 Pass'
        $VM::VideoView.Video_Color_Space_SelectedItem = 'YCgCo'
        $legacyOpts = Get-VideoOpts (Get-Args '1_Pass')
        $r = Invoke-FFmpegOpts 'x264_legacy_ycgco' $legacyOpts
        Assert-True 'FFmpeg x264 legacy YCgCo cmd (no -colorspace): exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))

        # hevc_qsv scc
        Reset-State 'HEVC QSV' '-c:v hevc_qsv' 'Custom' '1 Pass'
        [Controls.Video.Controls]::CodecControls('HEVC QSV')
        $VM::VideoView.Video_Optimize_Profile_SelectedItem = 'scc'
        $sccOpts = Get-VideoOpts (Get-Args '1_Pass')
        $r = Invoke-FFmpegOpts 'hevc_qsv_scc' $sccOpts 1
        if ($r.Exit -ne 0 -and (Hw-Unavailable $r.Log)) {
            $script:skipped++; Write-Host 'SKIP  FFmpeg hevc_qsv scc: QSV runtime unavailable'
        } else {
            Assert-True 'FFmpeg hevc_qsv -profile:v scc: exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))
        }

        # h264_nvenc high10 / high422
        Reset-State 'H264 NVENC' '-c:v h264_nvenc' 'Custom' '1 Pass'
        [Controls.Video.Controls]::CodecControls('H264 NVENC')
        foreach ($prof in @('high10', 'high422')) {
            $VM::VideoView.Video_Optimize_Profile_SelectedItem = $prof
            $opts = Get-VideoOpts (Get-Args '1_Pass')
            $r = Invoke-FFmpegOpts ("h264_nvenc_" + $prof) $opts
            if ($r.Exit -ne 0 -and (Hw-Unavailable $r.Log)) {
                $script:skipped++; Write-Host ("SKIP  FFmpeg h264_nvenc {0}: NVENC runtime unavailable" -f $prof)
            } else {
                Assert-True ("FFmpeg h264_nvenc -profile:v {0} (auto pix_fmt): exit 0" -f $prof) ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))
            }
        }
        # p010le (10-bit) with high10 on this build
        $r = Invoke-FFmpegOpts 'h264_nvenc_high10_p010le' '-c:v h264_nvenc -profile:v high10 -pix_fmt p010le'
        if ($r.Exit -ne 0 -and (Hw-Unavailable $r.Log)) {
            $script:skipped++; Write-Host 'SKIP  FFmpeg h264_nvenc high10 p010le: NVENC runtime unavailable'
        } else {
            Assert-True 'FFmpeg h264_nvenc high10 + p010le: exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))
        }

        # HEVC Ultra / HEVC High (x265 yuv420p10le + main10 + level 5.2)
        foreach ($case in @(@('HEVC Ultra', 'x265'), @('HEVC High', 'x265'))) {
            Invoke-Preset $case[0] $case[1] '-c:v libx265'
            $opts = Get-VideoOpts (Get-Args '1_Pass')
            $r = Invoke-FFmpegOpts ('preset_' + ($case[0] -replace ' ', '_')) $opts
            Assert-True ("FFmpeg {0} generated opts: exit 0" -f $case[0]) ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))
        }

        # Blu-ray (x264 yuv420p + bluray-compat)
        Invoke-Preset 'Blu-ray' 'x264' '-c:v libx264'
        $bdOpts = Get-VideoOpts (Get-Args '1_Pass')
        $r = Invoke-FFmpegOpts 'preset_Blu-ray' $bdOpts
        Assert-True 'FFmpeg Blu-ray generated opts (yuv420p): exit 0' ($r.Exit -eq 0) ("exit=" + $r.Exit + " " + (($r.Log -split "`n" | Select-Object -Last 3) -join ' | '))

        # UHD 2 Pass: run the generated video opts at a small scale (640) to validate options quickly
        Invoke-Preset 'UHD' 'x265' '-c:v libx265'
        $uhdParts2 = @((Get-Args '2_Pass') -split '\s*&&\s*')
        $opts1 = Get-VideoOpts $uhdParts2[0]
        $opts2 = Get-VideoOpts $uhdParts2[1]
        $opts1s = $opts1 -replace 'scale=3840:-2', 'scale=640:-2'
        $opts2s = $opts2 -replace 'scale=3840:-2', 'scale=640:-2'
        # Run both passes from the same work dir so x265_2pass.log is shared and cleaned up
        Push-Location $work
        try {
            $p1 = Invoke-FFmpegOpts 'preset_UHD_pass1' $opts1s 2
            Assert-True 'FFmpeg UHD pass1 generated opts (main10/5.1/yuv420p10le): exit 0' ($p1.Exit -eq 0) ("exit=" + $p1.Exit + " " + (($p1.Log -split "`n" | Select-Object -Last 3) -join ' | '))
            $out2 = 'uhd_pass2.mp4'
            if (Test-Path -LiteralPath (Join-Path $work $out2)) { Remove-Item -LiteralPath (Join-Path $work $out2) -Force }
            $tok2 = Tokenize $opts2s
            $ffArgs2 = @('-hide_banner', '-loglevel', 'error', '-y', '-f', 'lavfi', '-i', 'testsrc2=size=320x240:r=25:d=0.2', '-frames:v', '2') + $tok2 + @('-an', '-f', 'mp4', $out2)
            $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
            $log2 = & $ffmpegPath @ffArgs2 2>&1 | Out-String; $code2 = $LASTEXITCODE
            $ErrorActionPreference = $prev
            Assert-True 'FFmpeg UHD pass2 generated opts (main10/5.1/yuv420p10le): exit 0' ($code2 -eq 0) ("exit=" + $code2 + " " + (($log2 -split "`n" | Select-Object -Last 3) -join ' | '))
        } finally { Pop-Location }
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