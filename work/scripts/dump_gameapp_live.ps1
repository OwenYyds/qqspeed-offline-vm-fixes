$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class DumpMod {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint acc, bool inh, int pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, int sz, out IntPtr rd);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(!$g){ 'NO GameApp'; exit }
"pid=$($g.Id)"
$m=$g.Modules | Where-Object { $_.ModuleName -ieq 'GameApp.exe' } | Select-Object -First 1
if(!$m){ 'NO module'; exit }
$sz=[int]$m.ModuleMemorySize; $base=$m.BaseAddress.ToInt64(); "base=0x$($base.ToString('X')) size=0x$($sz.ToString('X'))"
$hp=[DumpMod]::OpenProcess(0x0410,$false,$g.Id); "hp=0x$($hp.ToInt64().ToString('X')) err=$([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
if($hp -eq [IntPtr]::Zero){ exit }
$buf=New-Object byte[] $sz; $okc=0; $bad=0; $rdtot=0
for($off=0;$off -lt $sz;$off+=0x1000){
 $n=[Math]::Min(0x1000,$sz-$off); $tmp=New-Object byte[] $n; $rd=[IntPtr]::Zero
 $ok=[DumpMod]::ReadProcessMemory($hp,[IntPtr]($base+$off),$tmp,$n,[ref]$rd)
 if($ok -and $rd.ToInt64() -eq $n){ [Array]::Copy($tmp,0,$buf,$off,$n); $okc++; $rdtot+=$n }
 else { $bad++; if($bad -le 8){ "bad page 0x$($off.ToString('X')) err=$([Runtime.InteropServices.Marshal]::GetLastWin32Error()) rd=$($rd.ToInt64())" } }
}
"okpages=$okc badpages=$bad read=$rdtot"
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live23_GameApp_mem.bin',$buf); 'written'
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live23_process.txt',[Text.Encoding]::UTF8.GetBytes(($g | Format-List * | Out-String)))
[DumpMod]::CloseHandle($hp)|Out-Null
