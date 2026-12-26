/* ----------------------------------------------------------------------
Axiom UI
Copyright (C) 2017-2021 Matt McManis
https://github.com/MattMcManis/Axiom
https://axiomui.github.io
mattmcmanis@outlook.com

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.If not, see<http://www.gnu.org/licenses/> .
---------------------------------------------------------------------- */

using System;
using System.Collections.Generic;

namespace Axiom
{
    /// <summary>
    /// Simplified Chinese (zh-CN) translation table for Axiom's static interface strings.
    /// Keys are the exact English literals used in the XAML files.
    /// Technical names (CRF, EQ, FFmpeg, FFplay, FFprobe, VBR, YouTube, youtube-dl, dB, ...)
    /// are intentionally left untranslated.
    /// </summary>
    public static class ZhCn
    {
        public static readonly Dictionary<string, string> Strings = Build();

        private static Dictionary<string, string> Build()
        {
            Dictionary<string, string> table = new Dictionary<string, string>(StringComparer.Ordinal);

            // Tabs / groups / general
            table["File"] = "文件";
            table["Format"] = "格式";
            table["Video"] = "视频";
            table["Audio"] = "音频";
            table["Subtitles"] = "字幕";
            table["Filters"] = "滤镜";
            table["Settings"] = "设置";
            table["App"] = "应用";
            table["Input"] = "输入";
            table["Output"] = "输出";
            table["Container"] = "容器";
            table["Media"] = "媒体";
            table["Stream"] = "流";
            table["Quality"] = "质量";
            table["Encoding"] = "编码";
            table["Video Codec"] = "视频编码";
            table["Audio Codec"] = "音频编码";
            table["Subtitle Codec"] = "字幕编码";
            table["Encode Speed"] = "编码速度";
            table["HW Accel"] = "硬件加速";
            table["Hardware Acceleration"] = "硬件加速";
            table["Hardware Acceleration Decode"] = "硬件加速解码";
            table["Hardware Acceleration Transcode"] = "硬件加速转码";
            table["Decode"] = "解码";
            table["Transcode"] = "转码";
            table["Mux"] = "封装";
            table["Batch"] = "批量";
            table["Preview"] = "预览";
            table["Convert"] = "转换";
            table["Download"] = "下载";
            table["Sort"] = "排序";
            table["Inline"] = "内联";
            table["Script"] = "脚本";
            table["Log"] = "日志";
            table["Config"] = "配置";
            table["Process"] = "进程";
            table["System"] = "系统";
            table["Shell Title"] = "Shell 标题";
            table["Theme"] = "主题";
            table["Program Theme"] = "程序主题";
            table["Language"] = "语言";
            table["Interface language"] = "界面语言";
            table["Preserve Folders"] = "保留文件夹";
            table["Batch: include subfolders and mirror their folder structure in the output folder."] = "批量：包含子文件夹，并在输出文件夹中还原相同的目录结构。";
            table["Batch Match"] = "批量字幕匹配";
            table["Batch mode: automatically burn subtitles matching each video file name (Subtitle Codec must be Burn)."] = "批量模式：自动烧录与每个视频文件名匹配的字幕（字幕编码需为 Burn）。";
            table["Suffix"] = "后缀";
            table["Optional language suffix before the subtitle extension, e.g. .eng (leave empty for video.ass)."] = "字幕扩展名前可选的语言后缀，例如 .eng（留空则匹配 video.ass）。";
            table["Folder"] = "文件夹";
            table["Optional subtitle folder: relative to the batch input folder (e.g. subs) or an absolute path; leave empty for the video's folder."] = "可选的字幕文件夹：相对批量输入文件夹（例如 subs）或绝对路径；留空则查找视频所在文件夹。";
            table["Updates"] = "更新";
            table["Auto-Check"] = "自动检查";
            table["Timing"] = "时间";
            table["Cut"] = "剪切";
            table["Start Time"] = "开始时间";
            table["End Time"] = "结束时间";
            table["Frame Range"] = "帧范围";
            table["Start Frame"] = "起始帧";
            table["End Frame"] = "结束帧";
            table["Delay"] = "延迟";
            table["Hours"] = "小时";
            table["Minutes"] = "分钟";
            table["Seconds"] = "秒";
            table["Milliseconds"] = "毫秒";
            table["Speed"] = "速度";
            table["Speed Up / Slow Down Video"] = "加速 / 减速视频";
            table["Tempo"] = "节奏";
            table["Volume"] = "音量";

            // Top bar / output filename
            table["Save"] = "保存";
            table["Load"] = "加载";
            table["Copy"] = "复制";
            table["Auto Sort Script"] = "自动整理脚本";
            table["Generate FFmpeg Commands"] = "生成 FFmpeg 命令";
            table["Run"] = "运行";
            table["Open Crop Window"] = "打开裁剪窗口";
            table["Clear"] = "清除";
            table["Clear All"] = "全部清除";
            table["Open Location"] = "打开位置";
            table["Open this location"] = "打开此位置";
            table["Run the customized Script."] = "运行自定义脚本。";
            table["Log Console"] = "日志控制台";
            table["Show Log Console"] = "显示日志控制台";
            table["Show Debug Console"] = "显示调试控制台";
            table["Debug Console"] = "调试控制台";
            table["View File Properties"] = "查看文件属性";
            table["View the last Output Log"] = "查看上次输出日志";
            table["About this program"] = "关于本程序";
            table["Visit Website"] = "访问网站";
            table["Check for Updates"] = "检查更新";
            table["Info"] = "信息";
            table["File Properties"] = "文件属性";
            table["Update"] = "更新";
            table["Download Progress"] = "下载进度";
            table["Expand Window"] = "展开窗口";
            table["Failed to Import"] = "导入失败";
            table["About this program"] = "关于本程序";
            table["Presets"] = "预设";
            table["Save Preset"] = "保存预设";
            table["Delete Preset"] = "删除预设";
            table["Load Default Positions and Selections"] = "加载默认位置和选项";
            table["Reset"] = "重置";
            table["Default"] = "默认";
            table["Set"] = "设置";
            table["Add"] = "添加";
            table["Remove"] = "移除";
            table["Select All"] = "全选";
            table["Deselect All"] = "取消全选";
            table["Tokens"] = "令牌";
            table["Spacing"] = "间隔";
            table["Location"] = "位置";
            table["Priority"] = "优先级";
            table["Process Priority"] = "进程优先级";
            table["Threads"] = "线程";
            table["Overwrite"] = "覆盖";
            table["Display"] = "显示";
            table["Size"] = "尺寸";
            table["Color"] = "颜色";
            table["Fix"] = "修复";
            table["Optimize"] = "优化";
            table["Methods"] = "方法";
            table["Method"] = "方法";
            table["Random"] = "随机";
            table["Test"] = "测试";
            table["Title"] = "标题";
            table["Stream Language Metadata"] = "流语言元数据";
            table["Stream Title Metadata"] = "流标题元数据";
            table["Rename"] = "重命名";
            table["Rename embedded subtitle tracks (Subtitle Codec Copy, Stream all). One per line: INDEX=Title, e.g. 0=Spanish. Optional 3-letter language: 0=spa|Spanish."] = "重命名内嵌字幕轨（字幕编码 Copy，Stream 选 all）。每行一条：序号=标题，例如 0=Spanish；可选 3 位语言代码：0=spa|Spanish。";

            // Tooltips / descriptions
            table["Add additional custom Input Filename Tokens to be removed, separated by commas."] = "添加要从文件名中移除的自定义输入令牌，用逗号分隔。";
            table["Add these settings to the output filename."] = "将这些设置添加到输出文件名中。";
            table["Algorithm used for resizing."] = "缩放所使用的算法。";
            table["Amount of CPU threads to use."] = "使用的 CPU 线程数。";
            table["Audio Stream to keep."] = "保留的音频流。";
            table["Automatically check for updates at startup."] = "启动时自动检查更新。";
            table["Compression Level. Higher value is more compression."] = "压缩级别。数值越大，压缩越强。";
            table["Constant Rate Factor. Lower value is higher quality."] = "恒定速率因子。数值越小，画质越高。";
            table["Custom Audio Bit Rate (e.g. 245)"] = "自定义音频比特率（例如 245）";
            table["Delete config file and reset settings."] = "删除配置文件并重置设置。";
            table["Enable, Browse for folder, Enter file extention to batch process."] = "启用后浏览文件夹，输入要批量处理的文件扩展名。";
            table["Enable/Disable Log"] = "启用/禁用日志";
            table["Encoding Pass Method"] = "编码遍数方式";
            table["Encoding Speed. Slower = Better Quality & Compression."] = "编码速度。越慢 = 画质与压缩越好。";
            table["File Extension in Folder to Batch Process (e.g. mp4)"] = "要批量处理的文件夹内文件扩展名（例如 mp4）";
            table["Frames Per Second"] = "每秒帧数";
            table["Keep FFmpeg window open after converting"] = "转换完成后保持 FFmpeg 窗口打开";
            table["Keep or Remove Input Filename Tokens (e.g. 1080p x264 DD7.1)"] = "保留或移除输入文件名中的令牌（例如 1080p x264 DD7.1）";
            table["Launch Command Prompt / PowerShell"] = "启动命令提示符 / PowerShell";
            table["Launch FFmpeg through CMD or PowerShell"] = "通过 CMD 或 PowerShell 启动 FFmpeg";
            table["Optimize file for device type."] = "针对设备类型优化文件。";
            table["Output filename spacing (e.g. My.File.x264.mp4)"] = "输出文件名间隔（例如 My.File.x264.mp4）";
            table["Overwrite output file if it already exists."] = "如果输出文件已存在则覆盖。";
            table["Path to Custom Presets folder."] = "自定义预设文件夹路径。";
            table["Path to ffmpeg.exe"] = "ffmpeg.exe 路径";
            table["Path to ffplay.exe"] = "ffplay.exe 路径";
            table["Path to ffprobe.exe"] = "ffprobe.exe 路径";
            table["Path to save axiom.log"] = "axiom.log 保存路径";
            table["Path to youtube-dl.exe"] = "youtube-dl.exe 路径";
            table["Play Converted File"] = "播放转换后的文件";
            table["Positive or Negative Audio Delay (in milliseconds)"] = "音频延迟，可为正或负（毫秒）";
            table["Positive or Negative Subtitle Delay (in milliseconds)"] = "字幕延迟，可为正或负（毫秒）";
            table["Prevents audio from rising over a desired threshold."] = "防止音频超过设定的阈值。";
            table["Rate Control Buffer (e.g. 1000K or 1M)"] = "码率控制缓冲区（例如 1000K 或 1M）";
            table["Remove Click"] = "移除咔哒声";
            table["Reset Color Default."] = "重置为默认颜色。";
            table["Reset EQ to Default."] = "重置为默认 EQ。";
            table["Reset Selective Color to Default."] = "重置为默认可选颜色。";
            table["Revert to Auto"] = "恢复自动";
            table["Revert to Default"] = "恢复默认";
            table["Set all settings to default."] = "将所有设置恢复为默认值。";
            table["Show Advanced Bit Rate Controls"] = "显示高级比特率控制";
            table["Subtitle Stream to keep."] = "保留的字幕流。";
            table["Subtitle Stream to keep. Add External Subtitle files. Mark CheckBox for Default."] = "保留的字幕流。可添加外挂字幕文件，勾选复选框设为默认。";
            table["Subtitle Stream to keep. Add External Subtitle files. Mark CheckBox for Default. Burn: choose embedded 0-9 to burn an internal subtitle track (single file)."] = "保留的字幕流。可添加外挂字幕文件，勾选复选框设为默认。Burn（烧录）时可选择 embedded 0-9 烧录内嵌字幕轨（仅单文件）。";
            table["Toggle Variable Bit Rate for Vorbis (always), Opus, Lame, AAC, (if not Auto)."] = "切换可变比特率（Vorbis 始终启用，Opus、Lame、AAC 在非 Auto 时生效）。";
            table["Toggle Variable Bit Rate."] = "切换可变比特率。";
            table["Video Bit Rate (e.g. 1000K or 1M)"] = "视频比特率（例如 1000K 或 1M）";
            table["Video Max Bit Rate (e.g. 1000K or 1M)"] = "视频最大比特率（例如 1000K 或 1M）";
            table["Video Min Bit Rate (e.g. 1000K or 1M)"] = "视频最小比特率（例如 1000K 或 1M）";
            table["Your config file will be moved to this location."] = "你的配置文件将移动到此处。";

            // Video
            table["Bit Rate"] = "比特率";
            table["Min Rate"] = "最小比特率";
            table["Max Rate"] = "最大比特率";
            table["Buf Size"] = "缓冲区大小";
            table["Bit Depth"] = "位深度";
            table["Pass"] = "遍数";
            table["Preset"] = "预设";
            table["Tune"] = "调优";
            table["Profile"] = "配置档次";
            table["Level"] = "级别";
            table["Pixel Format"] = "像素格式";
            table["Aspect Ratio"] = "宽高比";
            table["Frame Rate"] = "帧率";
            table["Width"] = "宽度";
            table["Height"] = "高度";
            table["Scaling"] = "缩放";
            table["Screen Format"] = "屏幕格式";
            table["Optimize"] = "优化";
            table["Drop Frames"] = "丢帧";
            table["Interpolate"] = "插帧";
            table["Motion-compensated frame interpolation (minterpolate MCI); set Video → Frame Rate to auto"] = "运动补偿帧插值（minterpolate MCI）；请将 Video → Frame Rate 设为 auto";
            table["Vsync"] = "垂直同步";

            // Filters
            table["Brightness"] = "亮度";
            table["Contrast"] = "对比度";
            table["Saturation"] = "饱和度";
            table["Gamma"] = "伽马";
            table["Deband"] = "去色带";
            table["Deblock"] = "去块";
            table["Deflicker"] = "去闪烁";
            table["Deinterlace"] = "去隔行";
            table["Dejudder"] = "去抖动";
            table["Denoise"] = "降噪";
            table["Deshake"] = "防抖";
            table["Stereo3D"] = "3D立体";
            table["SBS = side-by-side, TAB = top-and-bottom, RC = red/cyan anaglyph (Dubois)"] = "SBS 为左右并排，TAB 为上下并排，RC 为红青立体（Dubois 算法）";
            table["Flip"] = "翻转";
            table["Rotate"] = "旋转";
            table["Transpose"] = "转置";
            table["Crop"] = "裁剪";
            table["Position of Crop from Left"] = "裁剪起点距左侧";
            table["Position of Crop from Top"] = "裁剪起点距顶部";
            table["Width of Cropped Area"] = "裁剪区域宽度";
            table["Height of Cropped Area"] = "裁剪区域高度";
            table["Clear Last Used Crop Settings"] = "清除上次使用的裁剪设置";
            table["Auto Detect"] = "自动检测";
            table["Detect black borders and fill crop values"] = "检测黑边并填入裁剪参数";
            table["Selective Color"] = "可选颜色";
            table["Blacks"] = "黑色";
            table["Whites"] = "白色";
            table["Neutrals"] = "中性色";
            table["Reds"] = "红色";
            table["Greens"] = "绿色";
            table["Blues"] = "蓝色";
            table["Cyan"] = "青色";
            table["Cyans"] = "青色系";
            table["Magenta"] = "品红";
            table["Magentas"] = "品红色系";
            table["Yellow"] = "黄色";
            table["Yellows"] = "黄色系";
            table["Color Matrix"] = "色彩矩阵";
            table["Color Primaries"] = "色彩原色";
            table["Color Range"] = "色彩范围";
            table["Color Space"] = "色彩空间";
            table["Transfer Char"] = "传输特性";
            table["Transfer Characteristics"] = "传输特性";
            table["Compression"] = "压缩";

            // Audio
            table["Channel"] = "声道";
            table["Sample Rate"] = "采样率";
            table["Bit Rate"] = "比特率";
            table["Dynamics"] = "动态";
            table["Extra Stereo"] = "立体声扩展";
            table["Hard Limiter"] = "硬限幅";
            table["Highpass"] = "高通";
            table["Lowpass"] = "低通";
            table["Headphones"] = "耳机";
            table["Downmix"] = "下混";
            table["7.1 to 5.1"] = "7.1 转 5.1";
            table["Stereo Mix"] = "立体声混音";
            table["Fold 7.1 rear and side channels into 5.1 surrounds (pan=5.1); requires a 7.1 input"] = "将 7.1 的后置与侧置声道并入 5.1 环绕声（pan=5.1）；需要 7.1 输入";
            table["Downmix 5.1 to stereo with clip-safe pan coefficients; enable 7.1 to 5.1 first for 7.1 input"] = "使用防削波的 pan 系数将 5.1 下混为立体声；7.1 输入请先启用 7.1 转 5.1";

            return table;
        }
    }
}