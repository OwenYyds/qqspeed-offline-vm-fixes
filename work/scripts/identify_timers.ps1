$ErrorActionPreference='Continue'
$p=Get-Process GameApp -ErrorAction SilentlyContinue
if($p){
  "pid=$($p.Id)"
  $addr=0x7FFC018A1D50
  $p.Modules | Where-Object { $addr -ge $_.BaseAddress.ToInt64() -and $addr -lt ($_.BaseAddress.ToInt64()+$_.ModuleMemorySize) } | ForEach-Object { "timerproc in $($_.ModuleName) base=0x$($_.BaseAddress.ToInt64().ToString('X')) off=0x$($addr-$_.BaseAddress.ToInt64()).ToString('X')" }
  "--- windows of GameApp ---"
  Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public class WEnum2 {
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetWindowLongPtr(IntPtr h, int idx);
 public static string Dump(uint want) {
  var sb=new StringBuilder();
  EnumWindows((h,l)=>{ uint pid; GetWindowThreadProcessId(h,out pid); if(pid==want){ var c=new StringBuilder(128); var t=new StringBuilder(256); GetClassName(h,c,128); GetWindowText(h,t,256); sb.AppendLine("hwnd=0x"+h.ToInt64().ToString("X")+" vis="+IsWindowVisible(h)+" class=["+c+"] title=["+t+"] style=0x"+GetWindowLongPtr(h,-16).ToInt64().ToString("X")); } return true; }, IntPtr.Zero);
  return sb.ToString();
 }
}
"@
  [WEnum2]::Dump([uint32]$p.Id)
}
"--- SetTimer proc addresses in archhook.log ---"
$lines=Get-Content 'C:\Windows\Temp\archhook.log' -ErrorAction SilentlyContinue
$lines | Where-Object {$_ -match 'CALL SetTimer hwnd=0000000000000000'} | ForEach-Object { if($_ -match 'proc=([0-9A-F]+)'){ $Matches[1] } } | Group-Object | Sort-Object Count -Descending | Select-Object -First 10 | ForEach-Object { "proc=$($_.Name) count=$($_.Count)" }
"SetTimer total=$((@($lines | Where-Object {$_ -match 'CALL SetTimer'})).Count) KillTimer total=$((@($lines | Where-Object {$_ -match 'CALL KillTimer'})).Count)"
"--- last 25 non-SetTimer archhook lines ---"
$lines | Where-Object {$_ -notmatch 'CALL (SetTimer|KillTimer)'} | Select-Object -Last 25
