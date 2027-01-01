$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Text;
public class ConReader {
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool FreeConsole();
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool AttachConsole(uint dwProcessId);
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] public static extern IntPtr CreateFileW(string lpFileName, uint dwDesiredAccess, uint dwShareMode, IntPtr lpSecurityAttributes, uint dwCreationDisposition, uint dwFlagsAndAttributes, IntPtr hTemplateFile);
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] public static extern bool ReadConsoleOutputCharacterW(IntPtr hConsoleOutput, [Out] StringBuilder lpCharacter, uint nLength, COORD dwReadCoord, out uint lpNumberOfCharsRead);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool GetConsoleScreenBufferInfo(IntPtr hConsoleOutput, out CONSOLE_SCREEN_BUFFER_INFO lpConsoleScreenBufferInfo);
  [StructLayout(LayoutKind.Sequential)] public struct COORD { public short X; public short Y; }
  [StructLayout(LayoutKind.Sequential)] public struct SMALL_RECT { public short Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct CONSOLE_SCREEN_BUFFER_INFO { public COORD dwSize; public COORD dwCursorPosition; public ushort wAttributes; public SMALL_RECT srWindow; public COORD dwMaximumWindowSize; }
  public static string Read(uint pid) {
    FreeConsole();
    if (!AttachConsole(pid)) return "attach failed err=" + Marshal.GetLastWin32Error();
    IntPtr h = CreateFileW("CONOUT$", 0x80000000|0x40000000, 3, IntPtr.Zero, 3, 0, IntPtr.Zero);
    if (h == new IntPtr(-1)) return "open conout failed err=" + Marshal.GetLastWin32Error();
    CONSOLE_SCREEN_BUFFER_INFO info;
    if (!GetConsoleScreenBufferInfo(h, out info)) return "info failed err=" + Marshal.GetLastWin32Error();
    StringBuilder sb = new StringBuilder();
    sb.AppendLine("size=" + info.dwSize.X + "x" + info.dwSize.Y + " cur=" + info.dwCursorPosition.X + "," + info.dwCursorPosition.Y);
    int W = info.dwSize.X;
    for (int y = 0; y < info.dwSize.Y; y++) {
      StringBuilder line = new StringBuilder(W);
      COORD c; c.X = 0; c.Y = (short)y;
      uint read = 0;
      ReadConsoleOutputCharacterW(h, line, (uint)W, c, out read);
      string s = line.ToString().TrimEnd();
      if (s.Length > 0) sb.AppendLine(y.ToString("D3") + "|" + s);
    }
    return sb.ToString();
  }
}
"@
$ps = Get-CimInstance Win32_Process | Where-Object { $_.Name -like '*服务器*' -or $_.Name -like '*server*' } | Select-Object ProcessId, Name, CommandLine
$ps | ForEach-Object { "PROC pid=$($_.ProcessId) name=$($_.Name)" }
$srv = $ps | Where-Object { $_.Name -like '*服务器*' } | Select-Object -First 1
if (-not $srv) { 'no server proc'; exit }
$txt = [ConReader]::Read([uint32]$srv.ProcessId)
$txt = $txt + "`nEND"
[IO.File]::WriteAllText('C:\Windows\Temp\con_live.txt', $txt, [Text.Encoding]::UTF8)
Copy-Item 'C:\Windows\Temp\con_live.txt' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\con_live.txt' -Force
"con length=" + $txt.Length
