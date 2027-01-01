$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LMW {
 [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p);
 [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r);
 [DllImport("kernel32.dll")] public static extern bool WriteProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr w);
 public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;}
 public static bool W(IntPtr h,long a,byte[] b){IntPtr w;return WriteProcessMemory(h,(IntPtr)a,b,b.Length,out w);}
}
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}
$g=Get-Process GameApp|Sort StartTime -Descending|Select -First 1
$hp=[LMW]::OpenProcess(0x438,$false,$g.Id);$tk=$g.Modules|Where-Object ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64()
$rb=[LMW]::R($hp,$tb+0x2171380,8);if(!$rb){throw 'no uiroot'};$root=U64 $rb 0
$stack=New-Object System.Collections.Stack;$stack.Push($root)
$seen=New-Object 'System.Collections.Generic.HashSet[long]'
$changed=0;$visited=0;$errors=0;$rows=@()
while($stack.Count -gt 0){
 $cp=[long]$stack.Pop();if(!$seen.Add($cp)){continue}
 $h=[LMW]::R($hp,$cp,0xc88);if(!$h -or $h.Length -lt 0xc88){"SHORT obj=0x$($cp.ToString('X')) len=$($h.Length)";$errors++;continue};$visited++
 try{$vt=U64 $h 0;$old=U32 $h 0x5f0;$new=$old -bor 0x80}catch{"READERR obj=$($cp.ToString('X')) len=$($h.Length) type=$($h.GetType().FullName) msg=$($_.Exception.Message)";break}
 $row="obj=0x$($cp.ToString('X')) vtRva=0x$(($vt-$tk.BaseAddress.ToInt64()).ToString('X')) old=0x$($old.ToString('X')) new=0x$($new.ToString('X')) d720=0x$((U32 $h 0x720).ToString('X')) d770=0x$((U32 $h 0x770).ToString('X'))"
 if($old -ne $new){
   $nb=[BitConverter]::GetBytes([uint32]$new);if([LMW]::W($hp,$cp+0x5f0,$nb)){$changed++}else{$errors++;$row+=' WRITEFAIL'}
 }
 if($rows.Count -lt 30){$rows+=$row}
 $beg=U64 $h 0x38;$end=U64 $h 0x40
 if($end -gt $beg -and $end-$beg -lt 0x100000 -and (($end-$beg)%8) -eq 0){
   $raw=[LMW]::R($hp,[long]$beg,[int]($end-$beg));if($raw){for($i=0;$i -lt ($end-$beg)/8;$i++){ $p=U64 $raw ($i*8);if($p -ge 0x10000 -and $p -lt 0x0000800000000000){$stack.Push([long]$p)} }}
 }
}
"pid=$($g.Id) root=0x$($root.ToString('X')) visited=$visited changed=$changed errors=$errors remaining=$($stack.Count)"
$rows|ForEach-Object{$_}
