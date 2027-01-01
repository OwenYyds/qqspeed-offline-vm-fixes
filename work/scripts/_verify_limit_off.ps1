$ErrorActionPreference = 'Continue'
$srv = Get-CimInstance Win32_Process | Where-Object { $_.Name -match '点我启动服务器' }
Write-Output ("server pid(s): " + (($srv | ForEach-Object { $_.ProcessId }) -join ','))
Write-Output "=== burst 10 connects in <1s ==="
$clients = @()
$sw = [Diagnostics.Stopwatch]::StartNew()
for ($i=0; $i -lt 10; $i++) {
  $c = New-Object System.Net.Sockets.TcpClient
  $iar = $c.BeginConnect('127.0.0.1', 27015, $null, $null)
  [void]$iar.AsyncWaitHandle.WaitOne(800)
  try { $c.EndConnect($iar) } catch {}
  $clients += $c
}
$sw.Stop()
Write-Output ("burst done in ms=" + $sw.ElapsedMilliseconds)
Start-Sleep -Milliseconds 500
foreach ($c in $clients) { try { $c.Close() } catch {} }
Start-Sleep -Milliseconds 800
Write-Output "=== firewall Speed* rules after burst ==="
$rules = Get-NetFirewallRule -DisplayName 'Speed*' -ErrorAction SilentlyContinue
if ($rules) { $rules | ForEach-Object { $f=$_ | Get-NetFirewallAddressFilter; "$($_.DisplayName) | $($_.Action) | remote=$($f.RemoteAddress)" } } else { Write-Output "(none)" }
Write-Output "=== server log tail ==="
$log = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ($log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime)
$fs = [IO.File]::Open($log.FullName, 'Open', 'Read', 'ReadWrite'); $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::GetEncoding(936)); $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines = $txt -split "`r?`n"
$lines | Select-Object -Last 26 | ForEach-Object { Write-Output $_ }
Write-Output "=== server console buffer ==="
Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class ConRead {
  [StructLayout(LayoutKind.Sequential)] public struct COORD { public short X; public short Y; }
  [StructLayout(LayoutKind.Sequential)] public struct SMALL_RECT { public short Left; public short Top; public short Right; public short Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct CONSOLE_SCREEN_BUFFER_INFO {
    public COORD dwSize; public COORD dwCursorPosition; public ushort wAttributes; public SMALL_RECT srWindow; public COORD dwMaximumWindowSize;
  }
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool AttachConsole(uint dwProcessId);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool FreeConsole();
  [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr GetStdHandle(int nStdHandle);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool GetConsoleScreenBufferInfo(IntPtr h, out CONSOLE_SCREEN_BUFFER_INFO info);
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] public static extern bool ReadConsoleOutputCharacter(IntPtr h, StringBuilder sb, uint nLength, COORD coord, out uint nRead);
  public static string Dump(uint pid) {
    FreeConsole();
    if (!AttachConsole(pid)) return "AttachConsole failed err=" + Marshal.GetLastWin32Error();
    try {
      IntPtr h = GetStdHandle(-11);
      CONSOLE_SCREEN_BUFFER_INFO info;
      if (!GetConsoleScreenBufferInfo(h, out info)) return "GetConsoleScreenBufferInfo failed err=" + Marshal.GetLastWin32Error();
      var sb = new StringBuilder();
      int top = Math.Max(0, info.srWindow.Top);
      int bottom = info.srWindow.Bottom;
      int w = info.dwSize.X;
      for (int y = top; y <= bottom; y++) {
        var line = new StringBuilder(w);
        uint nRead;
        ReadConsoleOutputCharacter(h, line, (uint)w, new COORD { X = 0, Y = (short)y }, out nRead);
        string s = line.ToString(0, (int)nRead).TrimEnd();
        if (s.Length > 0) sb.AppendLine(s);
      }
      return sb.ToString();
    } finally { FreeConsole(); }
  }
}
"@
foreach ($p in $srv) {
  Write-Output ("--- pid " + $p.ProcessId + " ---")
  Write-Output ([ConRead]::Dump([uint32]$p.ProcessId))
}
