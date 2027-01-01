$ErrorActionPreference='Continue'
"now=" + (Get-Date -Format 'HH:mm:ss.fff')
Get-Process | Where-Object { $_.ProcessName -match 'GameApp|ACE|点这个|点我|mysqld' } | ForEach-Object { "proc $($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) threads=$($_.Threads.Count) responding=$($_.Responding) title=[$($_.MainWindowTitle)]" }
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){
  "--- GameApp threads ---"
  $g.Threads | ForEach-Object { "tid=$($_.Id) state=$($_.ThreadState) wait=$($_.WaitReason) cpu=$($_.TotalProcessorTime.TotalSeconds)" }
  "--- GameApp modules ---"
  $g.Modules | ForEach-Object { "$($_.ModuleName) | $($_.FileName)" }
  "--- GameApp windows (EnumWindows) ---"
  Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class WNow {
 [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 delegate bool EnumProc(IntPtr h, IntPtr l);
 public static List<string> Get(uint pid){ var r=new List<string>(); EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); if(p==pid){ var t=new StringBuilder(512); var c=new StringBuilder(256); GetWindowText(h,t,512); GetClassName(h,c,256); r.Add("hwnd="+h+" vis="+IsWindowVisible(h)+" class=["+c+"] title=["+t+"]"); } return true; }, IntPtr.Zero); return r; }
}
"@
  [WNow]::Get([uint32]$g.Id) | ForEach-Object { $_ }
} else { "GameApp not running" }
"--- top windows ---"
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class WTop {
 [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 delegate bool EnumProc(IntPtr h, IntPtr l);
 public static List<string> All(){ var r=new List<string>(); EnumWindows((h,l)=>{ if(IsWindowVisible(h)){ var t=new StringBuilder(512); var c=new StringBuilder(256); GetWindowText(h,t,512); GetClassName(h,c,256); uint p; GetWindowThreadProcessId(h,out p); if(t.Length>0) r.Add("hwnd="+h+" pid="+p+" class=["+c+"] title=["+t+"]"); } return true; }, IntPtr.Zero); return r; }
}
"@
[WTop]::All() | ForEach-Object { $_ }
"--- System id26 last 3 min ---"
Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction SilentlyContinue | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) $($_.Message -replace "`r?`n",' ')" }
"--- Application 1000/1001 last 3 min ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction SilentlyContinue | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) id=$($_.Id) $($_.Message -replace "`r?`n",' ' | ForEach-Object { if($_.Length -gt 300){$_.Substring(0,300)}else{$_} })" }
"--- archhook.log ---"
if(Test-Path C:\Windows\Temp\archhook.log){ Get-Content C:\Windows\Temp\archhook.log -Tail 40 }
"--- mysql conns ---"
$env:MYSQL_PWD='123456'; & 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe' --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --table --execute="SHOW STATUS LIKE 'Threads_connected';" 2>&1 | Out-String; Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
