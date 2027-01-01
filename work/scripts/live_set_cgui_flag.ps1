$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CGW { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool WriteProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr w); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); }
"@
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[CGW]::OpenProcess(0x428,$false,$g.Id);$a=[IntPtr](0x9979710+0x91);$b=New-Object byte[] 1;$b[0]=1;$w=[IntPtr]::Zero;$ok=[CGW]::WriteProcessMemory($hp,$a,$b,1,[ref]$w);$q=New-Object byte[] 4;$r=[IntPtr]::Zero;$ok2=[CGW]::ReadProcessMemory($hp,[IntPtr]0x9979710,$q,4,[ref]$r);"pid=$($g.Id) write=$ok wrote=$w readback90to93=$($q[0..3] -join ',')"
