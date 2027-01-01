$ErrorActionPreference='Continue'
$game='C:\Games\QQSpeed\QQ飞车单机版'; $rel=Join-Path $game 'Releasephysx27_64'
$share='\\Mac\Home\Downloads\PJs\TXtrash\work\tests'
Add-Type -TypeDefinition @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class WPr {
  public delegate bool EP(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EP p, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EP p, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static string Text(IntPtr h){ var sb=new StringBuilder(1024); GetWindowText(h,sb,1024); return sb.ToString(); }
  public static string Cls(IntPtr h){ var sb=new StringBuilder(256); GetClassName(h,sb,256); return sb.ToString(); }
  public static List<string> Dlg() {
    var res=new List<string>();
    EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; string t=Text(h), c=Cls(h);
      if(c=="#32770" && (t.IndexOf("version.dll",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Fatal Error",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Application Error",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Warning",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("ACE Center",StringComparison.OrdinalIgnoreCase)>=0)) {
        uint pid; GetWindowThreadProcessId(h, out pid); var texts=new List<string>(); EnumChildWindows(h,(ch,l2)=>{ string ct=Text(ch); if(ct.Length>0 && texts.Count<8) texts.Add(ct.Replace("\r"," ").Replace("\n"," ")); return true; },IntPtr.Zero);
        res.Add(string.Format("{0}|{1}|{2}|{3}|{4}", h.ToInt64(), pid, t, c, string.Join(" / ", texts))); } return true; }, IntPtr.Zero); return res;
  }
  public static int DismissAll() { int n=0; EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; string t=Text(h), c=Cls(h); if(c!="#32770") return true;
      if(!(t.IndexOf("version.dll",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Fatal Error",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Application Error",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Warning",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("ACE Center",StringComparison.OrdinalIgnoreCase)>=0)) return true;
      EnumChildWindows(h,(ch,l2)=>{ if(Cls(ch)=="Button"){ string ct=Text(ch); if(ct=="OK"||ct=="确定"){ PostMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero); n++; } } return true; },IntPtr.Zero); return true; }, IntPtr.Zero); return n; }
}
"@
Get-Process -Name GameApp,ACE-Helper,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch {} }
Start-Sleep -Milliseconds 500
Copy-Item 'C:\Windows\System32\version.dll' (Join-Path $rel 'version.dll') -Force
Copy-Item 'C:\Games\QQSpeed\backup\ACE-Base64.dll.real' (Join-Path $rel 'AntiCheatExpert\ACE-Base64.dll') -Force
Copy-Item (Join-Path $share 'libtcmalloc_minimal_hook.dll') 'C:\Windows\System32\libtcmalloc_minimal.dll' -Force
$cfg=@('spoof_wow64_2=1','spoof_features=1','spoof_reg=1','spoof_machineattrs=1','spoof_firmware=0','log_path=C:\Windows\Temp\archhook.log') -join "`r`n"
[IO.File]::WriteAllText('C:\Windows\Temp\archhook.cfg',$cfg,(New-Object Text.UTF8Encoding($false)))
Remove-Item 'C:\Windows\Temp\archhook.log','C:\Windows\Temp\ace_procmon.out' -ErrorAction SilentlyContinue
"ace size=$((Get-Item (Join-Path $rel 'AntiCheatExpert\ACE-Base64.dll')).Length) version.dll=$((Get-Item (Join-Path $rel 'version.dll')).Length) hook=$((Get-Item 'C:\Windows\System32\libtcmalloc_minimal.dll').Length)" | Add-Content 'C:\Windows\Temp\ace_procmon.out'
$pm='\\Mac\Home\Downloads\PJs\TXtrash\work\tools\procmon\Procmon64a.exe'
& 'C:\Windows\System32\taskkill.exe' /f /im Procmon64a.exe 2>$null | Out-Null
Start-Sleep -Milliseconds 400
$pml='C:\Windows\Temp\ace.pml'; Remove-Item $pml -ErrorAction SilentlyContinue
Start-Process -FilePath $pm -ArgumentList "/AcceptEula /Quiet /Minimized /BackingFile $pml" | Out-Null
Start-Sleep -Seconds 3
$p=Start-Process -FilePath (Join-Path $game '点这个 别乱点.exe') -WorkingDirectory $game -PassThru
"launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss.fff')" | Add-Content 'C:\Windows\Temp\ace_procmon.out'
$seen=@{}; $dismissed=0
for($i=0;$i -lt 36;$i++){
  Start-Sleep -Milliseconds 500
  foreach($d in [WPr]::Dlg()){ $parts=$d.Split('|'); $key=$parts[0]; if(-not $seen.ContainsKey($key)){ $seen[$key]=1; "DIALOG t=$($i*0.5) hwnd=$($parts[0]) pid=$($parts[1]) title=[$($parts[2])] texts=[$($parts[4])]" | Add-Content 'C:\Windows\Temp\ace_procmon.out'; $n=[WPr]::DismissAll(); if($n -gt 0){$dismissed+=$n} } }
  if($i -eq 6 -or $i -eq 12){ $ga=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1; if($ga){ $mods=Get-Process -Id $ga.Id -Module -ErrorAction SilentlyContinue; "t=$($i*0.5) GameApp pid=$($ga.Id) nmods=$($mods.Count)" | Add-Content 'C:\Windows\Temp\ace_procmon.out' } }
}
"dismissed_total=$dismissed" | Add-Content 'C:\Windows\Temp\ace_procmon.out'
& $pm /Terminate | Out-Null
Start-Sleep -Seconds 2
$csv='C:\Windows\Temp\ace.csv'; Remove-Item $csv -ErrorAction SilentlyContinue
Start-Process -FilePath $pm -ArgumentList "/AcceptEula /OpenLog $pml /SaveAs $csv" -Wait -WindowStyle Hidden | Out-Null
Start-Sleep -Seconds 1
$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\ace_procmon.csv'
$sr=New-Object IO.StreamReader($csv); $hdr=$sr.ReadLine(); $sw=New-Object IO.StreamWriter($dst,$false,[Text.UTF8Encoding]::new($false)); $sw.WriteLine($hdr); $n=0;$np=0
while(($line=$sr.ReadLine()) -ne $null){ $n++; if($line -match 'GameApp\.exe|ACE-Helper\.exe'){ $np++; $sw.WriteLine($line) } }
$sr.Close(); $sw.Close(); "procmon total=$n matched=$np" | Add-Content 'C:\Windows\Temp\ace_procmon.out'
if(Test-Path 'C:\Windows\Temp\archhook.log'){ "archhook lines=$((Get-Content 'C:\Windows\Temp\archhook.log').Count)" | Add-Content 'C:\Windows\Temp\ace_procmon.out' }
Get-Content 'C:\Windows\Temp\ace_procmon.out'
