$t=(Get-Date).AddMinutes(-6)
"--- System 26/7000/7001/7034/7045 last 6 min ---"
try { Get-WinEvent -FilterHashtable @{LogName='System'; Id=26,7000,7001,7034,7045; StartTime=$t} -ErrorAction SilentlyContinue | Select-Object -First 15 | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) id=$($_.Id) $($_.Message -replace '\r?\n',' ')" } } catch {}
"--- Application 1000/1001 last 6 min ---"
try { Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=$t} -ErrorAction SilentlyContinue | Select-Object -First 6 | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) id=$($_.Id) $($_.Message.Substring(0,[Math]::Min(200,$_.Message.Length)) -replace '\r?\n',' ')" } } catch {}
"--- ACE dirs recent ---"
Get-ChildItem 'C:\Program Files\AntiCheatExpert' -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
Get-ChildItem 'C:\ProgramData\AntiCheatExpert' -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
Get-ChildItem 'C:\Windows\System32\drivers' -Filter 'ACE*' -ErrorAction SilentlyContinue | ForEach-Object { "drv $($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
"--- services ---"
& sc.exe query 'AntiCheatExpert Protection' 2>&1 | Out-String | ForEach-Object { $_.Trim() }
& sc.exe query 'ACE-BASE' 2>&1 | Out-String | ForEach-Object { $_.Trim() }
"--- game AntiCheatExpert recent ---"
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\AntiCheatExpert' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 10 | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
"--- game logs recent ---"
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\Logs' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 6 | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
"--- launcher windows ---"
Add-Type -TypeDefinition @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class WW {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP p, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EP p, IntPtr l);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 public static string T(IntPtr h){var s=new StringBuilder(512);GetWindowText(h,s,512);return s.ToString();}
 public static string C(IntPtr h){var s=new StringBuilder(128);GetClassName(h,s,128);return s.ToString();}
 public static List<string> List(){var r=new List<string>();EnumWindows((h,l)=>{if(!IsWindowVisible(h))return true;uint p;GetWindowThreadProcessId(h,out p);var tx=new List<string>();EnumChildWindows(h,(c,l2)=>{string s=T(c);if(s.Length>0&&tx.Count<10)tx.Add(s);return true;},IntPtr.Zero);r.Add(h+" pid="+p+" cls="+C(h)+" title=["+T(h)+"] kids=["+string.Join("/",tx)+"]");return true;},IntPtr.Zero);return r;}
}
"@
[WW]::List() | ForEach-Object { $_ }
