using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Principal;
using System.Windows.Forms;
using Microsoft.Win32;

internal static class Program
{
    const string DefaultRoot = @"C:\Program Files\EasyView";
    const string DefaultDir = DefaultRoot + @"\application";
    const string RuntimeVersion = "9.14";

    [STAThread]
    static void Main(string[] args)
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);

        string targetDir = DefaultDir;
        Version targetVersion = ReadTargetVersion();
        bool skipPrompt = args.Length > 0 && args[0] == "/install";
        if (skipPrompt)
        {
            if (args.Length < 2)
            {
                MessageBox.Show("Usage: EasyView_update.exe /install <application folder>",
                    "EasyView Update", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return;
            }
            targetDir = args[1];
        }

        if (!IsAdministrator())
        {
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = Assembly.GetExecutingAssembly().Location;
                psi.Arguments = skipPrompt ? "/install \"" + targetDir + "\"" : "";
                psi.UseShellExecute = true;
                psi.Verb = "runas";
                Process.Start(psi).WaitForExit();
            }
            catch (Exception ex)
            {
                MessageBox.Show("Cannot start EasyView Update with administrator rights:\n\n"
                    + ex.Message, "EasyView Update", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
            return;
        }

        if (!skipPrompt)
        {
            targetDir = PickTargetDir();
            if (string.IsNullOrEmpty(targetDir))
            {
                return;
            }

            string installRoot = GetInstallRoot(targetDir);
            if (IsQtInstallation(installRoot))
            {
                DialogResult qtAnswer = MessageBox.Show(
                    "Qt EasyViewer was found in:\n" + installRoot
                    + "\n\nIt will be removed before installing MATLAB EasyView.\n"
                    + "Continue?",
                    "EasyView Update",
                    MessageBoxButtons.YesNo,
                    MessageBoxIcon.Warning,
                    MessageBoxDefaultButton.Button1);
                if (qtAnswer != DialogResult.Yes)
                {
                    return;
                }
            }

            Version installedVersion = ReadInstalledVersion(targetDir);
            if (!ConfirmUpdate(installedVersion, targetVersion))
            {
                return;
            }
        }
        else
        {
            targetDir = targetDir.Trim().Trim('"');
        }

        targetDir = Path.GetFullPath(targetDir);
        string root = GetInstallRoot(targetDir);
        if (string.IsNullOrEmpty(root))
        {
            MessageBox.Show("Cannot determine the EasyView installation folder for:\n\n"
                + targetDir, "EasyView Update", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return;
        }

        try
        {
            if (IsQtInstallation(root))
            {
                RemoveQtInstallation(root);
            }

            if (!HasMatlabRuntime(root))
            {
                EnsureMatlabRuntime(root, targetVersion, !skipPrompt);
                return;
            }

            ExtractPayload(targetDir);
            CreateShortcuts(root, targetDir);
            UpdateProgramsAndFeatures(targetVersion, root, targetDir);

            MessageBox.Show("EasyView has been updated to version " + FormatVersion(targetVersion) + ".",
                "EasyView", MessageBoxButtons.OK, MessageBoxIcon.Information);
        }
        catch (Exception ex)
        {
            MessageBox.Show("EasyView update failed:\n\n" + ex.Message,
                "EasyView Update", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }

    static bool IsAdministrator()
    {
        WindowsPrincipal principal = new WindowsPrincipal(WindowsIdentity.GetCurrent());
        return principal.IsInRole(WindowsBuiltInRole.Administrator);
    }

    static string GetInstallRoot(string targetDir)
    {
        string trimmed = Path.GetFullPath(targetDir).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
        DirectoryInfo parent = Directory.GetParent(trimmed);
        return parent != null ? parent.FullName : null;
    }

    static string NormalizePath(string path)
    {
        if (string.IsNullOrEmpty(path))
        {
            return "";
        }
        string text = path.Trim().Trim('"');
        int comma = text.LastIndexOf(',');
        if (comma > 0 && comma == text.Length - 2 && char.IsDigit(text[text.Length - 1]))
        {
            text = text.Substring(0, comma);
        }
        try
        {
            return Path.GetFullPath(text).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
        }
        catch
        {
            return text.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
        }
    }

    static bool PathStartsWith(string path, string root)
    {
        string normalized = NormalizePath(path);
        string normalizedRoot = NormalizePath(root);
        return normalized.Length > 0
            && normalizedRoot.Length > 0
            && (normalized.Equals(normalizedRoot, StringComparison.OrdinalIgnoreCase)
                || normalized.StartsWith(normalizedRoot + Path.DirectorySeparatorChar,
                    StringComparison.OrdinalIgnoreCase));
    }

    static bool IsQtInstallation(string root)
    {
        if (string.IsNullOrEmpty(root))
        {
            return false;
        }
        return File.Exists(Path.Combine(root, "EasyViewer.exe"))
            || File.Exists(Path.Combine(root, "platforms", "qwindows.dll"));
    }

    static void RemoveQtInstallation(string root)
    {
        DeleteQtUninstallEntries(root);

        string[] files = {
            "EasyViewer.exe", "Uninstall.exe",
            "Qt5Concurrent.dll", "Qt5Core.dll", "Qt5DBus.dll", "Qt5Gui.dll",
            "Qt5Network.dll", "Qt5OpenGL.dll", "Qt5PrintSupport.dll",
            "Qt5Sql.dll", "Qt5Test.dll", "Qt5Widgets.dll", "Qt5Xml.dll",
            "libEGL.dll", "libGLESv2.dll",
            "aec.dll", "hdf5.dll", "libmatio.dll", "libz.dll", "szip.dll",
            "concrt140.dll", "msvcp140.dll", "msvcp140_1.dll", "msvcp140_2.dll",
            "msvcp140_atomic_wait.dll", "msvcp140_codecvt_ids.dll",
            "vccorlib140.dll", "vcruntime140.dll", "vcruntime140_1.dll",
            "vcruntime140_threads.dll"
        };
        foreach (string file in files)
        {
            DeleteFileIfExists(Path.Combine(root, file));
        }

        if (File.Exists(Path.Combine(root, "platforms", "qwindows.dll")))
        {
            DeleteDirectoryIfExists(Path.Combine(root, "platforms"));
        }
        if (File.Exists(Path.Combine(root, "styles", "qwindowsvistastyle.dll")))
        {
            DeleteDirectoryIfExists(Path.Combine(root, "styles"));
        }
        if (File.Exists(Path.Combine(root, "imageformats", "qjpeg.dll"))
            || File.Exists(Path.Combine(root, "imageformats", "qico.dll"))
            || File.Exists(Path.Combine(root, "imageformats", "qgif.dll")))
        {
            DeleteDirectoryIfExists(Path.Combine(root, "imageformats"));
        }
        if (File.Exists(Path.Combine(root, "python", "evqt", "_client.py")))
        {
            DeleteDirectoryIfExists(Path.Combine(root, "python"));
        }
        if (File.Exists(Path.Combine(root, "assets", "icon.ico")))
        {
            DeleteDirectoryIfExists(Path.Combine(root, "assets"));
        }

        if (File.Exists(Path.Combine(root, "EasyViewer.exe")))
        {
            throw new IOException("Could not remove the existing Qt EasyViewer in " + root
                + ". Close EasyViewer and try again.");
        }
    }

    static void DeleteFileIfExists(string path)
    {
        for (int attempt = 0; attempt < 5; ++attempt)
        {
            if (!File.Exists(path))
            {
                return;
            }
            try
            {
                File.SetAttributes(path, FileAttributes.Normal);
                File.Delete(path);
                return;
            }
            catch
            {
                if (attempt == 4)
                {
                    throw;
                }
                System.Threading.Thread.Sleep(200);
            }
        }
    }

    static void DeleteDirectoryIfExists(string path)
    {
        if (!Directory.Exists(path))
        {
            return;
        }
        try
        {
            Directory.Delete(path, true);
        }
        catch
        {
            // Leave an incomplete directory only if a file is still locked.
        }
    }

    static void DeleteQtUninstallEntries(string root)
    {
        string[] uninstallRoots = {
            @"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall",
            @"SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
        };
        foreach (string uninstallRoot in uninstallRoots)
        {
            List<string> namesToDelete = new List<string>();
            using (RegistryKey rootKey = Registry.LocalMachine.OpenSubKey(uninstallRoot, false))
            {
                if (rootKey == null)
                {
                    continue;
                }
                foreach (string subKeyName in rootKey.GetSubKeyNames())
                {
                    using (RegistryKey subKey = rootKey.OpenSubKey(subKeyName, false))
                    {
                        if (subKey == null)
                        {
                            continue;
                        }
                        string displayName = subKey.GetValue("DisplayName") as string;
                        if (string.IsNullOrEmpty(displayName)
                            || displayName.IndexOf("EasyView", StringComparison.OrdinalIgnoreCase) < 0)
                        {
                            continue;
                        }
                        string displayIcon = subKey.GetValue("DisplayIcon") as string;
                        string installLocation = subKey.GetValue("InstallLocation") as string;
                        string uninstallString = subKey.GetValue("UninstallString") as string;

                        bool iconInRoot = !string.IsNullOrEmpty(displayIcon)
                            && displayIcon.IndexOf("EasyViewer.exe", StringComparison.OrdinalIgnoreCase) >= 0
                            && PathStartsWith(displayIcon, root);
                        bool uninstallInRoot = !string.IsNullOrEmpty(uninstallString)
                            && uninstallString.IndexOf(Path.Combine(root, "Uninstall.exe"),
                                StringComparison.OrdinalIgnoreCase) >= 0;
                        bool locationInRoot = !string.IsNullOrEmpty(installLocation)
                            && NormalizePath(installLocation).Equals(NormalizePath(root),
                                StringComparison.OrdinalIgnoreCase)
                            && !ContainsEasyViewApp(displayIcon);

                        if (iconInRoot || uninstallInRoot || locationInRoot)
                        {
                            namesToDelete.Add(subKeyName);
                        }
                    }
                }
            }
            if (namesToDelete.Count > 0)
            {
                using (RegistryKey writableRoot = Registry.LocalMachine.OpenSubKey(uninstallRoot, true))
                {
                    if (writableRoot != null)
                    {
                        foreach (string name in namesToDelete)
                        {
                            try
                            {
                                writableRoot.DeleteSubKeyTree(name, false);
                            }
                            catch
                            {
                            }
                        }
                    }
                }
            }
        }
    }

    static bool ContainsEasyViewApp(string value)
    {
        if (string.IsNullOrEmpty(value))
        {
            return false;
        }
        return value.IndexOf("application\\EasyView.exe", StringComparison.OrdinalIgnoreCase) >= 0
            || value.IndexOf("application/EasyView.exe", StringComparison.OrdinalIgnoreCase) >= 0;
    }

    static bool HasMatlabRuntime(string installRoot)
    {
        string[] runtimeRoots = {
            @"SOFTWARE\MathWorks\MATLAB Runtime\" + RuntimeVersion,
            @"SOFTWARE\WOW6432Node\MathWorks\MATLAB Runtime\" + RuntimeVersion
        };
        foreach (string keyPath in runtimeRoots)
        {
            using (RegistryKey key = Registry.LocalMachine.OpenSubKey(keyPath, false))
            {
                if (key == null)
                {
                    continue;
                }
                string root = key.GetValue("MATLABROOT") as string;
                if (!string.IsNullOrEmpty(root) && Directory.Exists(root))
                {
                    return true;
                }
            }
        }

        string[] commonPaths = {
            Path.Combine(installRoot, "runtime"),
            @"C:\Program Files\MATLAB\MATLAB Runtime\R2023a",
            @"C:\Program Files\MATLAB\MATLAB Runtime\v914"
        };
        foreach (string path in commonPaths)
        {
            if (Directory.Exists(path) && Directory.GetFileSystemEntries(path).Length > 0)
            {
                return true;
            }
        }
        return false;
    }

    static bool EnsureMatlabRuntime(string installRoot, Version version, bool interactive)
    {
        string fullSetup = FindFullInstaller(version);
        if (string.IsNullOrEmpty(fullSetup) && interactive)
        {
            DialogResult answer = MessageBox.Show(
                "MATLAB Runtime " + RuntimeVersion + " is not installed.\n\n"
                + "EasyView Update cannot restore the MATLAB Runtime by itself. "
                + "Select the full EasyView setup (EasyView_*_setup.exe) to restore it?",
                "EasyView Update",
                MessageBoxButtons.OKCancel,
                MessageBoxIcon.Information);
            if (answer == DialogResult.OK)
            {
                using (OpenFileDialog dialog = new OpenFileDialog())
                {
                    dialog.Title = "Select the full EasyView setup";
                    dialog.Filter = "EasyView setup (EasyView_*_setup.exe)|EasyView_*_setup.exe|Executables (*.exe)|*.exe";
                    dialog.CheckFileExists = true;
                    if (dialog.ShowDialog() == DialogResult.OK)
                    {
                        fullSetup = dialog.FileName;
                    }
                }
            }
        }

        if (!string.IsNullOrEmpty(fullSetup))
        {
            DialogResult runAnswer = interactive
                ? MessageBox.Show(
                    "MATLAB Runtime " + RuntimeVersion + " is not installed.\n\n"
                    + "The full EasyView installer was found:\n" + fullSetup
                    + "\n\nRun it now to restore MATLAB EasyView and its runtime?\n"
                    + "The Qt EasyViewer files in " + installRoot + " have already been removed.",
                    "EasyView Update",
                    MessageBoxButtons.YesNo,
                    MessageBoxIcon.Question,
                    MessageBoxDefaultButton.Button1)
                : DialogResult.Yes;
            if (runAnswer == DialogResult.Yes)
            {
                try
                {
                    ProcessStartInfo psi = new ProcessStartInfo();
                    psi.FileName = fullSetup;
                    psi.WorkingDirectory = Path.GetDirectoryName(fullSetup);
                    psi.UseShellExecute = true;
                    Process.Start(psi);
                }
                catch (Exception ex)
                {
                    MessageBox.Show("Cannot start the full EasyView installer:\n\n" + ex.Message,
                        "EasyView Update", MessageBoxButtons.OK, MessageBoxIcon.Error);
                }
                return false;
            }
        }

        if (!string.IsNullOrEmpty(fullSetup))
        {
            return false;
        }

        MessageBox.Show(
            "MATLAB Runtime " + RuntimeVersion + " was not found, and the full EasyView setup "
            + "was not found automatically.\n\n"
            + "Please run the full EasyView_*_setup.exe installer to restore MATLAB EasyView "
            + "and its runtime, then use EasyView Update again.",
            "EasyView Update", MessageBoxButtons.OK, MessageBoxIcon.Warning);
        return false;
    }

    static string FindFullInstaller(Version version)
    {
        string exeDir = Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location);
        List<string> candidates = new List<string>();
        AddCandidateDir(candidates, exeDir);
        if (!string.IsNullOrEmpty(exeDir))
        {
            DirectoryInfo parent = Directory.GetParent(exeDir);
            if (parent != null)
            {
                AddCandidateDir(candidates, parent.FullName);
                if (parent.Parent != null)
                {
                    AddCandidateDir(candidates, parent.Parent.FullName);
                }
            }
        }
        string userProfile = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
        if (!string.IsNullOrEmpty(userProfile))
        {
            AddCandidateDir(candidates, Path.Combine(userProfile, "Downloads"));
            AddCandidateDir(candidates, Path.Combine(userProfile, "Desktop"));
            AddCandidateDir(candidates, Path.Combine(userProfile, "Documents"));
            AddCandidateDir(candidates, Path.Combine(userProfile, "Dropbox", "Easy Viewer"));
        }
        if (!string.IsNullOrEmpty(exeDir))
        {
            AddCandidateDir(candidates, exeDir);
        }

        string preferredName = "EasyView_" + FormatVersion(version) + "_setup.exe";
        string fallback = null;
        foreach (string dir in candidates)
        {
            if (string.IsNullOrEmpty(dir) || !Directory.Exists(dir))
            {
                continue;
            }
            string preferred = Path.Combine(dir, preferredName);
            if (File.Exists(preferred))
            {
                return preferred;
            }
            try
            {
                string[] matches = Directory.GetFiles(dir, "EasyView_*_setup.exe", SearchOption.TopDirectoryOnly);
                if (matches.Length > 0)
                {
                    Array.Sort(matches, StringComparer.OrdinalIgnoreCase);
                    fallback = matches[matches.Length - 1];
                }
            }
            catch
            {
            }
        }
        return fallback;
    }

    static void AddCandidateDir(List<string> dirs, string dir)
    {
        if (string.IsNullOrEmpty(dir))
        {
            return;
        }
        foreach (string existing in dirs)
        {
            if (string.Equals(existing, dir, StringComparison.OrdinalIgnoreCase))
            {
                return;
            }
        }
        dirs.Add(dir);
    }

    static void ExtractPayload(string targetDir)
    {
        Directory.CreateDirectory(targetDir);
        string fullTarget = Path.GetFullPath(targetDir)
            .TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar)
            + Path.DirectorySeparatorChar;
        using (Stream zipStream = Assembly.GetExecutingAssembly().GetManifestResourceStream("payload.zip"))
        using (ZipArchive archive = new ZipArchive(zipStream, ZipArchiveMode.Read))
        {
            foreach (ZipArchiveEntry entry in archive.Entries)
            {
                string destPath = Path.GetFullPath(Path.Combine(
                    targetDir, entry.FullName.Replace('/', Path.DirectorySeparatorChar)));
                if (!destPath.StartsWith(fullTarget, StringComparison.OrdinalIgnoreCase)
                    && !destPath.Equals(fullTarget.TrimEnd(Path.DirectorySeparatorChar),
                        StringComparison.OrdinalIgnoreCase))
                {
                    continue;
                }
                if (string.IsNullOrEmpty(entry.Name))
                {
                    Directory.CreateDirectory(destPath);
                    continue;
                }
                Directory.CreateDirectory(Path.GetDirectoryName(destPath));
                entry.ExtractToFile(destPath, true);
            }
        }
    }

    static void CreateShortcuts(string installRoot, string targetDir)
    {
        string appExe = Path.Combine(targetDir, "EasyView.exe");
        if (!File.Exists(appExe))
        {
            return;
        }
        string commonPrograms = Environment.GetFolderPath(Environment.SpecialFolder.CommonPrograms);
        if (!string.IsNullOrEmpty(commonPrograms))
        {
            string folder = Path.Combine(commonPrograms, "EasyView");
            Directory.CreateDirectory(folder);
            TryCreateShortcut(Path.Combine(folder, "EasyView.lnk"), appExe, targetDir, "EasyView");
            TryCreateShortcut(Path.Combine(commonPrograms, "EasyView.lnk"), appExe, targetDir, "EasyView");
            string uninstallLnk = Path.Combine(folder, "Uninstall.lnk");
            string matlabUninstaller = Path.Combine(installRoot, @"uninstall\bin\win64\uninstall.exe");
            if (File.Exists(matlabUninstaller))
            {
                TryCreateShortcut(uninstallLnk, matlabUninstaller, installRoot, "Uninstall EasyView");
            }
            else if (File.Exists(uninstallLnk))
            {
                try
                {
                    File.Delete(uninstallLnk);
                }
                catch
                {
                }
            }
        }
        string commonDesktop = Environment.GetFolderPath(Environment.SpecialFolder.CommonDesktopDirectory);
        if (!string.IsNullOrEmpty(commonDesktop))
        {
            TryCreateShortcut(Path.Combine(commonDesktop, "EasyView.lnk"), appExe, targetDir, "EasyView");
        }
    }

    static void TryCreateShortcut(string lnkPath, string targetPath, string workingDir, string description)
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(lnkPath));
            Type shellType = Type.GetTypeFromProgID("WScript.Shell");
            if (shellType == null)
            {
                return;
            }
            object shell = Activator.CreateInstance(shellType);
            object shortcut = shellType.InvokeMember("CreateShortcut",
                BindingFlags.InvokeMethod, null, shell, new object[] { lnkPath });
            Type shortcutType = shortcut.GetType();
            shortcutType.InvokeMember("TargetPath",
                BindingFlags.SetProperty, null, shortcut, new object[] { targetPath });
            shortcutType.InvokeMember("WorkingDirectory",
                BindingFlags.SetProperty, null, shortcut, new object[] { workingDir });
            shortcutType.InvokeMember("Description",
                BindingFlags.SetProperty, null, shortcut, new object[] { description });
            shortcutType.InvokeMember("IconLocation",
                BindingFlags.SetProperty, null, shortcut, new object[] { targetPath + ",0" });
            shortcutType.InvokeMember("Save",
                BindingFlags.InvokeMethod, null, shortcut, null);
            Marshal.FinalReleaseComObject(shortcut);
            Marshal.FinalReleaseComObject(shell);
        }
        catch
        {
            // Shortcuts are a convenience; do not fail the update if COM is unavailable.
        }
    }

    static Version ReadTargetVersion()
    {
        using (Stream stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("UpdateVersion"))
        using (StreamReader reader = new StreamReader(stream))
        {
            return Version.Parse(reader.ReadToEnd().Trim());
        }
    }

    static Version ReadInstalledVersion(string targetDir)
    {
        string exePath = Path.Combine(targetDir, "EasyView.exe");
        if (!File.Exists(exePath))
        {
            return null;
        }

        FileVersionInfo info = FileVersionInfo.GetVersionInfo(exePath);
        string text = info.FileVersion;
        if (string.IsNullOrEmpty(text))
        {
            text = info.ProductVersion;
        }
        if (string.IsNullOrEmpty(text))
        {
            return null;
        }

        text = text.Trim();
        int dash = text.IndexOf('-');
        if (dash >= 0)
        {
            text = text.Substring(0, dash);
        }
        return Version.Parse(text);
    }

    static bool ConfirmUpdate(Version installed, Version target)
    {
        if (installed == null)
        {
            DialogResult answer = MessageBox.Show(
                "EasyView was not found in the selected folder.\n\nInstall version " + FormatVersion(target) + "?",
                "EasyView Update",
                MessageBoxButtons.YesNo,
                MessageBoxIcon.Question,
                MessageBoxDefaultButton.Button1);
            return answer == DialogResult.Yes;
        }

        int cmp = CompareVersion(installed, target);
        if (cmp == 0)
        {
            DialogResult answer = MessageBox.Show(
                "EasyView version " + FormatVersion(installed) + " is already installed.\n\nUpdate anyway?",
                "EasyView Update",
                MessageBoxButtons.YesNo,
                MessageBoxIcon.Information,
                MessageBoxDefaultButton.Button2);
            return answer == DialogResult.Yes;
        }

        if (cmp > 0)
        {
            DialogResult answer = MessageBox.Show(
                "You are installing an older version (" + FormatVersion(target) + ") over the current version (" + FormatVersion(installed) + ").\n\nThis is useful if you need to return to a stable release.\n\nContinue?",
                "EasyView Update",
                MessageBoxButtons.YesNo,
                MessageBoxIcon.Warning,
                MessageBoxDefaultButton.Button1);
            return answer == DialogResult.Yes;
        }

        DialogResult upgrade = MessageBox.Show(
            "Update EasyView from version " + FormatVersion(installed) + " to " + FormatVersion(target) + "?",
            "EasyView Update",
            MessageBoxButtons.YesNo,
            MessageBoxIcon.Question,
            MessageBoxDefaultButton.Button1);
        return upgrade == DialogResult.Yes;
    }

    static int CompareVersion(Version left, Version right)
    {
        int cmp = left.Major.CompareTo(right.Major);
        if (cmp != 0)
        {
            return cmp;
        }
        cmp = left.Minor.CompareTo(right.Minor);
        if (cmp != 0)
        {
            return cmp;
        }
        return left.Build.CompareTo(right.Build);
    }

    static string FormatVersion(Version version)
    {
        return version.Major + "." + version.Minor + "." + version.Build;
    }

    static void UpdateProgramsAndFeatures(Version version, string installRoot, string targetDir)
    {
        string versionText = FormatVersion(version);
        string[] uninstallRoots = {
            @"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall",
            @"SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
        };
        bool updated = false;
        foreach (string uninstallRoot in uninstallRoots)
        {
            using (RegistryKey rootKey = Registry.LocalMachine.OpenSubKey(uninstallRoot, false))
            {
                if (rootKey == null)
                {
                    continue;
                }

                foreach (string subKeyName in rootKey.GetSubKeyNames())
                {
                    using (RegistryKey subKey = rootKey.OpenSubKey(subKeyName, false))
                    {
                        if (subKey == null)
                        {
                            continue;
                        }
                        if (!IsMatlabUninstallEntry(subKey, installRoot, targetDir))
                        {
                            continue;
                        }
                        using (RegistryKey writable = Registry.LocalMachine.OpenSubKey(
                            uninstallRoot + "\\" + subKeyName, true))
                        {
                            if (writable != null)
                            {
                                writable.SetValue("DisplayName", "EasyView", RegistryValueKind.String);
                                writable.SetValue("DisplayVersion", versionText, RegistryValueKind.String);
                                updated = true;
                            }
                        }
                    }
                }
            }
        }

        if (!updated)
        {
            RegisterMatlabUninstallEntry(versionText, installRoot, targetDir);
        }
    }

    static bool IsMatlabUninstallEntry(RegistryKey subKey, string installRoot, string targetDir)
    {
        string displayName = subKey.GetValue("DisplayName") as string;
        if (string.IsNullOrEmpty(displayName)
            || displayName.IndexOf("EasyView", StringComparison.OrdinalIgnoreCase) < 0
            || displayName.IndexOf("EasyViewer", StringComparison.OrdinalIgnoreCase) >= 0)
        {
            return false;
        }
        string displayIcon = subKey.GetValue("DisplayIcon") as string;
        string uninstallString = subKey.GetValue("UninstallString") as string;
        string installLocation = subKey.GetValue("InstallLocation") as string;

        if (!string.IsNullOrEmpty(displayIcon)
            && displayIcon.IndexOf("EasyViewer.exe", StringComparison.OrdinalIgnoreCase) >= 0)
        {
            return false;
        }
        if (!string.IsNullOrEmpty(uninstallString)
            && PathStartsWith(uninstallString, installRoot)
            && uninstallString.IndexOf("application\\EasyView.exe", StringComparison.OrdinalIgnoreCase) < 0
            && uninstallString.IndexOf("\\uninstall\\bin\\win64\\uninstall.exe",
                StringComparison.OrdinalIgnoreCase) < 0)
        {
            return false;
        }
        if (!string.IsNullOrEmpty(installLocation)
            && !PathStartsWith(installLocation, installRoot)
            && !PathStartsWith(installLocation, targetDir))
        {
            return false;
        }
        return true;
    }

    static void RegisterMatlabUninstallEntry(string versionText, string installRoot, string targetDir)
    {
        string uninstaller = Path.Combine(installRoot, @"uninstall\bin\win64\uninstall.exe");
        string appExe = Path.Combine(targetDir, "EasyView.exe");
        if (!File.Exists(uninstaller) || !File.Exists(appExe))
        {
            return;
        }
        const string keyPath = @"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\EasyView";
        using (RegistryKey key = Registry.LocalMachine.CreateSubKey(keyPath))
        {
            if (key == null)
            {
                return;
            }
            key.SetValue("DisplayName", "EasyView", RegistryValueKind.String);
            key.SetValue("DisplayVersion", versionText, RegistryValueKind.String);
            key.SetValue("Publisher", "Azat Gainutdinov", RegistryValueKind.String);
            key.SetValue("InstallLocation", installRoot, RegistryValueKind.String);
            key.SetValue("DisplayIcon", appExe, RegistryValueKind.String);
            key.SetValue("UninstallString", "\"" + uninstaller + "\"", RegistryValueKind.String);
            key.SetValue("NoModify", 1, RegistryValueKind.DWord);
            key.SetValue("NoRepair", 1, RegistryValueKind.DWord);
        }
    }

    static string PickTargetDir()
    {
        Form form = new Form();
        form.Text = "EasyView Update";
        form.Width = 580;
        form.Height = 170;
        form.FormBorderStyle = FormBorderStyle.FixedDialog;
        form.StartPosition = FormStartPosition.CenterScreen;
        form.MaximizeBox = false;
        form.MinimizeBox = false;

        Label label = new Label();
        label.Text = "Application folder:";
        label.Left = 12;
        label.Top = 15;
        label.Width = 540;

        TextBox box = new TextBox();
        box.Left = 12;
        box.Top = 40;
        box.Width = 430;
        box.Text = DefaultDir;

        Button browse = new Button();
        browse.Text = "Browse...";
        browse.Left = 450;
        browse.Top = 38;
        browse.Width = 100;
        browse.Click += delegate
        {
            FolderBrowserDialog dlg = new FolderBrowserDialog();
            dlg.Description = "Select EasyView application folder";
            dlg.SelectedPath = box.Text;
            dlg.ShowNewFolderButton = true;
            if (dlg.ShowDialog() == DialogResult.OK)
            {
                box.Text = dlg.SelectedPath;
            }
        };

        Button update = new Button();
        update.Text = "Update";
        update.DialogResult = DialogResult.OK;
        update.Left = 350;
        update.Top = 85;
        update.Width = 90;

        Button cancel = new Button();
        cancel.Text = "Cancel";
        cancel.DialogResult = DialogResult.Cancel;
        cancel.Left = 450;
        cancel.Top = 85;
        cancel.Width = 100;

        form.AcceptButton = update;
        form.CancelButton = cancel;
        form.Controls.Add(label);
        form.Controls.Add(box);
        form.Controls.Add(browse);
        form.Controls.Add(update);
        form.Controls.Add(cancel);

        if (form.ShowDialog() != DialogResult.OK)
        {
            return "";
        }
        return box.Text.Trim();
    }
}
