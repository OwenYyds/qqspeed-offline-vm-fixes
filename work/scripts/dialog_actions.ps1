$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WinChild {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr hWndParent, EnumProc lpEnumFunc, IntPtr lParam);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder sb, int max);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, StringBuilder sb, int max);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT r);
  [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  public static List<string> Children(IntPtr parent) {
    var res = new List<string>();
    EnumChildWindows(parent, (h,l) => {
      var sb = new StringBuilder(1024); GetWindowText(h, sb, 1024);
      var cb = new StringBuilder(256); GetClassName(h, cb, 256);
      RECT r; GetWindowRect(h, out r);
      res.Add(h.ToInt64()+"|"+GetDlgCtrlID(h)+"|"+cb.ToString()+"|"+sb.ToString()+"|"+r.L+","+r.T+","+r.R+","+r.B);
      return true;
    }, IntPtr.Zero);
    return res;
  }
}
"@
"=== Fatal Error dialog children (hwnd=328438) ==="
foreach ($s in [WinChild]::Children([IntPtr]328438)) { $p = $s -split '\|',5; "hwnd=$($p[0]) id=$($p[1]) class=[$($p[2])] text=[$($p[3])] rect=$($p[4])" }
"=== Login dialog children (hwnd=1376738) ==="
foreach ($s in [WinChild]::Children([IntPtr]1376738)) { $p = $s -split '\|',5; "hwnd=$($p[0]) id=$($p[1]) class=[$($p[2])] text=[$($p[3])] rect=$($p[4])" }
"=== UIA: Windows Security dialog ==="
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$root = [System.Windows.Automation.AutomationElement]::RootElement
$condWin = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, "Windows Security")
$win = $root.FindFirst([System.Windows.Automation.TreeScope]::Children, $condWin)
if ($win) {
  "found Windows Security window: class=" + $win.Current.ClassName + " pid=" + $win.Current.ProcessId
  $condBtn = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty, [System.Windows.Automation.ControlType]::Button)
  $btns = $win.FindAll([System.Windows.Automation.TreeScope]::Descendants, $condBtn)
  "buttons: " + (($btns | ForEach-Object { $_.Current.Name }) -join ' | ')
  $allow = $null
  foreach ($b in $btns) { if ($b.Current.Name -match '^(Allow|允许)$') { $allow = $b } }
  if ($allow) {
    $pat = $allow.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)
    $pat.Invoke()
    "invoked Allow button"
  } else { "Allow button not found" }
} else { "Windows Security window not found via UIA" }
Start-Sleep -Seconds 2
"=== after: top-level visible titles ==="
$wins = $root.FindAll([System.Windows.Automation.TreeScope]::Children, [System.Windows.Automation.Condition]::TrueCondition)
foreach ($w in $wins) { if ($w.Current.Name) { "name=[$($w.Current.Name)] class=$($w.Current.ClassName) pid=$($w.Current.ProcessId)" } }
