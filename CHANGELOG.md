# Changelog

Axiom FFmpeg UI

## [Unreleased]

### Added
- Animated GIF output (upstream #90): the container list now includes `gif` under Video. Selecting `gif` wires the container to FFmpeg's built-in `gif` encoder (`-c:v gif -f gif`) with Audio and Subtitle fixed to `None` (`-an -sn`), a single `Auto` quality that emits no unsupported `-crf` / `-b:v` / `-q:v` options, and GIF-compatible pixel formats `auto` / `rgb8` / `bgr8` / `gray`. Previously `gif` was listed as a video format but had no container configuration, so the previous container's codec (for example `libx264`) was kept and FFmpeg exited with an error when writing `.gif`
- `tests/gif-animation-support.ps1`: regression checks for the GIF container, codec class, format controls, generated command and a real FFmpeg GIF encode verified with ffprobe
- ProRes video codec and MOV container (upstream #62): select container `mov` and Video → Codec `ProRes` (also in the HW Accel On list); emits `prores_ks` with `-profile:v` from Quality presets `Proxy`, `LT`, `Standard`, `HQ` (default), `4444`, `4444xq` and optional Pixel Format `auto` / `yuv422p10le` / `yuv444p10le` / `yuva444p10le`; no `-crf` / `-b:v` is emitted. MOV defaults stay `x264` + `AAC` + `MOV Text`, and existing containers are unchanged
- Rename embedded subtitle titles (upstream #63): with Subtitle Codec `Copy` and Stream `all`, the Subtitle → `Rename` box accepts one `INDEX=Title` entry per line (optional `INDEX=lang|Title` with an ISO 639-2 code) and emits `-metadata:s:s:<index> title="..."` / `language="..."` while remuxing embedded tracks. Blank lines and `#` comments are ignored, an empty box leaves the generated command unchanged, and external subtitle metadata (Stream `mux`) is untouched
- `tests/subtitle-rename-embedded.ps1`: regression checks for embedded subtitle rename parsing, UI enable state, generated `-metadata:s:s:` arguments and a real FFmpeg remux with ffprobe verification of title/language on two tracks

### Fixed
- Stream copy cutting with Start/End cut times (upstream #68): selecting Video Codec `Copy` together with Cut emitted output-side `-ss <start> -to <end>`; FFmpeg 8 exits 0 but writes an empty file (262 bytes, duration N/A). Stream copy now passes `-ss` before `-i` and `-t <end - start>` instead of output-side `-to`, while re-encoding keeps the existing output-side `-ss/-to` behavior. `tests/cut-stream-copy.ps1` checks the generated commands and runs a real FFmpeg stream-copy cut and re-encode cut verified with ffprobe
- Locale-sensitive FFmpeg arguments (upstream #58): FFmpeg filter and bitrate arguments were parsed and formatted with the current regional culture, so systems with a comma decimal separator (for example de-DE) generated invalid values such as `-ss 0,333667...`, `eq=brightness=0,25:...`, `reds=0,25`, `volume=7.55` and `acontrast=12,5` (FFmpeg exit -22). Frame cutting (`FramesToDecimal`), Speed, audio filters (`volume`, `acontrast`, `extrastereo`, `atempo`), video EQ and selective color, audio/video auto bitrate calculators and the CRF textbox/slider handlers now parse and format decimal values with `CultureInfo.InvariantCulture` (while still accepting local comma input where users type numbers). `tests/locale-invariant-args.ps1` checks the generated command under `de-DE` and runs a real FFmpeg encode

## [2.0.1] - Dec 26, 2026 — Community Edition

### Added
- VVC (H.266) video codec in MKV and MP4 containers (upstream #85): select `VVC` under Video → Codec for `mkv` or `mp4` (also in the HW Accel On list); emits `libvvenc` with `-preset` (`Faster` … `Slower`, default `Medium`), `-qp <value>` from the Quality presets (`Ultra 22`, `High 27`, `Medium 32`, `Low 37`, `Sub 42`) or `Custom`, and `-pix_fmt yuv420p10le`. `Auto` uses libvvenc bitrate mode; no generic 2-Pass is offered; VVC uses even `-2` auto scale dimensions. `WebM`/`AVI` do not offer VVC, and existing codec defaults are unchanged
- Batch subtitle matching (upstream #67): with Batch on, Subtitle Codec `Burn` and Subtitle → `Batch Match` checked, each video is paired with `<video>[.<suffix>].ass/.srt/.ssa/.sub/.vtt` in the optional `Folder` (empty = next to the video, relative = under the batch input folder, or absolute path). Suffix is optional (`.eng` or `eng`; empty matches only `<video>.ass`). Videos without a matching subtitle are still encoded with a `null` filter placeholder; both CMD and PowerShell batch scripts support it, with or without Preserve Folders, and the options are saved in profiles and localized in Simplified Chinese
- Auto-detect crop borders (upstream #39): the Crop window now has an `Auto Detect` button that runs FFmpeg `cropdetect=limit=24:round=2:reset=0` on the first 10 seconds of the input file and fills Width/Height/X/Y with the last `crop=W:H:X:Y` result; review the values and click `Set` to apply. Single-file mode only, uses the bundled/configured ffmpeg or falls back to `ffmpeg` on PATH; localized as `自动检测` in the Simplified Chinese UI
- Burn embedded subtitles (upstream #98): with Subtitle Codec `Burn`, the Stream selector now includes `embedded 0` to `embedded 9`; choosing one emits `subtitles='<input file>':si=<index>` (zero-based subtitle stream index) and burns that internal track without adding an external subtitle file; external Burn is unchanged, embedded burn is single-file only, and the selection is stored in profiles
- Multichannel audio downmix presets (upstream #70): Filters → Audio → Downmix adds `7.1 to 5.1` (`pan=5.1` folding rear/side into surrounds) and a `Stereo Mix` selector for 5.1 → stereo with `Balanced`, `Dialogue`, `Mid` and `DPLII` presets (LFE ignored, coefficients sum to 1 per channel, `aformat=channel_layouts=stereo`); both are disabled by default, run in order for 7.1 → stereo, are stored in profiles and are localized as `下混` / `7.1 转 5.1` / `立体声混音` in the Simplified Chinese UI
- Frame interpolation `minterpolate` presets (upstream #32): Filters → Video now includes an Interpolate selector with `30 fps`, `60 fps` and `120 fps` motion-compensated presets (`minterpolate=fps=<rate>:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1`); leave Video → Frame Rate on auto so the interpolated rate reaches the output; the selection is stored in profiles and localized as `插帧` in the Simplified Chinese UI
- Stereoscopic 3D video filter `stereo3d` (upstream #31): Filters → Video now includes a Stereo3D selector with six presets — `SBS half RC`, `SBS full RC`, `TAB half RC`, `TAB full RC` (red/cyan Dubois anaglyph via `in=sbs2l` / `sbsl` / `ab2l` / `abl` and `out=arcd`) and `SBS half left` / `SBS half right` (mono eye extraction via `out=ml` / `mr`); the selection is stored in profiles and localized as `3D立体` in the Simplified Chinese UI
- Denoise video filter `atadenoise` presets (upstream #73): Filters → Video → Denoise now includes `atadenoise light`, `atadenoise medium` and `atadenoise strong` (`s=5/9/15` frames with matching `0a/0b/1a/1b/2a/2b` thresholds); existing `nlmeans`, `hqdn3d`, `vaguedenoiser` and `removegrain` presets are unchanged
- Output filename variables (upstream #50): `<size>`, `<vcodec>`, `<crf>`, `<preset>`, `<acodec>`, `<date>` and more are expanded in the output file name from the current settings; see `docs/output-filename-tokens.md`
- MP2 audio-only output container (upstream #104): select `mp2` under Audio for `-c:a mp2` with 64-384 kbps bit rate presets, Custom and Copy; adds the `-f mp2` muxer, `.mp2` output path and Save dialog filter, metadata/chapter stream maps, and input detection for `.mp2` files
- Simplified Chinese UI (upstream #100): pick `简体中文` under Settings → App → Language to translate labels, tabs, buttons and tooltips at runtime without restarting; pick `English` to switch back; choice is stored as `Language_SelectedItem=zh-CN` in `axiom.conf`; see `docs/zh-cn-localization.md`
- AV1 video codec in MP4 and WebM containers (upstream #86): select AV1 under Video → Codec for `mp4` (also in the HW Accel On list) and `webm`; emits `libaom-av1 -strict -2` with the normal AV1 CRF/CPU-speed options; existing `mkv` AV1 and default `x264`/`VP8` selections are unchanged
- Batch "Preserve Folders" option (upstream #102): check Settings → App → Preserve Folders while Batch is on to recurse into subfolders and recreate the relative folder tree under the output folder. Both CMD (`for /r` + delayed-expansion relative directory + `md`) and PowerShell (`Get-ChildItem -Recurse` + `$relativeDir` / `$outputSubDir` + `New-Item`) batch scripts support it; with the option off the generated scripts are unchanged. Axiom launches CMD with `/v:on` only in this mode
- `tests/*.ps1`: reflection-based regression checks (locale-invariant FFmpeg arguments under de-DE, output filename tokens, MP2 audio output, batch preserve folder structure, batch UNC input, AV1 container support, VVC codec support, ProRes codec and MOV container support, x265 UHD `-x265-params` merge, HEVC QSV/AMF UHD color options, hardware encoder level/profile/pixel format, hardware encoder Color Matrix `-colorspace` mapping, hardware encoder Blu-ray Optimize presets / x264 Blu-ray `-x264-params` merge, hardware encoder Tune lists, hardware encoder Custom CRF, hardware encoder Profile lists, x265 Lossless + UHD profile conflict, color option static cache reset, Simplified Chinese localization, numpad keys in number-only fields, `OutputPath()`, subtitle/audio metadata in MP4/MOV muxing, `atadenoise` denoise presets, `stereo3d` 3D filter presets, `minterpolate` frame interpolation presets, multichannel audio downmix presets, embedded subtitle burn, auto crop detection, batch subtitle matching, color space YCgCo removal / legacy profile fallback, hardware profile list additions, built-in preset audit), run by the Build workflow on every push and pull request
### Fixed
- Color Space `YCgCo` option removed: FFmpeg's swscale has no YCgCo output path, so `-colorspace ycgco` always failed on a real encode. `YCgCo` is gone from the Color Space list, `Color.Color_Space()` no longer maps `YCgCo`/`ycgco` or any other unknown value (returns empty and leaves the cache cleared, so neither 1 Pass nor 2 Pass can emit a dangling or invalid `-colorspace`), and `Profiles.ImportPreset()` falls back to `auto` while still recording `Video: Color Space` as a failed import when an older profile carries a removed/invalid value. The other `-colorspace` values (`bt709`, `fcc`, `bt470bg`, `smpte170m`, `smpte240m`, `bt2020nc`) were re-checked against FFmpeg 8.x libx264/libx265/NVENC and remain unchanged
- Hardware encoder Profile lists: `hevc_qsv` now includes `scc`, and `h264_nvenc` includes `high10` and `high422`. `hevc_nvenc` `mv` was verified with `ffmpeg -h encoder=hevc_nvenc` and encodes with Main 8-bit 4:2:0 content, but is intentionally not added: NVENC rejects it for the UI's 10-bit / 4:4:4 pixel formats (`p010le`, `yuv444p`, `yuv444p16le`) with `Multiview encoding only works for Main profile content` (exit -22)
- Built-in Blu-ray preset now selects `yuv420p` for libx264 instead of `yuv420p10le`: the preset targets Blu-ray (8-bit 4:2:0 High profile) but produced a High 10 stream. The built-in `yuv420p10le` + `main10` + level 5.2 presets (HEVC Ultra / HEVC High) and UHD (`yuv420p10le` + `main10` + level 5.1) belong to libx265 and were verified to encode successfully, so they are unchanged
- Batch CMD scripts failed on UNC input folders (upstream #29): the generated script changed to the input folder with `cd /d`, which CMD rejects for UNC paths (`CMD does not support UNC paths as current directories`), so no file was processed. Batch CMD scripts now use `pushd "<input folder>" &&`, which maps a temporary drive for UNC paths, in both the default single-folder mode and **Preserve Folders** mode. The generated loops, ffmpeg `-i` arguments and relative-folder stripping still use the original UNC paths; local drive paths and PowerShell batch scripts are unchanged
- Hardware encoder Custom quality with CRF (upstream #77): with `HEVC NVENC` or `H264 NVENC`, Quality `Custom` and Pass `CRF`, the command was built from the empty `CRF_HWAccel_NVIDIA_NVENC` and `CBR` fields of the `Custom` preset row, emitting malformed arguments such as `-rc:v vbr -qmin 0 -cq:v -b:v` (`Unable to parse option value "-b:v"` / `Error setting option cq`). Custom CRF now uses the entered CRF value as `-cq:v <crf>` and only appends `-b:v <bitrate>` when Bit Rate is filled; leaving CRF blank falls back to the entered Bit Rate. `H264 QSV` / `HEVC QSV` Custom CRF now uses the entered CRF value for `-global_quality` instead of the empty `Custom` preset column. Built-in quality presets (Ultra/High/Medium/Low/Sub) keep using their per-encoder CQ/quality and bitrate values
- Subtitle and audio metadata in MP4/MOV muxing (upstream #76): `FormatMaps()` emitted stream-specific `-map_metadata:s:v 0` / `-map_metadata:s:a 0` / `-map_metadata:s:s 0`, which copied input global metadata (container title) into output stream names and dropped stream language/title; subtitle/audio muxing now uses `-map_metadata 0` so per-stream `-metadata:s:*` options set the new titles/languages. The Subtitle and Audio Language lists now emit ISO 639-2 three-letter codes (`eng`, `nld`, `jpn`, …) because MP4 `mov_text` ignores two-letter codes. Multi-line `-map` / `-metadata:s:*` lists are now joined with single spaces instead of CRLF, which `RemoveLineBreaks` had glued together (`-map 1:s?-map 2:s?`) into an invalid FFmpeg command
- Batch output folder with a trailing separator: the token-safe path helper from #50 trimmed the trailing `\` before taking the parent, so an Output TextBox value like `D:\Videos\` was treated as a file name and resolved one level up (`D:\`), and batch scripts wrote to the parent folder. Batch mode now keeps a trailing-separator Output path as the destination folder; file-style values without a trailing separator keep the legacy resolution covered by the output-filename-tokens test
- Number-only fields rejected numeric keypad input (upstream #79): the numeric keypad digits (`NumPad0`–`NumPad9`), Backspace and Delete are accepted again in Cut Start/End, Frame Start/End, CRF, audio bitrate/volume, EQ, filter, tempo, thread, Speed, Frame Rate and Crop Width/Height/X/Y fields. `Allow_Only_Number_Keys` used `||` with a single `!`, so every numpad key was marked handled and Backspace/Delete were blocked; Crop and Frame Rate duplicated the same top-row-only check. A shared `MainWindow.IsAllowedNumberKey` helper now accepts top-row digits (still blocking Shift + digit symbols), numpad digits, Backspace and Delete
- Hardware encoder Tune lists and `-tune` output: the six H.264/HEVC NVENC/QSV/AMF codecs reused the libx264/x265 Tune list (film/animation/grain/stillimage/fastdecode/zerolatency/psnr/ssim) and emitted `-tune <value>` for any non-"none" selection. Only NVENC defines a private tune enum per `ffmpeg -h encoder=...` (`h264_nvenc`: hq, ll, ull, lossless; `hevc_nvenc`: hq, uhq, ll, ull, lossless); the other values are rejected by NVENC (`Unable to parse "tune" option value ...` / `Error setting option tune to value ...`, exit -22) and are logged as unused by QSV/AMF (`Codec AVOption tune ... has not been used`). The hardware Tune lists now match those enums, `Quality.TuneArgument()` drops `-tune` for QSV/AMF and for any value NVENC rejects, and the static optimize cache (tune/profile/level/flags) is reset at the start of each generation so a previous selection cannot leak into a later 2 Pass command. libx264/libx265 Tune behaviour is unchanged
- Hardware encoder Optimize presets (`Blu-ray` for `H264 NVENC` / `H264 QSV` / `H264 AMF`) emitted libx264-only syntax that FFmpeg rejects at argument parsing (`-deblock 0:0 -H264_NVENC-params ...` / `-H264_QSV-params ...` / `-H264_AMF-params ...` → `Unrecognized option ... Option not found`). Each preset now uses only options the encoder defines: `-profile:v high`, `-level 4.1` (`-level 41` integer code for QSV), `-aud 1`, VBV via `-maxrate 40000K -bufsize 30000K`, BT.709 tags via `-color_primaries bt709 -colorspace bt709`, plus `-bluray-compat 1` for NVENC. `-deblock 0:0`, `open-gop`, `slices`, `me`, `ref`, `nal-hrd` and `b-pyramid` are libx264-only and have no NVENC/QSV/AMF equivalent, so they were removed. Explicit UI Color Primaries / Color Space / Color Matrix selections override the preset color tags (only one option is emitted)
- libx264 `Blu-ray` Optimize preset no longer drops the UI Color Matrix: `Params.QualityParams` emitted `-x264-params "colormatrix=..."` for the UI Color Matrix and `Quality.Optimize` then emitted the preset's own `-x264-params` as a second `-x264-params` (FFmpeg keeps only the last one), so the user's Color Matrix was silently replaced by the preset's `colormatrix=bt709`. The preset params are now merged into the single `-x264-params`; UI `colormatrix` / `colorprim` / `transfer` / `level` / `MaxRate` / `BufSize` selections win over preset keys (for libx264, CRF is `-crf`, 2 Pass is `-pass` and Lossless is a separate option, so they were not affected). The preset's Blu-ray VBV (`vbv-maxrate=40000:vbv-bufsize=30000`, required by `nal-hrd=vbr`) is kept unless the UI sets its own MaxRate / BufSize
- Color options (Color Primaries / Transfer Characteristics / Color Space / Color Range) no longer leak into 2 Pass pass 2 after switching back to `auto`: `Generate.Video.Color` cached the generated option strings in static fields, and the `auto` branch returned early without clearing them, so a non-auto selection from an earlier generation in the same process was reused by pass 2 of a later 2 Pass command (pass 1 was unaffected). Each generator now resets its cached field on every call, including `auto`; pass 1 → pass 2 reuse within a single 2 Pass generation is unchanged
- Hardware encoder Color Matrix (NVENC / QSV / AMF): a non-auto Video → Color Matrix was emitted as `-x264-params "colormatrix=..."` / `-x265-params "colormatrix=..."`, which are private options of libx264 / libx265 only. The hardware encoders ignored them (FFmpeg logs `Codec AVOption ... has not been used for any stream`), so the chosen matrix never reached the output. For `H264/HEVC` `NVENC` / `QSV` / `AMF` the Color Matrix is now mapped to the generic output option `-colorspace` (`BT.709` → `bt709`, `FCC` → `fcc`, `BT.470BG` → `bt470bg`, `SMPTE-170M` → `smpte170m`, `SMPTE-240M` → `smpte240m`). An explicit UI Color Space wins and only one `-colorspace` is emitted; the HEVC QSV/AMF UHD preset `-colorspace bt2020nc` is dropped when the UI selects Color Space or Color Matrix; libx264 / libx265 keep `-x264-params` / `-x265-params "colormatrix=..."`
- HEVC QSV / HEVC AMF Optimize presets no longer emit invalid encoder-params options: the UHD preset used `-HEVC_QSV-params` / `-HEVC_AMF-params` with libx265-style keys (`colorprim`, `transfer=bt2020`, `colormatrix=bt2020`, `colorspace=bt2020`), which FFmpeg rejects at argument parsing (`Unrecognized option ... Option not found`) and which neither encoder defines. The preset now uses the generic FFmpeg output options `-color_primaries bt2020 -color_trc bt2020-10 -colorspace bt2020nc`; explicit UI color selections take precedence over the preset defaults (same rule as the x265 UHD preset)
- x265 Optimize presets no longer override rate control (#94): FFmpeg keeps only the last `-x265-params` on the command line, so the UHD preset's `-x265-params` (colorprim/transfer/colormatrix) replaced the one built from the quality options — 2-Pass lost `pass=1`/`pass=2` (two single-pass encodes, no stats file), CRF preset lost `crf=`, and Lossless lost its lossless flag. Preset values are now merged into the single `-x265-params` and can never override `pass` / `stats` / `crf` / `bitrate` / `vbv-*` / `qp` / `lossless`
- QSV encoder level codes: QSV exposes no private `-level` option, so a UI level like `5.1` landed on the generic `AVCodecContext` integer level and was truncated to `5`, which the QSV encoder rejected (`Current codec level is unsupported`). QSV levels are now emitted as the integer code major*10+minor (`5.1` → `51`, `4.1` → `41`); libx264/libx265, NVENC and AMF keep the `"M.m"` string (their level option is a string, parsed by the wrapper, or a private enum named `"1.0"` … `"6.2"`)
- HEVC main10 encoder path: `hevc_qsv` now forces `-pix_fmt p010le` when the selected pixel format is not already 10-bit (main10 with an 8-bit pix_fmt fails with `Current profile is unsupported`); `hevc_amf` selects 10-bit with the private `-bitdepth 10` option
- x265 Lossless now emits `lossless=1`; libx265 rejects the bare `lossless` token (`Error setting option x265-params`)
- MP2 is CBR-only in FFmpeg: the VBR checkbox is disabled and the MP2 quality list no longer emits `-q:a`
- The Output box no longer throws `Illegal characters in path` while placeholders with `<` / `>` are typed (.NET Framework `System.IO.Path` rejects those characters); token-safe path helpers are used in `Output.cs` and `Format.cs`
- H264 QSV Profile dropdown matched the h264_qsv encoder profile enum (`ffmpeg -h encoder=h264_qsv`: baseline 66, main 77, high 100). The old list (`none/main/main10/mainsp/rext`) omitted `baseline` and `high` and carried three HEVC-only profiles (`main10`, `mainsp`, `rext`) that h264_qsv rejects with `Unable to parse "profile" option value` / `Error setting option profile to value` (exit -22). The list is now `none/baseline/main/high`; the PC HD / PS4 / Xbox One presets that forced `main10` now select `high` (the other H.264 QSV presets keep `main`). The Blu-ray preset still emits `-profile:v high -level 41 ...` from its Command string (unchanged)
- HEVC AMF Profile dropdown matched the hevc_amf enum (`main` 1, `main10` 2). The old list included `high`, which is an H.264 profile / AMF profile-tier constant and is rejected by hevc_amf (`Unable to parse "profile" option value`, exit -22); the list is now `none/main/main10`. The other encoder Profile lists (h264_nvenc, hevc_nvenc, h264_amf, hevc_qsv, libx264, libx265) were checked against the same `ffmpeg -h encoder=...` enums and already matched, so they are unchanged
- x265 Lossless + UHD preset no longer fails at encoder open: Lossless encodes 4:4:4 (`yuv444p`), while the UHD preset forces `-profile:v main10`, which x265 rejects with `main10 profile not compatible with i444 input chroma subsampling` (exit -22). When the codec is libx265 and the quality is Lossless, the preset `main10` profile is dropped so x265 selects the compatible Rext profile itself; `lossless=1`, the merged single `-x265-params` string, color tags and level are unchanged. Non-Lossless x265 and the 2-Pass path are unaffected

## [2.0.0] - Dec 24, 2026 — Community Edition
### Changed
- Community-maintained fork of MattMcManis/Axiom (upstream last commit Nov 9, 2021); not affiliated with the original author
- Retargeted from .NET Framework 4.5 to .NET Framework 4.8
- Enabled Windows 10 / 11 supportedOS manifest entry
- Bilingual README (English + Simplified Chinese)

### Added
- GitHub Actions CI: Release build on every push and pull request (windows-latest + MSBuild)
- Tag-driven release workflow: portable zip + SHA256SUMS.txt attached to GitHub Releases

### Fixed
- NVENC CQ rate control: H.264/HEVC NVENC use `-rc:v vbr -qmin 0 -cq:v ... -b:v ...` instead of `-crf` (related #42, #41)
- Batch mode auto bit rate overflow (`%S/1000*8/%D*1000`)
- Custom preset import crash / validation order (#103): HW Accel, Decode and Transcode are applied before `Video: Codec` is validated, with fallback to a valid codec
- Custom preset Speed loading (#93)
- Invalid libx265 color options in the UHD optimize preset (#94)
- CUVID decode mapping and HW Accel Transcode kept in sync with the selected codec (#41)
- High-DPI layout: PerMonitorV2 awareness declared; tab headers no longer wrap or clip at 150% display scaling (#20)
- FFmpeg 8 compatibility: `-vsync` replaced by `-fps_mode` (`drop` maps to `cfr`); invalid `-colorspace` / `-color_trc` values fixed (`bt2020nc`, `iec61966-2-1`, `iec61966-2-4`); legacy NVENC presets mapped to `p1`-`p7` + `-tune`; `-look_ahead` limited to h264_qsv; unused huffyuv `-context` option removed

### Verified
- #47 (audio codec locked to Copy for mp4) is not reproducible on current code; experimental auto-copy logic is disabled
## [alpha]

## [1.9.6.1] - Jan 4, 2021
### Added
- Bit Rate Advanced Options Expander
- Settings Tab Subtabs

### Fixed
- Custom Preset MinRate Save


## [1.9.6.0] - Dec 31, 2020
### Added
- Remember Previous Selected Items
- Audio Mux
- Subtitles Mux
- Chapters Maps
- Metadata Maps

### Changed
- Optimized Script View

### Fixed
- 2-Pass Audio None
- 2-Pass Subtitles None


## [1.9.5.5] - Dec 27, 2020
### Added
- Audio Quality Preset 64k

### Fixed
- `x264`/`x265` HW Accel Color Matrix
- `Video Controls Selected Items
- `Audio Controls Selected Items


## [1.9.5.4] - Dec 25, 2020
### Added
- Generate Script Async

### Changed
- Optimized ViewModel
- Improved Threaded Tasks

### Fixed
- Subtitle Codec `Burn`


## [1.9.5.3] - Dec 20, 2020
### Added
- Deblock Video Filter
- Denoise Video Filters `nlmeans`, `hqdn3d`, `vaguedenoiser`, `removegrain` (light, medium, strong)

### Changed
- Optimized Read/Write Config File `axiom.conf`

### Fixed
- `H264 NVENC` Video Quality


## [1.9.5.2] - Dec 18, 2020
### Changed
- Optimized Read/Write/Move Config File `axiom.conf`
- Optimized `axiom.conf`, `axiom.log`, `presets` Location Move


## [1.9.5.1] - Dec 16, 2020
### Added
- FFprobe Added IsWebUrl condition halt

### Fixed
- Batch Input/Output Ready Halt
- Web Download Output file extension and Auto Quality bit rate


## [1.9.5.0] - Dec 14, 2020
### Fixed
- MediaType Controls
- Save Custom Presets
- System Theme Delete Preset Icon


## [1.9.4.3] - Dec 12, 2020
### Added
- Output Token `vsync`

### Fixed
- `x265` Quality CRF


## [1.9.4.2] - Dec 10, 2020
### Changed
- Optimized MainWindow Audio Tab XAML
- Move Subtitles to after Audio

### Fixed
- Drag & Drop move Script Text
- Presets Vsync


## [1.9.4.1] - Dec 9, 2020
### Changed
- Improved Video/Subtitle/Audio Codec Controls

### Fixed
- Video Lossless Pixel Formats


## [1.9.4.0] - Dec 8, 2020
### Changed
- Improved Video/Subtitle/Audio Codec Controls

### Fixed
- Audio Quality ComboBox
- Codec Opus Compression Level Controls


## [1.9.3.3] - Dec 7, 2020
### Changed
- Optimized Codec Controls

### Fixed
- Video Vsync ComboBox Controls
- Video Filter DropFrames ComboBox Controls


## [1.9.3.2] - Dec 6, 2020
### Added
- Drag and Drop Load Script text file

### Changed
- Optimized Video Scale Controls
- Video Optimize Script priority


## [1.9.3.1] - Dec 5, 2020
### Added
- Load Script button
- Video Filter Drop Frames
- Video Vsync option

### Changed
- Improved OpenFileDialog

### Fixed
- Settings youtube-dl path
- Config Saving


## [1.9.3.0] - Dec 5, 2020
### Added
- x264/x265 HW Accel Codecs

### Fixed
- Codec Pixel Formats, Profiles, Levels
- Batch Update Output TextBox crash
- Audio VBR TextBox Display
- Exit Application delay

## [1.9.2.3] - Aug 30, 2020
### Fixed
- Batch Output Path TextBox TextChanged


## [1.9.2.2] - June 14, 2020
### Added
- Settings Input Tokens Custom TextBox
- Encoding Pass `none` Option
- `x265` Tune `animation` Option

### Changed
- Optimized Image Encoding Pass
- Improved Video Encoding Pass
- Improved Pixel Format Controls


## [1.9.2.0] - June 8, 2020
### Added
- Settings Revert to Default Buttons
- Settings Default All Button

### Changed
- Improved Output Filename Token Remover Regex


## [1.9.1.4] - June 4, 2020
### Added
- Shell Title Menu
- Sys Namespace
- Encode Namespace

### Changed
- Improved Output Dialog Window
- Improved OutputPath Method
- Improved Ouput Naming Tokens


## [1.9.1.3] - June 3, 2020
### Added
- Output Naming Token Regex Remover
- Video Controls Quality Selected Item Null Check
- Audio Controls Quality Selected Item Null Check

### Changed
- Optimized File Renamer


## [1.9.1.2] - June 2, 2020
### Added
- Output Naming Tokens Import/Export Duplication Check

### Changed
- Improved FFmpeg Arguments List Concatenation

### Fixed
- Fixed Output Filename with YouTube Download Settings Shell Switch


## [1.9.1.0] - May 31, 2020
### Added
- Namespaces for code readability
- `VP8` Subtitle Burn
- Output Naming Tokens in Settings Tab
- Output SaveFileDialog Format Filters

### Changed
- Improved Audio Bit Rate Calculator
- Improved Audio VBR Calculator
- Changed PowerShell Process Priority Arguments to use `"`
- Changed PowerShell Process Priority Arguments `"` Escape

### Fixed
- PowerShell Subtitle External Path
- Input Previous Path Saving


## [1.9.0.0] - May 28, 2020
### Added
- Process Priority Menu
- Output Overwrite Files Menu

### Changed
- Updated Video Codec `x265` Pixel Formats
- Moved `EQ` and `Selective Color` to Video Color Tab


## [1.8.9.0] - May 27, 2020
### Added
- Video Codec `MagicYUV`
- PowerShell to CMD Button

### Changed
- Simplified Import Config
- Changed Export Write Config If/Else to Switch Case

### Fixed
- Load Config from AppData Roaming


## [1.8.8.3] - May 26, 2020
### Added
- Video and Audio Partial Classes

### Changed
- Speed Optimizations

### Fixed
- Video Encode Speed SelectedItem Default


## [1.8.8.2] - May 25, 2020
### Added
- Created Classes for FFmpeg Generate Arguments Methods

### Changed
- Speed Optimizations
- Optimized Video Bit Rate Calculator
- Optimized FFmpeg Arguments Generator
- Optimized Video Controls Previous Selected Item
- Optimized Audio Controls Previous Selected Item
- Optimized Pixel Format Controls

### Fixed
- Extension Match Load Auto Values


## [1.8.8.0] - May 24, 2020
### Added
- Speed Optimizations
- Audio Codec `DTS` Minimum Bitrate
- Video Codec `AV1` Experimental Parameter

### Removed
- Video Codec `FFV1` Auto Quality
- Video Codec `HuffYUV` Auto Quality

### Changed
- Optimized Encoding Pass Controls


## [1.8.7.0] - May 23, 2020
### Added
- HW Accel CRF Quality
- Codec `Copy`/`None` Controls Enable/Disable for all Filters

### Changed
- Lossless Pass Controls

### Fixed
- `x265` Params CRF 
- Video Quality Custom MinRate
- Volume Filter


## [1.8.6.0] - May 22, 2020
### Added
- Video Filters Transform `Flip` and `Rotate`
- Codec `Copy`/`None` Controls Enable/Disable for all Filters

### Fixed
- Subtitle Burn Filter Path
- Audio Container to Video Container Switch Quality


## [1.8.5.0] - May 22, 2020
### Added
- Added Codec Controls Enable/Disable Size & Color

### Changed
- Optimized Codec Copy Controls


## [1.8.4.4] - May 21, 2020
### Changed
- Optimized Null, Empty, and Whitespace Checks
- Disabled Auto Detect Codec Copy


## [1.8.4.3] - May 20, 2020
### Fixed
- youtube-dl PowerShell


## [1.8.4.2] - May 20, 2020
### Added
- Import Read Config Null Checks
- Added Import Read Config `MainWindow` Width/Height defaults


## [1.8.4.1] - May 19, 2020
### Fixed
- Upgrade Import Config Read `Shell_SelectedItem`


## [1.8.4.0] - May 19, 2020
### Added
- Input Audio Bitrate FFprobe `TryParse`
- Video `IsNullOrWhiteSpace` checks

### Changed
- Optimized `Switch/Case`
- Simplified Audio Auto Quality Bitrate Calculator
- Improved Video Bit Rate Calculator

### Fixed
- PowerShell youtube-dl


## [1.8.3.1] - May 19, 2020
### Changed
- Optimized CMD/PowerShell Switch
- Optimized FFmpeg Arguments Inline and Sort


## [1.8.3.0] - May 18, 2020
### Added
- Run FFmpeg Through PowerShell
- Audio Batch Auto Quality BitMode VBR Check

### Fixed
- Import Read Config `Config Path`
- `webm` Audio Codec `Vorbis` Batch Auto Quality


## [1.8.2.0] - May 18, 2020
### Added
- Video Color Matrix

### Changed
- Improved 2 Pass `-x265-Params`

### Fixed
- Presets Filter Audio Defaults


## [1.8.1.0] - May 16, 2020
### Added
- Video Sub Tabs, `Encoding`, `Color`, `Size`
- `HW Accel` `Decode` and `Transcode` Dropdown Menus
- `AMD AMF` `HW Accel` Option
- `Color Primaries`, `Color Transfer Characteristics`, `Colorspace`, `Color Range`

### Changed
- Changed `HW Accel` `NVENC` to `NVIDIA NVENC`
- Changed `HW Accel` `Intel QSV`
- Improved FFmpeg Generated `HW Accel` Arguments


## [1.8.0.0] - May 12, 2020
### Added
- `HW Accel` options `CUDA`, `D3D11VA`, `NVENC+CUDA`, `Intel QSV`

### Fixed
- `HWAccel`

## [1.7.9.4] - May 10, 2020
### Fixed
- Fixed `wav` `PCM` Batch bit rate.


## [1.7.9.3] - May 10, 2020
### Fixed
- `HWAccel`


## [1.7.9.2] - May 6, 2020
### Fixed
- `HWAccel` options for `x265`


## [1.7.9.1] - Apr 14, 2020
### Changed
- Changed FFcheck `Environment Variable` Path from `System` Only to `User` and `System`

### Fixed
- `youtube-dl` output filename appended number


## [1.7.9.0] - Apr 12, 2020
### Added
- Custom User-defined Output Path for youtube-dl

### Changed
- Format, Video, Audio, Subtitle `SetControls()` `If/Else` to `Switch/Case`
- Format, Video, Audio, Subtitle `CopyControls()` `If/Else` to `Switch/Case`

### Fixed
- European English decimal comma to period
- Allow Numbers Only Symbols


## [1.7.8.1] - Apr 9, 2020
### Changed
Video Bitrate Calculator from int to double

### Fixed
- Auto-Fill Empty Output Textbox
- Auto-Fill Empty Output Textbox


## [1.7.8.0] - Apr 9, 2020
### Fixed
- European English decimal comma to period
- Allow Numbers Only Symbols


## [1.7.7.0] - Oct 21, 2019
### Added
- Valid Path Checker

### Changed
- Improved Audio Bitrate Converter Calculator using Normalizer

### Fixed
- `FLAC` Batch Auto Quality


## [1.7.6.0] - Jun 22, 2019
### Added
- 1600p Video Resolution

### Changed
- Improve Numbers Only `KeyDown`

### Fixed
- Crash if Input Extension is null


## [1.7.5.2] - Apr 25, 2019
### Fixed
- Crash with Batch when output folder has the name of format extension


## [1.7.5.1] - Apr 18, 2019
### Fixed
- Config App Root Load Custom Presets


## [1.7.5.0] - Apr 11, 2019
### Added
- Min/Max to Audio VBR `AAC` Calculator

### Changed
- Changed Audio Hard Limiter to use Decibels
- Enabled mkv `VP9` Subtitles

### Fixed
- Audio Codec `Opus` Auto Quality VBR Calculator
- Custom Profiles Export Video Speed


## [1.7.4.0] - Apr 08, 2019
### Added
- Debug Random Controls Tester
- Custom Preset Video FPS/Speed Custom Text

### Changed
- Improved ViewModel Binding
- Improved Selective Color Display
- Improved Video Size Custom Divisible Crop
- Changed ViewModel names


## [1.7.3.0] - Apr 08, 2019
### Changed
- Adjusted Presets
- Improved Custom Preset Delete

### Fixed
- Fixed `x264`/`x265` Size Custom Divisible Calculator


## [1.7.2.0] - Apr 07, 2019
### Added
- HD Background Image for Axiom Theme
- Selective Color to Custom Presets
- Custom Preset Add & Delete
- Custom Presets error catches

### Fixed
- Batch Codec Copy Warning when Input is Empty


## [1.7.1.0] - Apr 06, 2019
### Added
- Config Path ComboBox
- Updated ViewModels
- Path.Combine()

### Changed
- Updated ViewModels
- Changed Video CRF Value to 0
- Refactored Theme Styles

### Fixed
- `axiom.conf` Import `else if` statement
- Size Custom with/height


## [1.7.0.0] - Apr 04, 2019
### Added
- App Config File axiom.conf
- Save Custom Pesets to .ini
- Threaded Update Check
- Threaded FFmpeg Arguments Generate

### Changed
- Improved FFmpeg Arguments Lists
- Refactored Title Version
- Refactored Theme Styles

### Fixed
- Frame Rate option 24 fps
- Run Button crash if Script empty


## [1.6.7.0] - Apr 01, 2019
### Added
- Screen Format ComboBox
- Video Optimize Expander for Tune, Profile, Level
- webm Optimize Web default

### Removed
- `Opus` Compression Level on CBR

### Changed
- Changed Preset `Disc UHD`
- Sorted Video Pixel Formats
- MPEG-2 Controls Disabled
- Disabled Video Optimize Previous Item Control


## [1.6.5.0] - Mar 31, 2019
### Added
- Audio Codec None to Video Containers
- Audio Quality Stream none check
- Audio Stream Control Method

### Changed
- Improved Input/Output Buttons and Paths

### Fixed
- Video Codec None - Crop Button Disable
- Audio Codec None - Hard Limiter Slider Disable 
- Batch Video Auto Quality


## [1.6.4.0] - Mar 30, 2019
### Added
- Support for youtube-dl other websites

### Changed
- Refactored Script and Convert Methods
- Changed term Bitrate/Bit-rate, to "Bit Rate"
- Improved YouTube Download Script
- Improved Convert Button Text to Download switch
- Improved YouTube Download Quality Fallbacks

### Fixed
- Cut Seek


## [1.6.3.0] - Mar 29, 2019
### Added
- Video CRF Value Slider
- YouTube Download Quality 4K
- Video Speed default to Presets

### Changed
- Improved Video Scaling Widescreen & Full Screen
- `AAC` Auto Quality NA value to 400
- Adjusted UHD Presets

### Fixed
- `VP8`/`VP9` Ready Halt


## [1.6.2.0] - Mar 29, 2019
### Added
- More YouTube Download Qualities
- YouTube Download FFmpeg Path Check for Merge Format
- Convert Button Text Change on Download Mode
- Audio CBR Bitrate Limiter

### Fixed
- Audio Codec `LAME` Auto Quality VBR


## [1.6.1.0] - Mar 28, 2019
### Added
- Drag and Drop to Settings Program Paths
- Audio Compression Level ComboBox

### Changed
- Improved YouTube Download `youtube-dl`
- Improved Tooltips
- Refactored x:Names
- Styled Sliders

### Fixed
- Batch Input Error


## [1.6.0.0] - Mar 27, 2019
### Added
- YouTube Download `youtube-dl`
- Audio Codec `DTS`
- New Presets

### Changed
- Moved Encode Speed and HW Accel to Video Tab

### Fixed
- Fixed Video Scaling Algorithm auto


## [1.5.9.1] - Mar 24, 2019
### Changed
- Improved Presets
- Method Selected Item Checks
- Code Cleanup

### Fixed
- Fixed Video Filter Deinterlace Yadif


## [1.5.9.0] - Mar 24, 2019
### Added
- Added New Presets
- Added more Video Deinterlace Filter options

### Changed
- Improved Error Halts
- Improved Cut

### Fixed
- Subtitle Select `MOV Text`


## [1.5.8.0] - Mar 23, 2019
### Added
- Video Filter Yadif Deinterlace
- Video Bitrate warning "Missing M or K" check

### Changed
- `FFV1` and `HuffYUV` default Pixel Format to `yuv444p10le`

### Fixed
- Cut End Time Auto-Detect
- Image Sequence Audio Quality ComboBox Empty
- `mpg`, `avi`, `ogv` Encode Speed Controls disable


## [1.5.7.0] - Mar 22, 2019
### Added
- Video Speed

### Changed
- Adjusted Format Controls
- Redesigned Format Cut
- Moved Cut before input `-i` for Fast Seek
- Redesigned Audio Volume Calculator


## [1.5.6.2] - Mar 21, 2019
### Added
- More `PCM` Codec Bit Depth options

### Changed
- Redesigned Audio Codec Controls
- Redesigned Subtitle Codec Controls
- Redesigned Subtitle Stream Controls

### Fixed
- `HuffYUV` 1 Pass Codec Parameters


## [1.5.6.1] - Mar 20, 2019
### Changed
- Redesigned Video Codec Controls
- Changed WebP Default Pixel Format to yuva420p

### Fixed
- `PNG` Pixel Format


## [1.5.6.0] - Mar 19, 2019
### Changed
- Redesigned Encoding Pass Controls
- Changed Video/Image Frame Range Controls
- Changed FFmpeg, FFprobe, FFplay, Log Paths to `MVVM`

### Fixed
- Output Log


## [1.5.5.0] - Mar 18, 2019
### Added
- Container ComboBox Headers
- Video `HuffYUV` Codec
- Video Codec Parameters
- CBR to `Theora`

### Fixed
- Audio Bitrate VBR FFprobe `NA`


## [1.5.4.1] - Mar 17, 2019
### Added
- Preset `HEVC`

### Fixed
- `WebM` Video VBR


## [1.5.4.0] - Mar 16, 2019
### Added
- Aspect Ratio ComboBox

### Changed
- Each Video Codec given its own Pixel Format List
- `AVI` Default Audio Changed from `AC3` to `LAME`
- `MPG` Default Audio Changed from `AC3` to `MP2`

### Fixed
- `MP2` Audio Codec
- Size Custom


## [1.5.3.3] - Mar 15, 2019
### Changed
- Optimized Audio Class
- Reordered Pixel Format ComboBox

### Fixed
- Audio VBR Calculator
- `Opus` VBR Auto
- Custom Minrate, Maxrate, Bufsize Preset Clear


## [1.5.3.2] - Mar 14, 2019
### Changed
- Refactored Codec Classes and Controls
- Improved MediaType ComboBox Control
- Disabled CRF VBR Button for `VP8`, `x264`
- CropWindow ViewModel Binding

### Fixed
- CRF Custom


## [1.5.3.1] - Mar 13, 2019
### Added
- `VP8`, `VP9`, `x264`, `x265` Video VBR
- VBR Calculator to Audio Quality Custom

### Fixed
- Video Quality Custom
- `MPEG-2`, `MPEG-4` Lossless


## [1.5.3.0] - Mar 13, 2019
### Added
- `FFV1` Video Codec


## [1.5.2.1] - Mar 13, 2019
### Fixed
- Video Pass ComboBox Display
- Optimize Custom `x264`, `x265`


## [1.5.2.0] - Mar 12, 2019
### Added
- Audio Auto Codec Copy Filter Checks

### Changed
- Filters to `MVVM`

### Fixed
- ScriptView Modify and Clear


## [1.5.1.0] - Mar 11, 2019
### Fixed
- LogPath Settings Save
- Media Type Image Audio Quality Controls
- `VP8` Subtitle Enable Controls
- Preset ComboBox Crash on Auto Codec Copy

### Changed
- Improved Auto Codec Copy Controls
- Modified Video Pixel Format Controls
- Organized Theme files
- ScriptView RichTextBox to `MVVM`


## [1.5.0.0] - Mar 10, 2019
### Changed
- Complete program redesign
- Migrated to `MVVM`


## [1.2.9.2] - Feb 13, 2019
### Changed
- Priority of Video Filters `Size` and `Crop`

### Fixed
- Codec Copy Controls


## [1.2.9.1] - Jul 17, 2018
### Removed
- force `m4a` format

### Fixed
- Batch extension duplicate


## [1.2.9.0] - Jul 17, 2018
### Added
- Added `MP2` Audio Codec
- Added Subtitle Codec to Presets

### Changed
- Improved MVVM
- Improved Video Bitrate Display
- Improved Batch Extension Check
- Crop Clear Notification from `~` to `Clear*`

### Fixed
- Codec Copy Item Source check
- Batch Codec Copy


## [1.2.8.0] - Jul 14, 2018
### Added
- Update User Agent
- `JPEG` & `WebP` Custom Quality
- Optimized Video Quality Function
- Optimized Audio Quality Function
- Optimized Video Bitrate Calculator
- Adjusted Quality Presets

### Removed
- Additional VBR Rules from Format Controls
- `Theora` Lossless
- `Theora` 2 Pass

### Changed
- Image `auto Pass` to `1 Pass`

### Fixed
- `FLAC`, `ALAC`, `PCM` Bitrate if not Lossless
- `SSA` Subtitles Codec


## [1.2.7.0] - Jul 12, 2018
### Added
- `webp` Format
- Script Edited Check
- Pixel Format `bgra`
- Pixel Format `rgb24`
- Replace Line Breaks with Space
- Convert Button Auto Sort Script

### Changed
- Improved Remove Linebreaks
- Improved ScriptView ClearImproved Sort & Inline
- Improved Sort & Inline
- Optimized Remove Line Breaks
- Auto Quality Notice
- `JPEG` codec from auto to `-mjpeg`
- `PNG` codec from `auto` to `-png`
- `JPEG` pixel format to `yuvj444p`
- Updated User Guide


## [1.2.6.1] - Jul 11, 2018
### Added
- New Line Add Spaces between FFmpeg arguments

### Changed
- Update Check to New Thread
- Improved Remove Linebreaks

### Fixed
- Preview Button when no Environment Variables


## [1.2.6.0] - Jul 11, 2018
### Added
- Audio Filter Fix - Remove Click
- Audio Filters EQ - Lowpass, Highpass
- Audio Filters Dynamics - Contrast, Extra Stereo, Headphones
- Audio Filter Timing - Tempo

### Changed
- Moved Update Check to Window_Loaded
- Format - Speed to Encode Speed
- `mpeg2` to `MPEG-2`
- `mpeg4` to `MPEG-4`
- Audio Hard Limiter TextBox to Slider

### Removed
- `x264` DVD Optimize


## [1.2.5.0] - Jul 7, 2018
### Added
- MVVM ViewModel
- Filters Video & Audio Tabs
- `m2v` container
- `mpg` container
- `mpeg2` Video Codec
- Minrate, Maxrate, Bufsize Quality Preset Display
- `jpg` and `png` Pixel Format

### Changed
- Optimize Presets PC HD, PC SD, Animation
- DVD Preset to `.mpg` / `mpeg2` / `ac3`
- Subtitles ComboBox to SubtitlesStream
- Optimized Pixel Format

### Fixed
- Maxrate TextBox on Focus
- `jpg` and `png` Force Format


## [1.2.4.1] - Jul 4, 2018
### Added
- `VP8` Speed Modifier for realtime
- Pixel Format Codec Copy check
- Scaling Codec Copy check

### Changed
- Scaling ComboBox `None` to `default`
- `Vorbis`, `Opus`, `AAC`, `AC3`, `LAME` codec Bit Depth to `auto`

### Fixed
- `-x265-params` 2-Pass Auto, Lossless


## [1.2.4.0] - Jul 4, 2018
### Added
- Load Input/Ouput Previous Path Error Catch
- Subtitles Tab
- Filters Tab
- Video Filters Deband, Deshake, Deflicker, Dejudder Denoise
- Video Filters Selective Color
- Video Filters EQ - Brightness, Contrast, Saturation, Gamma
- `x265` Params List
- 1-Pass/CRF Force Format option
- FPS options `ntsc`, `pal`, `film`
- Filter Sliders Middle Point Scaler
- Filters Codec Copy Reset

### Changed
- Optimized FPS
- Optimized `x265` CRF Params
- Optimized `x265` Profiles
- `-x264opts` to `-x264-params`
- Video & Audio Auto Quality Warning

### Fixed
- Batch JPG to PNG transparancy filter


## [1.2.3.0] - Jun 27, 2018
### Added
- Script Clear Button
- Burn Subtitles

### Changed
- Video and Audio Controls ItemSource Method

### Fixed
- Audio Codec Copy


## [1.2.2.1] - Jun 26, 2018
### Fixed
- `JPEG` and `PNG` Codec Copy


## [1.2.2.0] - Jun 26, 2018
### Added
- New Controls ItemSource Method

### Removed
- Codec Copy Controls Insert
- `JPEG` and `PNG` Codec Copy

### Fixed
- Selected Threads Custom Number Duplicate
- Custom Filename Renamed on Format Container Change


## [1.2.0.0] - Jun 25, 2018
### Added
- Threads default and optimal
- Optimize Controls Method
- `x265` Optimize Tune
- maxrate, minrate, bufsize

### Changed
- Disabled Video FPS, Scaling with Copy Codec

### Fixed
- Audio Custom Bitrate textbox


## [1.1.9.0] - Jun 15, 2018
### Added
- `AV1` video codec
- Optimize `Tune`, `Profile`, `Level` comboboxes to Video tab

### Removed
- Optimized Advanced Window

### Changed
- Rearranged Format, Video, Audio comboboxes


## [1.1.8.1] - Apr 5, 2018

### Fixed
- Output Path on Empty

## [1.1.8.0] - May 16, 2018
### Added
- Speed None

### Removed
- MVVM (Temporary)

### Fixed
- Codecs ComboBox Change
- Codec Copy


## [1.1.7.0] - May 2, 2018
### Added
- MVVM
- Channel ComboBox enable/disable
- Subtitle Copy

### Changed
- Optimized Codec Copy
- Codec Copy

### Fixed
- `mpeg4` Encoding Pass ComboBox
- Crop Clear Identifier


## [1.1.5.4] - Apr 17, 2018
### Added
- Reset Settings Confirm

### Removed
- `mpeg4` Speed Presets

### Changed
- 2-Pass Log to Output Dir

### Fixed
- `mpeg4` VBR Quality Presets 


## [1.1.5.3] - Apr 17, 2018
## Fixed
- Subtitle Map  


## [1.1.5.2] - Apr 17, 2018
### Added
- Default Subtitle CheckBox
- Force Format on Two-Pass, Pass 2


## [1.1.5.0] - Apr 16, 2018
### Added
- Subtitle Codec
- External Subtitles
- MessageBox Icons

### Removed
- Quality Preset Speed settings, default Medium

### Fixed
- Sort on Empty Script Error
- `avi` Size filter
- Load Theme Error


## [1.1.4.1] - Apr 10, 2018
### Added
- Drag and Drop Output Filename


## [1.1.4.0] - Apr 9, 2018
### Added
- Drag and Drop File to TextBox

### Changed
- Disabled Administrator Rights Requirement to work with Drag and Drop

### Fixed
- Keep Window Toggle Save Settings
- Output Filename on manually entering Input Filepath


## [1.1.2.0] - Apr 6, 2018
### Added
- Mute disables Audio Controls

### Changed
- ComboBox Size: No to Source
- Width/Height Textboxes to display `auto`

### Fixed
- Threads selection


## [1.1.1.0] - Apr 5, 2018
### Added
- Themes Update


## [1.1.0.0] - Apr 5, 2018
### Added
- New Improved Interface

### Changed
- Improved Crop Clear



## [1.0.6.0] - Apr 3, 2018
### Added
- `avi` format
- `mpeg4` codec
- space to File Renamer number count
- Improved Input/Output RestoreDirectory

### Fixed
- Batch input directory on base drive `C:\`
- Batch output directory on base drive `C:\`
- ScriptView window size on low resolution


## [1.0.5.0] - Mar 28, 2018
### Removed
- `x265` Optimize Advanced

### Changed
- Adjusted `x265` Video Quality Presets

### Fixed
- `x265` Custom CRF


## [1.0.4.9] - Feb 7, 2018
### Removed
- Removed `x264` `-maxrate`

### Changed
- Adjusted Presets


## [1.0.4.8] - Mar 12, 2018
### Removed
- Background Worker

### Changed
- Optimized MainWindow XAML
- Optimized RichTextBox Clear

### Fixed
- File Properties Window
- Log Console Version Dispaly


## [1.0.4.7] - Mar 6, 2018
### Added
- Video Quality Preset Bit-rate & CRF display
- Audio Quality Preset Bit-rate display

### Changed
- KeepWindow Toggle default to true

### Fixed
- `wav` `PCM` codec and bitdepth
- Window Load position error prevention


## [1.0.4.6] - Mar 4, 2018
### Fixed
- New Window Crash on Ultra-Widescreen resolution
- Debug Write Crash on Auto Mode without Input File


## [1.0.4.5] - Mar 1, 2018
### Fixed
- Update Button Security Protocol Type, preventing download.


## [1.0.4.4] - Feb 27, 2018
### Fixed
- Crop Height


## [1.0.4.3] - Feb 25, 2018
### Added
- `-pix_fmt yuv420p` to `x264`/`x265` bitrate
- Audio 5.1 Channel `-ac 6` for downmix 6.1 to 5.1
- Audio `-rematrix_maxval 1.0` to prevent downmix clipping

### Changed
- Optimized Video Quality Presets 


## [1.0.4.2] - Feb 19, 2018
### Fixed
- Duplicate video bitrate argument in preset


## [1.0.4.1] - Feb 7, 2018
### Added
- `-pix_fmt yuv420p` to Video Custom Quality

### Changed
- `-scodec` to `-c:s`

### Fixed
- Audio Mute Check
- Mute removes all other audio arguments
- Custom Video Bitrate in CRF


## [1.0.3.2] - Nov 24, 2017
### Added
- `cd /d` to batch commands
- Video and Audio Format List

### Removed
- Unneeded maps on audio formats

### Changed
- Optimized FFprobe Format Entry Type
- Optimized maps

### Fixed
- Batch Audio VBR


## [1.0.2.0] - Sep 8, 2017
### Added
- MainWindow & ScriptView Window_Loaded

### Changed
- Rounded Video & Audio Auto Bitrate
- Simplified FFprobe Class


## [1.0.1.2] - Aug 24, 2017
### Changed
- Further isolated Single and Batch Convert


## [1.0.1.1] - Aug 23, 2017
### Changed
- File Renamer

### Fixed
- Output Path
- Sequence Output Name


## [1.0.1.0] - Aug 18, 2017
### Added
- Video Condition Checks

### Changed
- Improved Audio Auto VBR
- Improved File Renamer


## [1.0.0.3] - Aug 14, 2017
### Added
- Save Window Position on Exit

### Changed
- Refactored Script View Sort Expand
- Active/Inactive "Open File Location" Button
- Browse Button to Input
- Refactored File Renamer
- Refactored Script View Sort Expand


## [1.0.0.2] - Aug 13, 2017
### Changed
- Refactored Ready, Script, FFcheck, & Sort Switches
- Refactored FFprobe Path Set
- Refactored Ready Halts
- Unused Code Cleanup


## [1.0.0.1] - Aug 13, 2017
### Added
- List Clear Null Checks

### Changed
- Refactored Audio
- Refactored Audio VBR Calculator


## [1.0.0.0] - Aug 13, 2017
### Fixed
- Batch Auto Codec Copy


## [0.9.9.2] - Aug 8, 2017
### Fixed
- Video Bitrate Custom missing space


## [0.9.9.1] - Aug 1, 2017
### Fixed
- Controls Change on Output Button


## [0.9.9.0] - Jul 31, 2017
### Changed
- Organized Image Resources
- Refactored Window Names
- Refactored ConfigureWindow
- Refactored Streams
- Adjusted Themes
- Updated User Guide PDF

### Fixed
- Subtitle Codec on Audio
- `jpg` and `png` vframes
- `ogv` no audio when 2-Pass
- Controls change on Output Button


## [0.9.8.1] - Jul 29, 2017
### Changed
- Moved Optimize Advanced Temp Strings

### Fixed
- PS3 Preset
- `x264`/`x265` Custom Resize/Crop

## [0.9.8.0] - Jul 28, 2017
### Added
- Chapters Map

### Changed
- Optimized 2-Pass
- Optimized Subtitles
- Optimized Stream Maps


## [0.9.7.1] - Jul 27, 2017
### Fixed
- 2-Pass `-pass 1` variables clear


## [0.9.7.0] - Jul 26, 2017
### Added
- Script Save Function
- Script Sort Function

### Changed
- Improved Load Saved Settings
- Adjusted System Theme
- Adjusted Log/Debug Console Text Theme

### Fixed
- `x264`/`x265` Scale Down Bug


## [0.9.6.0] - Jul 18, 2017
### Changed
- Updated User Guide PDF


## [0.9.5.0] - Jul 14, 2017
### Added
- System Theme

### Changed
- Improved Batch Script
- Theme Color Adjustments
- Refactored Methods
- Optimized CMD Batch Script

### Fixed
- `x264`/`x265` Width Scale Bug
- 2-Pass Auto Quality
- CRF Var/TextBox Value OnChange to 2-Pass
- FFmpeg/FFprobe Path Auto Reset


## [0.9.3.0] - Jun 22, 2017
### Added
- Debug Button

### Changed
- Moved Configure Window

### Fixed
- Output Format Controls


## [0.9.2.0] - Jun 7, 2017
### Fixed
- Format/Codec Selection


## [0.9.1.0] - May 17, 2017
### Changed
- Input/Output Path
- 2-Pass
- FFmpeg Arguments


## [0.9.0.0] - May 8, 2017
### Added
- Output shows full path
- `FLAC` Codec available for `mkv` Format

### Changed
- Moved Video/Audio Auto Bitrates
- File rename from dialog box

### Fixed
- File Renamer
- Batch Audio Args
- Batch Switch, Output Ext
- InputOutputFile method


## [0.8.4.0] - Feb 5, 2017

## [0.7.1.0] - Jan 1, 2017

## [0.6.4.0] - Dec 24, 2016

## [0.6.1.0] - Dec 21, 2016

## [0.5.2.0] - Dec 12, 2016

## [0.5.0.0] - Sep 14, 2016

## [0.4.1.0] - Sep 3, 2016

## [0.3.0.0] - Mar 30, 2016

## [0.2.6.0] - Mar 23, 2016

## [0.2.3.0] - Mar 19, 2016

## [0.2.1.0] - Mar 14, 2016

## [0.1.0.0] - Mar 2, 2016

## [0.0.0.0] - Mar 1, 2016
