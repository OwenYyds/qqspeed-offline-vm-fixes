Add-Type @"
using System; using System.Runtime.InteropServices;
public class RPML {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint a, bool b, uint pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static ulong U64(IntPtr h, ulong addr){ byte[] b=new byte[8]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,8,out r)) return 0; return BitConverter.ToUInt64(b,0); }
 public static uint U32(IntPtr h, ulong addr){ byte[] b=new byte[4]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,4,out r)) return 0; return BitConverter.ToUInt32(b,0); }
}
"@
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $g){ "no GameApp"; exit }
$h=[RPML]::OpenProcess(0x0410,$false,[uint32]$g.Id)
$line = Get-Content 'C:\Windows\Temp\archhook.log' | Select-String 'NET DELIVER #1 ' | Select-Object -Last 1
if(-not $line){ "no NET DELIVER line"; exit }
if($line.Line -match 'iface=([0-9A-Fa-f]+)'){ $iface=[Convert]::ToUInt64($matches[1],16) } else { "parse fail"; exit }
$begin=[RPML]::U64($h,$iface+0x18); $cnt=[RPML]::U32($h,$iface+0x20)
"pid=$($g.Id) iface=0x$($iface.ToString('X')) begin=0x$($begin.ToString('X')) cnt=$cnt"
for($i=0; $i -lt $cnt -and $i -lt 80; $i++){
  $L=[RPML]::U64($h,$begin+8*$i); $vt=if($L){[RPML]::U64($h,$L)}else{0}
  $s20=if($vt){[RPML]::U64($h,$vt+0x20)}else{0}; $s18=if($vt){[RPML]::U64($h,$vt+0x18)}else{0}; $s30=if($vt){[RPML]::U64($h,$vt+0x30)}else{0}
  "L[$i] obj=0x$($L.ToString('X')) vt=0x$($vt.ToString('X')) slot18=0x$($s18.ToString('X')) slot20=0x$($s20.ToString('X')) slot30=0x$($s30.ToString('X'))"
}
[void][RPML]::CloseHandle($h)
