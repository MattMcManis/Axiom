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

 * Force Format
 * Cut Controls
 * Cut Start
 * Cut End
---------------------------------- */

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Windows.Forms;
// Disable XML Comment warnings
#pragma warning disable 1591
#pragma warning disable 1587
#pragma warning disable 1570

namespace Generate
{
    public class Format
    {
        // --------------------------------------------------------------------------------------------------------
        /// <summary>
        /// Global Variables
        /// </summary>
        /// --------------------------------------------------------------------------------------------------------
        // Cut
        public static string trimStart { get; set; }
        public static string trimEnd { get; set; }
        //public static string trim; // combine trimStart, trimEnd

        // --------------------------------------------------
        // File Formats
        // --------------------------------------------------

        // -------------------------
        // Video
        // -------------------------
        // Sort by Descending Order
        public static IEnumerable<string> VideoExtensions = new List<string>()
        {
            ".yuv",
            ".x265",
            ".x264",
            ".wmv",
            ".webm",
            ".vob",
            ".svi",
            ".roq",
            ".rmvb",
            ".rm",
            ".qt",
            ".ogv",
            ".ogg",
            ".nsv",
            ".mxf",
            ".mpv",
            ".mpg",
            ".mpg",
            ".mpeg",
            ".mpe",
            ".mp4",
            ".mp2",
            ".mov",
            ".mng",
            ".mkv",
            ".m4v",
            ".m4p",
            ".m2v",
            ".gifv",
            ".gif",
            ".flv",
            ".f4v",
            ".f4p",
            ".f4b",
            ".f4a",
            ".drc",
            ".avi",
            ".asf",
            ".amv",
            ".3gp",
            ".3g2",
        };

        // Video Entry Type Stream
        public static IEnumerable<string> VideoExtensions_EntryType_Stream = new List<string>()
        {
            ".wmv",
            ".webm",
            ".swf",
            ".qt",
            ".ogv",
            ".mp4",
            ".mov",
            ".m4v",
            ".flv",
            ".3gp",
            ".3g2",
        };

        // Video Entry Type Format
        public static IEnumerable<string> VideoExtensions_EntryType_Format = new List<string>()
        {
            ".vob",
            ".mpg",
            ".mpeg",
            ".mod",
            ".mkv",
            ".avi",
            ".asf",
        };

        // -------------------------
        // Audio
        // -------------------------
        // Sort by Descending Order
        public static IEnumerable<string> AudioExtensions = new List<string>()
        {
            ".wv",
            ".wma",
            ".wav",
            ".vox",
            ".tta",
            ".sln",
            ".rm",
            ".raw",
            ".ra",
            ".opus",
            ".ogg",
            ".oga",
            ".msv",
            ".mpc",
            ".mp3",
            ".mp2",
            ".mmf",
            ".m4p",
            ".m4b",
            ".m4a",
            ".ivs",
            ".iklax",
            ".gsm",
            ".flac",
            ".dvf",
            ".dss",
            ".dct",
            ".awb",
            ".au",
            ".ape",
            ".amr",
            ".aiff",
            ".act",
            ".aax",
            ".aac",
            ".aa",
            ".8svx"
        };

        // -------------------------
        // Video Formats
        // -------------------------
        // Sort by Descending Order
        public static IEnumerable<string> VideoFormats = new List<string>()
        {
            "yuv",
            "x265",
            "x264",
            "wmv",
            "webm",
            "vob",
            "ts",
            "swf",
            "svi",
            "roq",
            "rmvb",
            "rm",
            "qt",
            "ogv",
            "ogg",
            "nsv",
            "mxf",
            "mpv",
            "mpg",
            "mpeg",
            "mpe",
            "mp4",
            "mp2",
            "mov",
            "mod",
            "mng",
            "mkv",
            "m4v",
            "m4p",
            "m2v",
            "gifv",
            "gif",
            "flv",
            "f4v",
            "f4p",
            "f4b",
            "f4a",
            "drc",
            "avi",
            "asf",
            "amv",
            "3gp",
            "3g2",
        };

        // -------------------------
        // Audio Formats
        // -------------------------
        // Sort by Descending Order
        public static IEnumerable<string> AudioFormats = new List<string>()
        {
            "wv",
            "wma",
            "wav",
            "vox",
            "tta",
            "sln",
            "rm",
            "raw",
            "ra",
            "opus",
            "ogg",
            "oga",
            "msv",
            "mpc",
            "mp3",
            "mp2",
            "mmf",
            "m4p",
            "m4b",
            "m4a",
            "ivs",
            "iklax",
            "gsm",
            "flac",
            "dvf",
            "dss",
            "dct",
            "awb",
            "au",
            "ape",
            "amr",
            "aiff",
            "act",
            "aax",
            "aac",
            "aa",
            "8svx",

            // Image
            "bmp",
            "cr2",
            "crw",
            "eps",
            "exif",
            "gif",
            "heif",
            "jfif",
            "jpeg",
            "jpeg2000",
            "jpg",
            "pbm",
            "pdf",
            "pgm",
            "png",
            "pnm",
            "ppm",
            "psd",
            "svg",
            "tiff",
            "webp",
        };

        // -------------------------
        // Image Formats
        // -------------------------
        // Sort by Descending Order
        public static IEnumerable<string> ImageFormats = new List<string>()
        {
            "webp",
            "tiff",
            "svg",
            "psd",
            "ppm",
            "pnm",
            "png",
            "pgm",
            "pdf",
            "pbm",
            "jpg",
            "jpeg2000",
            "jpeg",
            "jfif",
            "heif",
            "gif",
            "exif",
            "eps",
            "crw",
            "cr2",
            "bmp",
        };


        // --------------------------------------------------------------------------------------------------------
        /// <summary>
        /// Methods
        /// </summary>
        /// --------------------------------------------------------------------------------------------------------

        /// <summary>
        /// Force Format
        /// </summary>
        // Used for Two-Pass, Pass 1
        public static String ForceFormat(string container_SelectedItem)
        {
            string format = string.Empty;

            // --------------------------------------------------
            // Video
            // --------------------------------------------------
            switch (container_SelectedItem)
            {
                // -------------------------
                // webm
                // -------------------------
                case "webm":
                    format = "-f webm";
                    break;

                // -------------------------
                // mp4
                // -------------------------
                case "mp4":
                    format = "-f mp4";
                    break;

                // -------------------------
                // mov
                // -------------------------
                case "mov":
                    format = "-f mov";
                    break;

                // -------------------------
                // mkv
                // -------------------------
                case "mkv":
                    format = "-f matroska";
                    break;

                // -------------------------
                // m2v
                // -------------------------
                case "m2v":
                    format = "-f mpeg2video";
                    break;

                // -------------------------
                // mpg
                // -------------------------
                case "mpg":
                    format = "-f mpeg";
                    break;

                // -------------------------
                // avi
                // -------------------------
                case "avi":
                    format = "-f avi";
                    break;

                // -------------------------
                // ogv
                // -------------------------
                case "ogv":
                    format = "-f ogv";
                    break;

                // --------------------------------------------------
                // Image
                // --------------------------------------------------
                // -------------------------
                // gif
                // -------------------------
                case "gif":
                    format = "-f gif";
                    break;

                // -------------------------
                // jpg
                // -------------------------
                case "jpg":
                    // do not use
                    break;

                // -------------------------
                // png
                // -------------------------
                case "png":
                    // do not use
                    break;

                // -------------------------
                // webp
                // -------------------------
                case "webp":
                    format = "-f webp";
                    break;

                // --------------------------------------------------
                // Audio
                // --------------------------------------------------
                // -------------------------
                // mp3
                // -------------------------
                case "mp3":
                    format = "-f mp3";
                    break;

                // -------------------------
                // mp2
                // -------------------------
                case "mp2":
                    format = "-f mp2";
                    break;

                // -------------------------
                // m4a
                // -------------------------
                case "m4a":
                    format = string.Empty;
                    break;

                // -------------------------
                // ogg
                // -------------------------
                case "ogg":
                    format = "-f ogg";
                    break;

                // -------------------------
                // flac
                // -------------------------
                case "flac":
                    format = "-f flac";
                    break;

                // -------------------------
                // wav
                // -------------------------
                case "wav":
                    format = "-f wav";
                    break;
            }

            return format;
        }


        /// <summary>
        /// Cut Start Value
        /// </summary>
        private static String CutStartValue(string cut_SelectedItem,
                                            string cutStart_Text_Hours,
                                            string cutStart_Text_Minutes,
                                            string cutStart_Text_Seconds,
                                            string cutStart_Text_Milliseconds,
                                            string frameStart_Text
            )
        {
            if (cut_SelectedItem != "Yes")
            {
                return string.Empty;
            }

            // Time
            // If Frame Textboxes Default Use Time
            if (string.IsNullOrWhiteSpace(frameStart_Text))
            {
                return cutStart_Text_Hours.PadLeft(2, '0') + ":" +
                       cutStart_Text_Minutes.PadLeft(2, '0') + ":" +
                       cutStart_Text_Seconds.PadLeft(2, '0') + "." +
                       cutStart_Text_Milliseconds.PadLeft(3, '0');
            }

            // Frames
            // If Frame Textboxes have Text, but not Default,
            // use FramesToDecimal Method (Override Time)
            return Video.Video.FramesToDecimal(frameStart_Text);
        }


        /// <summary>
        /// Cut End Value
        /// </summary>
        private static String CutEndValue(string input_Text,
                                          bool batch_IsChecked,
                                          string mediaType_SelectedItem,
                                          string cut_SelectedItem,
                                          string cutEnd_Text_Hours,
                                          string cutEnd_Text_Minutes,
                                          string cutEnd_Text_Seconds,
                                          string cutEnd_Text_Milliseconds,
                                          string frameEnd_Text
            )
        {
            // Video, Image Sequence, Audio
            // Image only has Start, no End
            if (cut_SelectedItem != "Yes" ||
                mediaType_SelectedItem == "Image")
            {
                return string.Empty;
            }

            // Time
            // If Frame Textboxes Default Use Time
            if (string.IsNullOrWhiteSpace(frameEnd_Text))
            {
                string end = cutEnd_Text_Hours.PadLeft(2, '0') + ":" +
                             cutEnd_Text_Minutes.PadLeft(2, '0') + ":" +
                             cutEnd_Text_Seconds.PadLeft(2, '0') + "." +
                             cutEnd_Text_Milliseconds.PadLeft(3, '0');

                // If End Time is Empty, Default to Full Duration
                // Input Null Check
                if (!string.IsNullOrWhiteSpace(input_Text) &&
                    (end == "00:00:00.000" || string.IsNullOrWhiteSpace(end)))
                {
                    end = Analyze.FFprobe.CutDuration(input_Text, batch_IsChecked);
                }

                return end;
            }

            // Frames
            // If Frame Textboxes have Text, but not Default,
            // use FramesToDecimal Method (Override Time)
            return Video.Video.FramesToDecimal(frameEnd_Text);
        }


        /// <summary>
        /// Parse a Cut Value (HH:MM:SS.mmm or decimal seconds) into seconds
        /// </summary>
        private static bool TryParseCutValue(string value, out double seconds)
        {
            seconds = 0;
            if (string.IsNullOrWhiteSpace(value))
            {
                return false;
            }

            if (double.TryParse(value, NumberStyles.Float, CultureInfo.InvariantCulture, out seconds))
            {
                return true;
            }

            TimeSpan time;
            if (TimeSpan.TryParse(value, CultureInfo.InvariantCulture, out time))
            {
                seconds = time.TotalSeconds;
                return seconds >= 0;
            }

            return false;
        }


        /// <summary>
        /// Cut Start
        /// </summary>
        public static String CutStart(string input_Text,
                                      bool batch_IsChecked,
                                      string cut_SelectedItem,
                                      string cutStart_Text_Hours,
                                      string cutStart_Text_Minutes,
                                      string cutStart_Text_Seconds,
                                      string cutStart_Text_Milliseconds,
                                      string frameStart_Text
            )
        {
            trimStart = CutStartValue(cut_SelectedItem,
                                      cutStart_Text_Hours,
                                      cutStart_Text_Minutes,
                                      cutStart_Text_Seconds,
                                      cutStart_Text_Milliseconds,
                                      frameStart_Text);

            if (cut_SelectedItem == "Yes")
            {
                trimStart = "-ss " + trimStart;
            }

            return trimStart;
        }


        /// <summary>
        /// Cut Start as an input option (-ss before -i)
        /// Used with stream copy, where an output-side -ss produces empty output
        /// </summary>
        public static String CutStartInput(string cut_SelectedItem,
                                           string cutStart_Text_Hours,
                                           string cutStart_Text_Minutes,
                                           string cutStart_Text_Seconds,
                                           string cutStart_Text_Milliseconds,
                                           string frameStart_Text
            )
        {
            string start = CutStartValue(cut_SelectedItem,
                                         cutStart_Text_Hours,
                                         cutStart_Text_Minutes,
                                         cutStart_Text_Seconds,
                                         cutStart_Text_Milliseconds,
                                         frameStart_Text);

            return string.IsNullOrWhiteSpace(start) ? string.Empty : "-ss " + start;
        }


        /// <summary>
        /// Cut Duration (-t End - Start)
        /// Used with stream copy together with an input-side -ss,
        /// because an output-side -to combined with -ss and -c copy writes an empty file
        /// </summary>
        public static String CutDuration(string input_Text,
                                         bool batch_IsChecked,
                                         string mediaType_SelectedItem,
                                         string cut_SelectedItem,
                                         string cutStart_Text_Hours,
                                         string cutStart_Text_Minutes,
                                         string cutStart_Text_Seconds,
                                         string cutStart_Text_Milliseconds,
                                         string frameStart_Text,
                                         string cutEnd_Text_Hours,
                                         string cutEnd_Text_Minutes,
                                         string cutEnd_Text_Seconds,
                                         string cutEnd_Text_Milliseconds,
                                         string frameEnd_Text
            )
        {
            if (cut_SelectedItem != "Yes")
            {
                return string.Empty;
            }

            string start = CutStartValue(cut_SelectedItem,
                                         cutStart_Text_Hours,
                                         cutStart_Text_Minutes,
                                         cutStart_Text_Seconds,
                                         cutStart_Text_Milliseconds,
                                         frameStart_Text);
            string end = CutEndValue(input_Text,
                                     batch_IsChecked,
                                     mediaType_SelectedItem,
                                     cut_SelectedItem,
                                     cutEnd_Text_Hours,
                                     cutEnd_Text_Minutes,
                                     cutEnd_Text_Seconds,
                                     cutEnd_Text_Milliseconds,
                                     frameEnd_Text);

            double startSeconds;
            double endSeconds;
            if (!TryParseCutValue(start, out startSeconds) ||
                !TryParseCutValue(end, out endSeconds))
            {
                return string.Empty;
            }

            double duration = endSeconds - startSeconds;
            if (duration <= 0)
            {
                return string.Empty;
            }

            return "-t " + duration.ToString("0.###", CultureInfo.InvariantCulture);
        }


        /// <summary>
        /// Cut End
        /// </summary>
        public static String CutEnd(string input_Text,
                                    bool batch_IsChecked,
                                    string mediaType_SelectedItem,
                                    string cut_SelectedItem,
                                    string cutEnd_Text_Hours,
                                    string cutEnd_Text_Minutes,
                                    string cutEnd_Text_Seconds,
                                    string cutEnd_Text_Milliseconds,
                                    string frameEnd_Text
            )
        {
            trimEnd = CutEndValue(input_Text,
                                  batch_IsChecked,
                                  mediaType_SelectedItem,
                                  cut_SelectedItem,
                                  cutEnd_Text_Hours,
                                  cutEnd_Text_Minutes,
                                  cutEnd_Text_Seconds,
                                  cutEnd_Text_Milliseconds,
                                  frameEnd_Text);

            if (cut_SelectedItem == "Yes" &&
                mediaType_SelectedItem != "Image" &&
                !string.IsNullOrWhiteSpace(trimEnd))
            {
                trimEnd = "-to " + trimEnd;
            }

            return trimEnd;
        }


    }
}