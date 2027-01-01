Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WL140 {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public struct RECT { public int L,T,R,B; }
 public static string Go(){
   var sb = new StringBuilder();
   EnumWindows((h,l)=>{
     if(!IsWindowVisible(h)) return true;
     var t=new StringBuilder(256); GetWindowText(h,t,256);
     var c=new StringBuilder(128); GetClassName(h,c,128);
     uint pid=0; GetWindowThreadProcessId(h,out pid);
     RECT r; GetWindowRect(h,out r);
     if(t.Length>0) sb.AppendLine("hwnd="+h.ToInt64()+" pid="+pid+" rect="+r.L+","+r.T+","+r.R+","+r.B+" cls="+c+" title=["+t+"]");
     return true; }, IntPtr.Zero);
   return sb.ToString();
 }
}
"@
[WL140]::Go()
foreach ($n in 'explorer','dwm','GameApp','点这个 别乱点','点我启动服务器 别乱点') { Get-Process -Name $n -ErrorAction SilentlyContinue | ForEach-Object { "$n pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB)) mwh=$($_.MainWindowHandle.ToInt64())" } }
"session: " + [System.Diagnostics.Process]::GetCurrentProcess().SessionId + " interactive=" + [Environment]::UserInteractive
'now ' + (Get-Date -Format 'HH:mm:ss')
