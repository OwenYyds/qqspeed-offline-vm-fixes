$srv = Get-CimInstance Win32_Process | Where-Object { $_.Name -match '点我启动服务器' }
Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class ConRead2 {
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
      int top = Math.Max(0, (int)info.srWindow.Top);
      int bottom = (int)info.srWindow.Bottom;
      int w = (int)info.dwSize.X;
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
  Write-Output ([ConRead2]::Dump([uint32]$p.ProcessId))
}
