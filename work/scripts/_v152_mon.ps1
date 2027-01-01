Start-Sleep -Seconds 8
$ah='C:\Windows\Temp\archhook.log'
$gl='C:\Windows\Temp\game_plain.log'
foreach ($pat in @('PHYS151','PHYSLOOKUP','PHYSGET','KARTPHYS','LUA BRIDGE','KPSTATE','KPLOAD','KPREFRESH','MID551','DBPATCH')) {
  $m = Select-String -Path $ah -Pattern $pat -SimpleMatch -ErrorAction SilentlyContinue
  "archhook $pat count=$(@($m).Count)"
}
'--- last PHYS151 ---'
Select-String -Path $ah -Pattern 'PHYS151' -SimpleMatch -ErrorAction SilentlyContinue | Select-Object -Last 16 | ForEach-Object { $s=$_.Line; $s.Substring(0,[Math]::Min(260,$s.Length)) }
'--- last KP/MID/LUA BRIDGE ---'
Select-String -Path $ah -Pattern 'KPLOAD|KPSTATE|KPREFRESH|MID551|LUA BRIDGE|KpRefresh|KpLoad' -ErrorAction SilentlyContinue | Select-Object -Last 20 | ForEach-Object { $s=$_.Line; $s.Substring(0,[Math]::Min(260,$s.Length)) }
'--- game markers ---'
$g2 = @(Get-Content -LiteralPath $gl -Encoding Default -ErrorAction SilentlyContinue)
$g3 = @($g2 | Select-String -Pattern '初始化物理车|初始化赛车|EnterPhyScene|CNotifyRaceBeginPara|GotoUIScreen|CountDownTask' | Select-Object -Last 12)
$g3 | ForEach-Object { $s=$_.Line; $s.Substring(0,[Math]::Min(220,$s.Length)) }
'--- shot ---'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CS2 { [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int n); }
"@
$c=[CS2]::GetConsoleWindow(); if($c -ne [IntPtr]::Zero){ [CS2]::ShowWindow($c,0) | Out-Null }
Start-Sleep -Milliseconds 300
$bmp=New-Object System.Drawing.Bitmap 3840,1920
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
$g.Dispose()
$bmp.Save('C:\Windows\Temp\ui_v152g.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\ui_v152g.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v152g.png' -Force
'shot v152g'
Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { "gameapp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB responding=$($_.Responding)" }
