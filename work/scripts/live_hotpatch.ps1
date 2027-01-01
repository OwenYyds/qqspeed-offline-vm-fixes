$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public class HP {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint acc, bool inh, int pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, IntPtr sz, out IntPtr rd);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool WriteProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, IntPtr sz, out IntPtr wr);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool VirtualProtectEx(IntPtr hp, IntPtr addr, IntPtr sz, uint np, out uint oldp);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool FlushInstructionCache(IntPtr hp, IntPtr addr, IntPtr sz);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static byte[] R(IntPtr hp, long a, int n){ var b=new byte[n]; IntPtr rd; if(!ReadProcessMemory(hp,(IntPtr)a,b,(IntPtr)n,out rd)) return null; return b; }
 public static bool W(IntPtr hp, long a, byte[] b){ IntPtr wr; return WriteProcessMemory(hp,(IntPtr)a,b,(IntPtr)b.Length,out wr); }
}
"@
$out=@()
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(!$g){ 'NO GameApp'; exit }
$out += "pid=$($g.Id) responding=$($g.Responding) title=$($g.MainWindowTitle)"
$mods=@(); foreach($m in $g.Modules){ $mods += [pscustomobject]@{n=$m.ModuleName;p=$m.FileName;b=$m.BaseAddress.ToInt64();s=$m.ModuleMemorySize} }
function ModOf([long]$a){ foreach($m in $mods){ if($a -ge $m.b -and $a -lt ($m.b+$m.s)){ return ("{0}+0x{1:X}" -f $m.n,($a-$m.b)) } }; return ("0x{0:X}" -f $a) }
$tcm=$mods | Where-Object {$_.n -match 'tcmalloc|archhook'} | Select-Object -First 1
if(!$tcm){ 'NO tcmalloc module'; $mods | Where-Object {$_.n -match 'tk|hook|render|mh'} | ForEach-Object {"  $($_.n) $($_.p) base=$('0x{0:X}' -f $_.b) size=$($_.s)"}; exit }
$out += ("tcm name={0} path={1} base=0x{2:X} size=0x{3:X}" -f $tcm.n,$tcm.p,$tcm.b,$tcm.s)
$hp=[HP]::OpenProcess(0x1F0FFF,$false,$g.Id)
if($hp -eq [IntPtr]::Zero){ $err=[Runtime.InteropServices.Marshal]::GetLastWin32Error(); $out += "OpenProcess(1F0FFF) failed err=$err; retry 0x438"; $hp=[HP]::OpenProcess(0x438,$false,$g.Id) }
$out += "hp=0x$($hp.ToInt64().ToString('X'))"
$tk=$mods | Where-Object {$_.n -ieq 'Top-Kart.dll'} | Select-Object -First 1
function RQ([long]$a){ return [BitConverter]::ToInt64([HP]::R($hp,$a,8),0) }
$cg=RQ ($tk.b+0x2134038); $rnd=RQ ($cg+0x18); $dev=RQ ($rnd+0x210); $vt=RQ $dev
$out += ("cg=0x{0:X} rnd=0x{1:X} dev=0x{2:X} vt=0x{3:X}" -f $cg,$rnd,$dev,$vt)
$slotAddr=$vt+41*8
$cur=RQ $slotAddr
$hook=$tcm.b+0xc240
$out += ("slot41 addr=0x{0:X} cur=0x{1:X} {2} -> hook=0x{3:X} {4}" -f $slotAddr,$cur,(ModOf $cur),$hook,(ModOf $hook))
$hb=[HP]::R($hp,$hook,16); if($hb){ $out += ("hook bytes: " + (($hb | ForEach-Object { $_.ToString('X2') }) -join ' ')) } else { $out += 'hook bytes read fail' }
$buf=[BitConverter]::GetBytes([long]$hook); $oldp=0
$vp=[HP]::VirtualProtectEx($hp,[IntPtr]$slotAddr,[IntPtr]8,0x40,[ref]$oldp)
$out += "VirtualProtectEx rw=$vp old=0x$('{0:X}' -f $oldp) err=$([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
$w=[HP]::W($hp,$slotAddr,$buf)
$out += "WriteProcessMemory=$w err=$([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
[HP]::FlushInstructionCache($hp,[IntPtr]$slotAddr,[IntPtr]8)|Out-Null
$after=RQ $slotAddr
$out += ("readback slot41=0x{0:X} {1}" -f $after,(ModOf $after))
# poll for 10s
$sw=[Diagnostics.Stopwatch]::StartNew(); $last=RQ $slotAddr; $changes=0
for($i=0;$i -lt 500;$i++){
  Start-Sleep -Milliseconds 20
  $v=RQ $slotAddr
  if($v -ne $last){ $changes++; $out += ("CHANGE t={0}ms slot41=0x{1:X} {2}" -f $sw.ElapsedMilliseconds,$v,(ModOf $v)); $last=$v }
  if(($i % 50) -eq 49){
    $rb=[HP]::R($hp,$rnd,0x1000); $s170=[BitConverter]::ToInt32($rb,0x170); $s700=$rb[0x700]
    $out += ("SAMPLE t={0}ms slot41={1} rnd170={2} rnd700={3}" -f $sw.ElapsedMilliseconds,(ModOf (RQ $slotAddr)),$s170,$s700)
  }
}
$out += "changes=$changes final=" + (ModOf (RQ $slotAddr))
[HP]::CloseHandle($hp)|Out-Null
foreach($pair in @(@('C:\Windows\Temp\render.log','live3_render.log'),@('C:\Windows\Temp\archhook.log','live3_archhook.log'))){ Copy-Item -LiteralPath $pair[0] -Destination ('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\'+$pair[1]) -Force -ErrorAction SilentlyContinue }
$out | Set-Content -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live3_patch.txt' -Encoding UTF8
$out
