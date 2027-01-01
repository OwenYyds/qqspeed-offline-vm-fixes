$ErrorActionPreference = 'Continue'
$game = 'C:\Games\QQSpeed\QQ飞车单机版'
$rel  = Join-Path $game 'Releasephysx27_64'
$share = '\\Mac\Home\Downloads\PJs\TXtrash\work\tests'
$aceDir = 'C:\Program Files\AntiCheatExpert'
$svcName = 'AntiCheatExpert Protection'
$proxyDll = Join-Path $share 'acever_proxy.dll'
$hookDll  = Join-Path $share 'libtcmalloc_minimal_full.dll'

Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class WinProbeS {
    public delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
    [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    public class Dlg { public IntPtr hwnd; public uint pid; public string title; public string text; public List<IntPtr> btns = new List<IntPtr>(); public List<string> texts = new List<string>(); }
    public static List<Dlg> Dialogs() {
        var list = new List<Dlg>();
        EnumWindows((h, l) => {
            if (!IsWindowVisible(h)) return true;
            var sb = new StringBuilder(512); GetWindowTextW(h, sb, 512); string title = sb.ToString();
            var cb = new StringBuilder(256); GetClassNameW(h, cb, 256); string cls = cb.ToString();
            string low = title.ToLowerInvariant();
            if (!(low.Contains("version.dll") || low.Contains("fatal error") || low.Contains("application error") || low.Contains("warning") || low.Contains("ace center"))) return true;
            uint pid; GetWindowThreadProcessId(h, out pid);
            var d = new Dlg { hwnd = h, pid = pid, title = title };
            EnumChildWindows(h, (ch, l2) => {
                var tb = new StringBuilder(2048); GetWindowTextW(ch, tb, 2048); string t = tb.ToString();
                var cb2 = new StringBuilder(128); GetClassNameW(ch, cb2, 128); string c = cb2.ToString();
                if (c == "Button") d.btns.Add(ch);
                if (t.Length > 0) d.texts.Add(t);
                return true;
            }, IntPtr.Zero);
            d.text = string.Join(" | ", d.texts.ToArray());
            list.Add(d);
            return true;
        }, IntPtr.Zero);
        return list;
    }
    public static int Dismiss() {
        int n = 0;
        foreach (var d in Dialogs()) {
            foreach (var b in d.btns) PostMessageW(b, 0x00F5, IntPtr.Zero, IntPtr.Zero);
            n++;
        }
        return n;
    }
}
'@

function Stop-All {
    foreach ($n in @('GameApp','ACE-Helper','ACE-Setup64','点这个 别乱点')) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch {} }
    }
    Start-Sleep -Milliseconds 500
}

$now = Get-Date -Format 'HH:mm:ss.fff'
Write-Output "now=$now"
Stop-All
& sc.exe stop "AntiCheatExpert Protection" 2>$null | Out-Null
Start-Sleep -Seconds 1
Get-Process -Name 'ACE-Service64' -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch {} }
Start-Sleep -Milliseconds 300

# restore real ACE-Service64.exe
$svcExe = Join-Path $aceDir 'ACE-Service64.exe'
$realBak = 'C:\Games\QQSpeed\backup\ACE-Service64.exe.real'
if ((Test-Path $realBak) -and ((Get-Item $svcExe -ErrorAction SilentlyContinue).Length -ne 3251160)) {
    Copy-Item $realBak $svcExe -Force
}
if (Test-Path $svcExe) { $si = Get-Item $svcExe; Write-Output ("realACE size={0} sha={1}" -f $si.Length, (Get-FileHash $svcExe -Algorithm SHA256).Hash) }

# install proxy
Copy-Item $proxyDll (Join-Path $aceDir 'version.dll') -Force
$pi = Get-Item (Join-Path $aceDir 'version.dll'); Write-Output ("proxy size={0} sha={1}" -f $pi.Length, (Get-FileHash (Join-Path $aceDir 'version.dll') -Algorithm SHA256).Hash)

# install archhook full in game dir
Copy-Item $hookDll (Join-Path $rel 'libtcmalloc_minimal.dll') -Force
$hi = Get-Item (Join-Path $rel 'libtcmalloc_minimal.dll'); Write-Output ("hook size={0} sha={1}" -f $hi.Length, (Get-FileHash (Join-Path $rel 'libtcmalloc_minimal.dll') -Algorithm SHA256).Hash)

$cfgLines = @(
 'spoof_wow64_2=1',
 'spoof_features=1',
 'spoof_reg=1',
 'spoof_machineattrs=1',
 'spoof_firmware=0'
)
[IO.File]::WriteAllText('C:\Windows\Temp\archhook.cfg', ($cfgLines -join "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
foreach ($f in @('C:\Windows\Temp\aceproxy.log','C:\Windows\Temp\archhook.log','C:\Windows\Temp\ace_delay.log')) { Remove-Item $f -Force -ErrorAction SilentlyContinue }

# start service asynchronously first: ACE-Service64's proxy DllMain will block until pipe48 exists
Start-Process -FilePath "$env:SystemRoot\System32\sc.exe" -ArgumentList @('start','"AntiCheatExpert Protection"') -WindowStyle Hidden
Start-Sleep -Milliseconds 800
$svcp = Get-Process -Name 'ACE-Service64' -ErrorAction SilentlyContinue
Write-Output ("service-first ACE-Service64 pid={0}" -f $(if ($svcp) { $svcp.Id } else { 'none' }))
& sc.exe query "AntiCheatExpert Protection" | Select-String 'STATE' | ForEach-Object { Write-Output ("svcstate: " + $_.Line.Trim()) }

# launch launcher
$launcher = Join-Path $game '点这个 别乱点.exe'
$t0 = Get-Date
$p = Start-Process -FilePath $launcher -WorkingDirectory $game -PassThru
Write-Output ("launcher pid={0} at {1:HH:mm:ss.fff}" -f $p.Id, (Get-Date))

$seen = @{}
$prevMods = @{}
$dismissed = 0
for ($i = 0; $i -lt 50; $i++) {
    Start-Sleep -Milliseconds 500
    $el = ((Get-Date) - $t0).TotalSeconds
    $g = Get-Process -Name 'GameApp' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($g) {
        $mods = @()
        try { $mods = $g.Modules | ForEach-Object { $_.ModuleName } } catch {}
        $key = $g.Id
        if (-not $prevMods.ContainsKey($key)) { $prevMods[$key] = @() }
        $new = @($mods | Where-Object { $prevMods[$key] -notcontains $_ })
        $prevMods[$key] = $mods
        if ($new.Count -gt 0 -or ($i % 4 -eq 0)) {
            Write-Output ("t={0:N1} GameApp pid={1} wsMB={2} threads={3} nmods={4} added=[{5}]" -f $el, $g.Id, [int]($g.WorkingSet64/1MB), $g.Threads.Count, $mods.Count, ($new -join ','))
        }
    } else {
        if (($i % 4) -eq 0) { Write-Output ("t={0:N1} GameApp none" -f $el) }
    }
    foreach ($pn in @('ACE-Helper','ACE-Setup64','ACE-Service64')) {
        $q = Get-Process -Name $pn -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($q -and -not $seen.ContainsKey($pn)) {
            $seen[$pn] = $q.Id
            Write-Output ("NEWPROC t={0:N1} {1} pid={2} wsMB={3}" -f $el, $pn, $q.Id, [int]($q.WorkingSet64/1MB))
        }
    }
    $dl = [WinProbeS]::Dialogs()
    if ($dl.Count -gt 0) {
        foreach ($d in $dl) { Write-Output ("DIALOG t={0:N1} hwnd={1} pid={2} title=[{3}] text=[{4}]" -f $el, $d.hwnd, $d.pid, $d.title, $d.text) }
        $n = [WinProbeS]::Dismiss(); $dismissed += $n
    }
    if (-not $g -and $el -gt 6) { break }
}
Write-Output ("dismissed_total={0}" -f $dismissed)

Write-Output '--- final processes ---'
Get-Process | Where-Object { $_.ProcessName -match 'GameApp|ACE|mysqld|点这个' } | ForEach-Object { Write-Output ("{0} pid={1} wsMB={2}" -f $_.ProcessName, $_.Id, [int]($_.WorkingSet64/1MB)) }

Write-Output '--- popups last 3 min ---'
try { Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction Stop | ForEach-Object { Write-Output ("{0:HH:mm:ss} {1}" -f $_.TimeCreated, ($_.Message -replace "`r?`n",' ')) } } catch { Write-Output 'no popups' }
try { Get-WinEvent -FilterHashtable @{LogName='System'; Id=7000; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction Stop | ForEach-Object { Write-Output ("{0:HH:mm:ss} {1}" -f $_.TimeCreated, ($_.Message -replace "`r?`n",' ')) } } catch {}
try { Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction Stop | ForEach-Object { Write-Output ("{0:HH:mm:ss} id={1} {2}" -f $_.TimeCreated, $_.Id, (($_.Message -replace "`r?`n",' ').Substring(0, [Math]::Min(300, ($_.Message -replace "`r?`n",' ').Length)))) } } catch { Write-Output 'no app errors' }

Write-Output '--- service state ---'
& sc.exe query "AntiCheatExpert Protection" | Select-String 'STATE' | ForEach-Object { Write-Output ("svcstate: " + $_.Line.Trim()) }

Write-Output '--- aceproxy.log ---'
if (Test-Path 'C:\Windows\Temp\aceproxy.log') { $lines = Get-Content 'C:\Windows\Temp\aceproxy.log'; Write-Output ("lines={0}" -f $lines.Count); $lines | Select-Object -First 80 | ForEach-Object { Write-Output $_ }; if ($lines.Count -gt 80) { Write-Output '...tail...'; $lines | Select-Object -Last 40 | ForEach-Object { Write-Output $_ } } } else { Write-Output 'aceproxy.log missing' }

Write-Output '--- archhook.log tail ---'
if (Test-Path 'C:\Windows\Temp\archhook.log') { $lines = Get-Content 'C:\Windows\Temp\archhook.log'; Write-Output ("lines={0}" -f $lines.Count); $lines | Where-Object { $_ -match 'pipe|FAKE|OpenSCManager|OpenService|CreateService|StartService|ControlService|QueryService|DeviceIoControl|pipe48' } | Select-Object -Last 60 | ForEach-Object { Write-Output $_ } } else { Write-Output 'archhook.log missing' }

Write-Output '--- ace_delay.log ---'
if (Test-Path 'C:\Windows\Temp\ace_delay.log') { Get-Content 'C:\Windows\Temp\ace_delay.log' | ForEach-Object { Write-Output $_ } }
