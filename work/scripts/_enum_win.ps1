Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class EW {
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 public static string List(){
   var sb=new StringBuilder();
   EnumWindows((h,l)=>{
     if(!IsWindowVisible(h)) return true;
     uint p; GetWindowThreadProcessId(h,out p);
     string pn=""; try { pn=System.Diagnostics.Process.GetProcessById((int)p).ProcessName; } catch {}
     var t=new StringBuilder(256); GetWindowText(h,t,256);
     var c=new StringBuilder(128); GetClassName(h,c,128);
     RECT r; GetWindowRect(h,out r);
     if(pn=="GameApp" || pn=="QQSpeedMonitor" || c.ToString()=="QQSpeed" || t.ToString().Contains("QQ"))
       sb.AppendLine("pid="+p+" pn="+pn+" hwnd="+h.ToInt64()+" cls="+c+" title=["+t+"] rect="+r.L+","+r.T+","+r.R+","+r.B);
     return true; }, IntPtr.Zero);
   return sb.ToString();
 }
}
"@
"fg=" + [EW]::GetForegroundWindow().ToInt64()
[EW]::List()
Get-Process GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "proc " + $_.Id + " " + $_.ProcessName + " mwh=" + $_.MainWindowHandle + " title=[" + $_.MainWindowTitle + "] ws=" + [int]($_.WorkingSet64/1MB) }
