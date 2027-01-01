$ErrorActionPreference='SilentlyContinue'
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"started launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 20
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB title=[$($_.MainWindowTitle)]" }
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class CWin5 {
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int c);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int c);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT r);
 public struct RECT{public int L,T,R,B;} public struct POINT{public int X,Y;}
}
"@
$list=New-Object System.Collections.ArrayList
$cb=[CWin5+EnumProc]{ param($h,$l)
  if([CWin5]::IsWindowVisible($h)){
    $sb=New-Object System.Text.StringBuilder 256; [CWin5]::GetWindowText($h,$sb,256)|Out-Null
    $cn=New-Object System.Text.StringBuilder 256; [CWin5]::GetClassName($h,$cn,256)|Out-Null
    if($sb.Length -gt 0){ $r=New-Object CWin5+RECT; [CWin5]::GetWindowRect($h,[ref]$r)|Out-Null
      $c=New-Object CWin5+RECT; [CWin5]::GetClientRect($h,[ref]$c)|Out-Null
      $pt=New-Object CWin5+POINT; [CWin5]::ClientToScreen($h,[ref]$pt)|Out-Null
      [void]$list.Add("$h class=$cn rect=$($r.L),$($r.T),$($r.R),$($r.B) client=$($c.R)x$($c.B) clientorigin=$($pt.X),$($pt.Y) title=[$sb]") } }
  return $true }
[CWin5]::EnumWindows($cb,[IntPtr]::Zero)|Out-Null
$list | ForEach-Object { $_ }
'--- end prep ---'
