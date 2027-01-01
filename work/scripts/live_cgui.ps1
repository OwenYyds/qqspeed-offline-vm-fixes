$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CG { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); }
"@
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[CG]::OpenProcess(0x410,$false,$g.Id);$a=[IntPtr]0x9979710;$b=New-Object byte[] 0x120;$r=[IntPtr]::Zero;$ok=[CG]::ReadProcessMemory($hp,$a,$b,$b.Length,[ref]$r);"pid=$($g.Id) ok=$ok read=$r";for($i=0;$i -lt $b.Length;$i+=16){$s=($b[$i..([Math]::Min($i+15,$b.Length-1))]|%{$_.ToString('X2')}) -join ' ';"+{0:X3} {1}" -f $i,$s};"b91=$($b[0x91]) b90=$($b[0x90])"
