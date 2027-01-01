Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WEnum {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  public static List<string> Tops() {
    var res=new List<string>();
    EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true;
      var sb=new StringBuilder(1024); GetWindowText(h,sb,1024); var cb=new StringBuilder(256); GetClassName(h,cb,256);
      uint pid; GetWindowThreadProcessId(h,out pid); RECT r; GetWindowRect(h,out r);
      res.Add(h.ToInt64()+"|"+pid+"|"+sb.ToString()+"|"+cb.ToString()+"|"+r.L+","+r.T+","+r.R+","+r.B); return true; }, IntPtr.Zero);
    return res;
  }
  public static List<string> Kids(IntPtr p) {
    var res=new List<string>();
    EnumChildWindows(p,(h,l)=>{ var sb=new StringBuilder(2048); GetWindowText(h,sb,2048); var cb=new StringBuilder(256); GetClassName(h,cb,256);
      RECT r; GetWindowRect(h,out r); res.Add(h.ToInt64()+"|"+cb.ToString()+"|"+sb.ToString()+"|"+r.L+","+r.T+","+r.R+","+r.B); return true; }, IntPtr.Zero);
    return res;
  }
}
"@
foreach($s in [WEnum]::Tops()){ $p=$s -split '\|',5; $h=[int64]$p[0]; $wpid=[int]$p[1]; $proc=(Get-Process -Id $wpid -ErrorAction SilentlyContinue).ProcessName
  "TOP hwnd=$h pid=$wpid proc=$proc title=[$($p[2])] class=[$($p[3])] rect=$($p[4])"
  if($p[2] -or $proc -eq 'csrss' -or $proc -eq '点这个 别乱点'){ foreach($k in [WEnum]::Kids([IntPtr]$h)){ $q=$k -split '\|',4; "   CHILD hwnd=$($q[0]) class=[$($q[1])] text=[$($q[2])] rect=$($q[3])" } }
}
"--- GameApp proc ---"
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) responding=$($_.Responding) start=$($_.StartTime.ToString('HH:mm:ss'))" }
