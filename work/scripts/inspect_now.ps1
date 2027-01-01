Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WNow {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  public static string ClickError() {
    string res="";
    EnumWindows((h,l)=>{
      if(!IsWindowVisible(h)) return true;
      var sb=new StringBuilder(512); GetWindowText(h,sb,512); string t=sb.ToString();
      var cb=new StringBuilder(128); GetClassName(h,cb,128); string c=cb.ToString();
      if(c=="#32770" && (t.Contains("System Error") || t.Contains("Application Error") || t.Contains("version.dll") || t.Contains("Fatal Error") || t.Contains("ACE Center") || t.Contains("Warning"))){
        EnumChildWindows(h,(ch,cl)=>{ var x=new StringBuilder(256); GetWindowText(ch,x,256); var y=new StringBuilder(128); GetClassName(ch,y,128); if(y.ToString()=="Button" && (x.ToString()=="OK"||x.ToString()=="确定")){ PostMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero); res += t+" [clicked] ; "; } return true; }, IntPtr.Zero);
      }
      return true;
    }, IntPtr.Zero);
    return res;
  }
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
"clicked: " + [WNow]::ClickError()
Start-Sleep -Milliseconds 800
foreach($s in [WNow]::Tops()){ $p=$s -split '\|',5; $h=[int64]$p[0]; $wpid=[int]$p[1]; $proc=(Get-Process -Id $wpid -ErrorAction SilentlyContinue).ProcessName
  "TOP hwnd=$h pid=$wpid proc=$proc title=[$($p[2])] class=[$($p[3])] rect=$($p[4])"
  if($p[2] -or $proc -eq 'csrss' -or $proc -eq '点这个 别乱点'){ foreach($k in [WNow]::Kids([IntPtr]$h)){ $q=$k -split '\|',4; "   CHILD hwnd=$($q[0]) class=[$($q[1])] text=[$($q[2])] rect=$($q[3])" } }
}
"--- procs ---"
Get-Process -Name GameApp,ACE-Helper,ACE-Setup64,ACE-Service64,SGuard64,SGuardSvc64 -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) responding=$($_.Responding) title=[$($_.MainWindowTitle)] start=$($_.StartTime.ToString('HH:mm:ss'))" }
