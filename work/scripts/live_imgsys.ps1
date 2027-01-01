$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LIM { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
$g=Get-Process GameApp|Sort-Object WorkingSet64 -Descending|Select-Object -First 1;$hp=[LIM]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64()
$b=[LIM]::R($hp,$tb+0x21714d8,8);$m=U64 $b 0;"PID=$($g.Id) manager=0x$($m.ToString('X'))"
if($m){$d=[LIM]::R($hp,[long]$m,0x68);for($i=0;$i -lt 0x68;$i+=8){$v=U64 $d $i;"m+{0:X2}=0x{1:X16}" -f $i,$v}}
