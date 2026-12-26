![Axiom](images/axiom-logo-128.png)

# Axiom — Community Edition

An FFmpeg GUI for Windows.

> **Community-maintained fork.** This repository continues [MattMcManis/Axiom](https://github.com/MattMcManis/Axiom), which has had no commits since November 2021 (see upstream [#92](https://github.com/MattMcManis/Axiom/issues/92)). It is **not affiliated with or endorsed by the original author**. Licensed under GPL-3.0, same as upstream.
>
> 中文说明：[README.zh-CN.md](README.zh-CN.md)

[![Build](https://github.com/gyy147852qq-boop/Axiom/actions/workflows/build.yml/badge.svg)](https://github.com/gyy147852qq-boop/Axiom/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/gyy147852qq-boop/Axiom?include_prereleases)](https://github.com/gyy147852qq-boop/Axiom/releases)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

## Contents

* [Overview](#overview)
* [What's new in 2.0.0](#whats-new-in-200)
* [Output filename variables](#output-filename-variables)
* [VVC (H.266) output with libvvenc](#vvc-h266-output-with-libvvenc)
* [ProRes output in MOV (unreleased)](#prores-output-in-mov-unreleased)
* [Rename embedded subtitle titles (unreleased)](#rename-embedded-subtitle-titles-unreleased)
* [MP2 audio output](#mp2-audio-output)
* [Simplified Chinese UI](#simplified-chinese-ui)
* [Downloads](#downloads)
* [Installation](#installation)
* [FFmpeg](#ffmpeg)
* [Build](#build)
* [Known issues](#known-issues)
* [Roadmap](#roadmap)
* [Credits and license](#credits-and-license)

## Overview

Axiom generates command scripts to be processed by the multimedia encoder [FFmpeg](https://www.ffmpeg.org) and the streams analyzer [FFprobe](https://ffmpeg.org/ffprobe.html).

Convert to `webm`, `mp4`, `mkv`, `avi`, `ogv`, `gif`, `mp3`, `mp2`, `m4a`, `ogg`, `flac`, `wav`, `png`, `jpg`, `webp` and more.

![Axiom screenshot](images/axiom.png)

### Features

* The power of FFmpeg in a minimal Windows interface
* Convert any media file to multiple formats
* Cut video and audio timeline
* Resize video to standard aspect ratios
* Lossless, constant and variable quality
* Auto-quality and copy modes
* Advanced batch processing
* Video to image sequence
* Custom user-defined settings and presets
* Command script generator

## What's new in 2.0.0

First community maintenance release (2026-12-24). Full history: [CHANGELOG.md](CHANGELOG.md).

### Build and platform

* Retargeted from .NET Framework 4.5 to **.NET Framework 4.8** (still a single portable `Axiom.exe`).
* Enabled the Windows 10 / 11 `supportedOS` entry and PerMonitorV2 high-DPI awareness in the application manifest; tab layout no longer wraps/clips at 150% display scaling (upstream #20).
* Added GitHub Actions CI (`windows-latest` + MSBuild): every push and pull request is built.
* Added a tag-driven release workflow that builds the portable zip and its SHA-256 checksum.

### Fixed from upstream's open issue tracker

* **NVENC CQ rate control** — H.264/HEVC NVENC now emit valid NVENC flags (`-rc:v vbr -qmin 0 -cq:v ... -b:v ...`) instead of `-crf`, which NVENC ignores. (Related: upstream #42, #41.)
* **Batch auto bit rate overflow** — the batch bit rate calculation no longer overflows on large inputs (now `%S/1000*8/%D*1000`).
* **Custom preset import crash / validation order (upstream #103)** — HW Accel, Decode and Transcode options from a preset are applied before `Video: Codec` is validated, and an unavailable codec falls back to a valid one instead of crashing.
* **Custom preset "Speed" loading (upstream #93)** — a preset saved with a custom encode speed now restores and emits it instead of silently keeping `auto`.
* **Invalid libx265 color options in the UHD optimize preset (upstream #94)** — uses `colorprim=bt2020:transfer=bt2020-10:colormatrix=bt2020nc`; HDR10 color metadata from input frames is preserved.
* **CUVID decode mapping (upstream #41)** — decoder selection and the "HW Accel Transcode" option stay in sync with the chosen codec (e.g. x265 → hevc_nvenc).

### Confirmed not reproducible on current code

* **Upstream #47** (audio codec box locked to `Copy` when choosing `mp4`): the experimental auto-copy feature is fully disabled in the source; selecting `mp4` sets audio codec to `AAC` and the control stays editable. Verified on `master` (146e70e) and this branch.

## Output filename variables

Upstream issue [#50](https://github.com/MattMcManis/Axiom/issues/50): write `<token>` placeholders in the file name part of the **Output** box and Axiom fills them from your current settings when it generates the output path.

```
outfile <size> <vcodec> crf<crf> p-<preset> <acodec>.mp4
→ outfile 1080p x265 crf25 p-super-fast opus.mp4
```

| Tokens | Meaning |
| --- | --- |
| `<name>` `<inputext>` `<outputext>` | source file name without extension, source extension, target extension (no dots) |
| `<date>` `<time>` `<datetime>` `<timestamp>` | date / time the script is generated (`2026-12-24`, `21-30-05`, `2026-12-24 21-30-05`, `20261224-213005`) |
| `<vcodec>` `<vbitrate>` `<crf>` `<preset>` `<pixfmt>` `<size>` `<fps>` `<vsync>` `<hwaccel>` `<scaling>` `<pass>` | video settings as selected (`x265`, `25`, `super-fast`, `1080p`, …) |
| `<acodec>` `<abitrate>` `<channels>` `<samplerate>` `<bitdepth>` | audio settings as selected (`opus`, `128k`, `2`, …) |

Token names are case-insensitive; aliases such as `<videocodec>`, `<resolution>`, `<speed>`, `<audiocodec>` and `<filename>` are accepted. Unknown tokens are kept as written, empty tokens vanish with their surrounding spaces, unsafe file name characters become `-`, and batch mode (`%~nf`) is unchanged. Full reference: [docs/output-filename-tokens.md](docs/output-filename-tokens.md).
## AV1 output in MP4 and WebM

Upstream issue [#86](https://github.com/MattMcManis/Axiom/issues/86): **AV1** is now selectable for `mp4` and `webm` containers, not only `mkv`.

* Pick container `mp4` or `webm`, then choose **AV1** under Video → Codec (or with HW Accel → On for `mp4`).
* Axiom emits FFmpeg's native `libaom-av1` encoder with `-strict -2` plus the usual CRF / CPU-speed options, writing real `.mp4` or `.webm` output.
* Default codecs are unchanged: `x264` for `mp4`, `VP8` for `webm`.

## VVC (H.266) output with libvvenc

Upstream issue [#85](https://github.com/MattMcManis/Axiom/issues/85): **VVC** is now selectable as a video codec for `mkv` and `mp4`.

* Pick container `mkv` or `mp4`, then choose **VVC** under Video → Codec (also listed with HW Accel → On).
* Axiom emits FFmpeg's `libvvenc` encoder with `-preset` (`Faster` … `Slower`, default `Medium`), `-qp <value>` and `-pix_fmt yuv420p10le`. Quality presets map to QP `Ultra 22 / High 27 / Medium 32 / Low 37 / Sub 42`; `Custom` accepts your own QP and `Auto` uses libvvenc bitrate mode.
* VVC requires an FFmpeg build with `libvvenc`. `WebM` and `AVI` do not offer VVC, and existing codec defaults are unchanged.

## ProRes output in MOV (unreleased)

Upstream issue [#62](https://github.com/MattMcManis/Axiom/issues/62): **ProRes** is now selectable as a video codec, and Axiom adds a **MOV** container for ProRes proxy/intermediate files.

* Pick container `mov`, then choose **ProRes** under Video → Codec (also listed with HW Accel → On). Other MOV defaults stay `x264` + `AAC` + `MOV Text`.
* Axiom emits FFmpeg's `prores_ks` encoder with `-profile:v` from the Quality presets: `Proxy`, `LT`, `Standard`, `HQ` (default), `4444` and `4444xq`. There is no CRF or bitrate mode, so `-crf` / `-b:v` are not emitted.
* Pixel Format can be `auto` (default) or `yuv422p10le` / `yuv444p10le` / `yuva444p10le` for 10-bit / alpha workflows; `auto` lets FFmpeg pick a compatible format for the selected profile.
* ProRes requires an FFmpeg build with the `prores_ks` encoder. Existing containers and codec defaults are unchanged.

## Rename embedded subtitle titles (unreleased)

Upstream issue [#63](https://github.com/MattMcManis/Axiom/issues/63): embedded subtitle tracks in MKV/MP4 can be renamed while remuxing without an external tool.

* Under Subtitle, choose Subtitle Codec `Copy` and Stream `all` (keep the embedded tracks), then fill **Rename** on the Subtitles tab. One entry per line: `INDEX=Title`, for example `0=Spanish`.
* Track indexes are zero-based in the order reported by FFmpeg. An optional ISO 639-2 language code can be set with `INDEX=lang|Title`, for example `1=spa|Spanish SDH`; original language tags on other tracks are preserved.
* Axiom emits `-metadata:s:s:<index> title="..."` (and `language="..."` when given). Blank lines and lines starting with `#` are ignored; with the box empty, the generated command is unchanged.
* This applies to embedded tracks (`Stream` all, Subtitle Codec not `Burn`). Adding external subtitle files with Stream `mux` keeps using the existing Title / Language fields.

## Batch: preserve folder structure
Upstream issue [#102](https://github.com/MattMcManis/Axiom/issues/102): batch mode can now mirror subfolders into the output folder.

* Enable **Settings → App → Preserve Folders** while Batch is on.
* Both CMD and PowerShell batch scripts recurse into every subfolder (`for /r` / `Get-ChildItem -Recurse`) and recreate the same relative folder tree under the output folder, so `Input\movie.mp4`, `Input\series\ep1.mp4` become `Output\movie.mp4`, `Output\series\ep1.mp4`.
* With the option off, batch mode stays the same non-recursive single-folder scan.
* Axiom launches CMD batch scripts with delayed expansion (`cmd.exe /v:on`) in this mode; PowerShell resolves the input root with `Get-Item` so 8.3 short paths and long paths map to the same relative folder.
## Batch input on UNC paths

Upstream issue [#29](https://github.com/MattMcManis/Axiom/issues/29): CMD batch scripts now accept UNC input folders such as `\\NAS\Movies`.

* The generated CMD script changes to the input folder with `pushd` instead of `cd /d`; `cd /d` refuses UNC paths (`CMD does not support UNC paths as current directories`), so nothing was processed before.
* `pushd` maps a temporary drive for UNC paths while the generated `for` loops, ffmpeg `-i` arguments and **Preserve Folders** relative-folder logic keep using the original UNC paths.
* Local drive input paths and PowerShell batch scripts are unchanged.
## Subtitle and audio stream metadata in MP4/MOV

Upstream issue [#76](https://github.com/MattMcManis/Axiom/issues/76): muxing external subtitles or audio into `mp4` / `mov` no longer drops the video, audio and subtitle metadata.

* Metadata is now copied with `-map_metadata 0` instead of stream-specific `-map_metadata:s:v 0` / `-map_metadata:s:a 0` / `-map_metadata:s:s 0` maps, which copied the container title into stream names and dropped language tags.
* Subtitle and audio language lists now emit ISO 639-2 three-letter codes (`eng`, `nld`, `jpn`, …) that MP4 `mov_text` and audio streams store, instead of two-letter codes that were silently ignored.
* Multiple `-map` and `-metadata:s:*` options are separated by spaces, so the generated inline command no longer joins them as `-map 1:s?-map 2:s?`.
* Example output tags after muxing `video.mkv` + `en.srt` + `nl.srt`: video `language=eng`, audio `language=eng`, subtitle 0 `language=eng title="English"`, subtitle 1 `language=nld title="Nederlands"`, container `title=...`.

## Video Denoise: atadenoise presets

Upstream issue [#73](https://github.com/MattMcManis/Axiom/issues/73): the **Denoise** video filter also offers FFmpeg's temporal **atadenoise** filter in three presets.

* Pick **atadenoise light**, **atadenoise medium** or **atadenoise strong** under Filters → Video → Denoise.
* The presets average 5 / 9 / 15 frames with matching luma and chroma thresholds, emitted as `-vf "atadenoise=..."`.
* Existing `nlmeans`, `hqdn3d`, `vaguedenoiser` and `removegrain` presets are unchanged.
## Stereoscopic 3D filter: stereo3d presets

Upstream issue [#31](https://github.com/MattMcManis/Axiom/issues/31): the **Stereo3D** video filter is now available under Filters → Video for common stereoscopic 3D inputs.

* Pick **SBS half RC**, **SBS full RC**, **TAB half RC**, **TAB full RC**, **SBS half left** or **SBS half right** under Filters → Video → Stereo3D.
* `SBS` means side-by-side and `TAB` means top-and-bottom (above-below). The **RC** presets convert either half or full layouts to a red/cyan anaglyph using FFmpeg's default Dubois method (`stereo3d=in=sbs2l:out=arcd`, `in=sbsl:out=arcd`, `in=ab2l:out=arcd`, `in=abl:out=arcd`).
* **SBS half left** / **SBS half right** extract a single eye as mono (`stereo3d=in=sbs2l:out=ml` / `out=mr`).
* The selection is saved with profiles, and existing filters are unchanged.
## Frame interpolation: minterpolate presets

Upstream issue [#32](https://github.com/MattMcManis/Axiom/issues/32): the **Interpolate** filter under Filters → Video adds motion-compensated frame interpolation using FFmpeg's `minterpolate`.

* Pick **30 fps**, **60 fps** or **120 fps** under Filters → Video → Interpolate.
* Each preset emits `-vf "minterpolate=fps=<rate>:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1"` and changes the output frame rate to the chosen target.
* Leave Video → Frame Rate on **auto** so the interpolated frame rate reaches the output; `disabled` (default) adds no filter, and the selection is saved with profiles.
## Multichannel audio downmix presets

Upstream issue [#70](https://github.com/MattMcManis/Axiom/issues/70): **Filters → Audio → Downmix** adds clip-safe multichannel downmix presets using FFmpeg's `pan` filter.

* **7.1 to 5.1** folds the rear (`BL`/`BR`) and side (`SL`/`SR`) channels into the two surround channels: `pan=5.1|c0=c0|c1=c1|c2=c2|c3=c3|c4=0.5*c4+0.5*c6|c5=0.5*c5+0.5*c7`. It requires a 7.1 input; leave Audio → Channel on `Source`.
* **Stereo Mix** downmixes 5.1 to stereo (LFE ignored, coefficients sum to 1 per channel to avoid clipping) and appends `aformat=channel_layouts=stereo`:
  * **Balanced** — preserves the balance between all channels: `c0=0.3694*c0+0.2612*c2+0.3694*c4`, `c1=0.3694*c1+0.2612*c2+0.3694*c5`.
  * **Dialogue** — maximizes the center channel: `c0=0.5*c0+0.5*c2`, `c1=0.5*c1+0.5*c2`.
  * **Mid** — intermediate mix: `c0=0.5*c0+0.4*c2+0.1*c4`, `c1=0.5*c1+0.4*c2+0.1*c5`.
  * **DPLII** — Dolby Pro Logic II matrix for a DPLII decoder: `c0=0.3254*c0+0.2301*c2+0.2818*c4+0.1627*c5`, `c1=0.3254*c1+0.2301*c2-0.1627*c4-0.2818*c5`.
* For 7.1 → stereo enable both **7.1 to 5.1** and a **Stereo Mix** preset; filters run in that order. Both are `disabled` by default and saved with profiles.
## Burn embedded subtitles

Upstream issue [#98](https://github.com/MattMcManis/Axiom/issues/98): when Subtitle Codec is **Burn**, the Stream dropdown now lists `embedded 0` through `embedded 9` next to `external`.

* Pick `embedded 1` to burn the second subtitle track inside the input file (the index is zero-based, counted only among subtitle streams).
* It emits `subtitles='<input file>':si=<index>` in the `-vf` chain, e.g. `subtitles='C\:\\Videos\\movie.mkv':si=1`, so no external subtitle file has to be added.
* External Burn is unchanged: keep Stream on `external` and add subtitle files under Mux as before. `none` adds no burn filter.
* Embedded burn works in single-file mode only; batch mode keeps using external subtitle files. The selection is saved with profiles.
## Batch subtitle matching

Upstream issue [#67](https://github.com/MattMcManis/Axiom/issues/67): batch mode can now automatically burn the subtitle file that matches each video's file name.

* Turn **Batch** on, set **Subtitle Codec** to **Burn**, then check **Subtitle → Batch Match**.
* Leave **Suffix** empty to match `movie.mp4` with `movie.ass` only; enter `.eng` (a leading dot is optional) to match `movie.eng.ass`.
* Extensions are checked in order `.ass`, `.srt`, `.ssa`, `.sub`, `.vtt`; the first existing file wins.
* Leave **Folder** empty to look next to each video, enter a relative folder such as `subs` (resolved against the batch input folder) or an absolute path.
* Videos with no matching subtitle are still encoded; their filter falls back to `null` so the `-vf` chain stays valid.
* Works in CMD and PowerShell batch scripts, with or without **Preserve Folders**. The three options are saved in profiles and localized in the Simplified Chinese UI; single-file mode is unchanged.
## Hardware encoder Custom CRF

Upstream issue [#77](https://github.com/MattMcManis/Axiom/issues/77): choosing Quality **Custom** with Pass **CRF** on a hardware encoder now uses the CRF value you enter.

* `HEVC NVENC` / `H264 NVENC`: emits `-rc:v vbr -qmin 0 -cq:v <crf>` and appends `-b:v <bitrate>` only when **Bit Rate** is filled, instead of the malformed `-cq:v -b:v` that came from the empty `Custom` preset row.
* `H264 QSV` / `HEVC QSV`: emits `-global_quality <crf>` (`H264 QSV` also keeps `-look_ahead 1`). If CRF is left blank, the entered Bit Rate is used.
* Built-in presets (Ultra/High/Medium/Low/Sub) and libx264/libx265 behavior are unchanged.
## Auto-detect crop borders

Upstream issue [#39](https://github.com/MattMcManis/Axiom/issues/39): the Crop window now has an **Auto Detect** button.

* It runs FFmpeg `cropdetect=limit=24:round=2:reset=0` over the first 10 seconds of the selected input video and fills Width, Height, X and Y with the last detected `crop=W:H:X:Y` result (rounded to even dimensions by cropdetect).
* Review the values and click **Set** to apply the crop as before; Auto Detect does not enable cropping by itself.
* Works in single-file mode with the bundled or configured `ffmpeg.exe` (`<auto>` falls back to `ffmpeg` on PATH). If no black borders can be detected, the fields are left unchanged.
## MP2 audio output

Upstream issue [#104](https://github.com/MattMcManis/Axiom/issues/104): **MP2** is now available as an audio-only output container (`.mp2`), next to `mp3`, `m4a` and `ogg`.

* Pick container `mp2` under **Audio**: media type is set to `Audio`, video is disabled (`-vn`) and the audio codec defaults to FFmpeg's native **MP2** encoder (`-c:a mp2`).
* Bit rate presets from `64` to `384` kbps (the MPEG-1 Layer II maximum) plus **Custom**, emitted as `-b:a <rate>k`; `Copy` is also available.
* MP2 is a CBR-only encoder, so the VBR checkbox is disabled for it.
* MP2 audio inside `mpg` and `avi` containers keeps working as before.
* Example: `ffmpeg -y -i song.m4a -vn -c:a mp2 -b:a 192k ... -f mp2 song.mp2`

## Simplified Chinese UI

Upstream issue [#100](https://github.com/MattMcManis/Axiom/issues/100): Axiom now has a built-in **简体中文** interface, no extra downloads needed.

* Go to **Settings → App → Language** and pick **简体中文** — labels, tabs, buttons and tooltips switch to Chinese immediately, no restart required. Pick **English** to switch back.
* The choice is saved in xiom.conf (Language_SelectedItem=zh-CN) and restored on the next start. Old configs without the key load as English.
* About 230 fixed XAML strings across the main window and auxiliary windows are translated, plus the dynamic Convert / Download and Sort / Inline button labels.
* Codec, container and preset names (webm, H.264, Copy, CRF, VBR, ...), FFmpeg logs and error dialogs stay in English so they still match the commands and documentation. Data-bound ViewModel values are never modified, so output commands are identical in both languages.
* Details and implementation notes: [docs/zh-cn-localization.md](docs/zh-cn-localization.md).

## Downloads

[**Latest Release**](https://github.com/gyy147852qq-boop/Axiom/releases)

| Asset | Description |
| --- | --- |
| `Axiom-vX.Y.Z-win.zip` | Portable Axiom build (`Axiom.exe`, `Axiom.exe.config`, LICENSE, READMEs). **Does not include FFmpeg.** |
| `SHA256SUMS.txt` | SHA-256 checksum of the zip. |

**Requirements**

* Windows 10 or 11
* [Microsoft .NET Framework 4.8](https://dotnet.microsoft.com/download/dotnet-framework/net48)
* FFmpeg (`ffmpeg.exe` and `ffprobe.exe`) — see [FFmpeg](#ffmpeg)

## Installation

Axiom is portable and can be run from any folder.

1. Download `Axiom-vX.Y.Z-win.zip` from the latest release and extract it to a folder of your choice.
2. Download a recent Windows FFmpeg build (see [FFmpeg](#ffmpeg)) and put `ffmpeg.exe` and `ffprobe.exe` into an `ffmpeg` folder next to `Axiom.exe`.
3. Run `Axiom.exe` (or create a Desktop shortcut). Axiom automatically detects the `ffmpeg` folder next to it.
4. If FFmpeg lives elsewhere, add it to the Windows `PATH` or set its path in the Axiom **Settings** tab.

Your existing Axiom settings and presets (`config.ini`) are read from the same location as before; back it up before upgrading.

## FFmpeg

Since 2.0.0 the community build no longer bundles FFmpeg or youtube-dl (the bundled youtube-dl has been unmaintained for years). Get a fresh Windows build from:

* https://www.gyan.dev/ffmpeg/builds
* https://github.com/BtbN/FFmpeg-Builds/releases

This build is written for current FFmpeg releases (the FFmpeg 8.x / 9.x line). FFmpeg occasionally removes legacy options; if a generated command fails with `Unrecognized option`, please open an issue with the generated command and your FFmpeg version.

## Build

Visual Studio 2022 Build Tools (MSBuild 17) or newer — WPF, C#, XAML (.NET Framework 4.8).

```bat
msbuild source\Axiom\Axiom.sln /p:Configuration=Release
```

Output: `source\Axiom\Axiom\bin\Release\Axiom.exe`. CI builds every push and pull request on `windows-latest`.

## Known issues

* The executable is not code-signed; Windows SmartScreen may warn on first run (upstream #40). Compare the SHA-256 of the downloaded zip with `SHA256SUMS.txt` from the same release.
* The in-app update check still reads upstream's `.version` file. Because this build reports `2.0.1-community`, it will not offer an update; get new versions from this repository's [Releases](https://github.com/gyy147852qq-boop/Axiom/releases).
* Translations are currently provided for English and Simplified Chinese only; dynamic codec/container/option lists, FFmpeg logs and error dialogs remain English.

## Roadmap

* More interface languages beyond English and Simplified Chinese (community contributions welcome)
## Credits and license

* Axiom was created by Matt McManis (2017–2021): https://github.com/MattMcManis/Axiom
* This community fork continues the original code under the **GNU General Public License v3.0**; see [LICENSE](LICENSE). All modifications are documented in [CHANGELOG.md](CHANGELOG.md).