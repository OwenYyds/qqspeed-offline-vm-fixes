Add-Type @"
using System; using System.Runtime.InteropServices;
public class MP {
 [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a, bool b, int p);
 [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h, IntPtr a, byte[] b, int n, out IntPtr r);
 [DllImport("kernel32.dll")] public static extern bool WriteProcessMemory(IntPtr h, IntPtr a, byte[] b, int n, out IntPtr w);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 [DllImport("kernel32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr GetModuleHandle(string n);
}
"@
$p = Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $p){ Write-Output "no GameApp"; exit }
$h = [MP]::OpenProcess(0x1F0FF, $false, $p.Id)
$net = [MP]::GetModuleHandle("Network.dll")
if($net -eq [IntPtr]::Zero){ $net = [MP]::GetModuleHandle("Network.dll".ToLower()) }
# module base from process modules since GetModuleHandle in PS may be null for x64 emulated? fallback list
if($net -eq [IntPtr]::Zero){ $m = $p.Modules | Where-Object { $_.ModuleName -eq "Network.dll" } | Select-Object -First 1; if($m){ $net = $m.BaseAddress } }
Write-Output ("pid={0} net={1}" -f $p.Id, $net)
if($net -eq [IntPtr]::Zero){ exit }
$a = [IntPtr](([int64]$net) + 0x3b4ff2)
$b = New-Object byte[] 6; $r=[IntPtr]::Zero
[void][MP]::ReadProcessMemory($h, $a, $b, 6, [ref]$r)
Write-Output ("before=" + (($b | ForEach-Object { $_.ToString("X2") }) -join "-"))
$nop = [byte[]](0x90,0x90,0x90,0x90,0x90,0x90); $w=[IntPtr]::Zero
$ok = [MP]::WriteProcessMemory($h, $a, $nop, 6, [ref]$w)
$b2 = New-Object byte[] 6
[void][MP]::ReadProcessMemory($h, $a, $b2, 6, [ref]$r)
Write-Output ("write={0} after={1}" -f $ok, (($b2 | ForEach-Object { $_.ToString("X2") }) -join "-"))
[void][MP]::CloseHandle($h)
