Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WShow {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr SetActiveWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr SetFocus(IntPtr h);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  public static string CloseDialogs() {
    string res="";
    EnumWindows((h,l)=>{
      if(!IsWindowVisible(h)) return true;
      var sb=new StringBuilder(512); GetWindowText(h,sb,512); string t=sb.ToString();
      var cb=new StringBuilder(128); GetClassName(h,cb,128); string c=cb.ToString();
      if(c=="#32770" && (t.Contains("ACE Center") || t.Contains("System Error") || t.Contains("version.dll") || t.Contains("Warning") || t.Contains("Fatal Error"))){
        BringWindowToTop(h); ShowWindow(h,9); SetForegroundWindow(h); SetActiveWindow(h);
        keybd_event(0x0D,0,0,UIntPtr.Zero); keybd_event(0x0D,0,2,UIntPtr.Zero);
        res += "enter:"+t+" ; ";
      }
      return true;
    }, IntPtr.Zero);
    return res;
  }
  public static string ShowGame(uint pid) {
    string res="";
    EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); if(p!=pid) return true;
      var cb=new StringBuilder(128); GetClassName(h,cb,128);
      if(cb.ToString()=="GAMEAPP"){
        ShowWindow(h,5); ShowWindow(h,9); BringWindowToTop(h); SetForegroundWindow(h);
        res += "show:"+h.ToInt64()+" visible="+IsWindowVisible(h)+" ; ";
      }
      return true; }, IntPtr.Zero);
    return res;
  }
}
"@
"close: " + [WShow]::CloseDialogs()
Start-Sleep -Milliseconds 500
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){ "show: " + [WShow]::ShowGame([uint32]$g.Id); Start-Sleep -Milliseconds 1200; "GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) responding=$($g.Responding) title=[$($g.MainWindowTitle)]" } else { "no GameApp" }
