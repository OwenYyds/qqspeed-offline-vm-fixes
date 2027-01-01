Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class U32c {
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, string l);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  public static void SetText(IntPtr h, string s){ SendMessage(h, 0x000C, IntPtr.Zero, s); }
}
"@
[U32c]::SetText([IntPtr]3343176,'1')
Start-Sleep -Milliseconds 200
[U32c]::ShowWindow([IntPtr]1508424,5) | Out-Null
[U32c]::SetForegroundWindow([IntPtr]1508424) | Out-Null
Start-Sleep -Milliseconds 300
"click at " + (Get-Date -Format 'HH:mm:ss.fff')
[U32c]::PostMessage([IntPtr]4129674,0x00F5,[IntPtr]::Zero,[IntPtr]::Zero) | Out-Null
for($i=0;$i -lt 7;$i++){
  Start-Sleep -Seconds 8
  "--- after $((($i+1)*8))s ---"
  Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeedMonitor|点这个|点我启动' } | ForEach-Object { "{0} parent={1} name={2} ws={3}MB start={4}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSetSize/1MB),$_.CreationDate.ToString('HH:mm:ss') }
}
"--- tcp 27015 ---"
Get-NetTCPConnection -LocalPort 27015 -ErrorAction SilentlyContinue | ForEach-Object { "local=$($_.LocalAddress):$($_.LocalPort) remote=$($_.RemoteAddress):$($_.RemotePort) state=$($_.State) pid=$($_.OwningProcess)" }
"--- srvlog tail ---"
$f = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' | Sort-Object LastWriteTime | Select-Object -Last 1
"log=$($f.Name)"
$fs=[IO.File]::Open($f.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $lines=($sr.ReadToEnd() -split "`r?`n"); $sr.Close(); $fs.Close()
$lines | Select-Object -Last 30 | ForEach-Object { Write-Output $_ }
"--- plain log tail (5204-like new pid) ---"
$p='C:\Windows\Temp\game_plain.log'
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$pl=$t -split "`r?`n"
"plain lines=$($pl.Count) mtime=$((Get-Item $p).LastWriteTime.ToString('HH:mm:ss'))"
$pl | Where-Object { $_ -notmatch 'Waitting for loader' } | Select-Object -Last 25 | ForEach-Object { $_.Substring(0,[Math]::Min(200,$_.Length)) }
