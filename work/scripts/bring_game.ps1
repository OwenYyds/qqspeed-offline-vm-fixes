Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WBring {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x,int y,int cx,int cy,uint flags);
 public static string Run(uint gamePid){
   string res="";
   EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); var c=new StringBuilder(128); GetClassName(h,c,128); var t=new StringBuilder(256); GetWindowText(h,t,256);
     if(c.ToString()=="ConsoleWindowClass"){ ShowWindow(h,0); res+="hide console "+p+" "+t+" ok; "; }
     if(p==gamePid && c.ToString()=="GAMEAPP"){ ShowWindow(h,5); SetWindowPos(h,(IntPtr)(-1),240,0,800,600,0x40); SetForegroundWindow(h); res+="show game "+h+" ok; "; }
     return true; }, IntPtr.Zero);
   return res;
 }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){ [WBring]::Run([uint32]$g.Id) } else { "no game" }
Start-Sleep -Seconds 2
