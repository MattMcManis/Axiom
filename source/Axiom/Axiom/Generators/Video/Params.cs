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

 * Color Primaries
 * Color Transfer Characteristics
 * Color Space
 * Color Range
 * Color Matrix
 * Video Color
 * VideoParams

---------------------------------- */

using System;
using System.Collections.Generic;
using System.Linq;
using System.Windows.Documents;
using ViewModel;
using Axiom;
// Disable XML Comment warnings
#pragma warning disable 1591
#pragma warning disable 1587
#pragma warning disable 1570

namespace Generate.Video
{
    public class Params
    {
        public static List<string> vParamsList = new List<string>(); // multiple parameters
        public static string vParams { get; set; } // combined inline list

        /// <summary>
        /// Color Primaries
        /// <summary>
        /// <remarks>
        /// https://ffmpeg.org/ffmpeg-filters.html#colorspace
        /// </remarks>
        //public static String Color_Primaries_Filter()
        //{
        //    string colorPrimaries = string.Empty;

        //    if (VM.VideoView.Video_Color_Primaries_SelectedItem != "auto")
        //    {
        //        switch (VM.VideoView.Video_Color_Primaries_SelectedItem)
        //        {
        //            case "BT.709":
        //                colorPrimaries = "bt709";
        //                break;

        //            case "BT.470M":
        //                colorPrimaries = "bt470m";
        //                break;

        //            case "BT.470BG":
        //                colorPrimaries = "bt470bg";
        //                break;

        //            case "BT.601-6 525":
        //                colorPrimaries = "smpte170m";
        //                break;

        //            case "BT.601-6 625":
        //                colorPrimaries = "bt470bg";
        //                break;

        //            case "SMPTE-170M":
        //                colorPrimaries = "smpte170m";
        //                break;

        //            case "SMPTE-240M":
        //                colorPrimaries = "smpte240m";
        //                break;

        //            case "film":
        //                colorPrimaries = "film";
        //                break;

        //            case "SMPTE-431":
        //                colorPrimaries = "smpte431";
        //                break;

        //            case "SMPTE-432":
        //                colorPrimaries = "smpte432";
        //                break;

        //            case "BT.2020":
        //                colorPrimaries = "bt2020";
        //                break;

        //            case "JEDEC P22 phosphors":
        //                colorPrimaries = "jedec-p22";
        //                break;
        //        }

        //        return "colorprim=" + colorPrimaries;
        //    }

        //    // Auto
        //    else
        //    {
        //        return string.Empty;
        //    }
        //}

        /// <summary>
        /// Color Transfer Characteristics
        /// <summary>
        /// <remarks>
        /// https://ffmpeg.org/ffmpeg-filters.html#colorspace
        /// </remarks>
        //public static String Color_TransferCharacteristics_Filter()
        //{
        //    string colorTransferCharacteristics = string.Empty;

        //    if (VM.VideoView.Video_Color_TransferCharacteristics_SelectedItem != "auto")
        //    {
        //        switch (VM.VideoView.Video_Color_TransferCharacteristics_SelectedItem)
        //        {
        //            case "BT.709":
        //                colorTransferCharacteristics = "bt709";
        //                break;

        //            case "BT.470M":
        //                colorTransferCharacteristics = "bt470m";
        //                break;

        //            case "BT.470BG":
        //                colorTransferCharacteristics = "bt470bg";
        //                break;

        //            case "Gamma 2.2":
        //                colorTransferCharacteristics = "gamma22";
        //                break;

        //            case "Gamma 2.8":
        //                colorTransferCharacteristics = "gamma28";
        //                break;

        //            case "BT.601-6 525":
        //                colorTransferCharacteristics = "smpte170m";
        //                break;

        //            case "BT.601-6 625":
        //                colorTransferCharacteristics = "smpte170m";
        //                break;

        //            case "SMPTE-170M":
        //                colorTransferCharacteristics = "smpte170m";
        //                break;

        //            case "SMPTE-240M":
        //                colorTransferCharacteristics = "smpte240m";
        //                break;

        //            case "SRGB":
        //                colorTransferCharacteristics = "srgb";
        //                break;

        //            case "iec61966-2-1":
        //                colorTransferCharacteristics = "iec61966-2-1";
        //                break;

        //            case "iec61966-2-4":
        //                colorTransferCharacteristics = "iec61966-2-4";
        //                break;

        //            case "xvycc":
        //                colorTransferCharacteristics = "xvycc";
        //                break;

        //            case "BT.2020 10-bit":
        //                colorTransferCharacteristics = "bt2020-10";
        //                break;

        //            case "BT.2020 12-bit":
        //                colorTransferCharacteristics = "bt2020-12";
        //                break;
        //        }

        //        return "transfer=" + colorTransferCharacteristics;
        //    }

        //    // Auto
        //    else
        //    {
        //        return string.Empty;
        //    }
        //}

        ///// <summary>
        ///// Color Space
        ///// <summary>
        ///// <remarks>
        ///// https://ffmpeg.org/ffmpeg-filters.html#colorspace
        ///// </remarks>
        //public static String Color_Space_Filter()
        //{
        //    string colorSpace = string.Empty;

        //    if (VM.VideoView.Video_Color_Space_SelectedItem != "auto")
        //    {
        //        switch (VM.VideoView.Video_Color_Space_SelectedItem)
        //        {
        //            case "BT.709":
        //                colorSpace = "bt709";
        //                break;

        //            case "FCC":
        //                colorSpace = "fcc";
        //                break;

        //            case "BT.470BG":
        //                colorSpace = "bt470bg";
        //                break;

        //            case "BT.601-6 525":
        //                colorSpace = "smpte170m";
        //                break;

        //            case "BT.601-6 625":
        //                colorSpace = "bt470bg";
        //                break;

        //            case "SMPTE-170M":
        //                colorSpace = "smpte170m";
        //                break;

        //            case "SMPTE-240M":
        //                colorSpace = "smpte240m";
        //                break;

        //            case "YCgCo":
        //                colorSpace = "ycgco";
        //                break;

        //            case "BT.2020 NCL":
        //                colorSpace = "bt2020ncl";
        //                break;
        //        }

        //        return "colorspace=" + colorSpace;
        //    }

        //    // Auto
        //    else
        //    {
        //        return string.Empty;
        //    }
        //}

        /// <summary>
        /// Color Range
        /// <summary>
        /// <remarks>
        /// https://ffmpeg.org/ffmpeg-filters.html#colorspace
        /// </remarks>
        //public static String Color_Range_Filter()
        //{
        //    string colorRange = string.Empty;

        //    if (VM.VideoView.Video_Color_Range_SelectedItem != "auto")
        //    {
        //        switch (VM.VideoView.Video_Color_Range_SelectedItem)
        //        {
        //            case "TV":
        //                colorRange = "tv";
        //                break;

        //            case "PC":
        //                colorRange = "pc";
        //                break;

        //            case "MPEG":
        //                colorRange = "mpeg";
        //                break;

        //            case "JPEG":
        //                colorRange = "jpeg";
        //                break;
        //        }

        //        return "colorrange=" + colorRange;
        //    }

        //    // Auto
        //    else
        //    {
        //        return string.Empty;
        //    }
        //}

        /// <summary>
        /// Color Matrix
        /// <summary>
        /// <remarks>
        /// https://ffmpeg.org/ffmpeg-filters.html#colorspace
        /// </remarks>
        public static String Color_Matrix_Filter(string colorMatrix_SelectedItem)
        {
            // Auto
            if (colorMatrix_SelectedItem == "auto")
            {
                return string.Empty;
            }

            // Options
            string colorMatrix = "colormatrix=";

            switch (colorMatrix_SelectedItem)
            {
                case "BT.709":
                    colorMatrix += "bt709";
                    break;

                case "FCC":
                    colorMatrix += "fcc";
                    break;

                //case "BT.601":
                //    colorMatrix += "bt601";
                //    break;

                //case "BT.470":
                //    colorMatrix += "bt470";
                //    break;

                case "BT.470BG":
                    colorMatrix += "bt470bg";
                    break;

                case "SMPTE-170M":
                    colorMatrix += "smpte170m";
                    break;

                case "SMPTE-240M":
                    colorMatrix += "smpte240m";
                    break;

                    //case "BT.2020":
                    //    colorMatrix += "bt2020";
                    //    break;
            }

            // Log Console Message /////////
            Log.WriteAction = () =>
            {
                Log.logParagraph.Inlines.Add(new LineBreak());
                Log.logParagraph.Inlines.Add(new Bold(new Run("Color Matrix: ")) { Foreground = Log.ConsoleDefault });
                Log.logParagraph.Inlines.Add(new Run(colorMatrix) { Foreground = Log.ConsoleDefault });
            };
            Log.LogActions.Add(Log.WriteAction);

            return colorMatrix;
        }

        /// <summary>
        /// Hardware Encoder Check (NVENC / QSV / AMF)
        /// </summary>
        public static bool IsHardwareEncoder(string codec_SelectedItem)
        {
            return codec_SelectedItem == "H264 AMF" ||
                   codec_SelectedItem == "H264 NVENC" ||
                   codec_SelectedItem == "H264 QSV" ||
                   codec_SelectedItem == "HEVC AMF" ||
                   codec_SelectedItem == "HEVC NVENC" ||
                   codec_SelectedItem == "HEVC QSV";
        }

        /// <summary>
        /// Color Matrix Item -> FFmpeg generic -colorspace value
        /// </summary>
        /// <remarks>
        /// Same names as the x264 colormatrix / x265 colormatrix values
        /// (bt709, fcc, bt470bg, smpte170m, smpte240m).
        /// </remarks>
        public static string ColorMatrixToColorSpace(string colorMatrix_SelectedItem)
        {
            switch (colorMatrix_SelectedItem)
            {
                case "BT.709":
                    return "bt709";

                case "FCC":
                    return "fcc";

                case "BT.470BG":
                    return "bt470bg";

                case "SMPTE-170M":
                    return "smpte170m";

                case "SMPTE-240M":
                    return "smpte240m";

                default:
                    return string.Empty;
            }
        }

        /// <summary>
        /// Color Matrix for Hardware Encoders (NVENC / QSV / AMF)
        /// </summary>
        /// <remarks>
        /// -x264-params / -x265-params are private options of libx264 / libx265
        /// only. Hardware encoders ignore them (FFmpeg logs "Codec AVOption ...
        /// has not been used for any stream"), so Color Matrix is mapped to the
        /// generic FFmpeg output option -colorspace. An explicit UI Color Space
        /// selection is emitted by Color.Color_Space() and takes precedence
        /// (only one -colorspace is ever emitted).
        /// </remarks>
        public static string HardwareColorMatrixOption(string colorMatrix_SelectedItem,
                                                       string colorSpace_SelectedItem)
        {
            // Explicit UI Color Space wins, Color.Color_Space() emits it
            if (!string.IsNullOrEmpty(colorSpace_SelectedItem) &&
                colorSpace_SelectedItem != "auto")
            {
                return string.Empty;
            }

            string colorSpace = ColorMatrixToColorSpace(colorMatrix_SelectedItem);
            if (colorSpace.Length == 0)
            {
                return string.Empty;
            }

            string colorMatrix = "-colorspace " + colorSpace;

            // Log Console Message /////////
            Log.WriteAction = () =>
            {
                Log.logParagraph.Inlines.Add(new LineBreak());
                Log.logParagraph.Inlines.Add(new Bold(new Run("Color Matrix: ")) { Foreground = Log.ConsoleDefault });
                Log.logParagraph.Inlines.Add(new Run(colorMatrix) { Foreground = Log.ConsoleDefault });
            };
            Log.LogActions.Add(Log.WriteAction);

            return colorMatrix;
        }

        /// <summary>
        /// Video Color (Method)
        /// <summary>
        public static void Video_Color()
        {
            // Color List
            List<string> vColor_Params_List = new List<string>()
            {
                //VideoParams.Color_Primaries_Filter(),
                //VideoParams.Color_TransferCharacteristics_Filter(),
                //VideoParams.Color_Space_Filter(),
                //VideoParams.Color_Range_Filter(),
                Color_Matrix_Filter(VM.VideoView.Video_Color_Matrix_SelectedItem)
            };

            // Join
            string filters = string.Join("\r\n:", vColor_Params_List
                                    .Where(s => !string.IsNullOrEmpty(s)));

            // Video Filter Add
            vParamsList.Add(filters);
        }


        /// <summary>
        /// x265 rate control keys which must never be overridden by an Optimize preset
        /// </summary>
        /// <remarks>
        /// pass=, stats=, crf=, bitrate=, qp=, vbv-*, lossless
        /// </remarks>
        private static readonly HashSet<string> x265RateControlKeys = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
        {
            "pass",
            "stats",
            "crf",
            "bitrate",
            "qp",
            "vbv-maxrate",
            "vbv-bufsize",
            "vbv-init",
            "lossless"
        };

        /// <summary>
        /// x264 rate control keys which must never be overridden by an Optimize preset
        /// </summary>
        /// <remarks>
        /// pass=, stats=, crf=, bitrate=, qp=, lossless.
        /// vbv-maxrate / vbv-bufsize are intentionally not listed: the Blu-ray
        /// preset needs them for nal-hrd=vbr (libx264 warns "NAL HRD parameters
        /// require VBV parameters" and drops HRD without VBV). They are skipped
        /// when the UI MaxRate / BufSize text boxes are filled in.
        /// </remarks>
        private static readonly HashSet<string> x264RateControlKeys = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
        {
            "pass",
            "stats",
            "crf",
            "bitrate",
            "qp",
            "lossless"
        };

        /// <summary>
        /// Parameter key of an x265 pair (key=value) or the bare word itself
        /// </summary>
        private static string ParamKey(string pair)
        {
            string p = pair.Trim();
            if (p.Length == 0)
            {
                return string.Empty;
            }

            int eq = p.IndexOf('=');
            return (eq > 0 ? p.Substring(0, eq) : p).Trim();
        }

        /// <summary>
        /// Remove an option (and its value) from a command string and return the value
        /// </summary>
        /// <remarks>
        /// Handles unquoted, "quoted" and PowerShell `"quoted`" values,
        /// e.g. -x265-params "colorprim=bt2020:transfer=bt2020-10"
        /// </remarks>
        public static string ExtractOption(string command, string optionName, out string remaining)
        {
            remaining = command ?? string.Empty;

            if (string.IsNullOrEmpty(command) || string.IsNullOrEmpty(optionName))
            {
                return string.Empty;
            }

            // Find the option as a whole token
            int start = -1;
            for (int i = 0; i <= command.Length - optionName.Length; i++)
            {
                if (string.CompareOrdinal(command, i, optionName, 0, optionName.Length) != 0)
                {
                    continue;
                }

                bool leftOk = i == 0 || char.IsWhiteSpace(command[i - 1]);
                int after = i + optionName.Length;
                bool rightOk = after < command.Length && char.IsWhiteSpace(command[after]);

                if (leftOk && rightOk)
                {
                    start = i;
                    break;
                }
            }

            if (start < 0)
            {
                return string.Empty;
            }

            // Find the value
            int valuePos = start + optionName.Length;
            while (valuePos < command.Length && char.IsWhiteSpace(command[valuePos]))
            {
                valuePos++;
            }

            if (valuePos >= command.Length)
            {
                remaining = command.Substring(0, start).Trim();
                return string.Empty;
            }

            string value;
            int endPos;

            // PowerShell escaped quote `"
            if (command[valuePos] == '`' &&
                valuePos + 1 < command.Length &&
                command[valuePos + 1] == '"')
            {
                int close = command.IndexOf("`\"", valuePos + 2, StringComparison.Ordinal);
                if (close < 0)
                {
                    remaining = command.Substring(0, start).Trim();
                    return string.Empty;
                }

                value = command.Substring(valuePos + 2, close - (valuePos + 2));
                endPos = close + 2;
            }
            // "Quoted"
            else if (command[valuePos] == '"')
            {
                int close = command.IndexOf('"', valuePos + 1);
                if (close < 0)
                {
                    remaining = command.Substring(0, start).Trim();
                    return string.Empty;
                }

                value = command.Substring(valuePos + 1, close - valuePos - 1);
                endPos = close + 1;
            }
            // Unquoted
            else
            {
                int close = command.IndexOf(' ', valuePos);
                if (close < 0)
                {
                    close = command.Length;
                }

                value = command.Substring(valuePos, close - valuePos);
                endPos = close;
            }

            // Remove the option from the command, keep any other flags
            string before = command.Substring(0, start).TrimEnd();
            string afterStr = command.Substring(endPos).TrimStart();

            if (before.Length > 0 && afterStr.Length > 0)
            {
                remaining = before + " " + afterStr;
            }
            else
            {
                remaining = before + afterStr;
            }

            return value;
        }

        /// <summary>
        /// Video Optimize (Method)
        /// </summary>
        /// <remarks>
        /// x264 / x265 Optimize presets (x264 Blu-ray, x265 UHD) can carry extra
        /// -x264-params / -x265-params values. FFmpeg keeps only the last such
        /// option on the command line, so they are merged into the single params
        /// option built by QualityParams instead of being emitted a second time
        /// by Quality.Optimize.
        /// </remarks>
        public static void Video_Optimize(string codec_SelectedItem)
        {
            string paramsOption;
            if (codec_SelectedItem == "x264")
            {
                paramsOption = "-x264-params";
            }
            else if (codec_SelectedItem == "x265")
            {
                paramsOption = "-x265-params";
            }
            else
            {
                return;
            }

            var optimizeItems = VM.VideoView.Video_Optimize_Items;
            string optimizeSelectedItem = VM.VideoView.Video_Optimize_SelectedItem;

            if (optimizeItems == null)
            {
                return;
            }

            string optimizeCommand = optimizeItems
                                     .FirstOrDefault(item => item.Name == optimizeSelectedItem)?.Command;

            if (string.IsNullOrWhiteSpace(optimizeCommand))
            {
                return;
            }

            string remaining;
            string presetParams = ExtractOption(optimizeCommand, paramsOption, out remaining);

            if (string.IsNullOrWhiteSpace(presetParams))
            {
                return;
            }

            // Keys already set by the quality / color params (crf=, pass=, lossless, colormatrix=, ...)
            HashSet<string> usedKeys = new HashSet<string>(StringComparer.OrdinalIgnoreCase);

            foreach (string entry in vParamsList)
            {
                if (string.IsNullOrWhiteSpace(entry))
                {
                    continue;
                }

                foreach (string pair in entry.Split(':'))
                {
                    string key = ParamKey(pair);
                    if (key.Length > 0)
                    {
                        usedKeys.Add(key);
                    }
                }
            }

            // Explicit UI color selections also win over preset defaults: the
            // generic -color_primaries / -color_trc / -colorspace options are
            // ignored by libx264 / libx265 when the params string sets the same
            // value (the params string is applied last in the encoder).
            if (!string.IsNullOrEmpty(VM.VideoView.Video_Color_Primaries_SelectedItem) &&
                VM.VideoView.Video_Color_Primaries_SelectedItem != "auto")
            {
                usedKeys.Add("colorprim");
            }

            if (!string.IsNullOrEmpty(VM.VideoView.Video_Color_TransferCharacteristics_SelectedItem) &&
                VM.VideoView.Video_Color_TransferCharacteristics_SelectedItem != "auto")
            {
                usedKeys.Add("transfer");
            }

            if ((!string.IsNullOrEmpty(VM.VideoView.Video_Color_Matrix_SelectedItem) &&
                 VM.VideoView.Video_Color_Matrix_SelectedItem != "auto") ||
                (!string.IsNullOrEmpty(VM.VideoView.Video_Color_Space_SelectedItem) &&
                 VM.VideoView.Video_Color_Space_SelectedItem != "auto"))
            {
                // x264 / x265 both name the color matrix parameter colormatrix
                usedKeys.Add("colormatrix");
            }

            // An explicit UI level wins over a preset level= key (x264 Blu-ray)
            if (!string.IsNullOrWhiteSpace(VM.VideoView.Video_Optimize_Level_SelectedItem) &&
                VM.VideoView.Video_Optimize_Level_SelectedItem != "none")
            {
                usedKeys.Add("level");
            }

            // x264 Blu-ray VBV limits stay unless the UI sets its own MaxRate / BufSize
            if (codec_SelectedItem == "x264")
            {
                if (!string.IsNullOrWhiteSpace(VM.VideoView.Video_MaxRate_Text))
                {
                    usedKeys.Add("vbv-maxrate");
                }

                if (!string.IsNullOrWhiteSpace(VM.VideoView.Video_BufSize_Text))
                {
                    usedKeys.Add("vbv-bufsize");
                }
            }

            HashSet<string> rateControlKeys = codec_SelectedItem == "x264" ? x264RateControlKeys : x265RateControlKeys;

            // Drop preset keys which would override rate control or duplicate
            // a value already generated here (quality params always win)
            HashSet<string> presetKeys = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            List<string> presetValues = new List<string>();

            foreach (string pair in presetParams.Split(':'))
            {
                string p = pair.Trim();
                if (p.Length == 0)
                {
                    continue;
                }

                string key = ParamKey(p);
                if (key.Length == 0)
                {
                    continue;
                }

                if (rateControlKeys.Contains(key) ||
                    usedKeys.Contains(key) ||
                    presetKeys.Contains(key))
                {
                    continue;
                }

                presetKeys.Add(key);
                presetValues.Add(p);
            }

            if (presetValues.Count == 0)
            {
                return;
            }

            string merged = string.Join(":", presetValues);

            // Insert first so the quality params come last and win on any conflict
            // Avoid adding twice if QualityParams is called again without a reset
            if (!vParamsList.Contains(merged))
            {
                vParamsList.Insert(0, merged);
            }
        }

        /// <summary>
        /// Quality Parameters Combine (Method)
        /// <summary>
        /// <remarks>
        /// For x264 and x265 only (e.g. -x265-params "crf=25").
        /// These are different than codec parameters (e.g. -c:v libx265 -strict -2).
        /// </remarks>
        public static String QualityParams(string quality_SelectedItem,
                                           string codec_SelectedItem,
                                           string format_MediaType_SelectedItem
            )
        {
            // Video BitRate None Check
            // Video Codec None Check
            // Codec Copy Check
            // Media Type Check
            if (quality_SelectedItem != "None" &&
                codec_SelectedItem != "None" &&
                codec_SelectedItem != "Copy" &&
                format_MediaType_SelectedItem != "Audio")
            {
                // Only for x264/x265/HW Accel Codecs
                if (codec_SelectedItem == "x264" ||
                    codec_SelectedItem == "H264 AMF" ||
                    codec_SelectedItem == "H264 NVENC" ||
                    codec_SelectedItem == "H264 QSV" ||
                    codec_SelectedItem == "x265" ||
                    codec_SelectedItem == "HEVC AMF" ||
                    codec_SelectedItem == "HEVC NVENC" ||
                    codec_SelectedItem == "HEVC QSV")
                {
                    // --------------------------------------------------
                    // Hardware Encoders (NVENC / QSV / AMF)
                    // --------------------------------------------------
                    // -x264-params / -x265-params are private options of libx264 /
                    // libx265 only. Hardware encoders ignore them (FFmpeg warns
                    // "Codec AVOption ... has not been used for any stream"), so
                    // Color Matrix is mapped to the generic FFmpeg output option
                    // -colorspace instead. An explicit UI Color Space selection is
                    // emitted by Color.Color_Space and takes precedence.
                    if (IsHardwareEncoder(codec_SelectedItem))
                    {
                        if (vParamsList != null && vParamsList.Count > 0)
                        {
                            vParamsList.Clear();
                            vParamsList.TrimExcess();
                        }

                        vParams = HardwareColorMatrixOption(VM.VideoView.Video_Color_Matrix_SelectedItem,
                                                            VM.VideoView.Video_Color_Space_SelectedItem);

                        return vParams;
                    }

                    // --------------------------------------------------
                    // Add Each Filter to Master Filters List
                    // --------------------------------------------------
                    //MessageBox.Show(string.Join("", VideoParams.vParamsList)); //debug
                    // -------------------------
                    // Color
                    // -------------------------
                    Video_Color();

                    // -------------------------
                    // Optimize Preset Params
                    // -------------------------
                    // FFmpeg/libx264/libx265 keep only the last -x264-params /
                    // -x265-params option on the command line. A second option emitted
                    // later by Quality.Optimize() (x264 Blu-ray preset, x265 UHD
                    // preset) replaced this one and silently dropped the UI
                    // colormatrix= (x264: the only entry built here) or crf= / pass= /
                    // lossless (x265). Merge the preset values into this single params
                    // option instead.
                    if (codec_SelectedItem == "x264" ||
                        codec_SelectedItem == "x265")
                    {
                        Video_Optimize(codec_SelectedItem);
                    }

                    // -------------------------
                    // Empty Halt
                    // -------------------------
                    if (vParamsList == null ||  // Null Check
                        vParamsList.Count == 0) // None Check
                    {
                        return string.Empty;
                    }

                    // -------------------------
                    // Remove Empty Strings
                    // -------------------------
                    vParamsList.RemoveAll(s => string.IsNullOrEmpty(s));

                    // -------------------------
                    // Codec
                    // -------------------------
                    string codec = string.Empty;
                    // x264
                    if (codec_SelectedItem == "x264" ||
                        codec_SelectedItem == "H264 AMF" ||
                        codec_SelectedItem == "H264 NVENC" ||
                        codec_SelectedItem == "H264 QSV")
                    {
                        codec = "-x264-params ";
                    }
                    // x265
                    else if (codec_SelectedItem == "x265" ||
                             codec_SelectedItem == "HEVC AMF" ||
                             codec_SelectedItem == "HEVC NVENC" ||
                             codec_SelectedItem == "HEVC QSV")
                    {
                        codec = "-x265-params ";
                    }

                    //switch (VM.VideoView.Video_Codec_SelectedItem)
                    //{
                    //    // x264
                    //    case "x264":
                    //        codec = "-x264-params ";
                    //        break;
                    //    // x265
                    //    case "x265":
                    //        codec = "-x265-params ";
                    //        break;
                    //        // All Other Codecs
                    //        //default:
                    //        //return string.Empty;
                    //}

                    // -------------------------
                    // 1 Param
                    // -------------------------
                    if (vParamsList.Count == 1)
                    {
                        // Always wrap in quotes
                        //vParams = codec + "\"" + string.Join("", vParamsList
                        //                               .Where(s => !string.IsNullOrEmpty(s)))
                        //                + "\"";
                        vParams = codec + MainWindow.WrapWithQuotes(string.Join("", vParamsList
                                                                                    .Where(s => !string.IsNullOrEmpty(s))
                                                                                )
                                                                    );
                    }

                    // -------------------------
                    // Multiple Params
                    // -------------------------
                    else if (vParamsList.Count > 1)
                    {
                        // Always wrap in quotes
                        // Linebreak beginning and end
                        //vParams = codec + "\"\r\n" + string.Join("\r\n:", vParamsList
                        //                                   .Where(s => !string.IsNullOrEmpty(s)))
                        //                + "\r\n\"";
                        vParams = codec + MainWindow.WrapWithQuotes("\r\n" +
                                                                    string.Join("\r\n:", vParamsList
                                                                                            .Where(s => !string.IsNullOrEmpty(s))
                                                                                ) +
                                                                    "\r\n"
                                                                    );
                    }

                    // -------------------------
                    // Unknown
                    // -------------------------
                    else
                    {
                        vParams = string.Empty;
                    }
                }
            }
            //MessageBox.Show(vParams); //debug

            // Return Value
            return vParams;
        }
    
    }
}
