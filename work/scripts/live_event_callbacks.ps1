$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LEC { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}
function SStr($hp,$nodeAddr,$node,$off){$l=[int](U64 $node ($off+0x10));if($l -le 0 -or $l -gt 1024){return ''};$p=U64 $node $off;if($l -gt 15){$p=U64 $node $off}else{$p=$nodeAddr+$off};$sb=[LEC]::R($hp,[long]$p,$l);if(!$sb){return ''};return [Text.Encoding]::UTF8.GetString($sb)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[LEC]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64()
"PID=$($g.Id) base=0x$($tb.ToString('X'))"
$gp=[LEC]::R($hp,$tb+0x21891e0,8);$head=U64 $gp 0;"global_ptr=0x$($head.ToString('X'))"
if($head){$hb=[LEC]::R($hp,[long]$head,0x20);$root=U64 $hb 8;"head.left=0x$((U64 $hb 0).ToString('X')) head.right=0x$($root.ToString('X'))";$stack=New-Object System.Collections.Stack;$stack.Push([long]$root)|Out-Null;$seen=New-Object 'System.Collections.Generic.HashSet[long]';$cnt=0;$tot=0
while($stack.Count -gt 0){$p=[long]$stack.Pop();if(!$seen.Add($p)){continue};$n=[LEC]::R($hp,$p,0x50);if(!$n){continue};if($n[0x19] -ne 0){continue};$left=U64 $n 0;$right=U64 $n 8;$key=SStr $hp $p $n 0x20;$bh=U64 $n 0x40;$cb=0;$names=@();if($bh){$cur=U64 ([LEC]::R($hp,[long]$bh,8)) 0;$s2=New-Object 'System.Collections.Generic.HashSet[long]';while($cur -and $cur -ne $bh -and $s2.Add([long]$cur)){$e=[LEC]::R($hp,[long]$cur,0x40);if(!$e){break};$cb++;$nm=SStr $hp $cur $e 0x18;$st=U64 $e 0x10;$names+=("$nm@0x$($st.ToString('X'))/dis=$($e[0x38])");$cur=U64 $e 0};};"EVT[{0}] node=0x{1:X} key=[{2}] bucket=0x{3:X} callbacks={4} {5}" -f $cnt,$p,$key,$bh,$cb,($names -join ' | ');$tot+=$cb;$cnt++;if($right -and $right -ne $head){$stack.Push([long]$right)|Out-Null};if($left -and $left -ne $head){$stack.Push([long]$left)|Out-Null}}
"TOTAL_EVENTS=$cnt TOTAL_CALLBACKS=$tot"}
