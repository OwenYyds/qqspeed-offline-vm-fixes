$ErrorActionPreference='Continue'
$gameDir = 'C:\Games\QQSpeed\QQ飞车单机版'
$rel = Join-Path $gameDir 'Releasephysx27_64'
$ver = Join-Path $rel 'version.dll'
$bak = Join-Path $rel 'version.dll.bak'
Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WEnum2 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  public static int CountFatal() {
    int c=0;
    EnumWindows((h,l)=>{ var sb=new StringBuilder(256); GetWindowText(h,sb,256); if (sb.ToString()=="Fatal Error") c++; return true; }, IntPtr.Zero);
    return c;
  }
}
"@
Get-Process -Name '点这个 别乱点','GameApp' -ErrorAction SilentlyContinue | ForEach-Object { "stopping $($_.ProcessName) $($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 1
if (Test-Path -LiteralPath $ver) { Rename-Item -LiteralPath $ver -NewName 'version.dll.bak' -Force; "renamed version.dll -> version.dll.bak" } elseif (Test-Path -LiteralPath $bak) { "already renamed" } else { "ERROR: neither version.dll nor .bak present" }
"files now: " + ((Get-ChildItem -LiteralPath $rel -Filter 'version.dll*' | ForEach-Object { $_.Name }) -join ', ')
$t0 = Get-Date
$p = Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"launcher pid=$($p.Id) started $($t0.ToString('HH:mm:ss.fff'))"
$samples = @(2, 6, 12, 20)
$next = 0
$seen = $false
$gameStart = $null
for ($i=0; $i -lt 60; $i++) {
  Start-Sleep -Milliseconds 500
  $el = ((Get-Date) - $t0).TotalSeconds
  $g = Get-Process -Name 'GameApp' -ErrorAction SilentlyContinue | Select-Object -First 1
  $fatal = [WEnum2]::CountFatal()
  if ($g -and -not $seen) { $seen = $true; $gameStart = Get-Date; "GameApp appeared pid=$($g.Id) at +$([math]::Round($el,1))s" }
  if ($next -lt $samples.Count -and $el -ge $samples[$next]) {
    $mods = @(); if ($g) { try { $mods = @($g.Modules | ForEach-Object { $_.ModuleName }) } catch { $mods = @("ERR") } }
    "at +$([math]::Round($el,1))s: game=" + $(if($g){"pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB))"}else{"none"}) + " fatalDialogs=$fatal modCount=$($mods.Count) key=[" + (($mods | Where-Object { $_ -match 'version|Top-Kart|Network|GameAppBase|tcmalloc|d3d|physx|PhysX|dxgi|XInput|dinput|winmm|imm32|libcef|QQSpeed|Tencent|ACE|msvcp|vcruntime|user32|gdi32' }) -join ',') + "]"
    $next++
  }
  if ($fatal -gt 0 -and $next -ge 2) { "Fatal Error dialog detected at +$([math]::Round($el,1))s; stopping monitoring"; break }
}
"--- final ---"
"fatalDialogs=" + [WEnum2]::CountFatal()
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|点这个 别乱点|点我启动服务器' } | ForEach-Object { "{0} parent={1} name={2} wsMB={3}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSetSize/1MB) }
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { "pid=$($_.Id) proc=$($_.ProcessName) title=[$($_.MainWindowTitle)]" }
