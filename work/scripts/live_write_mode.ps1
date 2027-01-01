$Mode='Regist'
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class LWM {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint a,bool i,uint p);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool WriteProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr w);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool VirtualProtectEx(IntPtr h,IntPtr a,IntPtr n,uint p,out uint old);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
}
"@
$g=Get-Process -Name GameApp | Select-Object -First 1
$m=$g.Modules | Where-Object {$_.ModuleName -eq 'Top-Kart.dll'} | Select-Object -First 1
if(!$m){throw 'Top-Kart module not found'}
$base=[int64]$m.BaseAddress.ToInt64(); $addr=[IntPtr]($base+0x2402da0)
$h=[LWM]::OpenProcess(0x1F0FFF,$false,[uint32]$g.Id); if($h -eq [IntPtr]::Zero){throw "OpenProcess failed $([Runtime.InteropServices.Marshal]::GetLastWin32Error())"}
$before=New-Object byte[] 32; $r=[IntPtr]::Zero; [LWM]::ReadProcessMemory($h,$addr,$before,32,[ref]$r)|Out-Null
"pid=$($g.Id) base=0x$($base.ToString('X')) addr=0x$($addr.ToInt64().ToString('X')) before=$([BitConverter]::ToString($before))"
$bytes=[Text.Encoding]::ASCII.GetBytes($Mode+[char]0)
$old=0; $okp=[LWM]::VirtualProtectEx($h,$addr,[IntPtr]$bytes.Length,4,[ref]$old); $w=[IntPtr]::Zero; $okw=[LWM]::WriteProcessMemory($h,$addr,$bytes,$bytes.Length,[ref]$w)
$after=New-Object byte[] 32; [LWM]::ReadProcessMemory($h,$addr,$after,32,[ref]$r)|Out-Null
"write mode=[$Mode] protect=$okp/$old wrote=$okw/$($w.ToInt64()) after=$([BitConverter]::ToString($after)) text=[$([Text.Encoding]::ASCII.GetString($after).TrimEnd([char]0))]"
[LWM]::CloseHandle($h)|Out-Null
