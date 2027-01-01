$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LRN {
 [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint acc, bool inh, int pid);
 [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, int sz, out IntPtr rd);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static byte[] Read(IntPtr hp, long addr, int n){ var b=new byte[n]; IntPtr rd; if(!ReadProcessMemory(hp,(IntPtr)addr,b,n,out rd)) return null; return b; }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(!$g){'NO GameApp';exit}
$tk=$null; foreach($m in $g.Modules){if($m.ModuleName -ieq 'Top-Kart.dll'){$tk=$m;break}}
$tb=$tk.BaseAddress.ToInt64(); $hp=[LRN]::OpenProcess(0x0410,$false,$g.Id)
function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}
foreach($rva in 0x2152440,0x2152460,0x21524d0){
 $b=[LRN]::Read($hp,$tb+$rva,0x100)
 if(!$b){"rva=$('0x{0:X}' -f $rva) readfail";continue}
 $vt=[BitConverter]::ToInt64($b,0); $sp=[BitConverter]::ToInt64($b,8)
 $nb=if($sp -gt 0x10000){[LRN]::Read($hp,$sp,0x100)}else{$null}
 $sb=@(); if($nb){for($i=0;$i -lt $nb.Length;$i++){if($nb[$i]-eq 0){break};$sb+=$nb[$i]}}
 $hx=if($nb){[BitConverter]::ToString($nb[0..31])}else{''}
 "rva=$(('0x{0:X}' -f $rva)) vt=$(('0x{0:X}' -f $vt)) data=$(('0x{0:X}' -f $sp)) name=$([Text.Encoding]::ASCII.GetString([byte[]]$sb)) hex=$hx"
}
[LRN]::CloseHandle($hp)|Out-Null
