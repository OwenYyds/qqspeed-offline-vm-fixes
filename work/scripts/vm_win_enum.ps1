$ErrorActionPreference='SilentlyContinue'
Add-Type @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public class WEnum {
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 public static string Dump(){
   var sb=new StringBuilder();
   EnumWindows((h,l)=>{
     uint pid; GetWindowThreadProcessId(h,out pid);
     var t=new StringBuilder(256); GetWindowText(h,t,256);
     var c=new StringBuilder(128); GetClassName(h,c,128);
     sb.AppendLine("TOP h="+h.ToInt64()+" pid="+pid+" vis="+IsWindowVisible(h)+" cls="+c+" title="+t);
     if(IsWindowVisible(h) && (t.Length>0)){
       EnumChildWindows(h,(ch,cl)=>{ var x=new StringBuilder(128); GetWindowText(ch,x,128); var y=new StringBuilder(64); GetClassName(ch,y,64); if(x.Length>0) sb.AppendLine("   CH h="+ch.ToInt64()+" cls="+y+" text="+x); return true; }, IntPtr.Zero);
     }
     return true; }, IntPtr.Zero);
   return sb.ToString();
 }
}
"@
[WEnum]::Dump() | Set-Content 'Y:\work\evidence\win_enum.txt' -Encoding UTF8
