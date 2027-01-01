Add-Type @"
using System; using System.Runtime.InteropServices;
public class MEMR {
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint acc, bool inh, uint pid);
  [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, IntPtr size, out IntPtr read);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
  public static byte[] Read(IntPtr h, ulong addr, int n) {
    byte[] b = new byte[n]; IntPtr r;
    if (!ReadProcessMemory(h, new IntPtr((long)addr), b, new IntPtr(n), out r)) return null;
    return b;
  }
  public static string Hex(byte[] b) { if (b==null) return "READ_FAIL"; return BitConverter.ToString(b).Replace("-","").ToLower(); }
}
"@
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $gp) { 'NO GAMEAPP'; exit }
$mod = $gp.Modules | Where-Object { $_.ModuleName -eq 'Top-Kart.dll' } | Select-Object -First 1
if (-not $mod) { 'NO TOPKART'; exit }
$base = [uint64]$mod.BaseAddress.ToInt64()
"pid=$($gp.Id) tkbase=0x$($base.ToString('x'))"
$h = [MEMR]::OpenProcess(0x0410, $false, [uint32]$gp.Id)
if ($h -eq [IntPtr]::Zero) { 'OPEN_FAIL'; exit }
$lp = [uint64]4139248816
$b = [MEMR]::Read($h, $lp, 0x9000)
if ($b -eq $null) { 'READ_LP_FAIL'; [MEMR]::CloseHandle($h)|Out-Null; exit }
function U32($off) { [BitConverter]::ToUInt32($b, $off) }
function U16($off) { [BitConverter]::ToUInt16($b, $off) }
function I32($off) { [BitConverter]::ToInt32($b, $off) }
"lp=0x$($lp.ToString('x'))"
"type[+0x6b5c]=$(I32 0x6b5c)"
"uin[+0x6ba8]=$(U32 0x6ba8)"
"lev[+0x80bc]=$(I32 0x80bc)"
"f[+0x7f80]=$(U32 0x7f80)"
"f[+0x6aea]=$(U32 0x6aea)"
"f[+0x6ba0]=$(U32 0x6ba0)"
# scan for uin 10105 occurrences in object
$needle=[BitConverter]::GetBytes([uint32]10105)
$hits=@()
for($i=0;$i -lt $b.Length-4;$i++){ if($b[$i] -eq $needle[0] -and $b[$i+1] -eq $needle[1] -and $b[$i+2] -eq $needle[2] -and $b[$i+3] -eq $needle[3]){ $hits += ('0x{0:x}' -f $i) } }
"uin_hits=" + ($hits -join ',')
[MEMR]::CloseHandle($h) | Out-Null
'memread done'
