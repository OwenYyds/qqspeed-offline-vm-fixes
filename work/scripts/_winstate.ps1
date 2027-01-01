Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public class WS {
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 public struct RECT { public int L,T,R,B; }
}
"@
$p = Get-Process GameApp -ErrorAction SilentlyContinue
foreach($x in $p){
  $h = $x.MainWindowHandle
  $sb = New-Object System.Text.StringBuilder 512
  [void][WS]::GetWindowText($h,$sb,512)
  $r = New-Object WS+RECT; [void][WS]::GetWindowRect($h,[ref]$r)
  $c = New-Object WS+RECT; [void][WS]::GetClientRect($h,[ref]$c)
  "pid=$($x.Id) h=$h vis=$([WS]::IsWindowVisible($h)) iconic=$([WS]::IsIconic($h)) rect=$($r.L),$($r.T),$($r.R),$($r.B) client=$($c.R)x$($c.B) title=$($sb.ToString())"
}
$fg=[WS]::GetForegroundWindow(); "fg=$fg"
