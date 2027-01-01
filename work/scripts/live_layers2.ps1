$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LUD { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}
function I32($b,$o){[BitConverter]::ToInt32($b,$o)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1
$hp=[LUD]::OpenProcess(0x410,$false,$g.Id)
$tk=$g.Modules|Where-Object ModuleName -ieq 'Top-Kart.dll'
$tb=$tk.BaseAddress.ToInt64()
$rb=[LUD]::R($hp,$tb+0x2171380,8); $root=U64 $rb 0
"PID=$($g.Id) BASE=0x$($tb.ToString('X')) ROOT=0x$($root.ToString('X'))"
$stack=New-Object System.Collections.Stack
$stack.Push([pscustomobject]@{p=$root;d=0})
$seen=New-Object 'System.Collections.Generic.HashSet[long]'
$seq=0
$seenh=New-Object 'System.Collections.Generic.HashSet[long]'
while($stack.Count -gt 0){
  $it=$stack.Pop(); $cp=[long]$it.p; $dep=[int]$it.d
  if(!$seen.Add($cp)){continue}
  $h=[LUD]::R($hp,$cp,0xc88); if(!$h -or $h.Length -lt 0xc88){continue}
  $vt=U64 $h 0; $vr=$vt-$tb
  $fl=U32 $h 0x5f0; $f5=U32 $h 0x5d4; $f7=U32 $h 0x770
  $b28=$h[0x28]; $b844=$h[0x844]; $b76c=$h[0x76c]; $d20=[BitConverter]::ToDouble($h,0x20)
  $pb0=U64 $h 0xb0; $p318=U64 $h 0x318; $p2d8=U64 $h 0x2d8; $p2e8=U64 $h 0x2e8; $p2e0=U64 $h 0x2e0; $p2f0=U64 $h 0x2f0; $p2f8=U64 $h 0x2f8
  $lm=0; for($i=0;$i -lt 8;$i++){if((U64 $h (0x258+$i*8)) -ne 0){$lm=$lm -bor (1 -shl $i)}}
  $r0=I32 $h 0x96c; $r1=I32 $h 0x970; $r2=I32 $h 0x974; $r3=I32 $h 0x978
  $raw=[Text.Encoding]::ASCII.GetString($h,0x7c,96); $raw=$raw -replace '[^\x20-\x7e]','?'; $raw=$raw.Trim('?')
  $nm=($raw -replace '[\x00-\x1f]',' ').Trim()
  $beg=U64 $h 0x38; $end=U64 $h 0x40
  $nk=if($end -gt $beg -and $end-$beg -lt 0x100000){[int](($end-$beg)/8)}else{0}
  "[{0:D4}] d={1} obj=0x{2:X} vt=0x{3:X} fl={4:X} f5d4={5:X} f770={6:X} b28={7} b844={8} b76c={18} d20={19:G4} b0=0x{9:X} p318=0x{10:X} p2d8=0x{23:X} p2e8=0x{24:X} p2e0=0x{20:X} p2f0=0x{21:X} p2f8=0x{22:X} lm={11:X2} rect={12},{13},{14},{15} kids={16} name=[{17}]" -f $seq,$dep,$cp,$vr,$fl,$f5,$f7,$b28,$b844,$pb0,$p318,$lm,$r0,$r1,$r2,$r3,$nk,$nm,$b76c,$d20,$p2e0,$p2f0,$p2f8,$p2d8,$p2e8
  for($idx=0;$idx -lt 8;$idx++){
    $which="S$idx"
    $wp=U64 $h (0x200+$idx*8)
    if($wp -and $seenh.Add([long]$wp)){
      $w=[LUD]::R($hp,[long]$wp,0x40)
      if($w){
        $wvt=U64 $w 0; $w10=U64 $w 0x10; $w8=U64 $w 0x8; $w1c=$w[0x1c]
        $ta=0; $tw=0; $th=0; $ti=0; $t20=0; $tvt=0; $st=0; $b9=0; $d88=0; $d8c=0; $d98=0; $d9c=0; $hs=''; $path=''
        if($w10){$t=[LUD]::R($hp,[long]$w10,0x120); if($t){$tvt=U64 $t 0; $tw=U32 $t 0x90; $th=U32 $t 0x94; $ti=U32 $t 0xa0; $ta=U64 $t 0x80; $st=I32 $t 0x78; $b9=$t[0xb9]; $d88=U32 $t 0x88; $d8c=U32 $t 0x8c; $d98=U32 $t 0x98; $d9c=U32 $t 0x9c; $hs=[BitConverter]::ToString($t,0x10,0x30); $sp=U64 $t 0x10; $snq=U64 $t 0x20; if($sp -and $snq -gt 0 -and $snq -lt 512){$sb=[LUD]::R($hp,[long]$sp,[int]$snq); if($sb){$path=[Text.Encoding]::ASCII.GetString($sb)-replace '[^\x20-\x7e]','?'}}}}
        "[IMG $which seq$seq] wp=0x{0:X} wvtRVA=0x{1:X} w8=0x{2:X} w10=0x{3:X} b1c={4} tvt=0x{5:X} t80=0x{6:X} w90={7} w94={8} wa0={9} state={10} b9={11} d88={12} d8c={13} d98={14} d9c={15} strhex={16} path=[{17}]" -f $wp,($wvt-$tb),$w8,$w10,$w1c,$tvt,$ta,$tw,$th,$ti,$st,$b9,$d88,$d8c,$d98,$d9c,$hs,$path
      }
    }
  }
  $seq++
  if($nk -gt 0){$arr=[LUD]::R($hp,[long]$beg,$nk*8); if($arr){for($i=$nk-1;$i -ge 0;$i--){$p=U64 $arr ($i*8); $stack.Push([pscustomobject]@{p=$p;d=$dep+1})}}}
}
