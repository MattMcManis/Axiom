# Output file name variables - regression tests (upstream issue #50)
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x).
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\output-filename-tokens.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\output-filename-tokens.ps1 -Exe <path\to\Axiom.exe>

param(
    [string]$Exe = (Join-Path $PSScriptRoot '..\source\Axiom\Axiom\bin\Release\Axiom.exe')
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Exe)) {
    Write-Host "Axiom.exe not found at '$Exe'. Build the solution first."
    exit 1
}

$Exe = (Resolve-Path -LiteralPath $Exe).Path
[void][Reflection.Assembly]::LoadFrom($Exe)

$script:failures = 0
$script:total = 0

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

function Assert-Match([string]$Name, [string]$Actual, [string]$Pattern) {
    $script:total++
    if ($Actual -match $Pattern) {
        Write-Host ("PASS  {0}" -f $Name)
    } else {
        $script:failures++
        Write-Host ("FAIL  {0}" -f $Name)
        Write-Host ("      pattern : {0}" -f $Pattern)
        Write-Host ("      actual  : {0}" -f $Actual)
    }
}

# ------------------------- Token expansion -------------------------
[ViewModel.VM]::FormatView.Format_MediaType_SelectedItem = 'Video'
[ViewModel.VM]::FormatView.Format_Container_SelectedItem = 'mp4'
[ViewModel.VM]::VideoView.Video_Codec_SelectedItem = 'x265'
[ViewModel.VM]::VideoView.Video_CRF_Text = '25'
[ViewModel.VM]::VideoView.Video_Scale_SelectedItem = '1080p'
[ViewModel.VM]::VideoView.Video_EncodeSpeed_SelectedItem = 'Super Fast'
[ViewModel.VM]::AudioView.Audio_Codec_SelectedItem = 'opus'

Assert-Equal 'full example from issue #50' `
    ([Axiom.OutputNameTokens]::ExpandWithSettings('outfile <size> <vcodec> crf<crf> p-<preset> <acodec>')) `
    'outfile 1080p x265 crf25 p-super-fast opus'

Assert-Equal 'token names are case-insensitive' `
    ([Axiom.OutputNameTokens]::ExpandWithSettings('<Size> <VCODEC>')) '1080p x265'

Assert-Equal 'aliases are accepted' `
    ([Axiom.OutputNameTokens]::ExpandWithSettings('<resolution> <videocodec> <audiocodec>')) '1080p x265 opus'

Assert-Equal 'unknown tokens are kept as written' `
    ([Axiom.OutputNameTokens]::ExpandWithSettings('clip <nope> <size>')) 'clip <nope> 1080p'

Assert-Equal 'plain names are untouched' `
    ([Axiom.OutputNameTokens]::ExpandWithSettings('clip 1080p')) 'clip 1080p'

# <name> / <inputext> / <outputext> come from the file being converted and the chosen container
# (Axiom stores the source file's base name in MainWindow.inputFileName)
[ViewModel.VM]::MainView.Input_Text = 'D:\videos\holiday.mkv'
[Axiom.MainWindow]::inputFileName = 'holiday'
[Axiom.MainWindow]::outputExt = '.mp4'
Assert-Equal 'source file name token' ([Axiom.OutputNameTokens]::ExpandWithSettings('<name>')) 'holiday'
Assert-Equal 'file name / extension tokens' `
    ([Axiom.OutputNameTokens]::ExpandWithSettings('<name>_<inputext>_to_<outputext>')) 'holiday_mkv_to_mp4'
Assert-Equal 'filename / ext aliases' `
    ([Axiom.OutputNameTokens]::ExpandWithSettings('<filename>.<ext>')) 'holiday.mp4'

# Date / time tokens are formatted as documented
Assert-Match 'date token' ([Axiom.OutputNameTokens]::ExpandWithSettings('<date>')) '^\d{4}-\d{2}-\d{2}$'
Assert-Match 'time token' ([Axiom.OutputNameTokens]::ExpandWithSettings('<time>')) '^\d{2}-\d{2}-\d{2}$'
Assert-Match 'datetime token' ([Axiom.OutputNameTokens]::ExpandWithSettings('<datetime>')) '^\d{4}-\d{2}-\d{2} \d{2}-\d{2}-\d{2}$'
Assert-Match 'timestamp token' ([Axiom.OutputNameTokens]::ExpandWithSettings('<timestamp>')) '^\d{8}-\d{6}$'

# Empty values collapse together with the surrounding spaces
[ViewModel.VM]::VideoView.Video_BitRate_Text = ''
Assert-Equal 'empty tokens leave no double spaces' `
    ([Axiom.OutputNameTokens]::ExpandWithSettings('clip <size> <vbitrate> <vcodec>')) 'clip 1080p x265'

# Characters that are not allowed in Windows file names are replaced with '-'
Assert-Equal 'unsafe characters are sanitized' `
    ([Axiom.OutputNameTokens]::Sanitize('a/b:c*d?e"f<g>h|i')) 'a-b-c-d-e-f-g-h-i'

# ------------------------- Path helpers (token-safe, .NET Framework) -------------------------
Assert-Equal 'GetDirectoryName with tokens' ([Axiom.OutputNameTokens]::GetDirectoryName('D:\out\clip <size>.mp4')) 'D:\out'
Assert-Equal 'GetDirectoryName of drive root file' ([Axiom.OutputNameTokens]::GetDirectoryName('C:\file.txt')) 'C:\'
Assert-Equal 'GetFileNameWithoutExtension with tokens' ([Axiom.OutputNameTokens]::GetFileNameWithoutExtension('D:\out\clip <size> <vcodec>.mp4')) 'clip <size> <vcodec>'
Assert-Equal 'GetFileNameWithoutExtension plain' ([Axiom.OutputNameTokens]::GetFileNameWithoutExtension('clip.mkv')) 'clip'
Assert-Equal 'CombinePath with tokens' ([Axiom.OutputNameTokens]::CombinePath('D:\out', 'clip <size>.mp4')) 'D:\out\clip <size>.mp4'
Assert-Equal 'CombinePath trailing separator' ([Axiom.OutputNameTokens]::CombinePath('D:\out\', 'clip.mp4')) 'D:\out\clip.mp4'
Assert-Equal 'IsPathRooted absolute' ([string][Axiom.OutputNameTokens]::IsPathRooted('D:\x')) 'True'
Assert-Equal 'IsPathRooted relative' ([string][Axiom.OutputNameTokens]::IsPathRooted('x.mp4')) 'False'

# ------------------------- OutputPath integration -------------------------
[ViewModel.VM]::MainView.Batch_IsChecked = $false
[ViewModel.VM]::MainView.Input_Text = 'D:\videos\clip.mkv'
[ViewModel.VM]::MainView.Output_Text = 'D:\out\clip <size> <vcodec> crf<crf> p-<preset>.mp4'
[Axiom.MainWindow]::outputFileName_Original = 'clip <size> <vcodec> crf<crf> p-<preset>'

Assert-Equal 'single file OutputPath expands tokens in the file name' `
    ([Axiom.MainWindow]::OutputPath()) 'D:\out\clip 1080p x265 crf25 p-super-fast.mp4'

[ViewModel.VM]::MainView.Output_Text = 'D:\out\clip-<date>.mp4'
[Axiom.MainWindow]::outputFileName_Original = 'clip-<date>'
Assert-Match 'OutputPath expands date tokens' ([Axiom.MainWindow]::OutputPath()) '^D:\\out\\clip-\d{4}-\d{2}-\d{2}\.mp4$'

# Batch mode keeps using %~nf, tokens in the directory name are not touched
[ViewModel.VM]::MainView.Batch_IsChecked = $true
[ViewModel.VM]::MainView.Output_Text = 'D:\out\clip <size>.mp4'
Assert-Equal 'batch OutputPath is unchanged' ([Axiom.MainWindow]::OutputPath()) 'D:\out\%~nf.mp4'
[ViewModel.VM]::MainView.Batch_IsChecked = $false

# ------------------------- Summary -------------------------
Write-Host ''
if ($script:failures -gt 0) {
    Write-Host ("FAILED: {0} of {1} checks" -f $script:failures, $script:total)
    exit 1
}
Write-Host ("OK: {0} checks passed" -f $script:total)
exit 0