Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class U32b {
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, string l);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  public static void SetText(IntPtr h, string s){ SendMessage(h, 0x000C, IntPtr.Zero, s); }
}
"@
$top=[IntPtr]2753340; $pw=[IntPtr]4719584; $btn=[IntPtr]2032500
[U32b]::SetText($pw,'1')
Start-Sleep -Milliseconds 200
"pw set, clicking 登录 at " + (Get-Date -Format 'HH:mm:ss.fff')
[U32b]::ShowWindow($top,5) | Out-Null
[U32b]::SetForegroundWindow($top) | Out-Null
Start-Sleep -Milliseconds 300
[U32b]::PostMessage($btn,0x00F5,[IntPtr]::Zero,[IntPtr]::Zero) | Out-Null
for($i=0;$i -lt 4;$i++){
  Start-Sleep -Seconds 4
  "--- after $((($i+1)*4))s ---"
  Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|点我启动服务器|点这个 别乱点|QQSpeedMonitor|QQSpeedCef|QQSpeedChat|QQSpeed_loader' } | ForEach-Object { "{0} parent={1} name={2} wsMB={3} start={4}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSet64/1MB),$_.CreationDate }
}
"--- tcp 27015 ---"
Get-NetTCPConnection -LocalPort 27015 -ErrorAction SilentlyContinue | ForEach-Object { "local=$($_.LocalAddress):$($_.LocalPort) remote=$($_.RemoteAddress):$($_.RemotePort) state=$($_.State) pid=$($_.OwningProcess)" }
"--- srvlog tail ---"
$f = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' | Sort-Object LastWriteTime | Select-Object -Last 1
$fs=[IO.File]::Open($f.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $lines=($sr.ReadToEnd() -split "`r?`n"); $sr.Close(); $fs.Close()
$lines | Select-Object -Last 20 | ForEach-Object { Write-Output $_ }
