$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LS {
 [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p);
 [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;}
}
"@
$g=Get-Process GameApp -EA SilentlyContinue|Sort StartTime -Desc|Select -First 1;if(!$g){'NO GameApp';exit}
$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll'|Select -First 1;if(!$tk){'NO TK';exit}
$b=$tk.BaseAddress.ToInt64();$h=[LS]::OpenProcess(0x410,$false,$g.Id)
function ReadM { param([long]$a,[int]$n) return [LS]::R($h,$a,$n) }
function Q([byte[]]$x,[int]$o){[BitConverter]::ToInt64($x,$o)}
function D([byte[]]$x,[int]$o){[BitConverter]::ToUInt32($x,$o)}
"pid=$($g.Id) base=0x$($b.ToString('X'))"
$rootb=ReadM ($b+0x2171380) 8;if(!$rootb){'root global read fail';exit};$root=Q $rootb 0;"root=0x$($root.ToString('X'))"
$rb=ReadM $root 0xc00;if(!$rb){'root read fail';exit}
"root vt=0x$((Q $rb 0).ToString('X')) c44=$($rb[0xc44]) f5f0=0x$((D $rb 0x5f0).ToString('X')) f76c=0x$((D $rb 0x76c).ToString('X'))"
foreach($f in 0xa40,0xa48,0xa50,0xa58,0xa60,0xa68,0xa70,0xa78,0xa80,0xa88,0xa90,0xa98){$v=Q $rb $f;"root+0x$('{0:X}' -f $f)=0x$($v.ToString('X'))"}
$beg=Q $rb 0xa68; $end=Q $rb 0xa70; "screen_vec=0x$($beg.ToString('X'))..0x$($end.ToString('X')) count=$([int](($end-$beg)/8))"
if($end-$beg -eq 8){$sb=ReadM $beg 0x100; "screen_vec_head=0x$((Q $sb 0).ToString('X'))"; $s=Q $sb 0; if($s -gt 0x10000) { $so=ReadM $s 0x180; if($so){"screen obj=0x$($s.ToString('X')) vt=0x$((Q $so 0).ToString('X'))"; $sp=Q $so 0x80; $sl=Q $so 0x90; $ss=ReadM $sp ([int]$sl+1); if($ss){"screen_name_len=$sl name=[$([Text.Encoding]::UTF8.GetString($ss))]"};for($i=0;$i -lt 0x180;$i+=8){"  +0x$('{0:X3}' -f $i)=0x$((Q $so $i).ToString('X'))"}}}}
[LS]::CloseHandle($h)|Out-Null
