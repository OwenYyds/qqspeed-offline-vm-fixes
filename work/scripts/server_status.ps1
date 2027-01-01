Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class SW {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public struct RECT{public int L,T,R,B;}
}
"@
$ports=Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object {$_.LocalPort -in 27015,27016}
$ports | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table -AutoSize | Out-String -Width 200 | Write-Output
foreach($p in ($ports.OwningProcess | Sort-Object -Unique)){
 $pr=Get-Process -Id $p -ErrorAction SilentlyContinue
 "OWNER pid=$p name=$($pr.ProcessName) path=$($pr.Path) session=$($pr.SessionId) hwnd=$($pr.MainWindowHandle) title=[$($pr.MainWindowTitle)]"
}
[SW]::EnumWindows({param($h,$l)
 $c=New-Object Text.StringBuilder 128; [SW]::GetClassName($h,$c,128)|Out-Null
 if($c.ToString() -eq 'ConsoleWindowClass'){
  $t=New-Object Text.StringBuilder 512; [SW]::GetWindowText($h,$t,512)|Out-Null; [uint32]$wp=0; [SW]::GetWindowThreadProcessId($h,[ref]$wp)|Out-Null; $r=New-Object SW+RECT; [SW]::GetWindowRect($h,[ref]$r)|Out-Null
  $pn=(Get-Process -Id $wp -ErrorAction SilentlyContinue).ProcessName
  [Console]::WriteLine("CONSOLE hwnd=$($h.ToInt64()) visible=$([SW]::IsWindowVisible($h)) rect=$($r.L),$($r.T),$($r.R),$($r.B) ownerPid=$wp owner=$pn title=[$($t.ToString())]")
 }
 return $true
},[IntPtr]::Zero)|Out-Null
