Add-Type @"
using System; using System.Runtime.InteropServices;
public class Wchk { [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
}
"@
$p = Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($p) {
  $h = $p.MainWindowHandle
  $r = New-Object Wchk+RECT; [Wchk]::GetWindowRect($h,[ref]$r) | Out-Null
  $c = New-Object Wchk+RECT; [Wchk]::GetClientRect($h,[ref]$c) | Out-Null
  "pid=$($p.Id) hwnd=$h vis=$([Wchk]::IsWindowVisible($h)) iconic=$([Wchk]::IsIconic($h)) rect=($($r.L),$($r.T),$($r.R),$($r.B)) client=($($c.R)x$($c.B)) fg=$([Wchk]::GetForegroundWindow())"
  $p.Threads | Select-Object -First 30 | ForEach-Object { "tid=$($_.Id) state=$($_.ThreadState) wait=$($_.WaitReason) cpu=$($_.TotalProcessorTime)" }
} else { "no GameApp" }
"screen: " + [System.Windows.Forms.Screen]::PrimaryScreen.Bounds 2>$null
