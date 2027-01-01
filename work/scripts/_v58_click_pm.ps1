$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class WinPM {
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int n);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h,IntPtr after,int x,int y,int cx,int cy,uint flags);
}
"@
[WinPM]::ShowWindow([WinPM]::GetConsoleWindow(),0) | Out-Null
$l = Get-Process -Name '点这个 别乱点' -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(-not $l){ 'launcher gone'; exit }
$h=$l.MainWindowHandle
$r=New-Object WinPM+RECT; [WinPM]::GetWindowRect($h,[ref]$r) | Out-Null
"launcher pid=$($l.Id) hwnd=$($h.ToInt64()) rect=$($r.L),$($r.T),$($r.R),$($r.B)"
[WinPM]::ShowWindow($h,9) | Out-Null
[WinPM]::SetWindowPos($h,[IntPtr](-1),0,0,0,0,0x0003) | Out-Null
Start-Sleep -Milliseconds 300
$fg=[WinPM]::SetForegroundWindow($h)
Start-Sleep -Milliseconds 600
$fgw=[WinPM]::GetForegroundWindow()
"fg=$fg fgw=$($fgw.ToInt64()) match=$($fgw -eq $h)"
$tx=$r.L+75; $ty=$r.T+48
[WinPM]::SetCursorPos($tx,$ty) | Out-Null
Start-Sleep -Milliseconds 200
[WinPM]::mouse_event(2,0,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 90
[WinPM]::mouse_event(4,0,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 1500
[WinPM]::SetWindowPos($h,[IntPtr](-2),0,0,0,0,0x0003) | Out-Null
Start-Sleep -Seconds 10
'--- procs ---'
Get-Process -Name '点这个 别乱点','GameApp','QQSpeedMonitor' -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.Name) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle.ToInt64()) title=[$($_.MainWindowTitle)]" }
'--- plain key ---'
$gp='C:\Windows\Temp\game_plain.log'
$lines=Get-Content -LiteralPath $gp -Encoding UTF8
'lines=' + $lines.Count
$lines | Where-Object { $_ -match 'ProcessLogin|Login Start|GotoUIScreen|FillChannel|LoadRoomData|Waitting for loader|ReadUserInfoFromLoader|loginResult|没有服务器|更新背包' } | Select-Object -Last 25 | ForEach-Object { $_.Substring(0,[Math]::Min(180,$_.Length)) }
