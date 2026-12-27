# Run from Windows PowerShell 5.1 or PowerShell 7. No TV is contacted.
$ErrorActionPreference = 'Stop'
$sourcePath = Join-Path (Split-Path -Parent $PSScriptRoot) 'LG-Kids-Pomoc.ps1'
$source = Get-Content -LiteralPath $sourcePath -Raw
$tokens = $null; $errors = $null
[void][System.Management.Automation.Language.Parser]::ParseFile($sourcePath, [ref]$tokens, [ref]$errors)
if ($errors.Count -gt 0) { throw ($errors | Out-String) }
$start = $source.IndexOf('if ($PSVersionTable.PSVersion.Major -lt 7) {')
$end = $source.IndexOf('function Find-LgTv {')
if ($start -lt 0 -or $end -le $start) { throw 'Mock insertion points not found.' }
$mock = @'
Add-Type -TypeDefinition @"
using System;
public sealed class LgKidsClient : IDisposable {
 bool kids;
 public LgKidsClient(string ip) {}
 public void Connect() { Console.WriteLine("MOCK:CONNECT"); }
 public void OpenFamily() { Console.WriteLine("MOCK:FAMILY"); }
 public string Foreground() { return kids ? "com.webos.app.kidshome" : "com.webos.app.familycare"; }
 public void Button(string button) { Console.WriteLine("MOCK:" + button); if (button == "BACK") kids = true; }
 public void Dispose() {}
}
"@
'@
$file = Join-Path ([IO.Path]::GetTempPath()) ('lg-kids-test-' + [Guid]::NewGuid().ToString('N') + '.ps1')
$shell = (Get-Process -Id $PID).Path
try {
    [IO.File]::WriteAllText($file, $source.Substring(0,$start) + $mock + "`n" + $source.Substring($end), [Text.UTF8Encoding]::new($false))
    function Run-Mock([string[]]$inputs) {
        $info = [Diagnostics.ProcessStartInfo]::new()
        $info.FileName = $shell
        $info.Arguments = '-NoLogo -NoProfile -File "' + $file + '" -AdresIP 192.0.2.1'
        $info.UseShellExecute = $false
        $info.RedirectStandardInput = $true; $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
        $process = [Diagnostics.Process]::Start($info)
        foreach ($line in $inputs) { $process.StandardInput.WriteLine($line) }
        $process.StandardInput.Close()
        $stdoutTask = $process.StandardOutput.ReadToEndAsync(); $stderrTask = $process.StandardError.ReadToEndAsync()
        if (-not $process.WaitForExit(20000)) { $process.Kill(); throw 'Mock timed out.' }
        $stdout = $stdoutTask.GetAwaiter().GetResult(); $stderr = $stderrTask.GetAwaiter().GetResult()
        if ($process.ExitCode -ne 0) { throw "Mock exited $($process.ExitCode): $stderr" }
        return $stdout
    }
    $result = Run-Mock @('2','2','t','1','t','t','2','t','t','0000','t','t','t','0')
    $actual = @([regex]::Matches($result, 'MOCK:([A-Z0-9]+)') | ForEach-Object { $_.Groups[1].Value }) -join ','
    $expected = 'CONNECT,FAMILY,UP,CHANNELUP,CHANNELUP,CHANNELDOWN,CHANNELUP,0,3,1,3,UP,ENTER,0,0,0,0,ENTER,0,0,0,0,ENTER'
    if ($actual -ne $expected) { throw "Unexpected guided sequence: $actual" }
    $cancel = Run-Mock @('1','2','y','1','y','n','0')
    $actualCancel = @([regex]::Matches($cancel, 'MOCK:([A-Z0-9]+)') | ForEach-Object { $_.Groups[1].Value }) -join ','
    if ($actualCancel -ne 'CONNECT,FAMILY,UP,CHANNELUP,CHANNELUP,CHANNELDOWN,CHANNELUP') { throw "Cancellation sent unexpected keys: $actualCancel" }
    $auto = Run-Mock @('1','','0')
    $actualAuto = @([regex]::Matches($auto, 'MOCK:([A-Z0-9]+)') | ForEach-Object { $_.Groups[1].Value }) -join ','
    $expectedAuto = 'CONNECT,FAMILY,UP,CHANNELUP,CHANNELUP,CHANNELDOWN,CHANNELUP,0,3,1,3,UP,ENTER,0,0,0,0,ENTER,0,0,0,0,ENTER,BACK,UP,UP,ENTER,0,0,0,0,ENTER'
    if ($actualAuto -ne $expectedAuto) { throw "Unexpected automatic sequence: $actualAuto" }
    Write-Output 'PASS: automatic and guided sequences and cancellation; no TV contacted.'
} finally {
    if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file -Force }
}
