$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class HP2 {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint acc, bool inh, int pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, IntPtr sz, out IntPtr rd);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool WriteProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, IntPtr sz, out IntPtr wr);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool VirtualProtectEx(IntPtr hp, IntPtr addr, IntPtr sz, uint np, out uint oldp);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static byte[] R(IntPtr hp, long a, int n){ var b=new byte[n]; IntPtr rd; if(!ReadProcessMemory(hp,(IntPtr)a,b,(IntPtr)n,out rd)) return null; return b; }
 public static bool W(IntPtr hp, long a, byte[] b){ IntPtr wr; return WriteProcessMemory(hp,(IntPtr)a,b,(IntPtr)b.Length,out wr); }
}
"@
$out=@()
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(!$g){ 'NO GameApp'; exit }
$out += "pid=$($g.Id) responding=$($g.Responding)"
$mods=@(); foreach($m in $g.Modules){ $mods += [pscustomobject]@{n=$m.ModuleName;p=$m.FileName;b=$m.BaseAddress.ToInt64();s=$m.ModuleMemorySize} }
function ModOf([long]$a){ foreach($m in $mods){ if($a -ge $m.b -and $a -lt ($m.b+$m.s)){ return ("{0}+0x{1:X}" -f $m.n,($a-$m.b)) } }; return ("0x{0:X}" -f $a) }
$tcm=$mods | Where-Object {$_.n -match 'tcmalloc|archhook'} | Select-Object -First 1
if(!$tcm){ 'NO tcmalloc module'; exit }
$hp=[HP2]::OpenProcess(0x1F0FFF,$false,$g.Id)
if($hp -eq [IntPtr]::Zero){ "OpenProcess failed err=$([Runtime.InteropServices.Marshal]::GetLastWin32Error())"; exit }
$tk=$mods | Where-Object {$_.n -ieq 'Top-Kart.dll'} | Select-Object -First 1
function RQ([long]$a){ return [BitConverter]::ToInt64([HP2]::R($hp,$a,8),0) }
$cg=RQ ($tk.b+0x2134038); $rnd=RQ ($cg+0x18); $dev=RQ ($rnd+0x210); $vt=RQ $dev
$out += ("tcm base=0x{0:X} cg=0x{1:X} rnd=0x{2:X} dev=0x{3:X} vt=0x{4:X}" -f $tcm.b,$cg,$rnd,$dev,$vt)
$hooks=@(@(17,'Present',0xc660),@(121,'PresentEx',0xc5d0),@(41,'BeginScene',0xc240),@(42,'EndScene',0xc1e0),@(43,'Clear',0xc140),@(47,'SetViewport',0xc6e0))
$names=@{}; $hooksDesired=@{}
foreach($h in $hooks){
  $idx=[int]$h[0]; $name=$h[1]; $rva=[long]$h[2]; $slot=$vt+$idx*8; $cur=RQ $slot; $want=$tcm.b+$rva; $names[$slot]=$name; $hooksDesired[$slot]=$want
  $out += ("before {0} idx{1} slot=0x{2:X} cur=0x{3:X} {4} want=0x{5:X} {6}" -f $name,$idx,$slot,$cur,(ModOf $cur),$want,(ModOf $want))
  if($cur -ne $want){
    $oldp=0; [HP2]::VirtualProtectEx($hp,[IntPtr]$slot,[IntPtr]8,0x40,[ref]$oldp)|Out-Null
    $w=[HP2]::W($hp,$slot,[BitConverter]::GetBytes([long]$want))
    $rb=RQ $slot
    $out += ("  write={0} err={1} readback=0x{2:X} {3}" -f $w,[Runtime.InteropServices.Marshal]::GetLastWin32Error(),$rb,(ModOf $rb))
  }
}
$sw=[Diagnostics.Stopwatch]::StartNew(); $changes=0
$last=@{}; foreach($k in $hooksDesired.Keys){ $last[$k]=RQ $k }
for($i=0;$i -lt 250;$i++){
  Start-Sleep -Milliseconds 20
  foreach($k in @($hooksDesired.Keys)){
    $v=RQ $k
    if($v -ne $last[$k]){ $changes++; $out += ("CHANGE t={0}ms {1} -> 0x{2:X} {3}" -f $sw.ElapsedMilliseconds,$names[$k],$v,(ModOf $v)); $last[$k]=$v }
  }
  if(($i % 50) -eq 49){
    $line="SAMPLE t=$($sw.ElapsedMilliseconds)ms"
    foreach($h in $hooks){ $slot=$vt+[int]$h[0]*8; $line += " $($h[1])=" + (ModOf (RQ $slot)) }
    $out += $line
  }
}
$out += "changes=$changes"
$out += 'FINAL:'; foreach($h in $hooks){ $slot=$vt+[int]$h[0]*8; $out += ("  {0} idx{1}=0x{2:X} {3}" -f $h[1],$h[0],(RQ $slot),(ModOf (RQ $slot))) }
[HP2]::CloseHandle($hp)|Out-Null
foreach($pair in @(@('C:\Windows\Temp\render.log','hot2_render.log'),@('C:\Windows\Temp\archhook.log','hot2_archhook.log'))){ Copy-Item -LiteralPath $pair[0] -Destination ('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\'+$pair[1]) -Force -ErrorAction SilentlyContinue }
$out | Set-Content -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\hot2_out.txt' -Encoding UTF8
$out
