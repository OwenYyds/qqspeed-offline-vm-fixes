$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LIL { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}
function I32($b,$o){[BitConverter]::ToInt32($b,$o)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[LIL]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64();$rb=[LIL]::R($hp,$tb+0x2171380,8);$root=U64 $rb 0
"PID=$($g.Id) BASE=0x$($tb.ToString('X')) ROOT=0x$($root.ToString('X'))"
$stack=New-Object System.Collections.Stack;$stack.Push([pscustomobject]@{p=$root;d=0});$seen=New-Object 'System.Collections.Generic.HashSet[long]';$seq=0;$seenh=New-Object 'System.Collections.Generic.HashSet[long]'
while($stack.Count -gt 0){
 $it=$stack.Pop();$cp=[long]$it.p;$dep=[int]$it.d;if(!$seen.Add($cp)){continue};$h=[LIL]::R($hp,$cp,0xc88);if(!$h -or $h.Length -lt 0xc88){continue};$fl=U32 $h 0x5f0
 $beg=U64 $h 0x38;$end=U64 $h 0x40;$nk=if($end -gt $beg -and $end-$beg -lt 0x100000){[int](($end-$beg)/8)}else{0}
 $raw=[Text.Encoding]::ASCII.GetString($h,0x7c,96);$raw=$raw -replace '[^\x20-\x7e]','?';$nm=($raw -replace '[\x00-\x1f]',' ').Trim('?')
 for($i=0;$i -lt 8;$i++){$wp=U64 $h (0x200+$i*8);if($wp -and $seenh.Add([long]$wp)){ $w=[LIL]::R($hp,[long]$wp,0x40);if($w){$w10=U64 $w 0x10;$tvt=0;$ta=0;$st=0;$b9=0;$path='';if($w10){$t=[LIL]::R($hp,[long]$w10,0x120);if($t){$tvt=U64 $t 0;$ta=U64 $t 0x80;$st=I32 $t 0x78;$b9=$t[0xb9];$sp=U64 $t 0x10;$snq=U64 $t 0x20;if($sp -and $snq -gt 0 -and $snq -lt 512){$sb=[LIL]::R($hp,[long]$sp,[int]$snq);if($sb){$path=[Text.Encoding]::ASCII.GetString($sb)-replace '[^\x20-\x7e]','?'}}}}};"[LAYER seq$seq slot$i] wp=0x$($wp.ToString('X')) w10=0x$($w10.ToString('X')) tvtRVA=0x$(((long)$tvt-$tb).ToString('X')) t80=0x$($ta.ToString('X')) state=$st b9=$b9 path=[$path] widget=[$nm]"}}}
 $seq++;if($nk -gt 0){$arr=[LIL]::R($hp,[long]$beg,$nk*8);if($arr){for($i=$nk-1;$i -ge 0;$i--){$p=U64 $arr ($i*8);$stack.Push([pscustomobject]@{p=$p;d=$dep+1})}}}
}
