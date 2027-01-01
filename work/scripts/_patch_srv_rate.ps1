$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class MP2 {
 [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a, bool b, int p);
 [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h, IntPtr a, byte[] b, int n, out IntPtr r);
 [DllImport("kernel32.dll")] public static extern bool WriteProcessMemory(IntPtr h, IntPtr a, byte[] b, int n, out IntPtr w);
 [DllImport("kernel32.dll", SetLastError=true)] public static extern bool VirtualProtectEx(IntPtr h, IntPtr a, IntPtr n, uint np, out uint old);
 [DllImport("kernel32.dll")] public static extern bool FlushInstructionCache(IntPtr h, IntPtr a, IntPtr n);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
}
"@
$p = Get-Process -Id 10296 -ErrorAction SilentlyContinue
if(!$p){ 'server process missing'; exit }
$h = [MP2]::OpenProcess(0x1F0FFF, $false, $p.Id)
if($h -eq [IntPtr]::Zero){ 'OpenProcess failed err=' + [Runtime.InteropServices.Marshal]::GetLastWin32Error(); exit }
$base = [int64]$p.Modules[0].BaseAddress
'base=0x{0:X}' -f $base
# Patch 1: skip rate limiter call at 0x5cca73: E8 48 13 FF FF -> 5 x 90
$va1 = $base + 0x1cca73
$r=[IntPtr]::Zero; $b=New-Object byte[] 16
[void][MP2]::ReadProcessMemory($h,[IntPtr]$va1,$b,16,[ref]$r)
'before1=' + (($b | ForEach-Object { $_.ToString('X2') }) -join ' ')
$old=0
[void][MP2]::VirtualProtectEx($h,[IntPtr]$va1,[IntPtr]5,0x40,[ref]$old)
$nop=[byte[]](0x90,0x90,0x90,0x90,0x90)
$w=[IntPtr]::Zero; $ok=[MP2]::WriteProcessMemory($h,[IntPtr]$va1,$nop,5,[ref]$w)
'write1={0} err={1}' -f $ok, [Runtime.InteropServices.Marshal]::GetLastWin32Error()
[void][MP2]::ReadProcessMemory($h,[IntPtr]$va1,$b,16,[ref]$r)
'after1=' + (($b | ForEach-Object { $_.ToString('X2') }) -join ' ')
# Patch 2: bypass count condition jbe at 0x5be028 -> NOP NOP (never take exceed path)
$va2 = $base + 0x1be028
[void][MP2]::ReadProcessMemory($h,[IntPtr]$va2,$b,16,[ref]$r)
'before2=' + (($b | ForEach-Object { $_.ToString('X2') }) -join ' ')
[void][MP2]::VirtualProtectEx($h,[IntPtr]$va2,[IntPtr]6,0x40,[ref]$old)
$nop6=[byte[]](0x90,0x90,0x90,0x90,0x90,0x90)
$ok=[MP2]::WriteProcessMemory($h,[IntPtr]$va2,$nop6,6,[ref]$w)
'write2={0} err={1}' -f $ok, [Runtime.InteropServices.Marshal]::GetLastWin32Error()
[void][MP2]::ReadProcessMemory($h,[IntPtr]$va2,$b,16,[ref]$r)
'after2=' + (($b | ForEach-Object { $_.ToString('X2') }) -join ' ')
[MP2]::FlushInstructionCache($h,[IntPtr]$va1,[IntPtr]8) | Out-Null
[MP2]::FlushInstructionCache($h,[IntPtr]$va2,[IntPtr]8) | Out-Null
# Patch 3: make the global enable flag 0 so limiter never enters (0x71ad38) - skip; patches 1&2 sufficient
[MP2]::CloseHandle($h) | Out-Null
Write-Output "=== done"
