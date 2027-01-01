Add-Type @"
using System; using System.Runtime.InteropServices;
public class WP2 {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint a, bool b, uint pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool WriteProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr written);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static ulong U64(IntPtr h, ulong addr){ byte[] b=new byte[8]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,8,out r)) return 0; return BitConverter.ToUInt64(b,0); }
 public static byte U8(IntPtr h, ulong addr){ byte[] b=new byte[1]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,1,out r)) return 0xFF; return b[0]; }
}
"@
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $g){ "no GameApp"; exit }
$mod = $g.Modules | Where-Object { $_.ModuleName -eq 'Top-Kart.dll' } | Select-Object -First 1
if(-not $mod){ "no Top-Kart"; exit }
$base = [uint64]$mod.BaseAddress.ToInt64()
$h=[WP2]::OpenProcess(0x38,$false,[uint32]$g.Id)
$global = $base + 0x2134038
$cgm = [WP2]::U64($h,$global)
"pid=$($g.Id) base=0x$($base.ToString('X')) g_pGameMain=0x$($cgm.ToString('X'))"
"before: +0x289=0x$([WP2]::U8($h,$cgm+0x289).ToString('X2')) +0x1290=0x$([WP2]::U8($h,$cgm+0x1290).ToString('X2'))"
$b=@([byte]1); $w=0
$ok=[WP2]::WriteProcessMemory($h,[IntPtr]([long]($cgm+0x289)),$b,1,[ref]$w)
"write289=$ok w=$w err=$([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
"after: +0x289=0x$([WP2]::U8($h,$cgm+0x289).ToString('X2'))"
Start-Sleep -Seconds 3
"after3s: +0x289=0x$([WP2]::U8($h,$cgm+0x289).ToString('X2'))"
[void][WP2]::CloseHandle($h)
"--- d3dcap.log tail"
if(Test-Path C:\Windows\Temp\d3dcap.log){ Get-Content C:\Windows\Temp\d3dcap.log -Tail 20 -Encoding UTF8 }
"--- archhook FrameUpdate/CALL tail"
if(Test-Path C:\Windows\Temp\archhook.log){ Select-String -Path C:\Windows\Temp\archhook.log -Pattern 'FrameUpdate|CGameMain::Msg' -Encoding UTF8 | Select-Object -Last 12 | ForEach-Object { $_.Line } }
"--- caps"
Get-ChildItem C:\Windows\Temp\game_cap_*.bmp -ErrorAction SilentlyContinue | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
