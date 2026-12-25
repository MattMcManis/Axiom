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
along with this program.If not, see <http://www.gnu.org/licenses/>. 
---------------------------------------------------------------------- */

/* ----------------------------------
 METHODS

 * Generate FFmpeg Args
---------------------------------- */

using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Documents;
using ViewModel;
using Axiom;

namespace Generate
{
    public partial class FFmpeg
    {
        public class Batch
        {
            private static readonly string[] BatchSubtitleExtensions = new[] { ".ass", ".srt", ".ssa", ".sub", ".vtt" };

            private static bool BatchSubtitleMatchEnabled()
            {
                return VM.MainView.Batch_IsChecked &&
                       VM.SubtitleView.Subtitle_BatchMatch_IsChecked &&
                       VM.SubtitleView.Subtitle_Codec_SelectedItem == "Burn";
            }

            private static string NormalizeBatchSubtitleSuffix()
            {
                string suffix = (VM.SubtitleView.Subtitle_BatchSuffix_Text ?? string.Empty).Trim().Trim('"');
                suffix = suffix.Trim('.');
                if (suffix.Length > 0)
                {
                    suffix = "." + suffix;
                }
                return suffix;
            }

            private static string ResolveBatchSubtitleFolder(string inputRoot)
            {
                string folder = (VM.SubtitleView.Subtitle_BatchFolder_Text ?? string.Empty).Trim().Trim('"');
                if (string.IsNullOrEmpty(folder))
                {
                    return string.Empty;
                }

                string resolved = Path.IsPathRooted(folder)
                    ? folder
                    : Path.Combine(inputRoot, folder);

                return resolved.TrimEnd('\\') + "\\";
            }

            private static string PsSingleQuote(string value)
            {
                return "'" + (value ?? string.Empty).Replace("'", "''") + "'";
            }

            private static string BuildCmdBatchSubtitleSetup(string inputRoot)
            {
                string suffix = NormalizeBatchSubtitleSuffix();
                string folder = ResolveBatchSubtitleFolder(inputRoot);
                string dirCommand = string.IsNullOrEmpty(folder)
                    ? "set \"batchSubtitleDir=%~dpf\""
                    : "set \"batchSubtitleDir=" + folder + "\"";
                string basePath = "!batchSubtitleDir!%~nf" + suffix;

                // Wrap each conditional check in parentheses before separating with '&', so a
                // false condition does not swallow the following commands (including ffmpeg).
                // This also keeps the setup attached to the outer per-file loop, not to a nested loop.
                StringBuilder cmd = new StringBuilder();
                cmd.Append("&& ").Append(dirCommand);
                cmd.Append(" & set \"batchSubtitleFile=\" & set \"batchSubtitleFilter=null\"");
                foreach (string extension in BatchSubtitleExtensions)
                {
                    string candidate = basePath + extension;
                    cmd.Append(" & (if not defined batchSubtitleFile if exist \"").Append(candidate)
                       .Append("\" set \"batchSubtitleFile=").Append(candidate).Append("\")");
                }
                cmd.Append(" & (if defined batchSubtitleFile (set \"batchSubtitleFile=!batchSubtitleFile:\\=/!\" & set \"batchSubtitleFile=!batchSubtitleFile::=\\:!\" & set \"batchSubtitleFilter=subtitles='!batchSubtitleFile!'\"))");
                // Unconditional success command so the following `&& ffmpeg ...` always runs.
                cmd.Append(" & set \"batchSubtitleReady=1\"");
                return cmd.ToString();
            }

            private static string BuildPsBatchSubtitleSetup(string inputRoot)
            {
                string suffix = NormalizeBatchSubtitleSuffix();
                string folder = ResolveBatchSubtitleFolder(inputRoot);
                string dirExpression = string.IsNullOrEmpty(folder)
                    ? "$f.DirectoryName"
                    : PsSingleQuote(folder);

                return "$batchSubtitleFilter = 'null'; " +
                       "$batchSubtitleDir = " + dirExpression + "; " +
                       "$batchSubtitleBase = $f.BaseName + " + PsSingleQuote(suffix) + "; " +
                       "foreach ($batchSubtitleExt in @('.ass','.srt','.ssa','.sub','.vtt')) { " +
                       "$batchSubtitleCandidate = Join-Path $batchSubtitleDir ($batchSubtitleBase + $batchSubtitleExt); " +
                       "if (Test-Path -LiteralPath $batchSubtitleCandidate) { " +
                       "$batchSubtitleEscaped = $batchSubtitleCandidate.Replace('\\','/').Replace(':','\\:'); " +
                       "$batchSubtitleFilter = \"subtitles='$batchSubtitleEscaped'\"; break } };";
            }

            /// <summary>
            /// FFmpeg Batch - Generate Args
            /// </summary>
            public static void Generate_FFmpegArgs()
            {
                if (VM.MainView.Batch_IsChecked == true)
                {
                    // Log Console Message /////////
                    Log.WriteAction = () =>
                    {
                        Log.logParagraph.Inlines.Add(new LineBreak());
                        Log.logParagraph.Inlines.Add(new LineBreak());
                        Log.logParagraph.Inlines.Add(new Bold(new Run("Batch: ")) { Foreground = Log.ConsoleDefault });
                        Log.logParagraph.Inlines.Add(new Run(Convert.ToString(VM.MainView.Batch_IsChecked)) { Foreground = Log.ConsoleDefault });
                        Log.logParagraph.Inlines.Add(new LineBreak());
                        Log.logParagraph.Inlines.Add(new LineBreak());
                        Log.logParagraph.Inlines.Add(new Bold(new Run("Generating Batch Script...")) { Foreground = Log.ConsoleTitle });
                        Log.logParagraph.Inlines.Add(new LineBreak());
                        Log.logParagraph.Inlines.Add(new Run(FFmpeg.ffmpegArgs) { Foreground = Log.ConsoleDefault });
                    };
                    Log.LogActions.Add(Log.WriteAction);


                    List<string> ffmpegBatchArgsList = new List<string>();

                    bool preserveFolders = VM.MainView.BatchPreserveFolderStructure_IsChecked;
                    string inputRoot = VM.MainView.Input_Text.TrimEnd('\\');
                    string outputRoot = preserveFolders ? MainWindow.BatchOutputRoot().TrimEnd('\\') : string.Empty;
                    string batchSubtitleCmd = BatchSubtitleMatchEnabled() ? BuildCmdBatchSubtitleSetup(inputRoot) : string.Empty;
                    string batchSubtitlePs = BatchSubtitleMatchEnabled() ? BuildPsBatchSubtitleSetup(inputRoot) : string.Empty;

                    switch (VM.ConfigureView.Shell_SelectedItem)
                    {
                        // -------------------------
                        // CMD
                        // -------------------------
                        case "CMD":
                            // -------------------------
                            // Batch Arguments Full
                            // -------------------------
                            if (preserveFolders)
                            {
                                string outputRootSlash = outputRoot + "\\";

                                ffmpegBatchArgsList = new List<string>()
                                {
                                    "setlocal EnableDelayedExpansion &&",
                                    "pushd",
                                    "\"" + inputRoot + "\"" + " && ",

                                    "\r\n\r\n" + "for /r \"" + inputRoot + "\" %f in",
                                    "(*" + MainWindow.inputExt + ")",
                                    "do (echo)",

                                    (string.IsNullOrEmpty(batchSubtitleCmd) ? string.Empty : "\r\n\r\n" + batchSubtitleCmd),

                                    // Compute subfolder relative to input root and create it under output root.
                                    // Replace the input root with "." so the result is never empty
                                    // (an empty delayed-expansion replacement leaves the literal variable name).
                                    "\r\n\r\n" + "&& set \"relDir=%~dpf\"",
                                    "\r\n\r\n" + "&& set \"relDir=!relDir:" + inputRoot + "=.!\"",
                                    "\r\n\r\n" + "&& md \"" + outputRootSlash + "!relDir!\" 2>nul",

                                    // Video
                                    "\r\n\r\n" +
                                    Video.Quality.BatchVideoQualityAuto(VM.MainView.Batch_IsChecked,
                                                                        VM.VideoView.Video_Codec_SelectedItem,
                                                                        VM.VideoView.Video_Quality_SelectedItem
                                                                       ),

                                    // Audio
                                    "\r\n\r\n" +
                                    Audio.Quality.BatchAudioQualityAuto(VM.MainView.Batch_IsChecked,
                                                                        VM.AudioView.Audio_Codec_SelectedItem,
                                                                        VM.AudioView.Audio_Quality_SelectedItem
                                                                       ),
                                    "\r\n\r\n" +
                                    Audio.Quality.BatchAudioBitRateLimiter(VM.AudioView.Audio_Codec_SelectedItem,
                                                                           VM.AudioView.Audio_Quality_SelectedItem
                                                                          ),

                                    "\r\n\r\n" +
                                    "&",
                                };
                            }
                            else
                            {
                                ffmpegBatchArgsList = new List<string>()
                                {
                                    (string.IsNullOrEmpty(batchSubtitleCmd) ? string.Empty : "setlocal EnableDelayedExpansion &&"),
                                    "pushd",
                                    "\"" + MainWindow.BatchInputDirectory() + "\"" + " && ",

                                    "\r\n\r\n" + "for %f in",
                                    "(*" + MainWindow.inputExt + ")",
                                    "do (echo)",

                                    (string.IsNullOrEmpty(batchSubtitleCmd) ? string.Empty : "\r\n\r\n" + batchSubtitleCmd),

                                    // Video
                                    "\r\n\r\n" +
                                    Video.Quality.BatchVideoQualityAuto(VM.MainView.Batch_IsChecked,
                                                                        VM.VideoView.Video_Codec_SelectedItem,
                                                                        VM.VideoView.Video_Quality_SelectedItem
                                                                       ),

                                    // Audio
                                    "\r\n\r\n" +
                                    Audio.Quality.BatchAudioQualityAuto(VM.MainView.Batch_IsChecked,
                                                                        VM.AudioView.Audio_Codec_SelectedItem,
                                                                        VM.AudioView.Audio_Quality_SelectedItem
                                                                       ),
                                    "\r\n\r\n" +
                                    Audio.Quality.BatchAudioBitRateLimiter(VM.AudioView.Audio_Codec_SelectedItem,
                                                                           VM.AudioView.Audio_Quality_SelectedItem
                                                                          ),

                                    "\r\n\r\n" +
                                    "&&",
                                };
                            }

                            // Add Arguments to ffmpegBatchArgsList
                            switch (VM.VideoView.Video_Pass_SelectedItem)
                            {
                                // -------------------------
                                // CRF
                                // -------------------------
                                case "CRF":
                                    ffmpegBatchArgsList.Add("\r\n\r\n" + FFmpeg.CRF.Arguments());
                                    break;

                                // -------------------------
                                // 1 Pass
                                // -------------------------
                                case "1 Pass":
                                    ffmpegBatchArgsList.Add("\r\n\r\n" + FFmpeg._1_Pass.Arguments());
                                    break;

                                // -------------------------
                                // 2 Pass
                                // -------------------------
                                case "2 Pass":
                                    ffmpegBatchArgsList.Add("\r\n\r\n" + FFmpeg._2_Pass.Arguments());
                                    break;

                                // -------------------------
                                // Empty, none, auto / Audio
                                // -------------------------
                                default:
                                    ffmpegBatchArgsList.Add("\r\n\r\n" + FFmpeg._1_Pass.Arguments());
                                    break;
                            }

                            break;

                        // -------------------------
                        // PowerShell
                        // -------------------------
                        case "PowerShell":
                            // Video Auto Quality Detect Bitrate
                            string vBitRateBatch = string.Empty;
                            if (VM.VideoView.Video_Quality_SelectedItem == "Auto")
                            {
                                vBitRateBatch = "$vBitrate = " + Sys.Shell.PowerShell_CallOperator_FFprobe() + Analyze.FFprobe.ffprobe + " -v error -select_streams v:0 -show_entries " + Analyze.FFprobe.vEntryTypeBatch + " -of default=noprint_wrappers=1:nokey=1 `\"$fullName`\"" + ";";
                            }

                            // Audio Auto Quality Detect Bitrate
                            string aBitRateBatch = string.Empty;
                            string aBitRateBatch_NullCheck = string.Empty;
                            string aBitRateBatch_Limited = string.Empty;
                            if (VM.AudioView.Audio_Quality_SelectedItem == "Auto")
                            {
                                aBitRateBatch = "$aBitrate = " + Sys.Shell.PowerShell_CallOperator_FFprobe() + Analyze.FFprobe.ffprobe + " -v error -select_streams a:0 -show_entries " + Analyze.FFprobe.aEntryType + " -of default=noprint_wrappers=1:nokey=1 `\"$fullName`\"" + ";";

                                // Bitrate Null Check
                                aBitRateBatch_NullCheck = "if (!$aBitrate) { $aBitrate = 0};";

                                // Bitrate Limiter
                                switch (VM.AudioView.Audio_Codec_SelectedItem)
                                {
                                    // Vorbis
                                    case "Vorbis":
                                        aBitRateBatch_Limited = "if ($aBitrate -gt 500000) { $aBitrate = 500000 };";
                                        break;

                                    // Opus
                                    case "Opus":
                                        aBitRateBatch_Limited = "if ($aBitrate -gt 510000) { $aBitrate = 510000 };";
                                        break;

                                    // AAC
                                    case "AAC":
                                        aBitRateBatch_Limited = "if ($aBitrate -gt 400000) { $aBitrate = 400000 };";
                                        break;

                                    // AC3
                                    case "AC3":
                                        aBitRateBatch_Limited = "if ($aBitrate -gt 640000) { $aBitrate = 640000 };";
                                        break;

                                    // DTS
                                    case "DTS":
                                        aBitRateBatch_Limited = "if ($aBitrate -lt 320000) { $aBitrate = 320000 };" + 
                                                                "\r\n" +
                                                                "if ($aBitrate -gt 1509075) { $aBitrate = 1509075 };";
                                        break;

                                    // MP2
                                    case "MP2":
                                        aBitRateBatch_Limited = "if ($aBitrate -gt 384000) { $aBitrate = 384000 };";
                                        break;

                                    // LAME
                                    case "LAME":
                                        aBitRateBatch_Limited = "if ($aBitrate -gt 320000) { $aBitrate = 320000 };";
                                        break;

                                    //// FLAC
                                    // Do not use, empty is FFmpeg default
                                    //case "FLAC":
                                    //    aBitRateBatch_Limited = "if ($aBitrate -gt 1411000) { $aBitrate = 1411000 };";
                                    //    break;

                                    //// PCM
                                    // Do not use, empty is FFmpeg default
                                    //case "PCM":
                                    //    aBitRateBatch_Limited = "if ($aBitrate -gt 1536000) { $aBitrate = 1536000 };";
                                    //    break;
                                }
                            }

                            // -------------------------
                            // Batch Arguments Full
                            // -------------------------
                            ffmpegBatchArgsList = new List<string>()
                            {
                                "$files = Get-ChildItem " + "\"" + inputRoot + "\"" + " -Filter *" + MainWindow.inputExt + (preserveFolders ? " -Recurse" : "") + ";", // trim the dir's end backslash
                                //"\r\n\r\n" + ";",
                                (preserveFolders
                                    ? "\r\n" + "$rootDir = (Get-Item " + "\"" + inputRoot + "\"" + ").FullName.TrimEnd('\\');"
                                    : string.Empty),

                                "\r\n\r\n" + 
                                "foreach ($f in $files) {" +

                                "\r\n\r\n" +
                                "$fullName = $f.FullName" + ";", // capture full path + name + extension to variable
                                "\r\n" + 
                                "$inputName = $f.Name" + ";", // capture name + extension to variable
                                "\r\n" +
                                "$outputName = (Get-Item $fullName).Basename" + ";", // capture name only, remove extension
                                "\r\n" +
                                (string.IsNullOrEmpty(batchSubtitlePs) ? string.Empty : batchSubtitlePs + "\r\n") +
                                (preserveFolders
                                    ? "$relativeDir = $f.DirectoryName.Substring($rootDir.Length).TrimStart('\\');" + "\r\n" +
                                      "$outputSubDir = if ($relativeDir) { Join-Path " + "\"" + outputRoot + "\"" + " $relativeDir } else { " + "\"" + outputRoot + "\"" + " };" + "\r\n" +
                                      "if (!(Test-Path -LiteralPath $outputSubDir)) { New-Item -ItemType Directory -Path $outputSubDir -Force | Out-Null };"
                                    : string.Empty),
                                "\r\n" +
                                vBitRateBatch, // capture video bitrate to variable
                                "\r\n" +
                                aBitRateBatch, // capture audio bitrate to variable
                                "\r\n" +
                                aBitRateBatch_NullCheck, // check if bitrate is null, change to 0
                                "\r\n" +
                                aBitRateBatch_Limited, // limit audio bitrate

                                //"\r\n\r\n" + "}"
                            };

                            // Add Arguments to ffmpegBatchArgsList
                            switch (VM.VideoView.Video_Pass_SelectedItem)
                            {
                                // -------------------------
                                // CRF
                                // -------------------------
                                case "CRF":
                                    ffmpegBatchArgsList.Add("\r\n\r\n" + FFmpeg.CRF.Arguments());
                                    break;

                                // -------------------------
                                // 1 Pass
                                // -------------------------
                                case "1 Pass":
                                    ffmpegBatchArgsList.Add("\r\n\r\n" + FFmpeg._1_Pass.Arguments());
                                    break;

                                // -------------------------
                                // 2 Pass
                                // -------------------------
                                case "2 Pass":
                                    ffmpegBatchArgsList.Add("\r\n\r\n" + FFmpeg._2_Pass.Arguments());
                                    break;

                                // -------------------------
                                // Empty, none, auto / Audio
                                // -------------------------
                                default:
                                    ffmpegBatchArgsList.Add("\r\n\r\n" + FFmpeg._1_Pass.Arguments());
                                    break;
                            }

                            // Add Closing Bracket
                            ffmpegBatchArgsList.Add("\r\n\r\n" + "}");
                            break;
                    }

                    // Join List with Spaces
                    // Remove: Empty, Null, Standalone LineBreak
                    FFmpeg.ffmpegArgsSort = string.Join(" ", ffmpegBatchArgsList
                                                             .Where(s => !string.IsNullOrWhiteSpace(s))
                                                             .Where(s => !s.Equals(Environment.NewLine))
                                                             .Where(s => !s.Equals("\r\n\r\n"))
                                                             .Where(s => !s.Equals("\r\n"))
                                                             .Where(s => !s.Equals("\n"))
                                                             .Where(s => !s.Equals("\u2028"))
                                                             .Where(s => !s.Equals("\u000A"))
                                                             .Where(s => !s.Equals("\u000B"))
                                                             .Where(s => !s.Equals("\u000C"))
                                                             .Where(s => !s.Equals("\u000D"))
                                                             .Where(s => !s.Equals("\u0085"))
                                                             .Where(s => !s.Equals("\u2028"))
                                                             .Where(s => !s.Equals("\u2029"))
                                            );

                    // Inline 
                    FFmpeg.ffmpegArgs = MainWindow.RemoveLineBreaks(FFmpeg.ffmpegArgsSort);
                }
            }
        }
    }
}
