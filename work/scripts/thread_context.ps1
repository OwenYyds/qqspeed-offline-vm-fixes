Add-Type @"
using System; using System.Runtime.InteropServices;
public class TCX {
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenThread(uint access, bool inherit, uint tid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool GetThreadContext(IntPtr h, IntPtr ctx);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern IntPtr OpenProcess(uint a, bool b, uint pid);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static ulong U64(byte[] b,int off){ return BitConverter.ToUInt64(b,off); }
 public static ulong ReadU64(IntPtr h, ulong addr){ byte[] b=new byte[8]; IntPtr r; if(!ReadProcessMemory(h,(IntPtr)(long)addr,b,8,out r)) return 0; return BitConverter.ToUInt64(b,0); }
}
"@
$p=Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $p){ "NO GameApp"; exit }
$hp=[TCX]::OpenProcess(0x0410,$false,[uint32]$p.Id)
$mods=@(); foreach($m in $p.Modules){ $mods += [pscustomobject]@{name=$m.ModuleName; base=[uint64]$m.BaseAddress.ToInt64(); size=[uint64]$m.ModuleMemorySize} }
function Annot([uint64]$v){
  foreach($m in $mods){ if($v -ge $m.base -and $v -lt $m.base+$m.size){ return ("{0}+0x{1:X}" -f $m.name, ($v-$m.base)) } }
  return ""
}
$t=$p.Threads | Where-Object { $_.WaitReason -eq 'Suspended' } | Select-Object -First 1
if(-not $t){ "no suspended thread"; exit }
$th=[TCX]::OpenThread(0x004A,$false,[uint32]$t.Id)  # GET_CONTEXT|QUERY|SUSPEND_RESUME
$raw=[Runtime.InteropServices.Marshal]::AllocHGlobal(1280)
$addr=($raw.ToInt64()+15) -band (-16)
$buf=[IntPtr]::new($addr)
for($i=0;$i -lt 1280;$i++){ [Runtime.InteropServices.Marshal]::WriteByte($buf,$i,0) }
[Runtime.InteropServices.Marshal]::WriteInt32($buf,0x30,0x0010000B)
$ok=[TCX]::GetThreadContext($th,$buf)
$ctx=New-Object byte[] 1232; [Runtime.InteropServices.Marshal]::Copy($buf,$ctx,0,1232)
"tid=$($t.Id) GetContext=$ok err=$([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
"rax=0x{0:X} rcx=0x{1:X} rdx=0x{2:X} rbx=0x{3:X} rsp=0x{4:X} rbp=0x{5:X} rsi=0x{6:X} rdi=0x{7:X}" -f [TCX]::U64($ctx,0x78),[TCX]::U64($ctx,0x80),[TCX]::U64($ctx,0x88),[TCX]::U64($ctx,0x90),[TCX]::U64($ctx,0x98),[TCX]::U64($ctx,0xA0),[TCX]::U64($ctx,0xA8),[TCX]::U64($ctx,0xB0)
$rip=[TCX]::U64($ctx,0xF8); $rsp=[TCX]::U64($ctx,0x98)
"rip=0x$($rip.ToString('X')) $((Annot $rip)) rsp=0x$($rsp.ToString('X'))"
for($i=0;$i -lt 0x200;$i+=8){
  $v=[TCX]::ReadU64($hp,$rsp+$i)
  if($v -gt 0x10000){ $a=Annot $v; if($a -or $i -lt 0x80){ "stk+0x{0:X}: 0x{1:X} {2}" -f $i,$v,$a } }
}
[void][TCX]::CloseHandle($th); [void][TCX]::CloseHandle($hp)
