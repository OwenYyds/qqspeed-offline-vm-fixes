$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LTW { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}
$g=Get-Process GameApp|Sort StartTime -Descending|Select -First 1;$hp=[LTW]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64();$rb=[LTW]::R($hp,$tb+0x2171380,8);$root=U64 $rb 0
$stack=New-Object System.Collections.Stack;$stack.Push([pscustomobject]@{p=$root;d=0});$seen=New-Object 'System.Collections.Generic.HashSet[long]';$seq=0
while($stack.Count -gt 0){$it=$stack.Pop();$cp=[long]$it.p;$dep=[int]$it.d;if(!$seen.Add($cp)){continue};$h=[LTW]::R($hp,$cp,0xc88);if(!$h -or $h.Length -lt 0xc88){continue};$vt=U64 $h 0;$vr=$vt-$tb;$fl=U32 $h 0x5f0;$beg=U64 $h 0x38;$end=U64 $h 0x40;$nk=if($end -gt $beg -and $end-$beg -lt 0x100000){[int](($end-$beg)/8)}else{0};$raw=[Text.Encoding]::ASCII.GetString($h,0x7c,64);$nm=$raw -replace '[^\x20-\x7e]','?';"[{0:D3}] d={1} obj=0x{2:X} vt=0x{3:X} flags=0x{4:X} kids={5} name=[{6}]" -f $seq,$dep,$cp,$vr,$fl,$nk,$nm;$seq++;if($nk -gt 0){$arr=[LTW]::R($hp,[long]$beg,$nk*8);for($i=$nk-1;$i -ge 0;$i--){$p=U64 $arr ($i*8);$stack.Push([pscustomobject]@{p=$p;d=$dep+1})}}}
