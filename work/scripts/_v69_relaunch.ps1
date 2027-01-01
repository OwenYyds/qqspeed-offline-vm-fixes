$ErrorActionPreference='Continue'
'=== v70 relaunch + windows list ==='
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"started launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 22
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB title=[$($_.MainWindowTitle)]" }
Get-Process -Name CMACC* -ErrorAction SilentlyContinue | ForEach-Object { "acc pid=$($_.Id)" }
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class CWin6 {
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int c);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int c);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 public struct RECT{public int L,T,R,B;}
}
"@
$list=New-Object System.Collections.ArrayList
$cb=[CWin6+EnumProc]{ param($h,$l)
  if([CWin6]::IsWindowVisible($h)){
    $sb=New-Object System.Text.StringBuilder 256; [CWin6]::GetWindowText($h,$sb,256)|Out-Null
    $cn=New-Object System.Text.StringBuilder 256; [CWin6]::GetClassName($h,$cn,256)|Out-Null
    if($sb.Length -gt 0 -and $cn -notmatch 'ConsoleWindowClass'){ $r=New-Object CWin6+RECT; [CWin6]::GetWindowRect($h,[ref]$r)|Out-Null
      [void]$list.Add("$h class=$cn rect=$($r.L),$($r.T),$($r.R),$($r.B) title=[$sb]") } }
  return $true }
[CWin6]::EnumWindows($cb,[IntPtr]::Zero)|Out-Null
$list | ForEach-Object { $_ }
'--- procs again ---'
Get-Process -Name GameApp,QQSpeedMonitor,QQDownloadAssistant,CMACC* -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle) title=[$($_.MainWindowTitle)]" }
Get-CimInstance Win32_Process -Filter "Name LIKE 'CMACC%' OR Name LIKE 'GameApp%'" | ForEach-Object { "wmi=$($_.Name) pid=$($_.ProcessId) ppid=$($_.ParentProcessId)" }
'--- end v70 ---'
