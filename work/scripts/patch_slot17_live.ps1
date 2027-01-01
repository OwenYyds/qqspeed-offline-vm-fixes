Add-Type @"
using System; using System.Runtime.InteropServices;
public class WP {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint a, bool b, uint pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool WriteProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr written);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool VirtualProtectEx(IntPtr h, IntPtr addr, UIntPtr size, uint prot, out uint old);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static ulong U64(IntPtr h, ulong addr){ byte[] b=new byte[8]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,8,out r)) return 0; return BitConverter.ToUInt64(b,0); }
}
"@
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $g){ "no GameApp"; exit }
$h=[WP]::OpenProcess(0x38,$false,[uint32]$g.Id)
$dev=[uint64]0x2A71CCC0
$vt=[WP]::U64($h,$dev)
$slot17=$vt+8*17
"before slot17=0x$([WP]::U64($h,$slot17).ToString('X'))"
$old=0
$ok=[WP]::VirtualProtectEx($h,[IntPtr]([long]$slot17),[UIntPtr]::new(8),0x40,[ref]$old)
"vprotect=$ok old=0x$($old.ToString('X')) err=$([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
$bytes=[BitConverter]::GetBytes([uint64]0x7FFBA6839DB0)
$w=0
$ok=[WP]::WriteProcessMemory($h,[IntPtr]([long]$slot17),$bytes,8,[ref]$w)
"write=$ok w=$w err=$([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
"now slot17=0x$([WP]::U64($h,$slot17).ToString('X'))"
Start-Sleep -Milliseconds 500
"after 500ms slot17=0x$([WP]::U64($h,$slot17).ToString('X'))"
[void][WP]::CloseHandle($h)
