$ErrorActionPreference='Continue'
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){ "GameApp pid=$($g.Id) start=$($g.StartTime.ToString('HH:mm:ss.fff')) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) responding=$($g.Responding)" } else { "no GameApp" }
"--- csrss procs ---"
Get-Process -Name csrss -ErrorAction SilentlyContinue | ForEach-Object { "csrss pid=$($_.Id) session=$($_.SessionId)" }
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class WAll {
 [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
 [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr p, EnumProc cb, IntPtr l);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 delegate bool EnumProc(IntPtr h, IntPtr l);
 public static List<string> All(uint pid){ var r=new List<string>(); EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); if(pid==0 || p==pid){ var t=new StringBuilder(512); var c=new StringBuilder(256); GetWindowText(h,t,512); GetClassName(h,c,256); string line="TOP hwnd="+h+" pid="+p+" vis="+IsWindowVisible(h)+" class=["+c+"] title=["+t+"]"; r.Add(line); if(pid!=0){ EnumChildWindows(h,(ch,ll)=>{ var ct=new StringBuilder(512); var cc=new StringBuilder(256); GetWindowText(ch,ct,512); GetClassName(ch,cc,256); r.Add("   CHILD hwnd="+ch+" class=["+cc+"] text=["+ct+"]"); return true; }, IntPtr.Zero); } } return true; }, IntPtr.Zero); return r; }
}
"@
"--- windows of csrss ---"
foreach($c in Get-Process -Name csrss -ErrorAction SilentlyContinue){ "csrss $($c.Id):"; [WAll]::All([uint32]$c.Id) | ForEach-Object { $_ } }
"--- windows of GameApp ---"
if($g){ [WAll]::All([uint32]$g.Id) | ForEach-Object { $_ } }
"--- all visible + dialog windows ---"
[WAll]::All(0) | Where-Object { $_ -match 'vis=True|class=\[#32770\]' } | ForEach-Object { $_ }
"--- dump 2020 ---"
$out='C:\Games\QQSpeed\dumps\GameApp.exe.2020.baseline.dmp'
& 'C:\Mac\Home\Downloads\PJs\TXtrash\work\tests\dumpproc.exe' 2020 $out 2>&1 | Out-String
if(Test-Path $out){ "dump size=$((Get-Item $out).Length)" }
"--- System id26 last 10 min ---"
Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-10)} -ErrorAction SilentlyContinue | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) $($_.Message -replace "`r?`n",' ')" }
"--- Application 1000/1001 last 10 min ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-10)} -ErrorAction SilentlyContinue | Sort-Object TimeCreated | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) id=$($_.Id) $($_.Message -replace "`r?`n",' ')" }
