$p=Get-Process GameApp | Sort-Object StartTime -Descending | Select-Object -First 1
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text;
public class R64 { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr g); [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h); public static string R(int pid,long a,int n){var h=OpenProcess(0x410,false,pid);var b=new byte[n];IntPtr g;bool ok=ReadProcessMemory(h,new IntPtr(a),b,n,out g);CloseHandle(h);return ok?BitConverter.ToString(b).Replace("-"," "):"FAIL";}}
'@
$path=$p.Modules | Where-Object {$_.ModuleName -eq 'Top-Kart.dll'} | Select-Object -First 1
"pid=$($p.Id) base=0x$('{0:X}' -f $path.BaseAddress.ToInt64())"
foreach($rva in 0xdbcec0,0xdbd540,0xdbd550){"rva=0x$('{0:X}' -f $rva) "+[R64]::R($p.Id,$path.BaseAddress.ToInt64()+$rva,24)}
