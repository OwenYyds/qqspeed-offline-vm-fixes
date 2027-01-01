Add-Type @"
using System; using System.Runtime.InteropServices;
public class LUF { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
$g=Get-Process GameApp|Sort StartTime -Descending|Select -First 1;$hp=[LUF]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64()
function U64($b,$o){[BitConverter]::ToInt64($b,$o)}
function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}
"pid=$($g.Id) ws=$([math]::Round($g.WorkingSet64/1MB))MB"
foreach($rva in 0x2403550,0x2403550,0x2403ba0,0x216bf50,0x216c2c8,0x2171380,0x24048e8,0x21712f8){$b=[LUF]::R($hp,$tb+$rva,8);$v=if($b){U64 $b 0}else{-1};"G+0x$($rva.ToString('X'))=0x$($v.ToString('X'))"}

$mb=[LUF]::R($hp,$tb+0x2403550,8);if($mb){$mo=U64 $mb 0;$ob=[LUF]::R($hp,$mo,0x130);if($ob){"mgr=0x$($mo.ToString('X')) vt=0x$((U64 $ob 0).ToString('X'))";foreach($off in 0xc8,0xd0,0xd8,0xe0,0xe8,0xf0,0xf8,0x100,0x108,0x110,0x118){"  +0x$($off.ToString('X')) q=0x$((U64 $ob $off).ToString('X'))"}}}
$ub=[LUF]::R($hp,$tb+0x2171380,8);if($ub){$ui=U64 $ub 0;$arr=[LUF]::R($hp,$ui+0x38,0x48);$beg=U64 $arr 0;$end=U64 $arr 8;"uiroot=0x$($ui.ToString('X')) beg=0x$($beg.ToString('X')) end=0x$($end.ToString('X')) n=$(($end-$beg)/8)";$raw=[LUF]::R($hp,$beg,$end-$beg);$out='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live_ui_children.bin';$fs=[System.IO.File]::Create($out);$bw=New-Object System.IO.BinaryWriter($fs);$bw.Write([int]($end-$beg)/8);for($i=0;$i -lt ($end-$beg)/8;$i++){$cp=U64 $raw ($i*8);$bw.Write([uint64]$cp);if($cp -ne 0){$h=[LUF]::R($hp,$cp,0xc88);if($h){$bw.Write($h)}else{$bw.Write((New-Object byte[] 0xc88))}}};$bw.Close();$fs.Close();"dumped $out"
}
