Add-Type @"
using System; using System.Runtime.InteropServices;
public class RPM2 {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint a, bool b, uint pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static ulong U64(IntPtr h, ulong addr){ byte[] b=new byte[8]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,8,out r)) return 0; return BitConverter.ToUInt64(b,0); }
}
"@
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $g){ "no GameApp"; exit }
$h=[RPM2]::OpenProcess(0x0410,$false,[uint32]$g.Id)
$dev=[uint64]0x2A71CCC0
$vt=[RPM2]::U64($h,$dev)
"pid=$($g.Id) dev=0x$($dev.ToString('X')) vt=0x$($vt.ToString('X'))"
foreach($i in 0,13,14,15,16,17,18,42,121,132,133,134,135){ $v=[RPM2]::U64($h,$vt+8*$i); "slot$i=0x$($v.ToString('X'))" }
[void][RPM2]::CloseHandle($h)
