Add-Type @"
using System; using System.Runtime.InteropServices;
public class RPMH {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint a, bool b, uint pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static ulong U64(IntPtr h, ulong addr){ byte[] b=new byte[8]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,8,out r)) return 0; return BitConverter.ToUInt64(b,0); }
 public static string Hex(IntPtr h, ulong addr,int n){ byte[] b=new byte[n]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,n,out r)) return "FAIL"; return BitConverter.ToString(b).Replace("-"," "); }
}
"@
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $g){ "no GameApp"; exit }
$h=[RPMH]::OpenProcess(0x0410,$false,[uint32]$g.Id)
$tk = $g.Modules | Where-Object { $_.ModuleName -eq 'Top-Kart.dll' } | Select-Object -First 1
$base=[uint64]$tk.BaseAddress.ToInt64()
"pid=$($g.Id) TopKart=0x$($base.ToString('X'))"
foreach($rva in 0x49e4d0,0x11e1f20,0x4a8060,0x11e0720,0x11e1fd0,0x11e4420,0x4b0af0,0x7102d0){
  "bytes +0x$($rva.ToString('X')): $([RPMH]::Hex($h,$base+$rva,16))"
}
$cgm=[RPMH]::U64($h,$base+0x2134038)
"g_pGameMain=0x$($cgm.ToString('X'))"
if($cgm -gt 0x10000){
  $vt=[RPMH]::U64($h,$cgm); "cgm.vt=0x$($vt.ToString('X'))"
  foreach($i in 0,0x10,0x60,0x140){ $f=[RPMH]::U64($h,$vt+$i); "vt+0x$($i.ToString('X'))=0x$($f.ToString('X'))" }
}
[void][RPMH]::CloseHandle($h)
