Add-Type -TypeDefinition @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class WL {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP p, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EP p, IntPtr l);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
 public static string T(IntPtr h){var s=new StringBuilder(512);GetWindowText(h,s,512);return s.ToString();}
 public static string C(IntPtr h){var s=new StringBuilder(128);GetClassName(h,s,128);return s.ToString();}
 public static string ClickLogin(){
   string res="login-window-not-found";
   EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; if(T(h)=="登录器"){ res="login hwnd="+h+" clicked=0"; EnumChildWindows(h,(c,l2)=>{ if(C(c)=="Button" && T(c)=="登录"){ bool ok=PostMessage(c,0x00F5,IntPtr.Zero,IntPtr.Zero); res="login hwnd="+h+" button="+c+" ok="+ok; } return true; },IntPtr.Zero); } return true; }, IntPtr.Zero);
   return res;
 }
 public static List<string> Dialogs(){ var r=new List<string>(); EnumWindows((h,l)=>{ if(!IsWindowVisible(h))return true; string c=C(h),t=T(h); if(c=="#32770" && (t.IndexOf("version.dll",StringComparison.OrdinalIgnoreCase)>=0||t.IndexOf("Fatal",StringComparison.OrdinalIgnoreCase)>=0||t.IndexOf("Warning",StringComparison.OrdinalIgnoreCase)>=0||t.IndexOf("ACE Center",StringComparison.OrdinalIgnoreCase)>=0||t.IndexOf("Error",StringComparison.OrdinalIgnoreCase)>=0)){ var tx=new List<string>(); EnumChildWindows(h,(ch,l2)=>{string s=T(ch);if(s.Length>0&&tx.Count<6)tx.Add(s.Replace("\r"," ").Replace("\n"," "));return true;},IntPtr.Zero); r.Add(h+"|"+t+"|"+string.Join(" / ",tx)); } return true; }, IntPtr.Zero); return r; }
 public static int ClickOK(){ int n=0; EnumWindows((h,l)=>{ if(!IsWindowVisible(h))return true; if(C(h)!="#32770")return true; string t=T(h); if(t.IndexOf("version.dll",StringComparison.OrdinalIgnoreCase)<0 && t.IndexOf("Fatal",StringComparison.OrdinalIgnoreCase)<0 && t.IndexOf("Warning",StringComparison.OrdinalIgnoreCase)<0 && t.IndexOf("ACE Center",StringComparison.OrdinalIgnoreCase)<0) return true; EnumChildWindows(h,(ch,l2)=>{ if(C(ch)=="Button" && (T(ch)=="OK"||T(ch)=="确定")){ PostMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero); n++; } return true; },IntPtr.Zero); return true; }, IntPtr.Zero); return n; }
}
"@
[WL]::ClickLogin()
$procs=@{}; Get-CimInstance Win32_Process | ForEach-Object { $procs[[int]$_.ProcessId]=$_.Name }
$sw=[Diagnostics.Stopwatch]::StartNew()
for($i=0;$i -lt 80;$i++){
  Start-Sleep -Milliseconds 150
  $t=[math]::Round($sw.Elapsed.TotalSeconds,2)
  $cur=@{}; Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | ForEach-Object { $id=[int]$_.ProcessId; $cur[$id]=$_.Name; if(-not $procs.ContainsKey($id) -and $_.Name -notmatch '^(cmd|powershell|conhost|taskhostw|WmiPrvSE|wbemcons|svchost|RuntimeBroker)$'){ "NEWPROC +$t pid=$id ppid=$($_.ParentProcessId) name=$($_.Name) cmd=[$($_.CommandLine)]" } }
  $procs=$cur
  foreach($d in [WL]::Dialogs()){ "DIALOG +$t $d"; [void][WL]::ClickOK() }
  if($i % 6 -eq 0){ $ga=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1; if($ga){ $mods=(Get-Process -Id $ga.Id -Module -ErrorAction SilentlyContinue).Count; "t=$t GameApp pid=$($ga.Id) wsMB=$([int]($ga.WorkingSet64/1MB)) threads=$($ga.Threads.Count) nmods=$mods" } }
}
"--- final procs ---"
Get-Process -Name GameApp,ACE-Helper,ACE-Service64,mysqld,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "proc $($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) title=[$($_.MainWindowTitle)]" }
"--- archhook log last 25 ---"
$l=Get-Content C:\Windows\Temp\archhook.log -ErrorAction SilentlyContinue; "lines=$($l.Count)"; $l | Select-Object -Last 25
