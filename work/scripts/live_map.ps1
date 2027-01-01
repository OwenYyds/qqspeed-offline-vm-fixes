Add-Type @"
using System; using System.Runtime.InteropServices;
public class LUM { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
$g=Get-Process GameApp|Sort StartTime -Descending|Select -First 1;$hp=[LUM]::OpenProcess(0x410,$false,$g.Id);$mods=@($g.Modules)
function U64($b,$o){[BitConverter]::ToInt64($b,$o)}
function MN([long]$x){foreach($m in $mods){$s=$m.BaseAddress.ToInt64();if($x -ge $s -and $x -lt $s+$m.ModuleMemorySize){return "$($m.ModuleName)+0x$(($x-$s).ToString('X'))"}};return "0x$($x.ToString('X'))"}
"pid=$($g.Id)"
$vt=0x231D0090
$vb=[LUM]::R($hp,$vt,0x200);"G216BF50VT";for($k=0;$k -lt 0x200;$k+=8){$x=U64 $vb $k;if($x -gt 0x10000){"+0x$($k.ToString('X'))=$(MN $x)"}}
"G pointer fields";$ob=[LUM]::R($hp,0x231CBAA0,0x3d8);for($k=0;$k -lt 0x3d8;$k+=8){$x=U64 $ob $k;if($x -gt 0x100000000 -and $x -lt 0x7fffffffffff){"+0x$($k.ToString('X'))=$(MN $x)"}}
