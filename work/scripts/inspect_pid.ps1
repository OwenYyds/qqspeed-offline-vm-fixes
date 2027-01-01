Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WPid {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern IntPtr GetWindowLongPtr(IntPtr h, int idx);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  public static List<string> All(uint want) {
    var res=new List<string>();
    EnumWindows((h,l)=>{ uint pid; GetWindowThreadProcessId(h,out pid); if(pid!=want) return true;
      var sb=new StringBuilder(1024); GetWindowText(h,sb,1024); var cb=new StringBuilder(256); GetClassName(h,cb,256);
      RECT r; GetWindowRect(h,out r);
      res.Add(h.ToInt64()+"|"+IsWindowVisible(h)+"|"+sb.ToString()+"|"+cb.ToString()+"|"+r.L+","+r.T+","+r.R+","+r.B+"|style=0x"+((long)GetWindowLongPtr(h,-16)).ToString("X")+"|ex=0x"+((long)GetWindowLongPtr(h,-20)).ToString("X")); return true; }, IntPtr.Zero);
    return res;
  }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){ "GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) responding=$($g.Responding) cpu=$($g.CPU) start=$($g.StartTime.ToString('HH:mm:ss'))"; foreach($s in [WPid]::All([uint32]$g.Id)){ $p=$s -split '\|',7; "WIN hwnd=$($p[0]) visible=$($p[1]) title=[$($p[2])] class=[$($p[3])] rect=$($p[4]) $($p[5]) $($p[6])" } } else { "no GameApp" }
