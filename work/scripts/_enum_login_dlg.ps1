Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class Ctl {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, StringBuilder l);
 public struct RECT{public int L,T,R,B;}
 public static string Dump(IntPtr h){
   var sb=new StringBuilder();
   EnumChildWindows(h,(c,l)=>{ var cls=new StringBuilder(64); GetClassName(c,cls,64); var t=new StringBuilder(256); SendMessage(c,0x000D,(IntPtr)256,t); RECT r; GetWindowRect(c,out r);
     sb.AppendLine("  child hwnd="+c.ToInt64()+" cls=["+cls+"] id="+GetDlgCtrlID(c)+" vis="+IsWindowVisible(c)+" rect="+r.L+","+r.T+","+r.R+","+r.B+" text=["+t+"]");
     return true; }, IntPtr.Zero);
   return sb.ToString();
 }
 public static string Find(){
   var sb=new StringBuilder();
   EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; uint p; GetWindowThreadProcessId(h,out p); var cls=new StringBuilder(64); GetClassName(h,cls,64); var t=new StringBuilder(256); GetWindowText(h,t,256);
     if(t.ToString()=="登录器"){ RECT r; GetWindowRect(h,out r); sb.AppendLine("TOP hwnd="+h.ToInt64()+" pid="+p+" rect="+r.L+","+r.T+","+r.R+","+r.B); sb.Append(Dump(h)); }
     return true; }, IntPtr.Zero);
   return sb.ToString();
 }
}
"@
Write-Output ([Ctl]::Find())
