![Axiom](images/axiom-logo-128.png)

# Axiom 社区维护版（Community Edition）

Windows 平台的 FFmpeg 图形界面。

> **社区维护分支说明**：本仓库延续 [MattMcManis/Axiom](https://github.com/MattMcManis/Axiom)（原仓库自 2021 年 11 月起再无提交，见上游 [#92](https://github.com/MattMcManis/Axiom/issues/92)）。本项目**与原作者无关，也未获原作者背书**。沿用上游的 GPL-3.0 许可证。
>
> English: [README.md](README.md)

[![Build](https://github.com/gyy147852qq-boop/Axiom/actions/workflows/build.yml/badge.svg)](https://github.com/gyy147852qq-boop/Axiom/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/gyy147852qq-boop/Axiom?include_prereleases)](https://github.com/gyy147852qq-boop/Axiom/releases)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

## 目录

* [简介](#简介)
* [2.0.0 更新了什么](#200-更新了什么)
* [输出文件名变量](#输出文件名变量)
* [VVC（H.266）libvvenc 输出](#vvc-h266-libvvenc-输出)
* [MOV 容器 ProRes 输出（未发布）](#mov-容器-prores-输出未发布)
* [重命名内嵌字幕标题（未发布）](#重命名内嵌字幕标题未发布)
* [MP2 音频输出](#mp2-音频输出)
* [简体中文界面](#简体中文界面)
* [下载](#下载)
* [安装](#安装)
* [FFmpeg](#ffmpeg)
* [构建](#构建)
* [已知问题](#已知问题)
* [路线图](#路线图)
* [致谢与许可](#致谢与许可)

## 简介

Axiom 生成 FFmpeg / FFprobe 命令脚本，由 [FFmpeg](https://www.ffmpeg.org) 执行转码、[FFprobe](https://ffmpeg.org/ffprobe.html) 分析媒体流。

支持输出 `webm`、`mp4`、`mkv`、`avi`、`ogv`、`gif`、`mp3`、`mp2`、`m4a`、`ogg`、`flac`、`wav`、`png`、`jpg`、`webp` 等格式。

![Axiom 界面截图](images/axiom.png)

### 功能

* 把 FFmpeg 的能力装进一个极简的 Windows 界面
* 任意媒体文件转多种格式
* 裁剪视频 / 音频时间线
* 画面缩放与标准宽高比
* 无损、固定质量、可变质量
* 自动质量与 Copy 模式
* 批量处理
* 视频转图片序列
* 自定义设置与预设
* 命令脚本生成器

## 2.0.0 更新了什么

首个社区维护版本（2026-12-24）。完整历史见 [CHANGELOG.md](CHANGELOG.md)。

### 构建与平台

* 目标框架从 .NET Framework 4.5 升级到 **.NET Framework 4.8**（仍是单文件绿色版 `Axiom.exe`）。
* 应用清单启用 Windows 10 / 11 `supportedOS` 声明与 PerMonitorV2 高 DPI 适配；150% 缩放下标签栏不再换行/被裁切（上游 #20）。
* 新增 GitHub Actions CI（`windows-latest` + MSBuild）：每次 push 与 PR 都会编译。
* 新增 tag 触发的 Release 工作流：自动打包绿色版 zip 并生成 SHA-256 校验值。

### 修复（来自上游未处理的 issue）

* **NVENC CQ 码率控制**：H.264 / HEVC NVENC 改用 NVENC 支持的参数（`-rc:v vbr -qmin 0 -cq:v ... -b:v ...`），不再输出 NVENC 会忽略的 `-crf`。（相关：上游 #42、#41）
* **批量模式码率计算溢出**：大批量计算改为 `%S/1000*8/%D*1000`，不再溢出。
* **自定义预设导入崩溃 / 校验顺序（上游 #103）**：预设中的 HW Accel、Decode、Transcode 会先于 `Video: Codec` 校验应用；遇到不可用的编码自动回退到有效值，不再崩溃。
* **自定义预设 Speed 读取（上游 #93）**：保存了自定义编码速度的预设现在能正确恢复并生成参数，不再停留在 `auto`。
* **UHD 优化预设的 libx265 颜色参数错误（上游 #94）**：改为 `colorprim=bt2020:transfer=bt2020-10:colormatrix=bt2020nc`，保留输入帧的 HDR10 色彩元数据。
* **CUVID 解码映射（上游 #41）**：解码器选择与 “HW Accel Transcode” 会跟随所选编码同步（如 x265 → hevc_nvenc）。

### 已确认无法复现

* **上游 #47**（选择 `mp4` 时音频编码下拉框被锁死为 `Copy`）：源码中实验性的自动 Copy 逻辑处于完全禁用状态；选择 `mp4` 时音频编码默认 `AAC` 且可正常切换。已在 `master`（146e70e）与本分支确认。

## 输出文件名变量

上游 issue [#50](https://github.com/MattMcManis/Axiom/issues/50)：在 **Output** 输出框的**文件名部分**写 `<变量>` 占位符，Axiom 生成输出路径时会按当前设置自动展开。

```
outfile <size> <vcodec> crf<crf> p-<preset> <acodec>.mp4
→ outfile 1080p x265 crf25 p-super-fast opus.mp4
```

| 变量 | 含义 |
| --- | --- |
| `<name>` `<inputext>` `<outputext>` | 源文件名（不含扩展名）、源扩展名、目标扩展名（不带点） |
| `<date>` `<time>` `<datetime>` `<timestamp>` | 生成脚本时的日期时间（`2026-12-24`、`21-30-05`、`2026-12-24 21-30-05`、`20261224-213005`） |
| `<vcodec>` `<vbitrate>` `<crf>` `<preset>` `<pixfmt>` `<size>` `<fps>` `<vsync>` `<hwaccel>` `<scaling>` `<pass>` | 当前视频设置（`x265`、`25`、`super-fast`、`1080p` 等） |
| `<acodec>` `<abitrate>` `<channels>` `<samplerate>` `<bitdepth>` | 当前音频设置（`opus`、`128k`、`2` 等） |

变量名不区分大小写，支持别名 `<videocodec>`、`<resolution>`、`<speed>`、`<audiocodec>`、`<filename>` 等；不认识的变量原样保留，空值连同多余空格一起消失，Windows 不允许的文件名字符替换为 `-`，批量模式（`%~nf`）不变。完整说明：[docs/output-filename-tokens.md](docs/output-filename-tokens.md)。
## MP4 与 WebM 的 AV1 输出

上游 issue [#86](https://github.com/MattMcManis/Axiom/issues/86)：**AV1** 现在除了 `mkv` 之外，也可以选择 `mp4` 和 `webm` 容器。

* 选择容器 `mp4` 或 `webm`，在 Video → Codec 中选择 **AV1**（`mp4` 开启 HW Accel → On 时也可选）。
* Axiom 会生成 FFmpeg 原生的 `libaom-av1` 编码器参数 `-strict -2`，并保留 CRF / CPU 速度选项，正常输出 `.mp4` 或 `.webm`。
* 默认编码保持不变：`mp4` 为 `x264`，`webm` 为 `VP8`。

## VVC（H.266）libvvenc 输出

上游 issue [#85](https://github.com/MattMcManis/Axiom/issues/85)：**VVC** 现在可以作为 `mkv` 和 `mp4` 容器的视频编码。

* 选择容器 `mkv` 或 `mp4`，在 Video → Codec 中选择 **VVC**（开启 HW Accel → On 时也会列出）。
* Axiom 会生成 FFmpeg 的 `libvvenc` 编码器参数：`-preset`（`Faster` … `Slower`，默认 `Medium`）、`-qp <value>` 和 `-pix_fmt yuv420p10le`。质量预设对应 QP 为 `Ultra 22 / High 27 / Medium 32 / Low 37 / Sub 42`；`Custom` 可输入任意 QP，`Auto` 使用 libvvenc 码率模式。
* VVC 需要带 `libvvenc` 的 FFmpeg 构建；`WebM` 和 `AVI` 不提供 VVC，现有默认编码保持不变。

## MOV 容器 ProRes 输出（未发布）

上游 issue [#62](https://github.com/MattMcManis/Axiom/issues/62)：**ProRes** 现在可以作为视频编码选择，Axiom 同时新增 **MOV** 容器，方便生成 ProRes 代理/中间文件。

* 选择容器 `mov`，在 Video → Codec 中选择 **ProRes**（开启 HW Accel → On 时也会列出）。MOV 的其他默认值仍为 `x264` + `AAC` + `MOV Text`。
* Axiom 会生成 FFmpeg 的 `prores_ks` 编码器参数，并用 `-profile:v` 对应 Quality 预设：`Proxy`、`LT`、`Standard`、`HQ`（默认）、`4444`、`4444xq`。ProRes 不使用 CRF 或码率模式，因此不会输出 `-crf` / `-b:v`。
* Pixel Format 可选 `auto`（默认）或 `yuv422p10le` / `yuv444p10le` / `yuva444p10le`，用于 10-bit / 带透明通道流程；`auto` 由 FFmpeg 按所选 profile 自动选择兼容格式。
* ProRes 需要带 `prores_ks` 编码器的 FFmpeg 构建；现有容器和默认编码保持不变。

## 重命名内嵌字幕标题（未发布）

上游 issue [#63](https://github.com/MattMcManis/Axiom/issues/63)：无需外部工具，重新封装时即可重命名 MKV/MP4 中已内嵌的字幕轨。

* 在 Subtitle 中选择字幕编码 `Copy`、Stream 选 `all`（保留内嵌字幕轨），再在 Subtitles 标签页填写 **Rename**。每行一条：`序号=标题`，例如 `0=Spanish`。
* 字幕轨序号从 0 开始，按 FFmpeg 检出的顺序对应；可选 ISO 639-2 三位语言代码：`序号=语言|标题`，例如 `1=spa|Spanish SDH`；未指定的轨道原有语言标签保持不变。
* Axiom 会生成 `-metadata:s:s:<序号> title="..."`（填写语言时追加 `language="..."`）。空行和以 `#` 开头的行会被忽略；输入框为空时生成命令与原来一致。
* 仅对内嵌字幕生效（Stream 选 `all`，字幕编码不是 `Burn`）；通过 External 添加外挂字幕并选 Stream `mux` 时，继续使用原有的 Title / Language 字段。

## 批量处理：保留文件夹结构
上游 issue [#102](https://github.com/MattMcManis/Axiom/issues/102)：批量模式现在可以把子文件夹结构原样复制到输出目录。

* 开启 Batch 后，在 **Settings（设置）→ App（应用）→ Preserve Folders（保留文件夹）** 勾选即可。
* CMD 与 PowerShell 批量脚本都会递归子文件夹（`for /r` / `Get-ChildItem -Recurse`），并在输出目录下重建相同的相对目录结构：`Input\movie.mp4`、`Input\series\ep1.mp4` 会输出为 `Output\movie.mp4`、`Output\series\ep1.mp4`。
* 不勾选时保持原来的单文件夹批量处理，不递归子文件夹。
* Axiom 启动 CMD 批量脚本时会启用延迟展开（`cmd.exe /v:on`）；PowerShell 通过 `Get-Item` 解析输入根目录，避免 8.3 短路径与长路径混用导致相对目录算错。
## 批量输入支持 UNC 路径

上游 issue [#29](https://github.com/MattMcManis/Axiom/issues/29)：CMD 批量脚本现在支持 `\\NAS\Movies` 这类 UNC 输入目录。

* 生成的 CMD 脚本改用 `pushd` 切换到输入目录，不再使用 `cd /d`；`cd /d` 会拒绝 UNC 路径（`CMD does not support UNC paths as current directories`），之前一个文件都不会处理。
* `pushd` 会为 UNC 路径临时映射盘符，而生成的 `for` 循环、ffmpeg `-i` 参数以及 **Preserve Folders（保留文件夹）** 的相对目录计算仍使用原始 UNC 路径。
* 本地磁盘输入路径与 PowerShell 批量脚本保持不变。
## MP4/MOV 字幕与音频流元数据

上游 issue [#76](https://github.com/MattMcManis/Axiom/issues/76)：把外挂字幕或音频混流进 `mp4` / `mov` 时，不再丢失视频、音频和字幕的元数据。

* 元数据统一用 `-map_metadata 0` 复制，去掉原来的 `-map_metadata:s:v 0` / `-map_metadata:s:a 0` / `-map_metadata:s:s 0` 流级映射（旧写法会把容器标题写进流名称，并丢掉语言标签）。
* 字幕和音频语言列表改为生成 ISO 639-2 三字母代码（`eng`、`nld`、`jpn` 等），MP4 的 `mov_text` 和音频流才能保存语言；原来的两字母代码会被忽略。
* 多条 `-map` 和 `-metadata:s:*` 之间用空格分隔，生成的单行命令不会再粘成 `-map 1:s?-map 2:s?`。
* 混流 `video.mkv` + `en.srt` + `nl.srt` 后的标签示例：视频 `language=eng`、音频 `language=eng`、字幕 0 `language=eng title="English"`、字幕 1 `language=nld title="Nederlands"`、容器 `title=...`。

## 视频降噪：atadenoise 预设

上游 issue [#73](https://github.com/MattMcManis/Axiom/issues/73)：**Denoise（降噪）** 滤镜新增 FFmpeg 时域降噪滤镜 **atadenoise** 的三档预设。

* 在 Filters（滤镜）→ Video（视频）→ Denoise（降噪）中选择 **atadenoise light / medium / strong**。
* 三档预设分别使用 5 / 9 / 15 帧平均并匹配亮度与色度阈值，生成 `-vf "atadenoise=..."`。
* 原有的 `nlmeans`、`hqdn3d`、`vaguedenoiser`、`removegrain` 预设保持不变。
## 3D 立体视频：stereo3d 预设

上游 issue [#31](https://github.com/MattMcManis/Axiom/issues/31)：Filters（滤镜）→ Video（视频）新增 **Stereo3D** 滤镜，支持常见的立体 3D 片源。

* 在 Filters（滤镜）→ Video（视频）→ Stereo3D 中选择 **SBS half RC**、**SBS full RC**、**TAB half RC**、**TAB full RC**、**SBS half left** 或 **SBS half right**。
* `SBS` 表示左右并排（side-by-side），`TAB` 表示上下并排（above-below）。**RC** 预设把半宽/半高或全宽/全高布局转成红青立体（红青重影），使用 FFmpeg 默认的 Dubois 算法：`stereo3d=in=sbs2l:out=arcd`、`in=sbsl:out=arcd`、`in=ab2l:out=arcd`、`in=abl:out=arcd`。
* **SBS half left** / **SBS half right** 则提取单眼作为普通 2D 画面（`stereo3d=in=sbs2l:out=ml` / `out=mr`）。
* 选择会随预设配置一起保存，原有滤镜保持不变。
## 帧插值：minterpolate 预设

上游 issue [#32](https://github.com/MattMcManis/Axiom/issues/32)：Filters（滤镜）→ Video（视频）新增 **Interpolate（插帧）** 滤镜，使用 FFmpeg 的 `minterpolate` 做运动补偿帧插值。

* 在 Filters（滤镜）→ Video（视频）→ Interpolate（插帧）中选择 **30 fps**、**60 fps** 或 **120 fps**。
* 每档生成 `-vf "minterpolate=fps=<帧率>:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1"`，把输出帧率变为目标帧率。
* 请把 Video → Frame Rate（帧率）保持为 **auto**，让插帧后的帧率传递到输出；`disabled`（默认）不添加滤镜，选择会随预设配置一起保存。
## 多声道音频下混预设

上游 issue [#70](https://github.com/MattMcManis/Axiom/issues/70)：**Filters（滤镜）→ Audio（音频）→ Downmix（下混）** 新增基于 FFmpeg `pan` 滤镜的防削波多声道下混预设。

* **7.1 to 5.1（7.1 转 5.1）**：把后置（`BL`/`BR`）与侧置（`SL`/`SR`）声道并入两个环绕声道：`pan=5.1|c0=c0|c1=c1|c2=c2|c3=c3|c4=0.5*c4+0.5*c6|c5=0.5*c5+0.5*c7`。需要 7.1 输入；Audio → Channel（声道）保持 `Source`。
* **Stereo Mix（立体声混音）**：把 5.1 下混为立体声（忽略 LFE，每个输出声道的系数之和为 1，避免削波），并追加 `aformat=channel_layouts=stereo`：
  * **Balanced（均衡）**：保持各声道平衡：`c0=0.3694*c0+0.2612*c2+0.3694*c4`，`c1=0.3694*c1+0.2612*c2+0.3694*c5`。
  * **Dialogue（对白）**：尽量突出中置声道：`c0=0.5*c0+0.5*c2`，`c1=0.5*c1+0.5*c2`。
  * **Mid（折中）**：介于均衡与对白之间：`c0=0.5*c0+0.4*c2+0.1*c4`，`c1=0.5*c1+0.4*c2+0.1*c5`。
  * **DPLII**：供 Dolby Pro Logic II 解码器还原的矩阵：`c0=0.3254*c0+0.2301*c2+0.2818*c4+0.1627*c5`，`c1=0.3254*c1+0.2301*c2-0.1627*c4-0.2818*c5`。
* 7.1 输入要转立体声时，同时启用 **7.1 to 5.1** 与一个 **Stereo Mix** 预设，滤镜按此顺序执行。两项默认均为 `disabled`，选择会随预设配置一起保存。
## 烧录内嵌字幕

上游 issue [#98](https://github.com/MattMcManis/Axiom/issues/98)：Subtitle Codec（字幕编码）选择 **Burn（烧录）** 时，Stream（字幕流）下拉框在 `external` 之外新增 `embedded 0` 至 `embedded 9`。

* 选择 `embedded 1` 表示烧录输入文件里的第 2 条字幕轨（索引从 0 开始，只统计字幕流）。
* 生成的 `-vf` 链会加入 `subtitles='<输入文件>':si=<索引>`，例如 `subtitles='C\:\\Videos\\movie.mkv':si=1`，无需再添加外挂字幕文件。
* 原有的外挂烧录保持不变：Stream 保持 `external`，照旧在 Mux 中添加字幕文件；`none` 不添加烧录滤镜。
* 内嵌烧录仅支持单文件模式，批量模式仍使用外挂字幕文件；选择会随预设配置一起保存。
## 批量字幕匹配

上游 issue [#67](https://github.com/MattMcManis/Axiom/issues/67)：批量模式现在可以自动烧录与每个视频文件名匹配的字幕。

* 开启 **Batch（批量）**，把 **Subtitle Codec（字幕编码）** 设为 **Burn（烧录）**，再勾选 **Subtitle（字幕）→ Batch Match（批量字幕匹配）**。
* **Suffix（后缀）** 留空时，`movie.mp4` 只匹配 `movie.ass`（不会匹配 `movie.eng.ass`）；填写 `.eng`（开头的点可省略）时匹配 `movie.eng.ass`。
* 扩展名按 `.ass`、`.srt`、`.ssa`、`.sub`、`.vtt` 的顺序查找，使用第一个存在的文件。
* **Folder（文件夹）** 留空则在视频所在目录查找；可填相对批量输入目录的子文件夹（如 `subs`）或绝对路径。
* 没有匹配字幕的视频仍会正常编码，滤镜自动回退为 `null`，保持 `-vf` 链合法。
* CMD 与 PowerShell 批量脚本均支持，可与 **Preserve Folders（保留文件夹）** 同时使用；三项设置随预设保存并已加入简体中文界面；单文件模式不变。
## 硬件编码器自定义 CRF

上游 issue [#77](https://github.com/MattMcManis/Axiom/issues/77)：硬件编码器选择 Quality **Custom**、Pass **CRF** 时，现在会使用你输入的 CRF 值。

* `HEVC NVENC` / `H264 NVENC`：生成 `-rc:v vbr -qmin 0 -cq:v <crf>`，仅在填写 **Bit Rate** 时追加 `-b:v <bitrate>`，不再出现由空的 `Custom` 预设行导致的非法 `-cq:v -b:v`。
* `H264 QSV` / `HEVC QSV`：生成 `-global_quality <crf>`（`H264 QSV` 仍保留 `-look_ahead 1`）。CRF 留空时使用填写的 Bit Rate。
* 内置质量预设（Ultra/High/Medium/Low/Sub）以及 libx264/libx265 行为保持不变。
## 自动检测裁剪黑边

上游 issue [#39](https://github.com/MattMcManis/Axiom/issues/39)：裁剪窗口新增 **自动检测（Auto Detect）** 按钮。

* 对所选输入视频的前 10 秒运行 FFmpeg `cropdetect=limit=24:round=2:reset=0`，把最后一条 `crop=宽:高:X:Y` 结果填入 Width、Height、X、Y（cropdetect 会把宽高取整为偶数）。
* 确认数值后照旧点击 **Set（设置）** 应用裁剪；自动检测本身不会直接启用裁剪。
* 仅支持单文件模式，使用内置或已配置的 `ffmpeg.exe`（`<auto>` 时回退到 PATH 中的 `ffmpeg`）。检测不到黑边时不会修改输入框。
## MP2 音频输出

上游 issue [#104](https://github.com/MattMcManis/Axiom/issues/104)：新增纯音频 **MP2** 输出容器（`.mp2`），与 `mp3`、`m4a`、`ogg` 并列。

* 在 **Audio** 分类下选择容器 `mp2`：媒体类型固定为 `Audio`，禁用视频（`-vn`），音频编码默认为 FFmpeg 内置 **MP2** 编码器（`-c:a mp2`）。
* 码率预设 `64`–`384` kbps（MPEG-1 Layer II 上限 384k）以及 **Custom**，使用 `-b:a <码率>k`；也支持 `Copy`。
* MP2 编码器只支持 CBR，VBR 复选框已禁用。
* `mpg` / `avi` 容器中的 MP2 音频保持不变。
* 生成示例：`ffmpeg -y -i song.m4a -vn -c:a mp2 -b:a 192k ... -f mp2 song.mp2`

## 简体中文界面

上游 issue [#100](https://github.com/MattMcManis/Axiom/issues/100)：Axiom 现已内置 **简体中文** 界面，无需额外下载语言包。

* 在 **Settings（设置）→ App（应用）→ Language（语言）** 中选择 **简体中文**，标签、选项卡、按钮和提示文字立即变为中文，无需重启；选择 **English** 即可切回英文。
* 选择结果保存在 xiom.conf（Language_SelectedItem=zh-CN），下次启动自动恢复；旧配置文件没有该项时默认英文。
* 主窗口和各辅助窗口约 230 条固定界面文字已翻译，运行时会变化的 Convert / Download、Sort / Inline 按钮文字也已翻译。
* 编码、容器、预设名称（webm、H.264、Copy、CRF、VBR 等）、FFmpeg 日志和错误对话框有意保留英文，便于与命令和文档对照；本地化不会改动绑定的 ViewModel 数据，中英文下生成的命令完全一致。
* 详细说明与实现： [docs/zh-cn-localization.md](docs/zh-cn-localization.md)。

## 下载

[**最新发布（Releases）**](https://github.com/gyy147852qq-boop/Axiom/releases)

| 文件 | 说明 |
| --- | --- |
| `Axiom-vX.Y.Z-win.zip` | 绿色版 Axiom（`Axiom.exe`、`Axiom.exe.config`、LICENSE、中英文 README）。**不含 FFmpeg** |
| `SHA256SUMS.txt` | zip 的 SHA-256 校验值 |

**运行要求**

* Windows 10 / 11
* [Microsoft .NET Framework 4.8](https://dotnet.microsoft.com/download/dotnet-framework/net48)
* FFmpeg（`ffmpeg.exe` 与 `ffprobe.exe`）——见 [FFmpeg](#ffmpeg)

## 安装

Axiom 是绿色软件，放在任意文件夹都能运行。

1. 从最新 Release 下载 `Axiom-vX.Y.Z-win.zip` 并解压到任意目录。
2. 下载一份较新的 Windows 版 FFmpeg（见 [FFmpeg](#ffmpeg)），把 `ffmpeg.exe` 与 `ffprobe.exe` 放进 `Axiom.exe` 同级的 `ffmpeg` 文件夹。
3. 运行 `Axiom.exe`（或创建桌面快捷方式）。Axiom 会自动识别同级 `ffmpeg` 目录。
4. FFmpeg 放在别处时，把它加入 Windows `PATH`，或在 Axiom 的 **Settings** 页手动指定路径。

原有的设置与预设（`config.ini`）读取位置不变；升级前建议先备份。

## FFmpeg

自 2.0.0 起社区版不再附带 FFmpeg 与 youtube-dl（自带的 youtube-dl 已多年未维护）。请从这里获取新版 Windows 版 FFmpeg：

* https://www.gyan.dev/ffmpeg/builds
* https://github.com/BtbN/FFmpeg-Builds/releases

本项目面向新版 FFmpeg（8.x / 9.x 系列）编写。FFmpeg 偶尔会移除旧参数；如生成的命令报 `Unrecognized option`，请把生成的命令与 FFmpeg 版本一起提 issue。

## 构建

需要 Visual Studio 2022 Build Tools（MSBuild 17）或更新版本 —— WPF + C# + XAML（.NET Framework 4.8）。

```bat
msbuild source\Axiom\Axiom.sln /p:Configuration=Release
```

产物：`source\Axiom\Axiom\bin\Release\Axiom.exe`。CI 在 `windows-latest` 上编译每次 push 与 PR。

## 已知问题

* 可执行文件没有代码签名，首次运行可能被 Windows SmartScreen 拦截（上游 #40）。请用同一 Release 里的 `SHA256SUMS.txt` 核对 zip 的 SHA-256。
* 软件内的“检查更新”仍读取上游的 `.version` 文件；本版本号是 `2.0.1-community`，因此不会提示更新。请到本仓库的 [Releases](https://github.com/gyy147852qq-boop/Axiom/releases) 获取新版本。
* 界面翻译目前仅提供英文与简体中文；编码/容器/选项的动态列表、FFmpeg 日志和错误对话框仍为英文。

## 路线图

* 更多界面语言（在英文与简体中文之外，欢迎社区贡献）
## 致谢与许可

* Axiom 原作者：Matt McManis（2017–2021），https://github.com/MattMcManis/Axiom
* 本社区分支继续以 **GNU General Public License v3.0** 开源，见 [LICENSE](LICENSE)。所有改动记录在 [CHANGELOG.md](CHANGELOG.md)。