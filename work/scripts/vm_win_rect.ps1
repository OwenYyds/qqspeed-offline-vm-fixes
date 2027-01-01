$ErrorActionPreference='Continue'
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*agent_task.ps1*' } | ForEach-Object { "kill stale task pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public class WScan {
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
 [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
 public static string Scan(uint target){
   string res="";
   EnumWindows((h,l)=>{
     uint p; GetWindowThreadProcessId(h, out p);
     if(p==target && IsWindowVisible(h)){
       RECT r; GetWindowRect(h, out r);
       var sb=new StringBuilder(256); GetWindowText(h,sb,256);
       var cb=new StringBuilder(256); GetClassName(h,cb,256);
       res += "hwnd="+h.ToInt64()+" rect="+r.L+","+r.T+","+r.R+","+r.B+" class="+cb+" title="+sb+"\n";
     }
     return true;
   }, IntPtr.Zero);
   return res;
 }
}
"@
foreach($pr in (Get-Process GameApp -ErrorAction SilentlyContinue)){ "GameApp pid=$($pr.Id) mwh=$($pr.MainWindowHandle) title=[$($pr.MainWindowTitle)]"; [WScan]::Scan([uint32]$pr.Id) }
$l = Get-CimInstance Win32_Process | Where-Object { $_.Name -like '*点这个*' } | Select-Object -First 1
if($l){ "launcher pid=$($l.ProcessId)"; [WScan]::Scan([uint32]$l.ProcessId) } else { 'launcher not found' }
