# Simplified Chinese UI / 简体中文界面

Axiom community edition · upstream issue [#100](https://github.com/MattMcManis/Axiom/issues/100)

## English

Axiom now ships a built-in Simplified Chinese interface. No extra language packs or downloads are needed.

### How to use

1. Open **Settings** → **App** (bottom row).
2. Change **Language** from `English` to `简体中文`.
3. The interface updates immediately — labels, tabs, buttons and tooltips switch to Chinese without restarting.
4. Pick `English` again at any time to restore the original English interface.

The choice is saved in `axiom.conf` as `Language_SelectedItem=zh-CN` (ASCII-safe), so it also works on Windows installations with non-Chinese system code pages. Older configs without this key load as English.

### What is translated

* All literal interface strings from the XAML windows — about 230 labels, tabs, buttons and tooltips (main window and the Crop, Log Console, Debug Console, Info, File Properties, Update and Failed Import windows).
* Display-only button labels that toggle at runtime (`Convert` / `Download`, `Sort` / `Inline`).

### What is intentionally left in English

* Codec, container, preset and option names (`webm`, `H.264`, `Copy`, `None`, `CRF`, `VBR`, `best`, ...). These are real FFmpeg terms and staying recognizable avoids confusion when reading logs or commands.
* FFmpeg command output, log messages and error dialogs.
* Values inside generated commands — localization never touches data-bound ViewModel values, so conversion behavior is identical in both languages.

### Notes

* Technical names (`FFmpeg`, `FFplay`, `FFprobe`, `YouTube`, `youtube-dl`, `CRF`, `VBR`, `EQ`, `dB`) are kept as-is.
* Setting the language does not reset or change any other setting.
* Missing translations fall back to English automatically.

## 中文

Axiom 社区版内置简体中文界面，无需下载额外的语言包。

### 使用方法

1. 打开 **Settings（设置）** → **App（应用）** 最下方一行。
2. 将 **Language（语言）** 从 `English` 切换为 `简体中文`。
3. 界面立即生效：标签、选项卡、按钮和提示文字都会切换为中文，无需重启。
4. 随时可以切回 `English`，恢复原始英文界面。

选择结果以 ASCII 安全的 `Language_SelectedItem=zh-CN` 保存在 `axiom.conf` 中，因此在非中文系统代码页的 Windows 上也不会乱码；旧配置文件缺少该键时默认英文。

### 已翻译范围

* XAML 窗口中的全部固定文案：约 230 条标签、选项卡、按钮和提示文字（主窗口以及裁剪、日志控制台、调试控制台、信息、文件属性、更新、导入失败窗口）。
* 运行时切换的纯显示按钮文字（`Convert` / `Download`、`Sort` / `Inline`）。

### 有意保留英文的内容

* 编码、容器、预设和选项名称（`webm`、`H.264`、`Copy`、`None`、`CRF`、`VBR`、`best` 等）。它们是实际的 FFmpeg 术语，保留英文便于对照日志和命令。
* FFmpeg 命令输出、日志消息和错误对话框。
* 生成命令中的取值 —— 本地化只翻译界面上的本地字符串，不触碰绑定到 ViewModel 的数据，因此中英文下的转码行为完全一致。

### 说明

* 技术名称（`FFmpeg`、`FFplay`、`FFprobe`、`YouTube`、`youtube-dl`、`CRF`、`VBR`、`EQ`、`dB`）保持原样。
* 切换语言不会重置或修改其他设置。
* 缺失的翻译会自动回退到英文。

## Implementation / 实现说明

* `Localization/Localization.cs` — language state (`Language`, `SetLanguage`, `NormalizeLanguage`, `ToConfigValue`), `Translate`, and `Apply(DependencyObject)` which walks the WPF logical tree, translates local string properties (`Content`, `Header`, `Text`, `ToolTip`, `Window.Title`), skips data-bound properties (`BindingOperations.IsDataBound`), and remembers original English values in a `ConditionalWeakTable` so switching back restores the exact original text.
* `Localization/ZhCn.cs` — English → Simplified Chinese dictionary (`ZhCn.Strings`).
* `ViewModel/ConfigureViewModel.cs` — `Language_Items` (`English`, `简体中文`), `Language_SelectedItem`, `Language_SelectedIndex`, `Language_IsEnabled`; `LoadConfigDefaults()` restores `English`.
* `MainWindow.xaml` — Settings → App → Language row (`cboLanguage`, `languageSelect_SelectionChanged`).
* `MainWindow/Settings.cs` — `languageSelect_SelectionChanged` calls `Localization.SetLanguage`, `VM.MainView.RefreshLocalizedText()`, `Localization.Apply(this)` and `Localization.ApplyAll()`.
* `MainWindow.xaml.cs` — reads/writes `Settings/Language_SelectedItem` on startup/exit and applies the saved language at the end of the constructor and on `Window_Loaded`.
* Other windows call `Localization.Apply(this)` after `InitializeComponent()`.
* `tests/zh-cn-localization.ps1` — 84 checks: normalization, translation, full XAML string coverage, live WPF tree translate/restore/round-trip, data-binding preservation, settings ViewModel, config round-trip and window wiring.