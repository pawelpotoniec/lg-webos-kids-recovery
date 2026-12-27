// Standalone Windows launcher. Build with build-exe.cmd; source scripts are embedded.
using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Net;
using System.Net.Sockets;

internal static class Launcher
{
    private static void Extract(string resource, string path)
    {
        using (Stream input = Assembly.GetExecutingAssembly().GetManifestResourceStream(resource))
        {
            if (input == null) throw new InvalidOperationException("Missing embedded resource: " + resource);
            using (FileStream output = new FileStream(path, FileMode.CreateNew, FileAccess.Write, FileShare.None))
                input.CopyTo(output);
        }
    }

    private static int Main(string[] args)
    {
        string directory = null;
        try
        {
            string ip = null;
            if (args.Length != 0)
            {
                IPAddress address;
                if (args.Length != 2 || args[0] != "-AdresIP" || !IPAddress.TryParse(args[1], out address) || address.AddressFamily != AddressFamily.InterNetwork)
                    throw new ArgumentException("Usage: LG-Kids-Recovery.exe [-AdresIP 192.168.1.100]");
                ip = address.ToString();
            }
            string tempRoot = Path.GetFullPath(Path.GetTempPath());
            directory = Path.GetFullPath(Path.Combine(tempRoot, "lg-kids-recovery-" + Guid.NewGuid().ToString("N")));
            string prefix = tempRoot.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar) + Path.DirectorySeparatorChar;
            if (!directory.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)) throw new InvalidOperationException("Unexpected temporary directory.");
            Directory.CreateDirectory(directory);
            string mainScript = Path.Combine(directory, "LG-Kids-Pomoc.ps1");
            Extract("LG-Kids-Pomoc.ps1", mainScript);
            string windowsPowerShell = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), @"WindowsPowerShell\v1.0\powershell.exe");
            if (!File.Exists(windowsPowerShell)) throw new FileNotFoundException("Windows PowerShell 5.1 is not available.", windowsPowerShell);
            var start = new ProcessStartInfo();
            start.FileName = windowsPowerShell;
            start.Arguments = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File \"" + mainScript + "\"" + (ip == null ? "" : " -AdresIP " + ip);
            start.UseShellExecute = false;
            using (Process child = Process.Start(start))
            {
                if (child == null) throw new InvalidOperationException("Unable to start PowerShell.");
                child.WaitForExit();
                if (child.ExitCode != 0 && !Console.IsInputRedirected)
                {
                    Console.WriteLine("\nStartup failed. Press Enter to close / Blad uruchomienia. Nacisnij Enter.");
                    Console.ReadLine();
                }
                return child.ExitCode;
            }
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine("Startup failed / Blad uruchomienia: " + ex.Message);
            if (!Console.IsInputRedirected) { Console.WriteLine("Press Enter to close / Nacisnij Enter."); Console.ReadLine(); }
            return 1;
        }
        finally
        {
            if (directory != null && Directory.Exists(directory))
            {
                try { Directory.Delete(directory, true); } catch { }
            }
        }
    }
}
