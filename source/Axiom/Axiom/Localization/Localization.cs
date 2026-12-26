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
using System.Collections;
using System.Collections.Generic;
using System.Runtime.CompilerServices;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Data;
using System.Windows.Documents;

namespace Axiom
{
    /// <summary>
    /// Runtime UI localization for Axiom.
    ///
    /// Axiom's interface is defined in XAML with literal English strings. Instead of
    /// duplicating every window in a ResourceDictionary, this walks the logical tree,
    /// translates local (non data-bound) string properties through the ZhCn table,
    /// and remembers the original English value so switching back to English restores
    /// the exact original interface. Data-bound properties are never touched, so
    /// ViewModel values, codec names and FFmpeg command generation keep working unchanged.
    /// </summary>
    public static class Localization
    {
        public const string English = "English";
        public const string SimplifiedChinese = "简体中文";

        private static string currentLanguage = English;

        // Original English values that were replaced, keyed per object/property.
        private static readonly ConditionalWeakTable<DependencyObject, Dictionary<DependencyProperty, object>> OriginalValues =
            new ConditionalWeakTable<DependencyObject, Dictionary<DependencyProperty, object>>();

        /// <summary>
        /// Currently active UI language ("English" or "简体中文").
        /// </summary>
        public static string Language
        {
            get { return currentLanguage; }
        }

        public static bool IsChinese
        {
            get { return currentLanguage == SimplifiedChinese; }
        }

        /// <summary>
        /// Normalize user/config language values to a supported language name.
        /// Unknown or empty values fall back to English.
        /// </summary>
        public static string NormalizeLanguage(string language)
        {
            if (string.IsNullOrWhiteSpace(language))
            {
                return English;
            }

            string value = language.Trim();
            if (string.Equals(value, SimplifiedChinese, StringComparison.Ordinal) ||
                string.Equals(value, "zh", StringComparison.OrdinalIgnoreCase) ||
                string.Equals(value, "zh-cn", StringComparison.OrdinalIgnoreCase) ||
                string.Equals(value, "zh_cn", StringComparison.OrdinalIgnoreCase) ||
                string.Equals(value, "zh-hans", StringComparison.OrdinalIgnoreCase) ||
                string.Equals(value, "zh-hans-cn", StringComparison.OrdinalIgnoreCase) ||
                string.Equals(value, "chinese", StringComparison.OrdinalIgnoreCase) ||
                string.Equals(value, "中文", StringComparison.Ordinal))
            {
                return SimplifiedChinese;
            }

            return English;
        }

        /// <summary>
        /// Set the active UI language. "zh-CN", "zh", "简体中文" etc. select Simplified Chinese;
        /// everything else selects English.
        /// </summary>
        public static void SetLanguage(string language)
        {
            currentLanguage = NormalizeLanguage(language);
        }

        /// <summary>
        /// Convert the selected UI language to an ASCII-safe value for axiom.conf.
        /// The config file is read through the Win32 profile API (ANSI on non-Unicode files),
        /// so storing "简体中文" directly would corrupt on non-Chinese Windows codepages.
        /// </summary>
        public static string ToConfigValue(string language)
        {
            return NormalizeLanguage(language) == SimplifiedChinese ? "zh-CN" : English;
        }

        /// <summary>
        /// Translate a UI string into the active language. Unknown strings are returned unchanged.
        /// </summary>
        public static string Translate(string text)
        {
            if (string.IsNullOrEmpty(text) || !IsChinese)
            {
                return text;
            }

            string translated;
            if (ZhCn.Strings.TryGetValue(text, out translated))
            {
                return translated;
            }

            return text;
        }

        /// <summary>
        /// Translate the logical tree rooted at <paramref name="root"/> to match the active language.
        /// Safe to call repeatedly; switching back to English restores the original English text.
        /// </summary>
        public static void Apply(DependencyObject root)
        {
            if (root == null)
            {
                return;
            }

            ApplyObject(root, new HashSet<DependencyObject>());
        }

        /// <summary>
        /// Apply the active language to every open window.
        /// </summary>
        public static void ApplyAll()
        {
            Application app = Application.Current;
            if (app == null)
            {
                return;
            }

            foreach (Window window in app.Windows)
            {
                Apply(window);
            }
        }

        private static void ApplyObject(DependencyObject obj, HashSet<DependencyObject> visited)
        {
            if (obj == null || visited.Contains(obj))
            {
                return;
            }
            visited.Add(obj);

            if (obj is ContentControl)
            {
                TranslateProperty(obj, ContentControl.ContentProperty);
            }

            if (obj is HeaderedContentControl)
            {
                TranslateProperty(obj, HeaderedContentControl.HeaderProperty);
            }

            if (obj is HeaderedItemsControl)
            {
                TranslateProperty(obj, HeaderedItemsControl.HeaderProperty);
            }

            if (obj is TextBlock)
            {
                TranslateProperty(obj, TextBlock.TextProperty);
            }

            if (obj is TextBox)
            {
                TranslateProperty(obj, TextBox.TextProperty);
            }

            if (obj is Run)
            {
                TranslateProperty(obj, Run.TextProperty);
            }

            if (obj is Window)
            {
                TranslateProperty(obj, Window.TitleProperty);
            }

            FrameworkElement element = obj as FrameworkElement;
            if (element != null)
            {
                TranslateToolTip(element, visited);
            }

            IEnumerable children = null;
            try
            {
                children = LogicalTreeHelper.GetChildren(obj);
            }
            catch
            {
                children = null;
            }

            if (children == null)
            {
                return;
            }

            foreach (object child in children)
            {
                DependencyObject childObject = child as DependencyObject;
                if (childObject != null)
                {
                    ApplyObject(childObject, visited);
                }
            }
        }

        private static void TranslateToolTip(FrameworkElement element, HashSet<DependencyObject> visited)
        {
            if (BindingOperations.IsDataBound(element, FrameworkElement.ToolTipProperty))
            {
                return;
            }

            object toolTip = element.GetValue(FrameworkElement.ToolTipProperty);
            if (toolTip is string)
            {
                TranslateProperty(element, FrameworkElement.ToolTipProperty);
            }
            else
            {
                ToolTip toolTipObject = toolTip as ToolTip;
                if (toolTipObject != null)
                {
                    ApplyObject(toolTipObject, visited);
                }
            }
        }

        private static void TranslateProperty(DependencyObject obj, DependencyProperty property)
        {
            // Never touch data-bound values: those belong to the ViewModel
            // (codec names, selected items, generated commands, ...).
            if (BindingOperations.IsDataBound(obj, property))
            {
                return;
            }

            string text = obj.GetValue(property) as string;
            if (string.IsNullOrEmpty(text))
            {
                return;
            }

            if (!IsChinese)
            {
                RestoreOriginal(obj, property);
                return;
            }

            string translated;
            if (!ZhCn.Strings.TryGetValue(text, out translated) || string.IsNullOrEmpty(translated))
            {
                return;
            }

            Dictionary<DependencyProperty, object> originals;
            if (!OriginalValues.TryGetValue(obj, out originals))
            {
                originals = new Dictionary<DependencyProperty, object>();
                OriginalValues.Add(obj, originals);
            }

            if (!originals.ContainsKey(property))
            {
                originals[property] = text;
            }

            obj.SetValue(property, translated);
        }

        private static void RestoreOriginal(DependencyObject obj, DependencyProperty property)
        {
            Dictionary<DependencyProperty, object> originals;
            if (!OriginalValues.TryGetValue(obj, out originals))
            {
                return;
            }

            object original;
            if (!originals.TryGetValue(property, out original))
            {
                return;
            }

            originals.Remove(property);
            if (originals.Count == 0)
            {
                OriginalValues.Remove(obj);
            }

            obj.SetValue(property, original);
        }
    }
}