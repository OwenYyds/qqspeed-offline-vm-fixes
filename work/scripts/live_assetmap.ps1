$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LAM {
 [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p);
 [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r);
 public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;}
}
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1
$hp=[LAM]::OpenProcess(0x410,$false,$g.Id)
$tk=$g.Modules|Where-Object ModuleName -ieq 'Top-Kart.dll'; $tb=$tk.BaseAddress.ToInt64()
$b=[LAM]::R($hp,$tb+0x2402e58,16); $beg=U64 $b 0; $end=U64 $b 8
"PID=$($g.Id) base=0x$($tb.ToString('X')) vec=0x$($beg.ToString('X'))..0x$($end.ToString('X')) n=$(if($end-ge$beg){($end-$beg)/8}else{-1})"
if($end -ge $beg -and $end-$beg -le 0x1000){
 $arr=[LAM]::R($hp,[long]$beg,[int]($end-$beg)); for($i=0;$i -lt $arr.Length;$i+=8){
  $p=U64 $arr $i; $o=[LAM]::R($hp,[long]$p,0x40); if(!$o){continue}
  $len=U64 $o 0x18; $sp=if($len -gt 15){U64 $o 0}else{$p}; $sn=[Math]::Min($len,128)
  $sb=[LAM]::R($hp,[long]$sp,[int]$sn); $s=if($sb){[Text.Encoding]::ASCII.GetString($sb)-replace '[^\x20-\x7e]','?'}else{'?'}
  "[$i/8] obj=0x$($p.ToString('X')) len=$len ptr=0x$((U64 $o 0x20).ToString('X')) str=[$s]"
 }
}
