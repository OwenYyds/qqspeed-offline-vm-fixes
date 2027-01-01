$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public class WAct {
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr SetFocus(IntPtr h);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);
 [DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr h, uint msg, IntPtr wp, IntPtr lp, uint flags, uint timeout, out IntPtr res);
 [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool alt);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
 public static IntPtr Find(uint pid){
  IntPtr found=IntPtr.Zero;
  EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); if(p==pid){ var c=new StringBuilder(64); GetClassName(h,c,64); if(c.ToString()=="GAMEAPP"){ found=h; return false; } } return true; }, IntPtr.Zero);
  return found;
 }
}
"@
$p=Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $p){ "NO GameApp"; exit }
$h=[WAct]::Find([uint32]$p.Id)
"pid=$($p.Id) hwnd=0x$($h.ToInt64().ToString('X')) vis=$([WAct]::IsWindowVisible($h)) iconic=$([WAct]::IsIconic($h)) fg=0x$([WAct]::GetForegroundWindow().ToInt64().ToString('X'))"
$r=[IntPtr]::Zero
# bring to top + show
"ShowWindow=" + [WAct]::ShowWindow($h,5)
"SetWindowPos=" + [WAct]::SetWindowPos($h,[IntPtr](-1),0,0,0,0,0x0013)  # NOMOVE|NOSIZE|NOACTIVATE? 0x13 = NOSIZE|NOMOVE|NOACTIVATE; use 0x43 for activate
"SetWindowPosAct=" + [WAct]::SetWindowPos($h,[IntPtr](-1),0,0,0,0,0x0043)
"BringWindowToTop=" + [WAct]::BringWindowToTop($h)
"SetForegroundWindow=" + [WAct]::SetForegroundWindow($h)
[WAct]::SwitchToThisWindow($h,$true)
"fg_after=0x$([WAct]::GetForegroundWindow().ToInt64().ToString('X'))"
# send activation messages
foreach($pair in @(@(0x001C,1),@(0x0006,1),@(0x0086,1),@(0x0007,0),@(0x0021,0),@(0x000F,0))){
  $msg=[uint32]$pair[0]; $wp=[IntPtr]$pair[1]
  $ok=[WAct]::SendMessageTimeout($h,$msg,$wp,[IntPtr]::Zero,2,2000,[ref]$r)
  "Send msg=0x$($msg.ToString('X4')) wp=$wp ok=$ok ret=$r"
}
# also post WM_ACTIVATEAPP via PostMessage
"Post WM_ACTIVATEAPP=" + [WAct]::PostMessage($h,0x001C,[IntPtr]1,[IntPtr]::Zero)
Start-Sleep -Seconds 3
"fg_after2=0x$([WAct]::GetForegroundWindow().ToInt64().ToString('X'))"
"--- d3dcap.log tail ---"
Get-Content 'C:\Windows\Temp\d3dcap.log' -ErrorAction SilentlyContinue | Select-Object -Last 12
"--- archhook activation/dispatch tail ---"
Get-Content 'C:\Windows\Temp\archhook.log' -ErrorAction SilentlyContinue | Where-Object {$_ -match 'DISPATCHA.*msg=(0006|001C|0086|0007|0021|000F)'} | Select-Object -Last 20
"--- archhook last 12 ---"
Get-Content 'C:\Windows\Temp\archhook.log' -ErrorAction SilentlyContinue | Select-Object -Last 12
