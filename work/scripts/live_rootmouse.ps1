$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LRM { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[LRM]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64();$rb=[LRM]::R($hp,$tb+0x2171380,8);$root=U64 $rb 0
"PID=$($g.Id) base=0x$($tb.ToString('X')) root=0x$($root.ToString('X'))"
$d=[LRM]::R($hp,$root+0xb00,0x90)
for($o=0;$o -lt $d.Length;$o+=8){"root+0x{0:X3}=0x{1:X16}" -f (0xb00+$o),(U64 $d $o)}
# Dump tree recursively. MSVC _Tree_node: left@0 right@8 parent@0x10 color/isnil@0x18, value pair@0x20; string@0x20 (char*@+0, len@+0x10, cap@+0x18), vector<int>@0x40 (begin,end,cap)
$head=U64 $d 0x18
if($head){
  $stack=New-Object System.Collections.Stack; $rootnode=U64 ([LRM]::R($hp,$head,0x20)) 0
  if($rootnode){$stack.Push([long]$rootnode)}
  $seen=New-Object 'System.Collections.Generic.HashSet[long]';$cnt=0
  while($stack.Count -gt 0){$p=[long]$stack.Pop();if(!$seen.Add($p)){continue};$n=[LRM]::R($hp,$p,0x58);if(!$n){continue};$left=U64 $n 0;$right=U64 $n 8;$isnil=$n[0x19];if($isnil){continue};$sl=[int](U64 $n 0x30);if($sl -gt 0x1000){$sl=0};$sp=U64 $n 0x20;$path='';if($sp -and $sl -gt 0){$sb=[LRM]::R($hp,[long]$sp,$sl);if($sb){$path=[Text.Encoding]::UTF8.GetString($sb)}};$vb=U64 $n 0x40;$ve=U64 $n 0x48;$vc=if($ve -gt $vb -and $ve-$vb -lt 0x1000){[int](($ve-$vb)/4)}else{0};$vals=@();if($vc -gt 0){$vv=[LRM]::R($hp,[long]$vb,$vc*4);if($vv){for($i=0;$i -lt $vc;$i++){$vals+=[BitConverter]::ToInt32($vv,$i*4)}}};"NODE[{0}] p=0x{1:X} left=0x{2:X} right=0x{3:X} path=[{4}] events=[{5}]" -f $cnt,$p,$left,$right,$path,($vals -join ',');$cnt++;if($right -and $right -ne $head){$stack.Push([long]$right)};if($left -and $left -ne $head){$stack.Push([long]$left)}}
  "TREE_COUNT=$cnt"
}
