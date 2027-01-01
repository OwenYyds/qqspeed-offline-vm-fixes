Add-Type @"
using System; using System.Runtime.InteropServices;
public class RPMS {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint a, bool b, uint pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static ulong U64(IntPtr h, ulong addr){ byte[] b=new byte[8]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,8,out r)) return 0; return BitConverter.ToUInt64(b,0); }
 public static uint U32(IntPtr h, ulong addr){ byte[] b=new byte[4]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,4,out r)) return 0; return BitConverter.ToUInt32(b,0); }
 public static string Hex(IntPtr h, ulong addr,int n){ byte[] b=new byte[n]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,n,out r)) return "FAIL"; return BitConverter.ToString(b).Replace("-"," "); }
}
"@
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $g){ "no GameApp"; exit }
$h=[RPMS]::OpenProcess(0x0410,$false,[uint32]$g.Id)
$app = $g.Modules | Where-Object { $_.ModuleName -eq 'GameApp.exe' } | Select-Object -First 1
$tk = $g.Modules | Where-Object { $_.ModuleName -eq 'Top-Kart.dll' } | Select-Object -First 1
$appb=[uint64]$app.BaseAddress.ToInt64(); $tkb=[uint64]$tk.BaseAddress.ToInt64()
$cgm = [RPMS]::U64($h,$tkb+0x2134038)
$capp = [RPMS]::U64($h,$appb+0xba088)
"pid=$($g.Id) GameApp=0x$($appb.ToString('X')) TopKart=0x$($tkb.ToString('X'))"
"g_pGameMain=0x$($cgm.ToString('X')) CGameAppImpl=0x$($capp.ToString('X'))"
if($capp -gt 0x10000){
  foreach($off in 0x40,0x48,0x50,0x60,0x68,0x70,0x88,0xd8,0x12e80,0x12e88,0x12e90,0x12e98,0x12ea0,0x12ea8,0x12eb0,0x12eb8,0x12ec0,0x12ec8,0x12ed0,0x12ed8,0x12ee0){
    $v=[RPMS]::U64($h,$capp+$off); "capp+0x$($off.ToString('X')) = 0x$($v.ToString('X'))"
  }
  $beg=[RPMS]::U64($h,$capp+0x40); $end=[RPMS]::U64($h,$capp+0x48)
  "ext vector 0x$($beg.ToString('X'))..0x$($end.ToString('X')) count=$(($end-$beg)/8)"
  for($p=$beg;$p -lt $end -and $p -lt $beg+0x80;$p+=8){ $q=[RPMS]::U64($h,$p); "  [$p] = 0x$($q.ToString('X'))" }
  $beg=[RPMS]::U64($h,$capp+0x70); $end=[RPMS]::U64($h,$capp+0x78)
  "msg vector 0x$($beg.ToString('X'))..0x$($end.ToString('X')) count=$(($end-$beg)/8)"
  for($p=$beg;$p -lt $end -and $p -lt $beg+0x80;$p+=8){ $q=[RPMS]::U64($h,$p); "  [$p] = 0x$($q.ToString('X'))" }
}
if($cgm -gt 0x10000){
  "--- CGameMain fields"
  foreach($off in 0x18,0x20,0x28,0x90,0x98,0xa0,0xa8,0xb0,0xb8,0xc0,0x140,0x1d8){ $v=[RPMS]::U64($h,$cgm+$off); "cgm+0x$($off.ToString('X')) = 0x$($v.ToString('X'))" }
}
[void][RPMS]::CloseHandle($h)
