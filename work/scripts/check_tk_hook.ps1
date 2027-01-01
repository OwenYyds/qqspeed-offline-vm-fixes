Add-Type @"
using System; using System.Runtime.InteropServices;
public class RPCH {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint a, bool b, uint pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
}
"@
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $g){ "no GameApp"; exit }
$h=[RPCH]::OpenProcess(0x0410,$false,[uint32]$g.Id)
$tk=($g.Modules | Where-Object { $_.ModuleName -eq 'Top-Kart.dll' } | Select-Object -First 1).BaseAddress.ToInt64()
$addr=$tk+0x73e210
$b=New-Object byte[] 16; $r=[IntPtr]::Zero
$ok=[RPCH]::ReadProcessMemory($h,[IntPtr]$addr,$b,16,[ref]$r)
"pid=$($g.Id) tk=0x$($tk.ToString('X')) addr=0x$($addr.ToString('X')) ok=$ok bytes=$([BitConverter]::ToString($b))"
[void][RPCH]::CloseHandle($h)
