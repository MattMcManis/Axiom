# Output filename variables

Axiom can build the output file name from your current encoding settings (upstream issue
[#50](https://github.com/MattMcManis/Axiom/issues/50)). Type `<token>` placeholders anywhere
in the file name part of the **Output** box; the placeholders are replaced when Axiom
generates the output path (before the FFmpeg script is written).

```
outfile <size> <vcodec> crf<crf> p-<preset> <acodec>.mp4
```

with a 1920x1080 source, `x265`, CRF `25`, encode speed `Super Fast` and `opus` audio becomes:

```
outfile 1080p x265 crf25 p-super-fast opus.mp4
```

## Tokens

| Token | Meaning | Example |
| --- | --- | --- |
| `<name>` | Source file name without extension | `holiday` |
| `<inputext>` | Source extension, without the dot | `mkv` |
| `<outputext>` | Target container extension, without the dot | `mp4` |
| `<date>` | Current date | `2026-12-24` |
| `<time>` | Current time | `21-30-05` |
| `<datetime>` | Date and time | `2026-12-24 21-30-05` |
| `<timestamp>` | Compact date and time | `20261224-213005` |
| `<vcodec>` | Video codec | `x265`, `libx264` |
| `<vbitrate>` | Video bit rate as entered | `8000` |
| `<crf>` | Constant Rate Factor | `25` |
| `<preset>` | Encode speed / preset, lower-case with `-` between words | `super-fast` |
| `<pixfmt>` | Pixel format | `yuv420p10le` |
| `<size>` | Resolution preset | `1080p` |
| `<fps>` | Frame rate | `24000/1001` |
| `<vsync>` | VSync mode | `passthrough` |
| `<hwaccel>` | Hardware acceleration (transcode) | `NVIDIA-NVENC` |
| `<scaling>` | Scaling algorithm | `lanczos` |
| `<pass>` | Number of passes | `2-Pass` |
| `<acodec>` | Audio codec | `opus`, `aac` |
| `<abitrate>` | Audio bit rate, same rules as the Output Naming tokens | `128k`, `Lossless` |
| `<channels>` | Channel count | `2` |
| `<samplerate>` | Audio sample rate | `48000` |
| `<bitdepth>` | Audio bit depth | `16` |

Video tokens (`<vcodec>` … `<pass>`) are only filled for Video, Image and Sequence formats;
audio tokens are always available.

## Aliases

Token names are case-insensitive and `-` / `_` are ignored (`<Video-Codec>` works). These
alternate spellings are also accepted:

| Alias | Same as |
| --- | --- |
| `<videocodec>` | `<vcodec>` |
| `<videobitrate>` | `<vbitrate>` |
| `<resolution>` | `<size>` |
| `<speed>` | `<preset>` |
| `<framerate>` | `<fps>` |
| `<audiocodec>` | `<acodec>` |
| `<audiobitrate>` | `<abitrate>` |
| `<channel>` | `<channels>` |
| `<filename>` | `<name>` |
| `<ext>` | `<outputext>` |

## Rules and edge cases

* **Unknown tokens are left as written** (`<nope>` stays `<nope>`) so typos stay visible.
* **Empty values disappear together with the extra spaces**: for example `<crf>` in bit-rate
  mode leaves no double space behind.
* **Unsafe characters are replaced with `-`** (anything Windows does not allow in a file
  name, e.g. `/ : * ? " < > |`).
* **Only the file name is expanded.** The folder and the extension you typed are kept, so
  changing the container in the format list still updates the extension.
* **Batch mode is unchanged**: the output file name there is FFmpeg's `%~nf` expansion.
* Angle brackets are not valid in Windows file names, so real file names never collide with
  placeholders. When the Output box contains placeholders, Axiom's path helpers accept them
  instead of throwing `Illegal characters in path` (.NET Framework `System.IO.Path` rejects
  `<` and `>`).

## Tests

`tests/output-filename-tokens.ps1` loads the built `Axiom.exe` in Windows PowerShell and
checks token expansion, aliases, sanitizing, path helpers and `OutputPath()` end to end
(including the batch mode fallback). The Build workflow runs it after compiling.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tests\output-filename-tokens.ps1
```

---

## 中文说明

在 **Output** 输出框的**文件名部分**写 `<变量>` 占位符，Axiom 生成输出路径时会自动展开，
无需 `Output Naming` 复选框。

```
outfile <size> <vcodec> crf<crf> p-<preset> <acodec>.mp4
→ outfile 1080p x265 crf25 p-super-fast opus.mp4
```

| 变量 | 含义 | 示例 |
| --- | --- | --- |
| `<name>` | 源文件名（不含扩展名） | `holiday` |
| `<inputext>` / `<outputext>` | 源扩展名 / 目标扩展名（不带点） | `mkv` / `mp4` |
| `<date>` `<time>` `<datetime>` `<timestamp>` | 生成脚本时的日期时间 | `2026-12-24`、`21-30-05`、`2026-12-24 21-30-05`、`20261224-213005` |
| `<vcodec>` `<vbitrate>` `<crf>` `<preset>` `<pixfmt>` | 视频编码、码率、CRF、编码速度、像素格式 | `x265`、`8000`、`25`、`super-fast`、`yuv420p10le` |
| `<size>` `<fps>` `<vsync>` `<hwaccel>` `<scaling>` `<pass>` | 分辨率、帧率、垂直同步、硬件加速、缩放算法、遍数 | `1080p`、`24000/1001`、`passthrough`、`NVIDIA-NVENC`、`lanczos`、`2-Pass` |
| `<acodec>` `<abitrate>` `<channels>` `<samplerate>` `<bitdepth>` | 音频编码、码率、声道数、采样率、位深 | `opus`、`128k`、`2`、`48000`、`16` |

* 变量名不区分大小写，`-` 和 `_` 会被忽略；别名：`<videocodec>` `<videobitrate>` `<resolution>` `<speed>` `<framerate>` `<audiocodec>` `<audiobitrate>` `<channel>` `<filename>` `<ext>`。
* 不认识的变量原样保留；当前设置下为空的变量连同多余空格一起消失。
* 文件名中 Windows 不允许的字符会替换成 `-`。
* 只展开文件名部分，目录和扩展名按原样保留；批量模式不变（仍用 `%~nf`）。