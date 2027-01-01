$ErrorActionPreference='Continue'
'=== v74 launch + click ==='
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"started launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 20
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class CWin8 {
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int c);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int c);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
 [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
 public struct RECT{public int L,T,R,B;}
}
"@
$dlg=New-Object System.Collections.ArrayList
$cb=[CWin8+EnumProc]{ param($h,$l)
  if([CWin8]::IsWindowVisible($h)){
    $sb=New-Object System.Text.StringBuilder 256; [CWin8]::GetWindowText($h,$sb,256)|Out-Null
    $cn=New-Object System.Text.StringBuilder 256; [CWin8]::GetClassName($h,$cn,256)|Out-Null
    if($cn -eq '#32770' -and $sb.ToString() -like '*登录器*'){ [void]$dlg.Add($h) }
  }
  return $true }
[CWin8]::EnumWindows($cb,[IntPtr]::Zero)|Out-Null
"login dlg count=$($dlg.Count)"
$target=$null
foreach($h in $dlg){
  $r=New-Object CWin8+RECT; [CWin8]::GetWindowRect($h,[ref]$r)|Out-Null
  "dlg=$h rect=$($r.L),$($r.T),$($r.R),$($r.B)"
  $kids=New-Object System.Collections.ArrayList
  $cb2=[CWin8+EnumProc]{ param($ch,$l)
    $sb=New-Object System.Text.StringBuilder 256; [CWin8]::GetWindowText($ch,$sb,256)|Out-Null
    $cn=New-Object System.Text.StringBuilder 256; [CWin8]::GetClassName($ch,$cn,256)|Out-Null
    $cr=New-Object CWin8+RECT; [CWin8]::GetWindowRect($ch,[ref]$cr)|Out-Null
    $en=[CWin8]::IsWindowEnabled($ch); $vis=[CWin8]::IsWindowVisible($ch)
    [void]$kids.Add("child=$ch cls=$cn rect=$($cr.L),$($cr.T),$($cr.R),$($cr.B) vis=$vis en=$en text=[$sb]")
    return $true }
  [CWin8]::EnumChildWindows($h,$cb2,[IntPtr]::Zero)|Out-Null
  $kids | ForEach-Object { $_ }
  if($null -eq $target){ $target=$h }
}
if($target){
  [CWin8]::SetForegroundWindow($target)|Out-Null
  Start-Sleep -Milliseconds 300
  # Post BM_CLICK to each enabled button in first dialog
  $kids2=New-Object System.Collections.ArrayList
  $cb3=[CWin8+EnumProc]{ param($ch,$l)
    $cn=New-Object System.Text.StringBuilder 256; [CWin8]::GetClassName($ch,$cn,256)|Out-Null
    $sb=New-Object System.Text.StringBuilder 256; [CWin8]::GetWindowText($ch,$sb,256)|Out-Null
    if($cn -eq 'Button' -and [CWin8]::IsWindowEnabled($ch)){ [void]$kids2.Add("$ch|$sb") }
    return $true }
  [CWin8]::EnumChildWindows($target,$cb3,[IntPtr]::Zero)|Out-Null
  foreach($k in $kids2){
    $parts=$k -split '\|',2; $bh=[IntPtr]$parts[0]
    $rt=[CWin8]::SendMessage($bh,0xF0,[IntPtr]::Zero,[IntPtr]::Zero)  # BM_GETCHECK? no; use BM_CLICK
    $rt=[CWin8]::SendMessage($bh,0xF5,[IntPtr]::Zero,[IntPtr]::Zero)  # BM_CLICK
    "BM_CLICK -> button $($parts[1]) ret=$rt"
    Start-Sleep -Milliseconds 600
  }
}
"clicked at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 18
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB title=[$($_.MainWindowTitle)]" }
'--- end v74 launch ---'
