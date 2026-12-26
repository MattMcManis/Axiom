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

using Axiom;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows;
using ViewModel;

namespace Generate.Subtitle
{
    public class Metadata
    {
        public static List<string> titleList = new List<string>();

        public static List<string> languageList = new List<string>();

        public static List<string> delayList = new List<string>();

        /// <summary>
        /// Subtitles Metadata
        /// </summary>
        public static String Subtitles()
        {
            string metadata = string.Empty;

            if (VM.SubtitleView.Subtitle_Stream_SelectedItem == "mux")
            {
                try
                {
                    for (var i = 0; i < VM.SubtitleView.Subtitle_ListView_Items.Count; i++)
                    {
                        // Title
                        if (!string.IsNullOrWhiteSpace(titleList[i]))
                        {
                            metadata += "-metadata:s:s:" + i + " title=" + MainWindow.WrapWithQuotes(titleList[i]) + " ";
                        }

                        // Language
                        if (!string.IsNullOrWhiteSpace(languageList[i]) &&
                            languageList[i] != "none")
                        {
                            metadata += "-metadata:s:s:" + i + " language=" + MainWindow.WrapWithQuotes(
                                                                                VM.SubtitleView.Subtitle_Metadata_Language_Items
                                                                                    .FirstOrDefault(item => item.Name == languageList[i])?.Param
                                                                            ) + " ";
                        }
                    }
                }
                catch (Exception ex)
                {
                    MessageBox.Show(ex.ToString(),
                                    "Mux Subtitles Error",
                                    MessageBoxButton.OK,
                                    MessageBoxImage.Error);

                }

                metadata = metadata.TrimEnd(' ', '\r', '\n');
            }
            else if (VM.SubtitleView.Subtitle_Stream_SelectedItem == "all" &&
                     VM.SubtitleView.Subtitle_Codec_SelectedItem != "Burn")
            {
                metadata = Embedded(VM.SubtitleView.Subtitle_Metadata_Embedded_Titles_Text);
            }

            return metadata;
        }

        /// <summary>
        /// Rename embedded subtitle tracks. One entry per line:
        /// INDEX=Title or INDEX=lang|Title (ISO 639-2 language code).
        /// </summary>
        public static String Embedded(string spec)
        {
            if (string.IsNullOrWhiteSpace(spec))
            {
                return string.Empty;
            }

            SortedDictionary<int, KeyValuePair<string, string>> entries = new SortedDictionary<int, KeyValuePair<string, string>>();

            string[] lines = spec.Replace("\r\n", "\n").Replace('\r', '\n').Split('\n');
            foreach (string rawLine in lines)
            {
                string line = rawLine.Trim();
                if (line.Length == 0 || line.StartsWith("#", StringComparison.Ordinal))
                {
                    continue;
                }

                int separator = line.IndexOf('=');
                if (separator <= 0)
                {
                    continue;
                }

                string indexText = line.Substring(0, separator).Trim();
                string value = line.Substring(separator + 1).Trim();

                int index;
                if (!int.TryParse(indexText, NumberStyles.None, CultureInfo.InvariantCulture, out index) ||
                    index < 0 ||
                    string.IsNullOrWhiteSpace(value))
                {
                    continue;
                }

                string language = string.Empty;
                string title = value;

                int languageSeparator = value.IndexOf('|');
                if (languageSeparator > 0)
                {
                    string maybeLanguage = value.Substring(0, languageSeparator).Trim();
                    string maybeTitle = value.Substring(languageSeparator + 1).Trim();

                    if (maybeLanguage.Length == 3 &&
                        maybeLanguage.All(char.IsLetter) &&
                        maybeTitle.Length > 0)
                    {
                        language = maybeLanguage.ToLowerInvariant();
                        title = maybeTitle;
                    }
                }

                // Keep metadata values inside their double-quoted FFmpeg argument.
                title = title.Replace("\"", "'");
                entries[index] = new KeyValuePair<string, string>(title, language);
            }

            string metadata = string.Empty;
            foreach (KeyValuePair<int, KeyValuePair<string, string>> entry in entries)
            {
                metadata += "-metadata:s:s:" + entry.Key + " title=" +
                            MainWindow.WrapWithQuotes(entry.Value.Key) + " ";

                if (!string.IsNullOrEmpty(entry.Value.Value))
                {
                    metadata += "-metadata:s:s:" + entry.Key + " language=" +
                                MainWindow.WrapWithQuotes(entry.Value.Value) + " ";
                }
            }

            return metadata.TrimEnd(' ', '\r', '\n');
        }

    }
}
