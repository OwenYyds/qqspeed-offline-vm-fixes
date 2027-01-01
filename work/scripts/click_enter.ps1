$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class DlgAct {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr SetFocus(IntPtr h);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool attach);
  public static string Text(IntPtr h){ var sb=new StringBuilder(512); GetWindowText(h,sb,512); return sb.ToString(); }
  public static string Cls(IntPtr h){ var sb=new StringBuilder(256); GetClassName(h,sb,256); return sb.ToString(); }
  public static IntPtr FindDlg(out IntPtr btn) {
    IntPtr found=IntPtr.Zero; IntPtr b=IntPtr.Zero;
    EnumWindows((h,l)=>{ if (IsWindowVisible(h) && Text(h)=="version.dll") { found=h; return false; } return true; }, IntPtr.Zero);
    if (found!=IntPtr.Zero) EnumChildWindows(found,(k,l)=>{ if (Cls(k)=="Button" && Text(k)=="OK") { b=k; return false; } return true; }, IntPtr.Zero);
    btn=b; return found;
  }
  public static bool Visible(string title) {
    bool v=false;
    EnumWindows((h,l)=>{ if (IsWindowVisible(h) && Text(h)==title) { v=true; return false; } return true; }, IntPtr.Zero);
    return v;
  }
  public static void TryAll(IntPtr h, IntPtr btn) {
    uint pid; uint tid=GetWindowThreadProcessId(h, out pid);
    Console.WriteLine("dialog hwnd="+h+" pid="+pid+" btn="+btn+" btnText=["+Text(btn)+"]");
    bool r=PostMessage(btn, 0x00F5, IntPtr.Zero, IntPtr.Zero);
    Console.WriteLine("PostMessage BM_CLICK -> "+r+" err="+Marshal.GetLastWin32Error());
    ShowWindow(h, 9); BringWindowToTop(h);
    uint cur=GetCurrentThreadId();
    bool at=AttachThreadInput(cur, tid, true);
    Console.WriteLine("AttachThreadInput="+at);
    bool sf=SetForegroundWindow(h);
    Console.WriteLine("SetForegroundWindow="+sf+" err="+Marshal.GetLastWin32Error()+" fg="+GetForegroundWindow());
    SetFocus(btn);
    AttachThreadInput(cur, tid, false);
    System.Threading.Thread.Sleep(200);
    keybd_event(0x0D, 0x1C, 0, UIntPtr.Zero);
    System.Threading.Thread.Sleep(80);
    keybd_event(0x0D, 0x1C, 2, UIntPtr.Zero);
    Console.WriteLine("sent Enter; fg now="+GetForegroundWindow());
  }
}
"@
$btn=[IntPtr]::Zero
$h=[DlgAct]::FindDlg([ref]$btn)
"dialog=$h btn=$btn"
if ($h -ne [IntPtr]::Zero) { [DlgAct]::TryAll($h,$btn) }
Start-Sleep -Seconds 2
"visible after 2s: " + [DlgAct]::Visible('version.dll')
if ([DlgAct]::Visible('version.dll')) {
  # try UIA invoke
  Add-Type -AssemblyName UIAutomationClient; Add-Type -AssemblyName UIAutomationTypes
  $root=[System.Windows.Automation.AutomationElement]::FromHandle($h)
  if ($root) {
    $cond=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Button)
    $b=$root.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$cond)
    if ($b) {
      $ip=$b.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)
      try { $ip.Invoke(); 'UIA Invoke called' } catch { 'UIA Invoke error: ' + $_.Exception.Message }
    } else { 'UIA button not found' }
  } else { 'UIA root null' }
  Start-Sleep -Seconds 2
  "visible after UIA: " + [DlgAct]::Visible('version.dll')
}
$g=Get-Process -Name 'GameApp' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { "GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count)" } else { 'GameApp NOT running' }
