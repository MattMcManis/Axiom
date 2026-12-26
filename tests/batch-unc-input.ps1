# Batch CMD UNC input - regression tests (upstream issue #29)
#
# CMD's `cd /d "\\server\share"` rejects UNC paths ("CMD does not support UNC paths
# as current directories"). Batch CMD scripts used it before running ffmpeg, so a
# UNC batch input folder never processed any file. They now change directory with
# `pushd`, which maps a temporary drive for UNC paths and behaves like cd /d locally.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\batch-unc-input.ps1
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\batch-unc-input.ps1 -Exe <path\to\Axiom.exe>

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
[void][Reflection.Assembly]::LoadFrom($Exe)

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

function Assert-Contains([string]$Name, [string]$Text, [string]$Needle) {
    Assert-True $Name ($Text.IndexOf($Needle, [StringComparison]::Ordinal) -ge 0) "missing: $Needle"
}

function Assert-NotContains([string]$Name, [string]$Text, [string]$Needle) {
    Assert-True $Name ($Text.IndexOf($Needle, [StringComparison]::Ordinal) -lt 0) "unexpected: $Needle"
}

$M = [ViewModel.VM]::MainView
$C = [ViewModel.VM]::ConfigureView
$F = [ViewModel.VM]::FormatView
$V = [ViewModel.VM]::VideoView
$A = [ViewModel.VM]::AudioView
$S = [ViewModel.VM]::SubtitleView

function Reset-GenState {
    [Axiom.MainWindow]::ClearGlobalVariables()
    [Filters.Video]::vFiltersList.Clear()
    [Generate.Subtitle.Subtitle]::subtitleFilePathsList.Clear()
    [Generate.Subtitle.Subtitle]::subtitleFileNamesList.Clear()
}

function Set-BatchVmState([string]$Shell, [bool]$Preserve, [string]$InputDir, [string]$OutputDir) {
    $M.Batch_IsChecked = $true
    $M.BatchExtension_Text = '.mp4'
    [Axiom.MainWindow]::inputExt = '.mp4'
    $M.Input_Text = $InputDir
    $M.Output_Text = $OutputDir
    $M.BatchPreserveFolderStructure_IsChecked = $Preserve
    $M.AutoSortScript_IsChecked = $false
    $C.Shell_SelectedItem = $Shell
    $C.ShellTitle_SelectedItem = 'Disabled'
    $C.ProcessPriority_SelectedItem = 'Default'
    $C.Threads_SelectedItem = 'Optimal'
    $F.Format_MediaType_SelectedItem = 'Video'
    $F.Format_Container_SelectedItem = 'mp4'
    $F.Format_Cut_SelectedItem = 'No'
    $F.Format_CutStart_Hours_Text = '00'
    $F.Format_CutStart_Minutes_Text = '00'
    $F.Format_CutStart_Seconds_Text = '00'
    $F.Format_CutStart_Milliseconds_Text = '000'
    $F.Format_FrameStart_Text = '1'
    $F.Format_CutEnd_Hours_Text = '00'
    $F.Format_CutEnd_Minutes_Text = '00'
    $F.Format_CutEnd_Seconds_Text = '00'
    $F.Format_CutEnd_Milliseconds_Text = '000'
    $F.Format_FrameEnd_Text = '1'
    $V.Video_Codec_SelectedItem = 'x264'
    $V.Video_Quality_SelectedItem = 'High'
    $V.Video_Pass_SelectedItem = 'CRF'
    $V.Video_CRF_Text = '28'
    $V.Video_BitRate_Text = ''
    $V.Video_VBR_IsChecked = $false
    $V.Video_HWAccel_Transcode_SelectedItem = 'Disabled'
    $V.Video_HWAccel_Decode_SelectedItem = 'Disabled'
    $A.Audio_Codec_SelectedItem = 'AAC'
    $A.Audio_Quality_SelectedItem = 'Custom'
    $A.Audio_Stream_SelectedItem = 'all'
    $A.Audio_BitRate_Text = '128k'
    $A.Audio_VBR_IsChecked = $false
    $S.Subtitle_Stream_SelectedItem = 'none'
    $S.Subtitle_Codec_SelectedItem = 'None'
}

function Get-FfmpegScript([string]$Shell, [bool]$Preserve, [string]$InputDir, [string]$OutputDir) {
    Reset-GenState
    Set-BatchVmState $Shell $Preserve $InputDir $OutputDir
    [Generate.FFmpeg+Batch]::Generate_FFmpegArgs()
    return [Generate.FFmpeg]::ffmpegArgs
}

# ------------------------- CMD generated script uses pushd -------------------------
$uncIn = '\\NAS\Movies'
$cmdPlainUnc = Get-FfmpegScript 'CMD' $false $uncIn 'D:\output\'
Assert-Contains 'CMD plain UNC script changes to input with pushd' $cmdPlainUnc 'pushd "\\NAS\Movies" &&'
Assert-NotContains 'CMD plain UNC script no longer uses cd /d' $cmdPlainUnc 'cd /d'
Assert-Contains 'CMD plain UNC script still loops input extension' $cmdPlainUnc 'for %f in (*.mp4)'
Assert-Contains 'CMD plain UNC script still passes UNC input path' $cmdPlainUnc '-i "\\NAS\Movies\%f"'

$cmdPreserveUnc = Get-FfmpegScript 'CMD' $true $uncIn 'D:\output\'
Assert-Contains 'CMD preserve UNC script changes to input with pushd' $cmdPreserveUnc 'pushd "\\NAS\Movies" &&'
Assert-NotContains 'CMD preserve UNC script no longer uses cd /d' $cmdPreserveUnc 'cd /d'
Assert-Contains 'CMD preserve UNC script still uses for /r with UNC root' $cmdPreserveUnc 'for /r "\\NAS\Movies" %f in (*.mp4)'
Assert-Contains 'CMD preserve UNC script strips UNC input root' $cmdPreserveUnc 'set "relDir=!relDir:\\NAS\Movies=.!"'
Assert-Contains 'CMD preserve UNC script still enables delayed expansion' $cmdPreserveUnc 'setlocal EnableDelayedExpansion &&'

$cmdPlainLocal = Get-FfmpegScript 'CMD' $false 'D:\input' 'D:\output\'
Assert-Contains 'CMD plain local script uses pushd' $cmdPlainLocal 'pushd "D:\input" &&'
Assert-NotContains 'CMD plain local script no longer uses cd /d' $cmdPlainLocal 'cd /d'

$cmdPreserveLocal = Get-FfmpegScript 'CMD' $true 'D:\input' 'D:\output\'
Assert-Contains 'CMD preserve local script uses pushd' $cmdPreserveLocal 'pushd "D:\input" &&'
Assert-NotContains 'CMD preserve local script no longer uses cd /d' $cmdPreserveLocal 'cd /d'

$cmdPlainWithSlash = Get-FfmpegScript 'CMD' $false '\\NAS\Movies\' 'D:\output\'
Assert-True 'CMD plain UNC input with trailing slash stays valid' ($cmdPlainWithSlash.IndexOf('pushd "\\NAS\Movies', [StringComparison]::Ordinal) -ge 0) $cmdPlainWithSlash.Substring(0, [Math]::Min(160, $cmdPlainWithSlash.Length))

$psUnc = Get-FfmpegScript 'PowerShell' $true $uncIn 'D:\output\'
Assert-Contains 'PowerShell preserve still reads UNC input with Get-ChildItem' $psUnc 'Get-ChildItem "\\NAS\Movies" -Filter *.mp4 -Recurse;'
Assert-NotContains 'PowerShell script does not use CMD cd /d' $psUnc 'cd /d'

# ------------------------- End-to-end local execution (fake ffmpeg) -------------------------
$baseDir = Join-Path $env:TEMP ('axiom-batch-unc-' + [guid]::NewGuid().ToString('N'))
$inputDir = Join-Path $baseDir 'input'
$outputDir = Join-Path $baseDir 'output'
$fakeBin = Join-Path $baseDir 'bin'
$logFile = Join-Path $baseDir 'ffmpeg.log'
New-Item -ItemType Directory $inputDir, (Join-Path $inputDir 'nested'), $outputDir, $fakeBin -Force | Out-Null
Set-Content -LiteralPath (Join-Path $inputDir 'root.mp4') -Value 'x'
Set-Content -LiteralPath (Join-Path $inputDir 'nested\child.mp4') -Value 'x'
[IO.File]::WriteAllText((Join-Path $fakeBin 'ffmpeg.cmd'),
    "@echo off`r`n>>`"%AXIOM_FAKE_LOG%`" echo %*`r`n",
    [Text.Encoding]::ASCII)

$oldPath = $env:PATH
$oldLog = $env:AXIOM_FAKE_LOG
try {
    $env:PATH = $fakeBin + ';' + $env:PATH
    $env:AXIOM_FAKE_LOG = $logFile

    function Run-CmdScript([string]$Script, [bool]$Delayed) {
        if (Test-Path -LiteralPath $logFile) { Remove-Item -LiteralPath $logFile -Force }
        $oldEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        try {
            if ($Delayed) {
                $out = & cmd.exe /v:on /c $Script 2>&1
            } else {
                $out = & cmd.exe /c $Script 2>&1
            }
        }
        finally {
            $ErrorActionPreference = $oldEap
        }
        return @{ Code = $LASTEXITCODE; Output = ($out -join "`n"); Calls = @(Get-Content -LiteralPath $logFile -ErrorAction SilentlyContinue) }
    }

    # Local plain
    $scriptPlain = Get-FfmpegScript 'CMD' $false $inputDir ($outputDir + '\')
    $r = Run-CmdScript $scriptPlain $false
    Assert-True 'CMD plain local pushd script exits 0' ($r.Code -eq 0) ("exit=$($r.Code) " + $r.Output.Substring(0, [Math]::Min(200, $r.Output.Length)))
    Assert-True 'CMD plain local script calls ffmpeg once for root file' ($r.Calls.Count -eq 1) "calls=$($r.Calls.Count)"
    Assert-Contains 'CMD plain local script logs root input' (($r.Calls -join "`n")) 'root.mp4'

    # Local preserve
    $scriptPreserve = Get-FfmpegScript 'CMD' $true $inputDir ($outputDir + '\')
    $r = Run-CmdScript $scriptPreserve $true
    Assert-True 'CMD preserve local pushd script exits 0' ($r.Code -eq 0) ("exit=$($r.Code) " + $r.Output.Substring(0, [Math]::Min(200, $r.Output.Length)))
    Assert-True 'CMD preserve local script calls ffmpeg for both files' ($r.Calls.Count -eq 2) "calls=$($r.Calls.Count)"
    $logPreserve = ($r.Calls -join "`n").Replace('\.\', '\')
    Assert-Contains 'CMD preserve local script mirrors nested output' $logPreserve ($outputDir + '\nested\child.mp4')

    # ------------------------- Real UNC execution via localhost admin share -------------------------
    $uncRoot = $null
    if ($baseDir -match '^([A-Za-z]):\\(.*)$') {
        $candidate = '\\localhost\' + $Matches[1] + '$\' + $Matches[2]
        if (Test-Path -LiteralPath $candidate) { $uncRoot = $candidate }
    }
    if ($null -eq $uncRoot) {
        Write-Host 'SKIP  real UNC execution (localhost admin share not accessible)'
    }
    else {
        $uncInput = Join-Path $uncRoot 'input'
        $uncOutPlain = Join-Path $baseDir 'output-unc-plain'
        $uncOutPreserve = Join-Path $baseDir 'output-unc-preserve'
        New-Item -ItemType Directory $uncOutPlain, $uncOutPreserve -Force | Out-Null

        # Plain UNC: previously failed at cd /d before ffmpeg ran
        $uncPlainScript = Get-FfmpegScript 'CMD' $false $uncInput ($uncOutPlain + '\')
        $r = Run-CmdScript $uncPlainScript $false
        Assert-True 'CMD plain UNC script exits 0' ($r.Code -eq 0) ("exit=$($r.Code) " + $r.Output.Substring(0, [Math]::Min(300, $r.Output.Length)))
        Assert-NotContains 'CMD plain UNC output has no UNC cd error' $r.Output 'CMD does not support UNC paths'
        Assert-True 'CMD plain UNC script calls ffmpeg for root file' ($r.Calls.Count -eq 1) "calls=$($r.Calls.Count)"
        Assert-Contains 'CMD plain UNC script logs root input' (($r.Calls -join "`n")) 'root.mp4'

        # Preserve UNC: verifies pushd + for /r + relative folder work on a UNC root
        $uncPreserveScript = Get-FfmpegScript 'CMD' $true $uncInput ($uncOutPreserve + '\')
        $r = Run-CmdScript $uncPreserveScript $true
        Assert-True 'CMD preserve UNC script exits 0' ($r.Code -eq 0) ("exit=$($r.Code) " + $r.Output.Substring(0, [Math]::Min(300, $r.Output.Length)))
        Assert-NotContains 'CMD preserve UNC output has no UNC cd error' $r.Output 'CMD does not support UNC paths'
        Assert-True 'CMD preserve UNC script calls ffmpeg for both files' ($r.Calls.Count -eq 2) "calls=$($r.Calls.Count)"
        $logUnc = ($r.Calls -join "`n").Replace('\.\', '\')
        Assert-Contains 'CMD preserve UNC script mirrors nested output' $logUnc ($uncOutPreserve + '\nested\child.mp4')
    }
}
finally {
    $env:PATH = $oldPath
    $env:AXIOM_FAKE_LOG = $oldLog
    Remove-Item -LiteralPath $baseDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ''
Write-Host ("{0} checks, {1} failed" -f $script:total, $script:failures)
if ($script:failures -gt 0) { exit 1 }
exit 0