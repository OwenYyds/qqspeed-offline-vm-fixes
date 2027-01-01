Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016 } | ForEach-Object { "listen $($_.LocalAddress):$($_.LocalPort) pid=$($_.OwningProcess)" }
"--- procs under QQSpeed ---"
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like '*QQSpeed*' -or $_.CommandLine -like '*服务器*' } | ForEach-Object { "pid=$($_.ProcessId) name=$($_.Name) path=$($_.ExecutablePath) cmd=$($_.CommandLine)" }
"--- all console windows ---"
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WEnum { public delegate bool EP(IntPtr h, IntPtr l); [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l); [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n); [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p); [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
public static string All(){ var sb=new StringBuilder(); EnumWindows((h,l)=>{ if(IsWindowVisible(h)){ var t=new StringBuilder(256); GetWindowText(h,t,256); uint p; GetWindowThreadProcessId(h,out p); if(t.Length>0) sb.AppendLine("win pid="+p+" title="+t); } return true; }, IntPtr.Zero); return sb.ToString(); } }
"@
[WEnum]::All()
