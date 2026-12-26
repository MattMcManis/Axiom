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
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using System.Windows;
using System.Windows.Input;
using ViewModel;
// Disable XML Comment warnings
#pragma warning disable 1591

namespace Axiom
{
    /// <summary>
    /// Interaction logic for xaml
    /// </summary>
    public partial class CropWindow : Window
    {
        private MainWindow mainwindow = (MainWindow)System.Windows.Application.Current.MainWindow;

        // Temp save settings when Crop Window is closed
        public static int? divisibleCropWidth { get; set; }
        public static int? divisibleCropHeight { get; set; }
        public static string cropWidth { get; set; }
        public static string cropHeight { get; set; }
        public static string cropX { get; set; }
        public static string cropY { get; set; }
        public static string crop { get; set; } // Combined Width, Height, X, Y


        public CropWindow(MainWindow mainwindow)
        {
            InitializeComponent();
            Localization.Apply(this);

            this.mainwindow = mainwindow;

            // Set Min/Max Width/Height to prevent Tablets maximizing
            this.MinWidth = 480;
            this.MinHeight = 270;
            this.MaxWidth = 480;
            this.MaxHeight = 270;
        }


        /// <summary>
        /// Close All
        /// </summary>
        private void Window_Closing(object sender, System.ComponentModel.CancelEventArgs e)
        {
            e.Cancel = true;
            this.Close();
        }

        /// <summary>
        /// Crop Width
        /// </summary>
        private void tbxVideo_Crop_Width_KeyDown(object sender, KeyEventArgs e)
        {
            // Only allow Numbers, Numpad, Backspace or Delete
            // Deny Symbols (Shift + Number)
            bool shift = Keyboard.IsKeyDown(Key.LeftShift) || Keyboard.IsKeyDown(Key.RightShift);
            if (!MainWindow.IsAllowedNumberKey(e.Key, shift))
            {
                e.Handled = true;
            }
        }

        /// <summary>
        /// Crop Height
        /// </summary>
        private void tbxVideo_Crop_Height_KeyDown(object sender, KeyEventArgs e)
        {
            // Only allow Numbers, Numpad, Backspace or Delete
            // Deny Symbols (Shift + Number)
            bool shift = Keyboard.IsKeyDown(Key.LeftShift) || Keyboard.IsKeyDown(Key.RightShift);
            if (!MainWindow.IsAllowedNumberKey(e.Key, shift))
            {
                e.Handled = true;
            }
        }

        /// <summary>
        /// Crop X
        /// </summary>
        private void tbxVideo_Crop_X_KeyDown(object sender, KeyEventArgs e)
        {
            // Only allow Numbers, Numpad, Backspace or Delete
            // Deny Symbols (Shift + Number)
            bool shift = Keyboard.IsKeyDown(Key.LeftShift) || Keyboard.IsKeyDown(Key.RightShift);
            if (!MainWindow.IsAllowedNumberKey(e.Key, shift))
            {
                e.Handled = true;
            }
        }

        /// <summary>
        /// Crop Y
        /// </summary>
        private void tbxVideo_Crop_Y_KeyDown(object sender, KeyEventArgs e)
        {
            // Only allow Numbers, Numpad, Backspace or Delete
            // Deny Symbols (Shift + Number)
            bool shift = Keyboard.IsKeyDown(Key.LeftShift) || Keyboard.IsKeyDown(Key.RightShift);
            if (!MainWindow.IsAllowedNumberKey(e.Key, shift))
            {
                e.Handled = true;
            }
        }


        /// <summary>
        /// Auto Detect Button
        /// </summary>
        public void btnAuto_Click(object sender, RoutedEventArgs e)
        {
            string inputPath = VM.MainView.Input_Text;

            if (!string.IsNullOrWhiteSpace(inputPath))
            {
                inputPath = inputPath.Trim().Trim('"');
            }

            if (string.IsNullOrWhiteSpace(inputPath) ||
                !File.Exists(inputPath))
            {
                MessageBox.Show("Select a single input video file first.",
                                "Auto Detect Crop",
                                MessageBoxButton.OK,
                                MessageBoxImage.Information);
                return;
            }

            string cropValue;

            try
            {
                Mouse.OverrideCursor = Cursors.Wait;

                string ffmpegPath = ResolveFFmpegPath();
                cropValue = string.IsNullOrWhiteSpace(ffmpegPath)
                            ? null
                            : DetectCrop(inputPath, ffmpegPath);
            }
            finally
            {
                Mouse.OverrideCursor = null;
            }

            if (string.IsNullOrWhiteSpace(cropValue) ||
                !cropValue.StartsWith("crop=", StringComparison.Ordinal))
            {
                MessageBox.Show("Could not detect black borders in this video.",
                                "Auto Detect Crop",
                                MessageBoxButton.OK,
                                MessageBoxImage.Information);
                return;
            }

            string[] values = cropValue.Substring("crop=".Length).Split(':');

            if (values.Length == 4)
            {
                VM.VideoView.Video_Crop_Width_Text = values[0];
                VM.VideoView.Video_Crop_Height_Text = values[1];
                VM.VideoView.Video_Crop_X_Text = values[2];
                VM.VideoView.Video_Crop_Y_Text = values[3];
            }
        }


        /// <summary>
        /// Resolve the FFmpeg executable used by cropdetect
        /// </summary>
        public static string ResolveFFmpegPath()
        {
            string configuredPath = VM.ConfigureView.FFmpegPath_Text;

            if (string.IsNullOrWhiteSpace(configuredPath) ||
                configuredPath == "<auto>")
            {
                string bundledPath = Path.Combine(MainWindow.appRootDir, "ffmpeg", "bin", "ffmpeg.exe");

                if (File.Exists(bundledPath))
                {
                    return bundledPath;
                }

                return "ffmpeg";
            }

            return configuredPath.Trim().Trim('"');
        }


        /// <summary>
        /// Run FFmpeg cropdetect on the first 10 seconds and return the last crop=W:H:X:Y
        /// </summary>
        public static string DetectCrop(string inputPath, string ffmpegPath)
        {
            try
            {
                ProcessStartInfo startInfo = new ProcessStartInfo()
                {
                    FileName = ffmpegPath,
                    Arguments = "-hide_banner -nostats -i \"" + inputPath.Replace("\"", "\\\"") + "\" " +
                                "-t 10 -vf \"cropdetect=limit=24:round=2:reset=0\" -an -sn -f null NUL",
                    UseShellExecute = false,
                    RedirectStandardOutput = true,
                    RedirectStandardError = true,
                    CreateNoWindow = true
                };

                using (Process process = new Process())
                {
                    process.StartInfo = startInfo;

                    if (!process.Start())
                    {
                        return null;
                    }

                    var errorTask = process.StandardError.ReadToEndAsync();
                    var outputTask = process.StandardOutput.ReadToEndAsync();

                    if (!process.WaitForExit(30000))
                    {
                        try
                        {
                            process.Kill();
                        }
                        catch
                        {
                        }

                        return null;
                    }

                    string output = errorTask.Result + "\n" + outputTask.Result;
                    return ParseCropDetectOutput(output);
                }
            }
            catch
            {
                return null;
            }
        }


        /// <summary>
        /// Parse the last crop=W:H:X:Y line from cropdetect output
        /// </summary>
        public static string ParseCropDetectOutput(string output)
        {
            if (string.IsNullOrEmpty(output))
            {
                return null;
            }

            Match lastMatch = null;

            foreach (Match match in Regex.Matches(output, @"crop=(\d+):(\d+):(\d+):(\d+)"))
            {
                lastMatch = match;
            }

            if (lastMatch == null)
            {
                return null;
            }

            int width;
            int height;

            if (!int.TryParse(lastMatch.Groups[1].Value, out width) ||
                !int.TryParse(lastMatch.Groups[2].Value, out height) ||
                width <= 0 ||
                height <= 0)
            {
                return null;
            }

            return lastMatch.Value;
        }


        /// <summary>
        /// SET Button
        /// </summary>
        public void btnSet_Click(object sender, RoutedEventArgs e)
        {
            //MainView vm = mainwindow.DataContext as MainView;

            crop = string.Empty;

            // -------------------------
            // Save Temp TextBox String Holder
            // -------------------------
            cropWidth = VM.VideoView.Video_Crop_Width_Text;
            cropHeight = VM.VideoView.Video_Crop_Height_Text;
            cropX = VM.VideoView.Video_Crop_X_Text;
            cropY = VM.VideoView.Video_Crop_Y_Text;


            // Set Empty Crop Width Textbox to 0
            //
            if (string.IsNullOrWhiteSpace(cropWidth))
            {
                VM.VideoView.Video_Crop_Width_Text = "0";
                cropWidth = VM.VideoView.Video_Crop_Width_Text;
            }
            // Set Empty Crop Height Textbox to 0
            //
            if (string.IsNullOrWhiteSpace(cropHeight))
            {
                VM.VideoView.Video_Crop_Height_Text = "0";
                cropHeight = VM.VideoView.Video_Crop_Height_Text;
            }
            // Set Empty Crop X Textbox to 0
            //
            if (string.IsNullOrWhiteSpace(cropX))
            {
                VM.VideoView.Video_Crop_X_Text = "0";
                cropX = VM.VideoView.Video_Crop_X_Text;
            }
            // Set Empty Crop Y Textbox to 0
            //
            if (string.IsNullOrWhiteSpace(cropY))
            {
                VM.VideoView.Video_Crop_Y_Text = "0";
                cropY = VM.VideoView.Video_Crop_Y_Text;
            }

            // -------------------------
            // Crop Values Null Check
            // -------------------------
            List<int> cropValues = new List<int>()
            {
                Convert.ToInt32(cropWidth),
                Convert.ToInt32(cropHeight),
                Convert.ToInt32(cropX),
                Convert.ToInt32(cropY)
            };

            if (cropValues.Sum() != 0)
            {
                // Make x264 & x265 Width/Height Divisible by 2
                //
                if (VM.VideoView.Video_Codec_SelectedItem == "x264" ||
                    VM.VideoView.Video_Codec_SelectedItem == "x265" ||
                    VM.VideoView.Video_Codec_SelectedItem == "H264 AMF" ||
                    VM.VideoView.Video_Codec_SelectedItem == "HEVC AMF" ||
                    VM.VideoView.Video_Codec_SelectedItem == "H264 NVENC" ||
                    VM.VideoView.Video_Codec_SelectedItem == "HEVC NVENC" ||
                    VM.VideoView.Video_Codec_SelectedItem == "H264 QSV" ||
                    VM.VideoView.Video_Codec_SelectedItem == "HEVC QSV")
                {
                    try // will error if wrong characters input
                    {
                        divisibleCropWidth = Convert.ToInt32(cropWidth);
                        divisibleCropHeight = Convert.ToInt32(cropHeight);

                        // If not divisible by 2, subtract 1 from total
                        if (divisibleCropWidth % 2 != 0)
                        {
                            divisibleCropWidth -= 1;
                        }
                        if (divisibleCropHeight % 2 != 0)
                        {
                            divisibleCropHeight -= 1;
                        }

                        crop = Convert.ToString("crop=" + divisibleCropWidth + ":" + divisibleCropHeight + ":" + cropX + ":" + cropY);
                    }
                    catch
                    {
                        MessageBox.Show("Error: Must enter numbers only.");
                    }
                }

                // Use Normal Width, Height, X, Y
                //
                else
                {
                    crop = "crop=" + cropWidth + ":" + cropHeight + ":" + cropX + ":" + cropY;
                }

                // Set Button Text to show Crop is Active
                VM.VideoView.Video_CropClear_Text = "Clear*";
            }

            // -------------------------
            // Reset TextBoxes to Empty for next Window open
            // -------------------------
            else
            {
                CropClear();
            }

            this.Close();
        }


        /// <summary>
        /// Clear Button
        /// </summary>
        public void btnClear_Click(object sender, RoutedEventArgs e)
        {
            CropClear();
        }

        /// <summary>
        /// Crop Clear (Method)
        /// </summary>
        public static void CropClear()
        {
            Filters.Video.vFilter = string.Empty;

            if (Filters.Video.vFiltersList != null && 
                Filters.Video.vFiltersList.Count > 0)
            {
                Filters.Video.vFiltersList.Clear();
                Filters.Video.vFiltersList.TrimExcess();
            }

            VM.VideoView.Video_Crop_Width_Text = string.Empty;
            VM.VideoView.Video_Crop_Height_Text = string.Empty;
            VM.VideoView.Video_Crop_X_Text = string.Empty;
            VM.VideoView.Video_Crop_Y_Text = string.Empty;

            divisibleCropWidth = null;
            divisibleCropHeight = null;

            cropWidth = string.Empty;
            cropHeight = string.Empty;
            cropX = string.Empty;
            cropY = string.Empty;

            crop = string.Empty;

            // Set Button Text to show Crop is Active
            VM.VideoView.Video_CropClear_Text = "Clear";
        }
    }
}
