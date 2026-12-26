# Batch "Preserve Folder Structure" - regression tests (upstream issue #102)
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\batch-preserve-folders.ps1
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\batch-preserve-folders.ps1 -Exe <path\to\Axiom.exe>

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

function Set-BatchVmState([string]$Shell, [bool]$Preserve, [string]$InputDir, [string]$OutputDir) {
    $M.Batch_IsChecked = $true
    $M.BatchExtension_Text = '.mp4'
    [Axiom.MainWindow]::inputExt = '.mp4'
    $M.Input_Text = $InputDir
    $M.Output_Text = $OutputDir
    $M.BatchPreserveFolderStructure_IsChecked = $Preserve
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
    $V.Video_Quality_SelectedItem = 'Custom'
    $V.Video_Pass_SelectedItem = '1 Pass'
    $V.Video_BitRate_Text = '3000'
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
    Set-BatchVmState $Shell $Preserve $InputDir $OutputDir
    [Generate.FFmpeg+Batch]::Generate_FFmpegArgs()
    return [Generate.FFmpeg]::ffmpegArgs
}

# ------------------------- Output folder resolution -------------------------
Assert-True "GetDirectoryName still resolves file parent" ([Axiom.OutputNameTokens]::GetDirectoryName('D:\out\sub') -eq 'D:\out') ([Axiom.OutputNameTokens]::GetDirectoryName('D:\out\sub'))
Assert-True "GetDirectoryName drive root is empty" ([Axiom.OutputNameTokens]::GetDirectoryName('C:\') -eq '') ([Axiom.OutputNameTokens]::GetDirectoryName('C:\'))
Assert-True "GetDirectoryName with tokens unchanged" ([Axiom.OutputNameTokens]::GetDirectoryName('D:\out\clip <size>.mp4') -eq 'D:\out') ''

$M.Input_Text = 'D:\input'
$M.Output_Text = 'D:\output\'
Assert-True "BatchOutputRoot resolves folder (not parent)" ([Axiom.MainWindow]::BatchOutputRoot() -eq 'D:\output') ([Axiom.MainWindow]::BatchOutputRoot())
$M.Output_Text = ''
Assert-True "BatchOutputRoot falls back to input folder" ([Axiom.MainWindow]::BatchOutputRoot() -eq 'D:\input') ([Axiom.MainWindow]::BatchOutputRoot())

# ------------------------- CMD batch script -------------------------
$cmdPreserve = Get-FfmpegScript 'CMD' $true 'D:\input' 'D:\output\'
Assert-Contains 'CMD preserve enables delayed expansion' $cmdPreserve 'setlocal EnableDelayedExpansion &&'
Assert-Contains 'CMD preserve recurses with for /r' $cmdPreserve 'for /r "D:\input" %f in (*.mp4)'
Assert-Contains 'CMD preserve captures folder of current file' $cmdPreserve 'set "relDir=%~dpf"'
Assert-Contains 'CMD preserve strips input root to relative folder' $cmdPreserve 'set "relDir=!relDir:D:\input=.!"'
Assert-Contains 'CMD preserve creates mirrored folder under output' $cmdPreserve 'md "D:\output\!relDir!" 2>nul'
Assert-Contains 'CMD preserve uses full recursive input path' $cmdPreserve '-i "%f"'
Assert-Contains 'CMD preserve writes into mirrored output folder' $cmdPreserve '"D:\output\!relDir!%~nf.mp4"'
Assert-NotContains 'CMD preserve no longer prefixes inputDir to %f' $cmdPreserve '-i "D:\input\%f"'

$cmdPlain = Get-FfmpegScript 'CMD' $false 'D:\input' 'D:\output\'
Assert-Contains 'CMD default stays non-recursive' $cmdPlain 'for %f in (*.mp4)'
Assert-NotContains 'CMD default does not use for /r' $cmdPlain 'for /r "D:\input"'
Assert-NotContains 'CMD default does not use delayed variables' $cmdPlain '!relDir!'
Assert-Contains 'CMD default input path unchanged' $cmdPlain '-i "D:\input\%f"'
Assert-Contains 'CMD default output path unchanged' $cmdPlain '"D:\output\%~nf.mp4"'

# ------------------------- PowerShell batch script -------------------------
$psPreserve = Get-FfmpegScript 'PowerShell' $true 'D:\input' 'D:\output\'
Assert-Contains 'PS preserve recurses with Get-ChildItem -Recurse' $psPreserve 'Get-ChildItem "D:\input" -Filter *.mp4 -Recurse;'
Assert-Contains 'PS preserve resolves canonical input root' $psPreserve '$rootDir = (Get-Item "D:\input").FullName.TrimEnd(''\'');'
Assert-Contains 'PS preserve computes relative folder from resolved root' $psPreserve '$relativeDir = $f.DirectoryName.Substring($rootDir.Length).TrimStart(''\'');'
Assert-Contains 'PS preserve builds mirrored output folder' $psPreserve '$outputSubDir = if ($relativeDir) { Join-Path "D:\output" $relativeDir } else { "D:\output" };'
Assert-Contains 'PS preserve checks for mirrored folder' $psPreserve 'if (!(Test-Path -LiteralPath $outputSubDir))'
Assert-Contains 'PS preserve creates mirrored folder' $psPreserve 'New-Item -ItemType Directory -Path $outputSubDir -Force | Out-Null'
Assert-Contains 'PS preserve uses full recursive input path' $psPreserve '-i "$fullName"'
Assert-Contains 'PS preserve writes into mirrored output folder' $psPreserve '"$outputSubDir\$outputName.mp4"'

$psPlain = Get-FfmpegScript 'PowerShell' $false 'D:\input' 'D:\output\'
Assert-Contains 'PS default stays non-recursive' $psPlain 'Get-ChildItem "D:\input" -Filter *.mp4;'
Assert-NotContains 'PS default does not recurse' $psPlain ' -Recurse;'
Assert-NotContains 'PS default does not compute relative folder' $psPlain '$relativeDir'
Assert-Contains 'PS default input path unchanged' $psPlain '-i "D:\input\$inputName"'
Assert-Contains 'PS default output path unchanged' $psPlain '"D:\output\$outputName.mp4"'

# ------------------------- UI / Settings wiring -------------------------
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$xaml = [IO.File]::ReadAllText((Join-Path $repoRoot 'source\Axiom\Axiom\MainWindow.xaml'))
Assert-Contains 'XAML has Preserve Folders checkbox' $xaml 'x:Name="cbxBatchPreserveFolders"'
Assert-Contains 'XAML binds Preserve Folders checkbox' $xaml 'BatchPreserveFolderStructure_IsChecked'
Assert-Contains 'XAML checkbox has localized label' $xaml 'Content="Preserve Folders"'
$zhCn = [IO.File]::ReadAllText((Join-Path $repoRoot 'source\Axiom\Axiom\Localization\ZhCn.cs'))
Assert-Contains 'ZhCn translates Preserve Folders' $zhCn '"Preserve Folders"'
$mainCs = [IO.File]::ReadAllText((Join-Path $repoRoot 'source\Axiom\Axiom\MainWindow.xaml.cs'))
Assert-Contains 'Config read includes BatchPreserveFolderStructure' $mainCs 'BatchPreserveFolderStructure_IsChecked'
$encodeCs = [IO.File]::ReadAllText((Join-Path $repoRoot 'source\Axiom\Axiom\Generators\Encode.cs'))
Assert-Contains 'CMD launch enables delayed expansion for preserve mode' $encodeCs '"/v:on "'
Assert-True 'Default checkbox state is off' (-not ([ViewModel.Main]::new()).BatchPreserveFolderStructure_IsChecked) ''

# ------------------------- End-to-end script execution (fake ffmpeg) -------------------------
$baseDir = Join-Path $env:TEMP ('axiom-batch-preserve-' + [guid]::NewGuid().ToString('N'))
$inputDir = Join-Path $baseDir 'input'
$outputDir = Join-Path $baseDir 'output'
$fakeBin = Join-Path $baseDir 'bin'
$logFile = Join-Path $baseDir 'ffmpeg.log'
New-Item -ItemType Directory $inputDir, (Join-Path $inputDir 'a\b'), $fakeBin -Force | Out-Null
Set-Content -LiteralPath (Join-Path $inputDir 'root.mp4') -Value 'x'
Set-Content -LiteralPath (Join-Path $inputDir 'a\one.mp4') -Value 'x'
Set-Content -LiteralPath (Join-Path $inputDir 'a\b\two.mp4') -Value 'x'
[IO.File]::WriteAllText((Join-Path $fakeBin 'ffmpeg.cmd'),
    "@echo off`r`n>>`"%AXIOM_FAKE_LOG%`" echo %*`r`n",
    [Text.Encoding]::ASCII)

$oldPath = $env:PATH
$oldLog = $env:AXIOM_FAKE_LOG
try {
    $env:PATH = $fakeBin + ';' + $env:PATH
    $env:AXIOM_FAKE_LOG = $logFile

    # CMD end-to-end (Encode.cs launches cmd with /v:on in this mode)
    if (Test-Path -LiteralPath $logFile) { Remove-Item -LiteralPath $logFile -Force }
    $cmdScript = Get-FfmpegScript 'CMD' $true $inputDir ($outputDir + '\')
    $null = & cmd.exe /v:on /c $cmdScript 2>&1
    Assert-True 'CMD preserve script exits 0' ($LASTEXITCODE -eq 0) "exit=$LASTEXITCODE"
    $cmdCalls = @(Get-Content -LiteralPath $logFile -ErrorAction SilentlyContinue)
    Assert-True 'CMD preserve invokes ffmpeg for every nested file' ($cmdCalls.Count -eq 3) "calls=$($cmdCalls.Count)"
    $cmdLog = $cmdCalls -join "`n"
    $cmdNorm = $cmdLog.Replace('\.\', '\')
    Assert-Contains 'CMD root file input' $cmdNorm 'root.mp4'
    Assert-Contains 'CMD root file output at output root' $cmdNorm ('"' + $outputDir + '\root.mp4"')
    Assert-Contains 'CMD nested file input' $cmdNorm 'a\one.mp4'
    Assert-Contains 'CMD nested file output mirrors folder' $cmdNorm ('"' + $outputDir + '\a\one.mp4"')
    Assert-Contains 'CMD deep file output mirrors folder' $cmdNorm ('"' + $outputDir + '\a\b\two.mp4"')
    Assert-True 'CMD mirrored output subfolders exist' ((Test-Path -LiteralPath (Join-Path $outputDir 'a\b')) -and -not (Test-Path -LiteralPath (Join-Path $outputDir '!relDir!'))) ''

    # PowerShell end-to-end
    if (Test-Path -LiteralPath $logFile) { Remove-Item -LiteralPath $logFile -Force }
    $psScript = Get-FfmpegScript 'PowerShell' $true $inputDir ($outputDir + '\')
    $psOk = $true; $psError = ''
    try { $null = & ([scriptblock]::Create($psScript)) 2>&1 } catch { $psOk = $false; $psError = $_.Exception.Message }
    Assert-True 'PowerShell preserve script runs cleanly' $psOk $psError
    $psCalls = @(Get-Content -LiteralPath $logFile -ErrorAction SilentlyContinue)
    Assert-True 'PowerShell preserve invokes ffmpeg for every nested file' ($psCalls.Count -eq 3) "calls=$($psCalls.Count)"
    $psLog = $psCalls -join "`n"
    Assert-Contains 'PowerShell root file input' $psLog 'root.mp4'
    Assert-Contains 'PowerShell root file output at output root' $psLog ($outputDir + '\root.mp4')
    Assert-NotContains 'PowerShell does not keep the input folder name under output' $psLog ('\output\input\')
    Assert-Contains 'PowerShell nested file output mirrors folder' $psLog ($outputDir + '\a\one.mp4')
    Assert-Contains 'PowerShell deep file output mirrors folder' $psLog ($outputDir + '\a\b\two.mp4')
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