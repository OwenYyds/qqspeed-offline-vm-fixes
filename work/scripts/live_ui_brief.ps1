$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LUB { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static bool R(IntPtr h,long a,byte[] b,int n){IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r);} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)};function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}
$g=Get-Process GameApp|Sort StartTime -Descending|Select -First 1;$hp=[LUB]::OpenProcess(0x410,$false,$g.Id);$tb=($g.Modules|? ModuleName -ieq 'Top-Kart.dll').BaseAddress.ToInt64()
$rb=New-Object byte[] 8;[void][LUB]::R($hp,$tb+0x2171380,$rb,8);$root=U64 $rb 0
$stack=New-Object System.Collections.Stack;$stack.Push(@($root,0));$seen=New-Object 'System.Collections.Generic.HashSet[long]';$all=0;$rows=@()
while($stack.Count -gt 0){$it=$stack.Pop();$cp=[long]$it[0];$dep=[int]$it[1];if(!$seen.Add($cp)){continue};$h=New-Object byte[] 0xc88;if(![LUB]::R($hp,$cp,$h,0xc88)){continue};$vt=(U64 $h 0)-$tb;$fl=U32 $h 0x5f0;$beg=U64 $h 0x38;$end=U64 $h 0x40;$nk=if($end -gt $beg -and $end-$beg -lt 0x100000){[int](($end-$beg)/8)}else{0};$raw=[Text.Encoding]::ASCII.GetString($h,0x7c,64);$nm=$raw -replace '[^\x20-\x7e]','?';$all++;if($dep -le 2 -or $nm -match 'Lobby|Menu|startmenu'){"[$all] d=$dep obj=0x$($cp.ToString('X')) vt=0x$($vt.ToString('X')) flags=0x$($fl.ToString('X')) f5f4=0x$((U32 $h 0x5f4).ToString('X')) f5f8=0x$((U32 $h 0x5f8).ToString('X')) kids=$nk name=[$nm]"};if($nk -gt 0){$arr=New-Object byte[] ($nk*8);if([LUB]::R($hp,[long]$beg,$arr,$nk*8)){for($i=$nk-1;$i -ge 0;$i--){$p=U64 $arr ($i*8);$stack.Push(@($p,$dep+1))}}}}
"TOTAL=$all pid=$($g.Id) root=0x$($root.ToString('X'))"
