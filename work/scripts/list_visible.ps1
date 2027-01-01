Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public class LV {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 public static string Run(){ var sb=new System.Text.StringBuilder(); EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; uint p; GetWindowThreadProcessId(h,out p); var t=new StringBuilder(128); GetWindowText(h,t,128); if(t.Length==0) return true; var c=new StringBuilder(128); GetClassName(h,c,128); string pn=""; try{pn=System.Diagnostics.Process.GetProcessById((int)p).ProcessName;}catch{} sb.AppendLine("h="+h.ToInt64().ToString("X")+" pid="+p+" "+pn+" class="+c+" title="+t); return true; }, IntPtr.Zero); return sb.ToString(); }
}
"@
[LV]::Run()
