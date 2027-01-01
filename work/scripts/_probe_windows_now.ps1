Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class WinEnum {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public struct RECT{public int L,T,R,B;}
 public static string Dump(){
   var sb=new StringBuilder();
   EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; uint p; GetWindowThreadProcessId(h,out p); var c=new StringBuilder(128); GetClassName(h,c,128); var t=new StringBuilder(256); GetWindowText(h,t,256); RECT r; GetWindowRect(h,out r);
     string cs=c.ToString(); string ts=t.ToString();
     if(cs=="GAMEAPP"||cs=="QQSpeed"||cs=="#32770"||ts.Contains("飞车")||ts.Contains("Speed")||ts.Contains("腾讯")||ts.Contains("QQ")) sb.AppendLine("VIS h="+h+" class=["+cs+"] title=["+ts+"] pid="+p+" rect="+r.L+","+r.T+","+r.R+","+r.B);
     return true; }, IntPtr.Zero);
   return sb.ToString();
 }
}
"@
Write-Output ("now=" + (Get-Date).ToString('HH:mm:ss'))
Write-Output "=== processes ==="
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|点这个|点我启动|QQDownload|TxBug' } | ForEach-Object { "pid=$($_.ProcessId) ppid=$($_.ParentProcessId) name=$($_.Name) cmd=$($_.CommandLine)" }
Write-Output "=== visible windows ==="
Write-Output ([WinEnum]::Dump())
Write-Output "=== sessions ==="
Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object Id,SessionId,MainWindowHandle,MainWindowTitle,StartTime | Format-Table -AutoSize | Out-String | Write-Output
