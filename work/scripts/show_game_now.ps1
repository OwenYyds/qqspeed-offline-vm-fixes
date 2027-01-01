Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WShow2 {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x,int y,int cx,int cy,uint flags);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 public struct RECT{public int L,T,R,B;}
 public static string Run(uint gamePid){
   string res="";
   EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); var c=new StringBuilder(128); GetClassName(h,c,128); var t=new StringBuilder(256); GetWindowText(h,t,256);
     if(c.ToString()=="QQSpeed" && IsWindowVisible(h)){ ShowWindow(h,0); res+="hide splash "+h+" ["+t+"] pid="+p+"; "; }
     if(p==gamePid && c.ToString()=="GAMEAPP"){ RECT r; GetWindowRect(h,out r); ShowWindow(h,5); SetWindowPos(h,(IntPtr)(-1),r.L,r.T,r.R-r.L,r.B-r.T,0x40); SetForegroundWindow(h); res+="show game "+h+" rect="+r.L+","+r.T+","+r.R+","+r.B+" vis="+IsWindowVisible(h)+"; "; }
     return true; }, IntPtr.Zero);
   return res;
 }
 public static string Dump(){
   var sb=new StringBuilder();
   EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; uint p; GetWindowThreadProcessId(h,out p); var c=new StringBuilder(128); GetClassName(h,c,128); var t=new StringBuilder(256); GetWindowText(h,t,256); RECT r; GetWindowRect(h,out r);
     string cs=c.ToString(); if(cs=="#32770"||cs=="GAMEAPP"||cs=="QQSpeed") sb.AppendLine("VIS h="+h+" class=["+cs+"] title=["+t+"] pid="+p+" rect="+r.L+","+r.T+","+r.R+","+r.B);
     return true; }, IntPtr.Zero);
   return sb.ToString();
 }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
"game pid=$($g.Id) ws=$([int]($g.WorkingSet64/1MB))"
"show: " + [WShow2]::Run([uint32]$g.Id)
Start-Sleep -Seconds 12
"procs:"
Get-Process -Name GameApp,QQSpeedMonitor,QQDownloadAssistant -ErrorAction SilentlyContinue | ForEach-Object { "  $($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) responding=$($_.Responding)" }
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like '*点这个 别乱点.exe' } | ForEach-Object { "  launcher pid=$($_.ProcessId) name=$($_.Name)" }
"windows:"
[WShow2]::Dump()
"render stats:"
Get-Content C:\Windows\Temp\render.log -ErrorAction SilentlyContinue | Select-String 'STATS' | Select-Object -Last 3 | ForEach-Object { $_.Line }
"frameupdate lines: " + ((Get-Content C:\Windows\Temp\archhook.log -ErrorAction SilentlyContinue | Select-String 'FrameUpdate').Count)
Get-Content C:\Windows\Temp\archhook.log -ErrorAction SilentlyContinue | Select-String 'CALL CGameMain::FrameUpdate' | Select-Object -Last 2 | ForEach-Object { $_.Line }
foreach ($f in 'render.log','archhook.log','game_plain.log') { Copy-Item -LiteralPath (Join-Path 'C:\Windows\Temp' $f) -Destination ('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\shown_' + $f) -Force -ErrorAction SilentlyContinue }
