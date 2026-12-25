# Batch subtitle matching - regression tests (upstream issue #67)
#
# In Batch mode with Subtitle Codec=Burn and Batch Match enabled, each video is
# paired with <video>[.<suffix>].ass/.srt/.ssa/.sub/.vtt in an optional subtitle
# folder. Videos without a matching subtitle get a harmless `null` filter.
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\batch-subtitle-match.ps1
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\batch-subtitle-match.ps1 -Exe <path\to\Axiom.exe>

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

function Set-VmState([string]$Shell, [bool]$Preserve, [string]$InputDir, [string]$OutputDir,
                     [bool]$Batch, [bool]$BatchMatch, [string]$Suffix, [string]$Folder, [string]$Codec) {
    $M.Batch_IsChecked = $Batch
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
    $S.Subtitle_Stream_SelectedItem = 'external'
    $S.Subtitle_Codec_SelectedItem = $Codec
    $S.Subtitle_BatchMatch_IsChecked = $BatchMatch
    $S.Subtitle_BatchSuffix_Text = $Suffix
    $S.Subtitle_BatchFolder_Text = $Folder
}

function Get-BatchScript([string]$Shell, [bool]$Preserve, [string]$InputDir, [string]$OutputDir,
                         [string]$Suffix, [string]$Folder, [bool]$BatchMatch = $true, [string]$Codec = 'Burn') {
    Reset-GenState
    Set-VmState $Shell $Preserve $InputDir $OutputDir $true $BatchMatch $Suffix $Folder $Codec
    [Generate.FFmpeg+Batch]::Generate_FFmpegArgs()
    return [Generate.FFmpeg]::ffmpegArgs
}

function Get-SingleScript([string]$Suffix, [string]$Folder, [bool]$BatchMatch = $true, [string]$Codec = 'Burn') {
    Reset-GenState
    Set-VmState 'CMD' $false 'D:\input\video01.mp4' 'D:\output\video01.mp4' $false $BatchMatch $Suffix $Folder $Codec
    return [Generate.FFmpeg]::Generate_SingleArgs()
}

# ------------------------- CMD script generation -------------------------
$cmdPlain = Get-BatchScript 'CMD' $false 'D:\input' 'D:\output\' '.eng' 'subs'
Assert-Contains 'CMD batch match enables delayed expansion' $cmdPlain 'setlocal EnableDelayedExpansion &&'
Assert-Contains 'CMD batch match resolves relative subtitle folder' $cmdPlain 'set "batchSubtitleDir=D:\input\subs\"'
Assert-Contains 'CMD batch match resets filter to null per file' $cmdPlain 'set "batchSubtitleFilter=null"'
Assert-Contains 'CMD batch match normalizes suffix with leading dot' $cmdPlain '%~nf.eng.ass'
Assert-True 'CMD batch match searches common subtitle extensions in priority order' ($cmdPlain -match '%~nf\.eng\.ass".*%~nf\.eng\.srt".*%~nf\.eng\.ssa".*%~nf\.eng\.sub".*%~nf\.eng\.vtt"') ''
Assert-NotContains 'CMD batch match avoids nested for loop' $cmdPlain 'for %e in'
Assert-Contains 'CMD batch match escapes backslashes and colon in filter path' $cmdPlain 'batchSubtitleFile:\=/!'
Assert-Contains 'CMD batch match outputs subtitles filter variable' $cmdPlain '-vf "scale=trunc(iw/2)*2:trunc(ih/2)*2, !batchSubtitleFilter!"'
Assert-Contains 'CMD batch match script still outputs per-file video' $cmdPlain '"D:\output\%~nf.mp4"'

$cmdSuffixNoDot = Get-BatchScript 'CMD' $false 'D:\input' 'D:\output\' 'eng' ''
Assert-Contains 'CMD batch match accepts suffix without leading dot' $cmdSuffixNoDot '%~nf.eng.ass'
Assert-Contains 'CMD batch match empty folder uses video folder' $cmdSuffixNoDot 'set "batchSubtitleDir=%~dpf"'
Assert-NotContains 'CMD batch match empty folder does not prefix input root' $cmdSuffixNoDot 'batchSubtitleDir=D:\input'

$cmdNoSuffix = Get-BatchScript 'CMD' $false 'D:\input' 'D:\output\' '' ''
Assert-Contains 'CMD batch match empty suffix uses exact basename' $cmdNoSuffix '%~nf.ass'
Assert-NotContains 'CMD batch match empty suffix adds no extra dot' $cmdNoSuffix '%~nf..ass'

$cmdAbsFolder = Get-BatchScript 'CMD' $false 'D:\input' 'D:\output\' '' 'D:\subs'
Assert-Contains 'CMD batch match absolute folder is kept' $cmdAbsFolder 'set "batchSubtitleDir=D:\subs\"'

$cmdPreserve = Get-BatchScript 'CMD' $true 'D:\input' 'D:\output\' '.eng' 'subs'
Assert-Contains 'CMD preserve + batch match keeps recursive loop' $cmdPreserve 'for /r "D:\input" %f in (*.mp4)'
Assert-Contains 'CMD preserve + batch match still mirrors folders' $cmdPreserve 'set "relDir=%~dpf"'
Assert-Contains 'CMD preserve + batch match uses variable filter' $cmdPreserve '!batchSubtitleFilter!'

$cmdOff = Get-BatchScript 'CMD' $false 'D:\input' 'D:\output\' '.eng' 'subs' $false
Assert-NotContains 'CMD batch match off: no subtitle setup' $cmdOff 'batchSubtitleFilter'
Assert-NotContains 'CMD batch match off: no forced delayed expansion' $cmdOff 'setlocal EnableDelayedExpansion'

$cmdNotBurn = Get-BatchScript 'CMD' $false 'D:\input' 'D:\output\' '.eng' 'subs' $true 'Mux'
Assert-NotContains 'CMD batch match requires Burn codec: no setup' $cmdNotBurn 'batchSubtitleFilter'

# ------------------------- PowerShell script generation -------------------------
$psPlain = Get-BatchScript 'PowerShell' $false 'D:\input' 'D:\output\' '.eng' 'subs'
Assert-Contains 'PS batch match initializes filter to null' $psPlain '$batchSubtitleFilter = ''null'';'
Assert-Contains 'PS batch match resolves relative folder' $psPlain '$batchSubtitleDir = ''D:\input\subs\'';'
Assert-Contains 'PS batch match normalizes suffix' $psPlain '$batchSubtitleBase = $f.BaseName + ''.eng'';'
Assert-Contains 'PS batch match searches common subtitle extensions' $psPlain "foreach (`$batchSubtitleExt in @('.ass','.srt','.ssa','.sub','.vtt'))"
Assert-Contains 'PS batch match escapes subtitle path' $psPlain ".Replace(':','\:')"
Assert-Contains 'PS batch match outputs subtitle filter variable' $psPlain '-vf "scale=trunc(iw/2)*2:trunc(ih/2)*2, $batchSubtitleFilter"'

$psNoFolder = Get-BatchScript 'PowerShell' $false 'D:\input' 'D:\output\' 'eng' ''
Assert-Contains 'PS batch match empty folder uses video folder' $psNoFolder '$batchSubtitleDir = $f.DirectoryName;'
Assert-Contains 'PS batch match suffix without dot normalizes' $psNoFolder '$batchSubtitleBase = $f.BaseName + ''.eng'';'
Assert-Contains 'PS batch match empty suffix uses exact basename' (Get-BatchScript 'PowerShell' $false 'D:\input' 'D:\output\' '' '') '$batchSubtitleBase = $f.BaseName + '''';'

$psAbsFolder = Get-BatchScript 'PowerShell' $false 'D:\input' 'D:\output\' '' 'D:\subs'
Assert-Contains 'PS batch match absolute folder is kept' $psAbsFolder '$batchSubtitleDir = ''D:\subs\'';'

$psPreserve = Get-BatchScript 'PowerShell' $true 'D:\input' 'D:\output\' '.eng' 'subs'
Assert-Contains 'PS preserve + batch match keeps recursive files' $psPreserve 'Get-ChildItem "D:\input" -Filter *.mp4 -Recurse;'
Assert-Contains 'PS preserve + batch match uses variable filter' $psPreserve '$batchSubtitleFilter'

$psOff = Get-BatchScript 'PowerShell' $false 'D:\input' 'D:\output\' '.eng' 'subs' $false
Assert-NotContains 'PS batch match off: no subtitle setup' $psOff 'batchSubtitleFilter'
Assert-NotContains 'PS batch match off: no subtitle variable' $psOff '$batchSubtitleFilter'

# ------------------------- Single-file mode stays unchanged -------------------------
$single = Get-SingleScript '.eng' 'subs' $true 'Burn'
Assert-NotContains 'Single file ignores Batch Match setup' $single 'batchSubtitleFilter'
Assert-NotContains 'Single file with no external subtitle adds no subtitles filter' $single 'subtitles='

# ------------------------- UI / Settings / Profile wiring -------------------------
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$xaml = [IO.File]::ReadAllText((Join-Path $repoRoot 'source\Axiom\Axiom\MainWindow.xaml'))
Assert-Contains 'XAML has Batch Match checkbox' $xaml 'x:Name="cbxSubtitle_BatchMatch"'
Assert-Contains 'XAML binds Batch Match checkbox' $xaml 'Subtitle_BatchMatch_IsChecked'
Assert-Contains 'XAML has Batch Suffix textbox' $xaml 'x:Name="tbxSubtitle_BatchSuffix"'
Assert-Contains 'XAML has Batch Folder textbox' $xaml 'x:Name="tbxSubtitle_BatchFolder"'
$zhCn = [IO.File]::ReadAllText((Join-Path $repoRoot 'source\Axiom\Axiom\Localization\ZhCn.cs'))
Assert-Contains 'ZhCn translates Batch Match' $zhCn '"Batch Match"'
Assert-Contains 'ZhCn translates Suffix' $zhCn '"Suffix"'
Assert-Contains 'ZhCn translates Folder' $zhCn '"Folder"'
$profiles = [IO.File]::ReadAllText((Join-Path $repoRoot 'source\Axiom\Axiom\Presets\Profiles.cs'))
Assert-Contains 'Profiles reads BatchMatch_IsChecked' $profiles '"BatchMatch_IsChecked"'
Assert-Contains 'Profiles writes BatchSuffix_Text' $profiles '"BatchSuffix_Text"'
Assert-Contains 'Profiles writes BatchFolder_Text' $profiles '"BatchFolder_Text"'
$encodeCs = [IO.File]::ReadAllText((Join-Path $repoRoot 'source\Axiom\Axiom\Generators\Encode.cs'))
Assert-Contains 'CMD launch enables delayed expansion for batch subtitles' $encodeCs 'batchSubtitleMatch'
$defaults = New-Object ViewModel.Subtitle
Assert-True 'Batch Match defaults off' ($defaults.Subtitle_BatchMatch_IsChecked -eq $false) ''
Assert-True 'Batch Suffix defaults empty' ([string]::IsNullOrEmpty($defaults.Subtitle_BatchSuffix_Text)) ''
Assert-True 'Batch Folder defaults empty' ([string]::IsNullOrEmpty($defaults.Subtitle_BatchFolder_Text)) ''

# ------------------------- End-to-end script execution (fake ffmpeg) -------------------------
$baseDir = Join-Path $env:TEMP ('axiom-batch-subs-' + [guid]::NewGuid().ToString('N'))
$inputDir = Join-Path $baseDir 'input'
$outputDir = Join-Path $baseDir 'output'
$fakeBin = Join-Path $baseDir 'bin'
$logFile = Join-Path $baseDir 'ffmpeg.log'
New-Item -ItemType Directory $inputDir, (Join-Path $inputDir 'subs'), (Join-Path $inputDir 'nested'), $outputDir, $fakeBin -Force | Out-Null

Set-Content -LiteralPath (Join-Path $inputDir 'video01.mp4') -Value 'x'
Set-Content -LiteralPath (Join-Path $inputDir 'video02.mp4') -Value 'x'
Set-Content -LiteralPath (Join-Path $inputDir 'video03.mp4') -Value 'x'
Set-Content -LiteralPath (Join-Path $inputDir 'nested\video04.mp4') -Value 'x'
Set-Content -LiteralPath (Join-Path $inputDir 'subs\video01.eng.ass') -Value 'ass'
Set-Content -LiteralPath (Join-Path $inputDir 'subs\video01.eng.srt') -Value 'srt'
Set-Content -LiteralPath (Join-Path $inputDir 'subs\video01.jpn.ass') -Value 'jpn'
Set-Content -LiteralPath (Join-Path $inputDir 'subs\video02.jpn.ass') -Value 'jpn'
Set-Content -LiteralPath (Join-Path $inputDir 'subs\video04.eng.ass') -Value 'ass'
Set-Content -LiteralPath (Join-Path $inputDir 'video05.mp4') -Value 'x'
Set-Content -LiteralPath (Join-Path $inputDir 'video05.ass') -Value 'ass'
Set-Content -LiteralPath (Join-Path $inputDir 'video06.mp4') -Value 'x'
Set-Content -LiteralPath (Join-Path $inputDir 'video06.eng.ass') -Value 'eng'
[IO.File]::WriteAllText((Join-Path $fakeBin 'ffmpeg.cmd'),
    "@echo off`r`n>>`"%AXIOM_FAKE_LOG%`" echo %*`r`n",
    [Text.Encoding]::ASCII)

$oldPath = $env:PATH
$oldLog = $env:AXIOM_FAKE_LOG
try {
    $env:PATH = $fakeBin + ';' + $env:PATH
    $env:AXIOM_FAKE_LOG = $logFile

    function Invoke-CmdScript([string]$Script) {
        if (Test-Path -LiteralPath $logFile) { Remove-Item -LiteralPath $logFile -Force }
        $out = & cmd.exe /v:on /c $Script 2>&1
        $code = $LASTEXITCODE
        return @{ Code = $code; Output = ($out -join "`n"); Calls = @(Get-Content -LiteralPath $logFile -ErrorAction SilentlyContinue) }
    }

    function Invoke-PsScript([string]$Script) {
        if (Test-Path -LiteralPath $logFile) { Remove-Item -LiteralPath $logFile -Force }
        $ok = $true; $err = ''
        try { $null = & ([scriptblock]::Create($Script)) 2>&1 } catch { $ok = $false; $err = $_.Exception.Message }
        return @{ Ok = $ok; Error = $err; Calls = @(Get-Content -LiteralPath $logFile -ErrorAction SilentlyContinue) }
    }

    # CMD, suffix .eng, folder subs
    $cmdScript = Get-BatchScript 'CMD' $false $inputDir ($outputDir + '\') '.eng' 'subs'
    $r = Invoke-CmdScript $cmdScript
    Assert-True 'CMD batch match exits 0' ($r.Code -eq 0) ("exit=$($r.Code) " + $r.Output.Substring(0, [Math]::Min(300, $r.Output.Length)))
    Assert-True 'CMD batch match invokes ffmpeg for every video' ($r.Calls.Count -eq 5) "calls=$($r.Calls.Count)"
    $log01 = ($r.Calls | Where-Object { $_ -match 'video01\.mp4' } | Select-Object -First 1)
    $log02 = ($r.Calls | Where-Object { $_ -match 'video02\.mp4' } | Select-Object -First 1)
    $log03 = ($r.Calls | Where-Object { $_ -match 'video03\.mp4' } | Select-Object -First 1)
    Assert-True 'CMD batch match finds video01 subtitle' ($log01 -match "subtitles='[^']*subs/video01\.eng\.ass'") "log=$log01"
    Assert-NotContains 'CMD batch match prefers .ass over .srt' $log01 'video01.eng.srt'
    Assert-NotContains 'CMD batch match does not pick jpn suffix' $log01 'video01.jpn.ass'
    Assert-NotContains 'CMD batch match leaves video02 without a subtitle' $log02 'subtitles='
    Assert-True 'CMD batch match uses null filter for video02' ($log02.IndexOf('null', [StringComparison]::OrdinalIgnoreCase) -ge 0) "log=$log02"
    Assert-NotContains 'CMD batch match leaves video03 without a subtitle' $log03 'subtitles='
    Assert-True 'CMD batch match uses null filter for video03' ($log03.IndexOf('null', [StringComparison]::OrdinalIgnoreCase) -ge 0) "log=$log03"

    # CMD, suffix jpn, folder subs: video01 and video02 match, video03 does not
    $cmdJpn = Get-BatchScript 'CMD' $false $inputDir ($outputDir + '\') 'jpn' 'subs'
    $r = Invoke-CmdScript $cmdJpn
    Assert-True 'CMD jpn suffix exits 0' ($r.Code -eq 0) "exit=$($r.Code)"
    $log01 = ($r.Calls | Where-Object { $_ -match 'video01\.mp4' } | Select-Object -First 1)
    $log02 = ($r.Calls | Where-Object { $_ -match 'video02\.mp4' } | Select-Object -First 1)
    $log03 = ($r.Calls | Where-Object { $_ -match 'video03\.mp4' } | Select-Object -First 1)
    Assert-True 'CMD jpn suffix matches video01.jpn.ass' ($log01 -match "subtitles='[^']*video01\.jpn\.ass'") "log=$log01"
    Assert-True 'CMD jpn suffix matches video02.jpn.ass' ($log02 -match "subtitles='[^']*video02\.jpn\.ass'") "log=$log02"
    Assert-NotContains 'CMD jpn suffix leaves video03 without a subtitle' $log03 'subtitles='

    # CMD preserve folders + relative subs folder
    $cmdPreserveScript = Get-BatchScript 'CMD' $true $inputDir ($outputDir + '\') '.eng' 'subs'
    $r = Invoke-CmdScript $cmdPreserveScript
    Assert-True 'CMD preserve + batch match exits 0' ($r.Code -eq 0) "exit=$($r.Code)"
    $log04 = ($r.Calls | Where-Object { $_ -match 'video04\.mp4' } | Select-Object -First 1)
    Assert-True 'CMD preserve + batch match matches nested video04' ($log04 -match "subtitles='[^']*subs/video04\.eng\.ass'") "log=$log04"
    Assert-Contains 'CMD preserve + batch match mirrors output folder' $log04 ('\' + 'nested\video04.mp4"')

    # CMD empty folder + empty suffix: only exact video06? create exact video05.ass yes; video06 has .eng.ass only
    $cmdExact = Get-BatchScript 'CMD' $false $inputDir ($outputDir + '\') '' ''
    $r = Invoke-CmdScript $cmdExact
    Assert-True 'CMD empty suffix/folder exits 0' ($r.Code -eq 0) "exit=$($r.Code)"
    $log05 = ($r.Calls | Where-Object { $_ -match 'video05\.mp4' } | Select-Object -First 1)
    $log06 = ($r.Calls | Where-Object { $_ -match 'video06\.mp4' } | Select-Object -First 1)
    Assert-True 'CMD empty suffix/folder matches video05.ass next to video' ($log05 -match "subtitles='[^']*video05\.ass'") "log=$log05"
    Assert-NotContains 'CMD empty suffix does not match video06.eng.ass' $log06 'subtitles='
    Assert-True 'CMD empty suffix uses null filter for video06' ($log06.IndexOf('null', [StringComparison]::OrdinalIgnoreCase) -ge 0) "log=$log06"

    # PowerShell, suffix .eng, folder subs
    $psScript = Get-BatchScript 'PowerShell' $false $inputDir ($outputDir + '\') '.eng' 'subs'
    $r = Invoke-PsScript $psScript
    Assert-True 'PS batch match runs cleanly' $r.Ok $r.Error
    Assert-True 'PS batch match invokes ffmpeg for every video' ($r.Calls.Count -eq 5) "calls=$($r.Calls.Count)"
    $psLog01 = ($r.Calls | Where-Object { $_ -match 'video01\.mp4' } | Select-Object -First 1)
    $psLog02 = ($r.Calls | Where-Object { $_ -match 'video02\.mp4' } | Select-Object -First 1)
    Assert-True 'PS batch match finds video01 subtitle' ($psLog01 -match "subtitles='[^']*subs/video01\.eng\.ass'") "log=$psLog01"
    Assert-True 'PS batch match escapes drive colon in subtitle path' ($psLog01 -match "subtitles='[A-Za-z]\\:/[^']*subs/video01\.eng\.ass'") "log=$psLog01"
    Assert-NotContains 'PS batch match prefers .ass over .srt' $psLog01 'video01.eng.srt'
    Assert-NotContains 'PS batch match leaves video02 without a subtitle' $psLog02 'subtitles='
    Assert-Contains 'PS batch match uses null filter for video02' $psLog02 'null'

    # PowerShell preserve + suffix jpn
    $psPreserveScript = Get-BatchScript 'PowerShell' $true $inputDir ($outputDir + '\') 'jpn' 'subs'
    $r = Invoke-PsScript $psPreserveScript
    Assert-True 'PS preserve + batch match runs cleanly' $r.Ok $r.Error
    $psLog02 = ($r.Calls | Where-Object { $_ -match 'video02\.mp4' } | Select-Object -First 1)
    $psLog04 = ($r.Calls | Where-Object { $_ -match 'video04\.mp4' } | Select-Object -First 1)
    Assert-True 'PS preserve + batch match matches video02.jpn.ass' ($psLog02 -match "subtitles='[^']*video02\.jpn\.ass'") "log=$psLog02"
    Assert-Contains 'PS preserve + batch match uses null for video04 (no jpn)' $psLog04 'null'

    # PowerShell empty folder + empty suffix
    $psExactScript = Get-BatchScript 'PowerShell' $false $inputDir ($outputDir + '\') '' ''
    $r = Invoke-PsScript $psExactScript
    Assert-True 'PS empty suffix/folder runs cleanly' $r.Ok $r.Error
    $psLog05 = ($r.Calls | Where-Object { $_ -match 'video05\.mp4' } | Select-Object -First 1)
    $psLog06 = ($r.Calls | Where-Object { $_ -match 'video06\.mp4' } | Select-Object -First 1)
    Assert-True 'PS empty suffix/folder matches video05.ass' ($psLog05 -match "subtitles='[^']*video05\.ass'") "log=$psLog05"
    Assert-NotContains 'PS empty suffix does not match video06.eng.ass' $psLog06 'subtitles='
}
finally {
    $env:PATH = $oldPath
    $env:AXIOM_FAKE_LOG = $oldLog
    Remove-Item -LiteralPath $baseDir -Recurse -Force -ErrorAction SilentlyContinue
}

# ------------------------- Real FFmpeg end-to-end (when available) -------------------------
$realFfmpeg = Get-Command ffmpeg.exe -ErrorAction SilentlyContinue
if ($null -eq $realFfmpeg) {
    Write-Host 'SKIP  real FFmpeg batch subtitle burn (ffmpeg.exe not found)'
}
else {
    $realDir = Join-Path $env:TEMP ('axiom-batch-subs-real-' + [guid]::NewGuid().ToString('N'))
    $realIn = Join-Path $realDir 'input'
    $realOut = Join-Path $realDir 'output'
    New-Item -ItemType Directory $realIn, (Join-Path $realIn 'subs'), $realOut -Force | Out-Null
    try {
        & ffmpeg -hide_banner -loglevel error -y -f lavfi -i 'color=c=black:s=160x90:d=0.4' -c:v libx264 -pix_fmt yuv420p (Join-Path $realIn 'clip1.mp4')
        & ffmpeg -hide_banner -loglevel error -y -f lavfi -i 'color=c=black:s=160x90:d=0.4' -c:v libx264 -pix_fmt yuv420p (Join-Path $realIn 'clip2.mp4')
        $ass = @'
[Script Info]
ScriptType: v4.00+

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Default,Arial,24,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,1,0,2,10,10,10,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.00,0:00:00.30,Default,,0,0,0,,MATCHED
'@
        [IO.File]::WriteAllText((Join-Path $realIn 'subs\clip1.eng.ass'), $ass, [Text.Encoding]::UTF8)
        $realScript = Get-BatchScript 'CMD' $false $realIn ($realOut + '\') '.eng' 'subs'
        $oldEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        $out = & cmd.exe /v:on /c $realScript 2>&1
        $code = $LASTEXITCODE
        $ErrorActionPreference = $oldEap
        Assert-True 'Real FFmpeg CMD batch subtitle script exits 0' ($code -eq 0) ("exit=$code " + (($out | Select-Object -Last 8) -join ' | '))
        Assert-True 'Real FFmpeg produces clip1 output' (Test-Path -LiteralPath (Join-Path $realOut 'clip1.mp4')) ''
        Assert-True 'Real FFmpeg produces clip2 output' (Test-Path -LiteralPath (Join-Path $realOut 'clip2.mp4')) ''

        $md5Clip1 = (& ffmpeg -hide_banner -loglevel error -i (Join-Path $realOut 'clip1.mp4') -frames:v 1 -f md5 - | Out-String).Trim()
        $md5Clip2 = (& ffmpeg -hide_banner -loglevel error -i (Join-Path $realOut 'clip2.mp4') -frames:v 1 -f md5 - | Out-String).Trim()
        Assert-True 'Real FFmpeg burns matched subtitle into clip1 (frame differs from clip2)' ($md5Clip1.Length -gt 0 -and $md5Clip2.Length -gt 0 -and $md5Clip1 -ne $md5Clip2) "clip1=$md5Clip1 clip2=$md5Clip2"

        $realOutPs = Join-Path $realDir 'output-ps'
        New-Item -ItemType Directory $realOutPs -Force | Out-Null
        $realPsScript = Get-BatchScript 'PowerShell' $false $realIn ($realOutPs + '\') '.eng' 'subs'
        $oldEap2 = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        $null = & ([scriptblock]::Create($realPsScript)) 2>&1
        $codePs = $LASTEXITCODE
        $ErrorActionPreference = $oldEap2
        Assert-True 'Real FFmpeg PowerShell batch subtitle script exits 0' ($codePs -eq 0) "exit=$codePs"
        Assert-True 'Real FFmpeg PowerShell produces clip1 output' (Test-Path -LiteralPath (Join-Path $realOutPs 'clip1.mp4')) ''
        Assert-True 'Real FFmpeg PowerShell produces clip2 output' (Test-Path -LiteralPath (Join-Path $realOutPs 'clip2.mp4')) ''
    }
    finally {
        Remove-Item -LiteralPath $realDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host ''
Write-Host ("{0} checks, {1} failed" -f $script:total, $script:failures)
if ($script:failures -gt 0) { exit 1 }
exit 0