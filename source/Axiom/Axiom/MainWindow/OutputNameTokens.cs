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

using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using ViewModel;
// Disable XML Comment warnings
#pragma warning disable 1591
#pragma warning disable 1587
#pragma warning disable 1570

namespace Axiom
{
    /// <summary>
    /// Output file name variables (upstream issue #50).
    /// Expands &lt;token&gt; placeholders inside an output file name with the current Axiom settings,
    /// e.g. "clip &lt;size&gt; &lt;vcodec&gt; crf&lt;crf&gt; p-&lt;preset&gt; &lt;acodec&gt;.mp4".
    /// </summary>
    public static class OutputNameTokens
    {
        /// <summary>
        /// Matches a placeholder such as &lt;size&gt; or &lt;vcodec&gt;.
        /// Angle brackets are not allowed in Windows file names, so they never collide with literal text.
        /// </summary>
        public static readonly Regex Pattern = new Regex(@"<([A-Za-z][A-Za-z0-9_-]*)>", RegexOptions.Compiled);

        /// <summary>
        /// Alternate spellings accepted for the documented token names.
        /// Keys are normalized (lowercase, no dashes/underscores).
        /// </summary>
        private static readonly Dictionary<string, string> Aliases = new Dictionary<string, string>(StringComparer.Ordinal)
        {
            { "videocodec", "vcodec" },
            { "videobitrate", "vbitrate" },
            { "resolution", "size" },
            { "speed", "preset" },
            { "framerate", "fps" },
            { "audiocodec", "acodec" },
            { "audiobitrate", "abitrate" },
            { "channel", "channels" },
            { "filename", "name" },
            { "ext", "outputext" },
        };

        /// <summary>
        /// Normalizes a placeholder name: lowercase, without '-' or '_'.
        /// </summary>
        public static string NormalizeKey(string key)
        {
            if (string.IsNullOrEmpty(key))
            {
                return string.Empty;
            }

            return key.Replace("-", string.Empty)
                      .Replace("_", string.Empty)
                      .ToLowerInvariant();
        }

        /// <summary>
        /// Replaces supported &lt;token&gt; placeholders in <paramref name="fileName"/> using <paramref name="values"/>.
        /// Unknown placeholders are left untouched so typos stay visible.
        /// </summary>
        public static string Expand(string fileName, IDictionary<string, string> values)
        {
            if (string.IsNullOrEmpty(fileName) ||
                fileName.IndexOf('<') < 0 ||
                fileName.IndexOf('>') < 0 ||
                values == null)
            {
                return fileName;
            }

            string expanded = Pattern.Replace(fileName, match =>
            {
                string key = NormalizeKey(match.Groups[1].Value);

                if (Aliases.TryGetValue(key, out string alias))
                {
                    key = alias;
                }

                return values.TryGetValue(key, out string value)
                    ? Sanitize(value)
                    : match.Value;
            });

            // Collapse spaces left behind by empty values, e.g. "clip 1080p  .mp4"
            expanded = Regex.Replace(expanded, @"\s{2,}", " ").Trim();

            return expanded;
        }

        /// <summary>
        /// Expands &lt;token&gt; placeholders in <paramref name="fileName"/> using the current Axiom settings.
        /// </summary>
        public static string ExpandWithSettings(string fileName)
        {
            if (string.IsNullOrEmpty(fileName) ||
                fileName.IndexOf('<') < 0 ||
                fileName.IndexOf('>') < 0)
            {
                return fileName;
            }

            return Expand(fileName, GetValues());
        }

        /// <summary>
        /// Removes characters which are not allowed in a Windows file name and trims the value.
        /// </summary>
        public static string Sanitize(string value)
        {
            if (string.IsNullOrEmpty(value))
            {
                return string.Empty;
            }

            value = value.Trim();

            char[] invalid = Path.GetInvalidFileNameChars();

            if (value.IndexOfAny(invalid) >= 0)
            {
                char[] chars = value.ToCharArray();

                for (int i = 0; i < chars.Length; i++)
                {
                    if (Array.IndexOf(invalid, chars[i]) >= 0)
                    {
                        chars[i] = '-';
                    }
                }

                value = new string(chars);
            }

            return Regex.Replace(value, @"\s+", " ").Trim();
        }

        /// <summary>
        /// Trims characters which Windows does not allow at the end of a file name ('.' and ' ').
        /// </summary>
        public static string TrimFileNameEnd(string fileName)
        {
            return string.IsNullOrEmpty(fileName) ? fileName : fileName.TrimEnd('.', ' ');
        }

        // -------------------------
        // Token-safe path helpers
        // System.IO.Path throws ArgumentException for '<' and '>' on .NET Framework,
        // which are exactly the characters used by the placeholders.
        // -------------------------

        /// <summary>
        /// Path.GetDirectoryName equivalent which accepts placeholder characters.
        /// Returns an empty string when there is no directory part.
        /// </summary>
        public static string GetDirectoryName(string path)
        {
            if (string.IsNullOrEmpty(path))
            {
                return string.Empty;
            }

            string trimmed = path.TrimEnd('\\', '/');

            if (trimmed.Length == 0)
            {
                return string.Empty;
            }

            int idx = trimmed.LastIndexOfAny(new[] { '\\', '/' });

            if (idx < 0)
            {
                return string.Empty;
            }

            // Keep the root separator, e.g. "C:\file" -> "C:\"
            if (idx == 2 && char.IsLetter(trimmed[0]) && trimmed[1] == ':')
            {
                return trimmed.Substring(0, 3);
            }

            if (idx == 0)
            {
                return trimmed.Substring(0, 1);
            }

            return trimmed.Substring(0, idx);
        }

        /// <summary>
        /// Path.GetFileNameWithoutExtension equivalent which accepts placeholder characters.
        /// </summary>
        public static string GetFileNameWithoutExtension(string path)
        {
            if (string.IsNullOrEmpty(path))
            {
                return string.Empty;
            }

            int sep = path.LastIndexOfAny(new[] { '\\', '/' });
            string file = sep >= 0 ? path.Substring(sep + 1) : path;
            int dot = file.LastIndexOf('.');

            return dot >= 0 ? file.Substring(0, dot) : file;
        }

        /// <summary>
        /// Path.IsPathRooted equivalent which accepts placeholder characters.
        /// </summary>
        public static bool IsPathRooted(string path)
        {
            if (string.IsNullOrEmpty(path))
            {
                return false;
            }

            if (path[0] == '\\' || path[0] == '/')
            {
                return true;
            }

            return path.Length >= 2 && char.IsLetter(path[0]) && path[1] == ':';
        }

        /// <summary>
        /// Path.Combine equivalent for a directory and a file name which accepts placeholder characters.
        /// </summary>
        public static string CombinePath(string dir, string fileName)
        {
            if (string.IsNullOrEmpty(dir))
            {
                return fileName ?? string.Empty;
            }

            if (string.IsNullOrEmpty(fileName))
            {
                return dir;
            }

            char last = dir[dir.Length - 1];

            if (last == '\\' || last == '/')
            {
                return dir + fileName;
            }

            return dir + "\\" + fileName;
        }

        /// <summary>
        /// Builds the token value table from the current Axiom settings.
        /// All keys are normalized token names.
        /// </summary>
        public static Dictionary<string, string> GetValues()
        {
            Dictionary<string, string> values = new Dictionary<string, string>(StringComparer.Ordinal);

            if (VM.FormatView == null || VM.VideoView == null || VM.AudioView == null || VM.MainView == null)
            {
                return values;
            }

            string mediaType = VM.FormatView.Format_MediaType_SelectedItem ?? string.Empty;

            // -------------------------
            // Format
            // -------------------------

            string inputPath = VM.MainView.Input_Text ?? string.Empty;

            // Input extension (local files only)
            string inputExt = string.Empty;

            if (!string.IsNullOrWhiteSpace(inputPath) && inputPath.IndexOf("://", StringComparison.Ordinal) < 0)
            {
                int dot = inputPath.LastIndexOf('.');
                int sep = inputPath.LastIndexOfAny(new[] { '\\', '/' });

                if (dot > sep)
                {
                    inputExt = inputPath.Substring(dot + 1).Trim().ToLowerInvariant();
                }
            }

            values["inputext"] = inputExt;

            // Output extension (without the leading dot)
            string outputExt = (MainWindow.outputExt ?? string.Empty).Trim().TrimStart('.').ToLowerInvariant();
            values["outputext"] = outputExt;

            // Original input file name without extension
            string name = MainWindow.inputFileName;

            if (string.IsNullOrWhiteSpace(name) &&
                !string.IsNullOrWhiteSpace(inputPath) &&
                inputPath.IndexOf("://", StringComparison.Ordinal) < 0)
            {
                int dot = inputPath.LastIndexOf('.');
                int sep = inputPath.LastIndexOfAny(new[] { '\\', '/' });

                name = dot > sep
                    ? inputPath.Substring(sep + 1, dot - sep - 1)
                    : inputPath.Substring(sep + 1);
            }

            values["name"] = (name ?? string.Empty).Trim();

            // Date and time
            DateTime now = DateTime.Now;
            values["date"] = now.ToString("yyyy-MM-dd");
            values["time"] = now.ToString("HH-mm-ss");
            values["datetime"] = now.ToString("yyyy-MM-dd HH-mm-ss");
            values["timestamp"] = now.ToString("yyyyMMdd-HHmmss");

            // -------------------------
            // Video
            // -------------------------

            if (mediaType == "Video" || mediaType == "Image" || mediaType == "Sequence")
            {
                values["vcodec"] = Clean(VM.VideoView.Video_Codec_SelectedItem);
                values["vbitrate"] = Clean(VM.VideoView.Video_BitRate_Text);
                values["crf"] = Clean(VM.VideoView.Video_CRF_Text);

                // Encode speed: prefer the matching combo item name, fall back to the selected text
                string speed = null;

                if (VM.VideoView.Video_EncodeSpeed_Items != null)
                {
                    speed = VM.VideoView.Video_EncodeSpeed_Items
                        .FirstOrDefault(item => item != null && item.Name == VM.VideoView.Video_EncodeSpeed_SelectedItem)?.Name;
                }

                if (speed == null)
                {
                    speed = VM.VideoView.Video_EncodeSpeed_SelectedItem;
                }

                values["preset"] = SettingsCheck(speed)?.Replace(" ", "-").ToLowerInvariant();

                values["pixfmt"] = Clean(VM.VideoView.Video_PixelFormat_SelectedItem);
                values["size"] = SettingsCheck(VM.VideoView.Video_Scale_SelectedItem)?.Replace(" ", "-");
                values["fps"] = Clean(VM.VideoView.Video_FPS_SelectedItem);
                values["vsync"] = Clean(VM.VideoView.Video_Vsync_SelectedItem);
                values["hwaccel"] = SettingsCheck(VM.VideoView.Video_HWAccel_Transcode_SelectedItem)?.Replace(" ", "-");
                values["scaling"] = SettingsCheck(VM.VideoView.Video_ScalingAlgorithm_SelectedItem)?.Replace(" ", "-").ToLowerInvariant();
                values["pass"] = SettingsCheck(VM.VideoView.Video_Pass_SelectedItem)?.Replace(" ", "-");
            }

            // -------------------------
            // Audio
            // -------------------------

            values["acodec"] = Clean(VM.AudioView.Audio_Codec_SelectedItem);

            // Audio bit rate (same rules as the Output Naming tokens)
            string bitRate = string.Empty;

            if (VM.AudioView.Audio_Quality_SelectedItem == "Custom")
            {
                if (!string.IsNullOrWhiteSpace(VM.AudioView.Audio_BitRate_Text))
                {
                    bitRate = VM.AudioView.Audio_BitRate_Text.Trim() + "k";
                }
            }
            else
            {
                string quality = SettingsCheck(VM.AudioView.Audio_Quality_SelectedItem);

                if (!string.IsNullOrWhiteSpace(quality))
                {
                    bitRate = quality;

                    if (!quality.Equals("Lossless", StringComparison.OrdinalIgnoreCase))
                    {
                        bitRate += "k";
                    }
                }
            }

            if (VM.AudioView.Audio_VBR_IsChecked == true &&
                !string.IsNullOrWhiteSpace(VM.AudioView.Audio_BitRate_Text))
            {
                bitRate += "VBR";
            }

            values["abitrate"] = bitRate;

            // Channels as a number, e.g. "2"
            string channel = string.Empty;

            switch (VM.AudioView.Audio_Channel_SelectedItem)
            {
                case "Mono":
                case "1.0":
                    channel = "1";
                    break;

                case "Stereo":
                case "Joint Stereo":
                case "2.0":
                    channel = "2";
                    break;

                case "2.1":
                    channel = "2.1";
                    break;

                case "5.1":
                    channel = "5.1";
                    break;

                case "6.1":
                    channel = "6.1";
                    break;

                case "7.1":
                    channel = "7.1";
                    break;

                default:
                    channel = Clean(VM.AudioView.Audio_Channel_SelectedItem);
                    break;
            }

            values["channels"] = channel;
            values["samplerate"] = Clean(VM.AudioView.Audio_SampleRate_SelectedItem);
            values["bitdepth"] = Clean(VM.AudioView.Audio_BitDepth_SelectedItem);

            return values;
        }

        /// <summary>
        /// Trims a setting string or returns an empty string when it is unset.
        /// </summary>
        private static string Clean(string value)
        {
            return (value ?? string.Empty).Trim();
        }

        /// <summary>
        /// Axiom's SettingsCheck: returns an empty string for unset values (auto, none, off, Custom, CRF).
        /// </summary>
        private static string SettingsCheck(string value)
        {
            if (string.IsNullOrWhiteSpace(value) ||
                value.Equals("off", StringComparison.OrdinalIgnoreCase) ||
                value.Equals("none", StringComparison.OrdinalIgnoreCase) ||
                value.Equals("auto", StringComparison.OrdinalIgnoreCase) ||
                value.Equals("CRF", StringComparison.OrdinalIgnoreCase) ||
                value.Equals("Custom", StringComparison.OrdinalIgnoreCase))
            {
                return string.Empty;
            }

            return value.Trim();
        }
    }
}