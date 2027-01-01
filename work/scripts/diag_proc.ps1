Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|点这个|QQDownload|CrashSight|点我' } | ForEach-Object { "{0} ppid={1} name={2} wsMB={3} cmd={4}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSetSize/1MB),$_.CommandLine }
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class DWin { public delegate bool E(IntPtr h,IntPtr l); [DllImport("user32.dll")] public static extern bool EnumWindows(E f,IntPtr l); [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h); [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h,StringBuilder s,int n); public static string D(){var x=new StringBuilder();EnumWindows((h,l)=>{if(IsWindowVisible(h)){var s=new StringBuilder(256);GetWindowText(h,s,256);if(s.Length>0)x.AppendLine(h+" ["+s+"]");}return true;},IntPtr.Zero);return x.ToString();}}
"@
[DWin]::D()
