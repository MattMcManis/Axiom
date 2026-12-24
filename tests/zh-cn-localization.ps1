# Simplified Chinese UI localization - regression tests (upstream issue #100)
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\zh-cn-localization.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\zh-cn-localization.ps1 -Exe <path\to\Axiom.exe>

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

# ------------------------- Language normalization -------------------------
$Loc = [Axiom.Localization]
Assert-Equal 'default UI language is English' $Loc::Language 'English'
Assert-Equal 'zh-CN normalizes to 简体中文' $Loc::NormalizeLanguage('zh-CN') '简体中文'
Assert-Equal 'zh normalizes to 简体中文' $Loc::NormalizeLanguage('zh') '简体中文'
Assert-Equal 'zh_CN normalizes to 简体中文' $Loc::NormalizeLanguage('zh_CN') '简体中文'
Assert-Equal 'zh-Hans normalizes to 简体中文' $Loc::NormalizeLanguage('zh-Hans') '简体中文'
Assert-Equal 'Chinese name normalizes to 简体中文' $Loc::NormalizeLanguage('简体中文') '简体中文'
Assert-Equal 'chinese normalizes to 简体中文' $Loc::NormalizeLanguage('chinese') '简体中文'
Assert-Equal 'English stays English' $Loc::NormalizeLanguage('English') 'English'
Assert-Equal 'unknown language falls back to English' $Loc::NormalizeLanguage('klingon') 'English'
Assert-Equal 'empty language falls back to English' $Loc::NormalizeLanguage('') 'English'
Assert-Equal 'null language falls back to English' $Loc::NormalizeLanguage($null) 'English'

# ------------------------- Config value mapping -------------------------
Assert-Equal 'Chinese selection stores as zh-CN in axiom.conf' $Loc::ToConfigValue('简体中文') 'zh-CN'
Assert-Equal 'zh-CN input stays zh-CN' $Loc::ToConfigValue('zh-CN') 'zh-CN'
Assert-Equal 'English selection stores as English' $Loc::ToConfigValue('English') 'English'
Assert-Equal 'unknown selection stores as English' $Loc::ToConfigValue('klingon') 'English'

# ------------------------- Translate -------------------------

# ------------------------- Translate -------------------------
$Loc::SetLanguage('English')
Assert-Equal 'English mode leaves strings untouched' $Loc::Translate('Input') 'Input'

$Loc::SetLanguage('zh-CN')
Assert-Equal 'SetLanguage selects 简体中文' $Loc::Language '简体中文'
Assert-True 'IsChinese is true in Chinese mode' $Loc::IsChinese ''
Assert-Equal 'Translate Input' $Loc::Translate('Input') '输入'
Assert-Equal 'Translate Output' $Loc::Translate('Output') '输出'
Assert-Equal 'Translate Language' $Loc::Translate('Language') '语言'
Assert-Equal 'Translate Generate FFmpeg Commands' $Loc::Translate('Generate FFmpeg Commands') '生成 FFmpeg 命令'
Assert-Equal 'Translate tooltip sentence' $Loc::Translate('Encoding Speed. Slower = Better Quality & Compression.') '编码速度。越慢 = 画质与压缩越好。'
Assert-Equal 'Translate new language tooltip' $Loc::Translate('Interface language') '界面语言'
Assert-Equal 'Technical names stay untranslated' $Loc::Translate('FFmpeg') 'FFmpeg'
Assert-Equal 'Unknown strings stay unchanged' $Loc::Translate('Some Unknown String') 'Some Unknown String'
Assert-Equal 'Empty string stays empty' $Loc::Translate('') ''

$Loc::SetLanguage('English')
Assert-True 'IsChinese is false in English mode' (-not $Loc::IsChinese) ''
Assert-Equal 'Translate Input in English mode' $Loc::Translate('Input') 'Input'

# ------------------------- Translation table coverage -------------------------
$table = [Axiom.ZhCn]::Strings
Assert-True 'translation table has at least 220 entries' ($table.Count -ge 220) ("(count: $($table.Count))")

$identity = @($table.Keys | Where-Object { $table[$_] -ceq $_ })
Assert-Equal 'translation table has no untranslated identity entries' ($identity -join ', ') ''

$sourceRoot = Join-Path $PSScriptRoot '..\source\Axiom\Axiom'
$xamlFiles = Get-ChildItem -Path $sourceRoot -Recurse -Filter *.xaml | Where-Object { $_.FullName -notmatch '\\obj\\|\\Themes\\' }
$neutral = @('FFmpeg', 'FFplay', 'FFprobe', 'youtube-dl', 'YouTube', 'Shell', 'CRF', 'VBR', 'EQ', 'dB', 'X', 'Y')

$missing = @()
$seen = @{}
foreach ($file in $xamlFiles) {
    $text = [System.IO.File]::ReadAllText($file.FullName)
    foreach ($m in [regex]::Matches($text, '\b(Content|Text|Header|ToolTip|Title)="([^"]+)"')) {
        $value = [System.Net.WebUtility]::HtmlDecode($m.Groups[2].Value)
        if ($value -match '^\{' -or [string]::IsNullOrWhiteSpace($value)) { continue }
        if ($value -match '^[-:.+▴▾✓]+$') { continue }
        if ($neutral -contains $value) { continue }
        if ($table.ContainsKey($value)) { continue }
        if (-not $seen.ContainsKey($value)) {
            $seen[$value] = 1
            $missing += $value
        }
    }
}
Assert-True 'every literal XAML interface string has a Chinese translation' ($missing.Count -eq 0) ("(missing: $($missing -join ' | '))")

# ------------------------- Apply / restore on a live WPF tree -------------------------
$panel = New-Object System.Windows.Controls.StackPanel

$btn = New-Object System.Windows.Controls.Button
$btn.Content = 'Generate FFmpeg Commands'
[void]$panel.Children.Add($btn)

$lbl = New-Object System.Windows.Controls.Label
$lbl.Content = 'Input'
$lbl.ToolTip = 'Interface language'
[void]$panel.Children.Add($lbl)

$tb = New-Object System.Windows.Controls.TextBlock
$tb.Text = 'Output'
[void]$panel.Children.Add($tb)

$box = New-Object System.Windows.Controls.TextBox
$box.Text = 'Save'
[void]$panel.Children.Add($box)

$tipBtn = New-Object System.Windows.Controls.Button
$tipBtn.Content = 'Copy'
$tip = New-Object System.Windows.Controls.ToolTip
$tip.Content = 'Delete config file and reset settings.'
$tipBtn.ToolTip = $tip
[void]$panel.Children.Add($tipBtn)

$bound = New-Object System.Windows.Controls.TextBlock
$bound.Tag = 'Generate FFmpeg Commands'
$binding = New-Object System.Windows.Data.Binding('Tag')
$binding.Source = $bound
[void][System.Windows.Data.BindingOperations]::SetBinding($bound, [System.Windows.Controls.TextBlock]::TextProperty, $binding)
[void]$panel.Children.Add($bound)
Assert-Equal 'bound TextBlock initially shows source value' $bound.Text 'Generate FFmpeg Commands'

$Loc::SetLanguage('简体中文')
$Loc::Apply($panel)

Assert-Equal 'Button Content translated' $btn.Content '生成 FFmpeg 命令'
Assert-Equal 'Label Content translated' $lbl.Content '输入'
Assert-Equal 'FrameworkElement ToolTip string translated' $lbl.ToolTip '界面语言'
Assert-Equal 'TextBlock Text translated' $tb.Text '输出'
Assert-Equal 'TextBox Text translated' $box.Text '保存'
Assert-Equal 'Button in ToolTip mode translated' $tipBtn.Content '复制'
Assert-Equal 'ToolTip object Content translated' $tip.Content '删除配置文件并重置设置。'
Assert-Equal 'data-bound TextBlock is not translated' $bound.Text 'Generate FFmpeg Commands'

# Re-applying the same language must be idempotent
$Loc::Apply($panel)
Assert-Equal 'Apply is idempotent for Button' $btn.Content '生成 FFmpeg 命令'

# Switching back to English restores the original English strings
$Loc::SetLanguage('English')
$Loc::Apply($panel)
Assert-Equal 'Button restored to English' $btn.Content 'Generate FFmpeg Commands'
Assert-Equal 'Label restored to English' $lbl.Content 'Input'
Assert-Equal 'ToolTip string restored to English' $lbl.ToolTip 'Interface language'
Assert-Equal 'TextBlock restored to English' $tb.Text 'Output'
Assert-Equal 'TextBox restored to English' $box.Text 'Save'
Assert-Equal 'ToolTip object Content restored to English' $tip.Content 'Delete config file and reset settings.'
Assert-Equal 'bound TextBlock keeps source value after round trip' $bound.Text 'Generate FFmpeg Commands'

# And can be translated again after restoring
$Loc::SetLanguage('简体中文')
$Loc::Apply($panel)
Assert-Equal 'Button re-translated after round trip' $btn.Content '生成 FFmpeg 命令'
$Loc::SetLanguage('English')
$Loc::Apply($panel)
Assert-Equal 'Button restored again' $btn.Content 'Generate FFmpeg Commands'

$Loc::Apply($null)
Assert-True 'Apply(null) does not throw' $true ''

# ------------------------- Settings ViewModel -------------------------
$VM = [ViewModel.VM]
Assert-Equal 'language list offers English and 简体中文' (@($VM::ConfigureView.Language_Items) -join ',') 'English,简体中文'
Assert-Equal 'language defaults to English' $VM::ConfigureView.Language_SelectedItem 'English'
Assert-True 'language selector is enabled' $VM::ConfigureView.Language_IsEnabled ''

$VM::ConfigureView.Language_SelectedItem = '简体中文'
Assert-Equal 'language selection can be changed' $VM::ConfigureView.Language_SelectedItem '简体中文'
$VM::ConfigureView.Language_SelectedIndex = 1
Assert-Equal 'language selected index is tracked' ([string]$VM::ConfigureView.Language_SelectedIndex) '1'
$VM::ConfigureView.LoadConfigDefaults()
Assert-Equal 'LoadConfigDefaults resets language to English' $VM::ConfigureView.Language_SelectedItem 'English'
# Dynamic display-only labels on the main buttons
$Loc::SetLanguage('简体中文')
$VM::MainView.Sort_Text = 'Sort'
Assert-Equal 'Sort button text translated in Chinese' $VM::MainView.Sort_Text '排序'
$VM::MainView.Sort_Text = 'Inline'
Assert-Equal 'Inline button text translated in Chinese' $VM::MainView.Sort_Text '内联'
$VM::MainView.Convert_Text = 'Convert'
Assert-Equal 'Convert button text translated in Chinese' $VM::MainView.Convert_Text '转换'
$VM::MainView.Convert_Text = 'Download'
Assert-Equal 'Download button text translated in Chinese' $VM::MainView.Convert_Text '下载'
$Loc::SetLanguage('English')
Assert-Equal 'Convert button text falls back to English' $VM::MainView.Convert_Text 'Download'
$refresh = [ViewModel.Main].GetMethod('RefreshLocalizedText')
Assert-True 'Main view model refreshes localized text on language change' ($refresh -ne $null) ''
Assert-True 'language handler refreshes main view model labels' ([System.IO.File]::ReadAllText((Join-Path $sourceRoot 'MainWindow\Settings.cs')).Contains('VM.MainView.RefreshLocalizedText();')) ''

# ------------------------- Wiring checks -------------------------
$mwType = [Axiom.MainWindow]
$handler = $mwType.GetMethod('languageSelect_SelectionChanged', [Reflection.BindingFlags]'Instance,NonPublic')
Assert-True 'MainWindow has languageSelect_SelectionChanged handler' ($handler -ne $null) ''
$readProp = $mwType.GetProperty('language_SelectedItem_Read', [Reflection.BindingFlags]'Static,Public')
Assert-True 'MainWindow tracks saved language_SelectedItem_Read' ($readProp -ne $null -and $readProp.PropertyType -eq [string]) ''

$xamlText = [System.IO.File]::ReadAllText((Join-Path $sourceRoot 'MainWindow.xaml'))
Assert-True 'Settings page binds cboLanguage to Language_Items' ($xamlText.Contains('ItemsSource="{Binding Language_Items}"')) ''
Assert-True 'Settings page hooks languageSelect_SelectionChanged' ($xamlText.Contains('SelectionChanged="languageSelect_SelectionChanged"')) ''
Assert-True 'Settings page has language label bound to row 3' ($xamlText.Contains('x:Name="labelLanguageUI"')) ''

$mwCode = [System.IO.File]::ReadAllText((Join-Path $sourceRoot 'MainWindow.xaml.cs'))
Assert-True 'startup reads Language_SelectedItem from axiom.conf' ($mwCode.Contains('conf.Read("Settings", "Language_SelectedItem")')) ''
Assert-True 'exit writes Language_SelectedItem to axiom.conf' ($mwCode.Contains('conf.Write("Settings", "Language_SelectedItem"')) ''
Assert-True 'startup applies saved UI language' ($mwCode.Contains('Localization.SetLanguage(VM.ConfigureView.Language_SelectedItem)')) ''
Assert-True 'exit writes an ASCII-safe language code' ($mwCode.Contains('Localization.ToConfigValue(VM.ConfigureView.Language_SelectedItem)')) ''
Assert-True 'config read value is normalized before comparison' ($mwCode.Contains('language_SelectedItem_Read = Localization.NormalizeLanguage(language_SelectedItem)')) ''

foreach ($windowFile in @('CropWindow.xaml.cs', 'DebugConsole.xaml.cs', 'FailedImportWindow.xaml.cs', 'FilePropertiesWindow.xaml.cs', 'InfoWindow.xaml.cs', 'LogConsole.xaml.cs', 'UpdateWindow.xaml.cs')) {
    $code = [System.IO.File]::ReadAllText((Join-Path $sourceRoot $windowFile))
    Assert-True "$windowFile applies localization" ($code.Contains('Localization.Apply(this);')) ''
}

# ------------------------- axiom.conf round trip (temporary file) -------------------------
$tmpConf = Join-Path $env:TEMP ("axiom-lang-test-" + [Guid]::NewGuid().ToString('N') + ".conf")
try {
    $cfg = New-Object 'Controls.Configure+ConfigFile' -ArgumentList $tmpConf
    $null = $cfg.Write('Settings', 'Language_SelectedItem', $Loc::ToConfigValue('简体中文'))
    $stored = $cfg.Read('Settings', 'Language_SelectedItem')
    Assert-Equal 'axiom.conf round-trips the stored language code' $stored 'zh-CN'
    Assert-Equal 'stored language code normalizes back to 简体中文' $Loc::NormalizeLanguage($stored) '简体中文'
} finally {
    if (Test-Path -LiteralPath $tmpConf) { Remove-Item -LiteralPath $tmpConf -Force -ErrorAction SilentlyContinue }
}
Write-Host ''
Write-Host ("{0} checks, {1} failed" -f $script:total, $script:failures)
if ($script:failures -gt 0) { exit 1 }
exit 0