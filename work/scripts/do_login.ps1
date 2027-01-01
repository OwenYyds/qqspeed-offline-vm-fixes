$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class U32 {
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, StringBuilder lParam);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  public static string GetText(IntPtr h) { var sb = new StringBuilder(1024); SendMessage(h, 0x000D, (IntPtr)1024, sb); return sb.ToString(); }
}
"@
"--- dismiss Fatal Error (OK button 328360) ---"
[U32]::PostMessage([IntPtr]328360, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
Start-Sleep -Seconds 1
"--- read login fields ---"
"account edit(197312): [" + [U32]::GetText([IntPtr]197312) + "]"
"password edit(918414): [" + [U32]::GetText([IntPtr]918414) + "]"
"--- bring 登录器 to front and click 登录 ---"
[U32]::ShowWindow([IntPtr]1376738, 5) | Out-Null
[U32]::SetForegroundWindow([IntPtr]1376738) | Out-Null
Start-Sleep -Milliseconds 500
"fg=" + [U32]::GetForegroundWindow().ToInt64()
[U32]::PostMessage([IntPtr]328488, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
"clicked login button (BM_CLICK posted) at " + (Get-Date -Format 'HH:mm:ss')
Start-Sleep -Seconds 6
"--- processes after 6s ---"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|点我启动服务器|点这个 别乱点|QQSpeedMonitor|QQSpeedCef|QQSpeedChat' } | ForEach-Object { "{0} parent={1} name={2} wsMB={3}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSetSize/1MB) }
Start-Sleep -Seconds 6
"--- processes after 12s ---"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|点我启动服务器|点这个 别乱点|QQSpeedMonitor|QQSpeedCef|QQSpeedChat' } | ForEach-Object { "{0} parent={1} name={2} wsMB={3}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSetSize/1MB) }
"--- visible window titles ---"
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { "pid=$($_.Id) proc=$($_.ProcessName) title=[$($_.MainWindowTitle)]" }
