$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LAM2 { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[LAM2]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64();$b=[LAM2]::R($hp,$tb+0x2402e18,0x60)
"PID=$($g.Id) base=0x$($tb.ToString('X'))"
for($i=0;$i -lt $b.Length;$i+=8){$v=[BitConverter]::ToUInt64($b,$i);$q=if($v -ge 0x10000 -and $v -lt 0x7fffffffffff){$x=[LAM2]::R($hp,[long]$v,0x30);if($x){($x|%{$_.ToString('X2')}) -join ''}else{'<unreadable>'}}else{''}; "RVA +0x2402e{0:X2} = 0x{1:X16} {2}" -f (0x18+$i),$v,$q}
