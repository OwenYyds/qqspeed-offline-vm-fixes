$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class W32E3 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk,byte sc,uint f,UIntPtr e);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  public static bool Activate(IntPtr h){ SetForegroundWindow(h); System.Threading.Thread.Sleep(200);
    if(GetForegroundWindow()!=h){ keybd_event(0x12,0,0,UIntPtr.Zero); keybd_event(0x12,0,2,UIntPtr.Zero); System.Threading.Thread.Sleep(100); SetForegroundWindow(h); System.Threading.Thread.Sleep(200); }
    return GetForegroundWindow()==h; }
  public static void RealClick(int sx,int sy){ SetCursorPos(sx,sy); System.Threading.Thread.Sleep(80); mouse_event(2,0,0,0,UIntPtr.Zero); System.Threading.Thread.Sleep(70); mouse_event(4,0,0,0,UIntPtr.Zero); }
  public static IntPtr g_found=IntPtr.Zero; public static uint g_pid=0;
  public static bool CB(IntPtr h, IntPtr l){ uint p; GetWindowThreadProcessId(h,out p);
    if(p==g_pid && IsWindowVisible(h)){ var sb=new StringBuilder(512); GetWindowText(h,sb,512); if(sb.ToString().Contains("飞车")){ g_found=h; return false; } } return true; }
  public static IntPtr Find(uint pid){ g_pid=pid; g_found=IntPtr.Zero; EnumWindows(new EnumProc(CB), IntPtr.Zero); return g_found; }
}
"@
function Shot([string]$name){
  $bmp=New-Object System.Drawing.Bitmap 3840,1920
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
  $g.Dispose()
  $bmp.Save("C:\Windows\Temp\ui_$name.png",[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  Copy-Item -LiteralPath "C:\Windows\Temp\ui_$name.png" -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\$name.png" -Force
  "shot $name"
}
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $gp) { "NO GAMEAPP"; exit }
$h = [W32E3]::Find([uint32]$gp.Id)
"activate=" + [W32E3]::Activate($h)
Start-Sleep -Milliseconds 300
[W32E3]::RealClick(545,404); 'click 545,404 confirm-leave'
Start-Sleep -Seconds 2; Shot "v163_esc5"
Start-Sleep -Seconds 3; Shot "v163_esc6"
Start-Sleep -Seconds 5; Shot "v163_esc7"
$gp.Refresh(); "alive=$(-not $gp.HasExited)"
'--- archhook GOTO/GAMEUI tail ---'
Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'GOTO-SCREEN|GAMEUI-SWITCH|GAMEUI-ARM' | Select-Object -Last 16 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(220,$_.Line.Length)) }
'--- game_plain tail markers ---'
$enc936=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$len=[int][Math]::Min(120000,$fs.Length); $fs.Seek(-$len,'End')|Out-Null; $b=New-Object byte[] $len; $fs.Read($b,0,$len)|Out-Null; $fs.Close()
$t=$enc936.GetString($b)
$lines = $t -split "`r`n"
$lines | Select-String -Pattern 'BtnClick_QuickLeaveGame|RequestGameServer MsgID:424|CNotifyGameOverPara|ProcGameOver|OnGameOver|GotoUIScreen|CResponseEnterRoomPara|RequestGameServer MsgID:24465|OnNotifyGameOver|LuaError|widget not found|OnResponseEnterRoom' | Select-Object -Last 30 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(210,$_.Line.Length)) }
foreach ($f in @('archhook.log','game_plain.log','s2c_dump.bin','c2s_dump.bin')) {
  $src = "C:\Windows\Temp\$f"
  if (Test-Path $src) { try { Copy-Item -LiteralPath $src -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v163esc_$f" -Force; "copied $f" } catch { "copy fail $f : " + $_.Exception.Message } }
}
