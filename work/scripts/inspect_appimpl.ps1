Add-Type @"
using System; using System.Runtime.InteropServices;
public class RPM4 {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint a, bool b, uint pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static byte[] Rd(IntPtr h, ulong addr, int n){ byte[] b=new byte[n]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,n,out r)) return null; return b; }
 public static ulong U64(IntPtr h, ulong addr){ var b=Rd(h,addr,8); return b==null?0:BitConverter.ToUInt64(b,0); }
 public static uint U32(IntPtr h, ulong addr){ var b=Rd(h,addr,4); return b==null?0:BitConverter.ToUInt32(b,0); }
}
"@
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $g){ "no GameApp"; exit }
$h=[RPM4]::OpenProcess(0x0410,$false,[uint32]$g.Id)
$gptr=[RPM4]::U64($h,0x1400ba088)
"pid=$($g.Id) global[CGameAppImpl]=0x$($gptr.ToString('X'))"
if($gptr -ne 0){
 foreach($off in 0x58,0x60,0x68,0x70){ "  +0x$($off.ToString('X'))=0x$([RPM4]::U64($h,$gptr+$off).ToString('X'))" }
 $flags=[RPM4]::Rd($h,$gptr+0x12d80,0x150)
 if($flags){
  foreach($off in 0x12d84,0x12ea8,0x12eb0,0x12ec0){ $v=[RPM4]::Rd($h,$gptr+$off,1); "  byte +0x$($off.ToString('X'))=0x$($v[0].ToString('X2'))" }
 }
 # dump first 8 pointers of handler vector if nonempty
 $b=[RPM4]::U64($h,$gptr+0x60); $e=[RPM4]::U64($h,$gptr+0x68)
 "  handler vector begin=0x$($b.ToString('X')) end=0x$($e.ToString('X')) count=$([int](($e-$b)/8))"
 if($e -gt $b -and ($e-$b) -lt 0x1000){
  for($p=$b; $p -lt $e; $p+=8){ $o=[RPM4]::U64($h,$p); $vt=[RPM4]::U64($h,$o); "    obj=0x$($o.ToString('X')) vt=0x$($vt.ToString('X'))" }
 }
}
[void][RPM4]::CloseHandle($h)
