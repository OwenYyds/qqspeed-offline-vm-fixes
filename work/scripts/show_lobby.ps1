Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WLobby {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x,int y,int cx,int cy,uint flags);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public struct RECT{public int L,T,R,B;}
 public static string Run(uint gamePid, uint loaderPid){
   string res="";
   EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); var c=new StringBuilder(128); GetClassName(h,c,128); var t=new StringBuilder(256); GetWindowText(h,t,256);
     if(p==loaderPid && c.ToString()=="QQSpeed"){ ShowWindow(h,0); res+="hide splash "+h+" ok; "; }
     if(p==gamePid && c.ToString()=="GAMEAPP"){ RECT r; GetWindowRect(h,out r); ShowWindow(h,5); SetWindowPos(h,(IntPtr)(-1),r.L,r.T,r.R-r.L,r.B-r.T,0x40); SetForegroundWindow(h); res+="show game "+h+" rect="+r.L+","+r.T+","+r.R+","+r.B+" ok; "; }
     return true; }, IntPtr.Zero);
   return res;
 }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
$l=Get-Process -Name '点这个 别乱点' -ErrorAction SilentlyContinue | Select-Object -First 1
if($g -and $l){ [WLobby]::Run([uint32]$g.Id,[uint32]$l.Id) } else { "missing g=$($g.Id) l=$($l.Id)" }
Start-Sleep -Seconds 2
