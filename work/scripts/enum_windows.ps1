$ErrorActionPreference = "Continue"
$__out = & {
try {
Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WEnum {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  public static string Dump() {
    var res = new StringBuilder();
    EnumWindows((h,l)=>{
      var sb=new StringBuilder(512); GetWindowText(h,sb,512);
      var cn=new StringBuilder(128); GetClassName(h,cn,128);
      if(IsWindowVisible(h) && (sb.Length>0 || cn.Length>0)) {
        res.AppendLine("WIN h="+h.ToInt64()+" class=["+cn+"] title=["+sb+"]");
        EnumChildWindows(h,(ch,cl)=>{ var x=new StringBuilder(256); GetWindowText(ch,x,256); var y=new StringBuilder(64); GetClassName(ch,y,64); if(x.Length>0) res.AppendLine("  CH h="+ch.ToInt64()+" class=["+y+"] text=["+x+"]"); return true; }, IntPtr.Zero);
      }
      return true; }, IntPtr.Zero);
    return res.ToString();
  }
}
"@
[WEnum]::Dump()
} catch { "ERR: " + $_.Exception.Message }
} *>&1 | Out-String
Set-Content -LiteralPath 'C:\Windows\Temp\enum_out.txt' -Value $__out -Encoding UTF8
('DONE') | Out-File -FilePath 'C:\Windows\Temp\agent_done.txt' -Encoding ascii -Force
