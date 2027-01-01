$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WEnum {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  public static string Dump() {
    var res = new StringBuilder();
    EnumWindows((h,l)=>{
      var sb=new StringBuilder(1024); GetWindowText(h,sb,1024);
      var cn=new StringBuilder(128); GetClassName(h,cn,128);
      if(IsWindowVisible(h)) {
        res.AppendLine("WIN h="+h.ToInt64()+" class=["+cn+"] title=["+sb+"]");
        EnumChildWindows(h,(ch,cl)=>{ var x=new StringBuilder(1024); GetWindowText(ch,x,1024); var y=new StringBuilder(128); GetClassName(ch,y,128); res.AppendLine("  CH h="+ch.ToInt64()+" class=["+y+"] text=["+x+"] vis="+IsWindowVisible(ch)); return true; }, IntPtr.Zero);
      }
      return true; }, IntPtr.Zero);
    return res.ToString();
  }
}
"@
Set-Content -LiteralPath 'C:\Windows\Temp\dialogs.txt' -Value ([WEnum]::Dump()) -Encoding UTF8
