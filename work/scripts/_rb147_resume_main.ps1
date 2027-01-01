Add-Type @"
using System; using System.Runtime.InteropServices;
public class W32R {
  [DllImport("kernel32.dll")] public static extern uint ResumeThread(IntPtr h);
  [DllImport("kernel32.dll")] public static extern IntPtr OpenThread(uint access, bool inherit, uint tid);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
}
"@
function StreamLen($path){ try { $fs=[IO.File]::Open($path,'Open','Read','ReadWrite'); $l=$fs.Length; $fs.Close(); return $l } catch { return -1 } }
$p=Get-Process GameApp
'before: resp=' + $p.Responding + ' cpu=' + $p.CPU + ' ws=' + [int]($p.WorkingSet64/1MB)
'gp_before=' + (StreamLen 'C:\Windows\Temp\game_plain.log') + ' ah_before=' + (StreamLen 'C:\Windows\Temp\archhook.log')
$ht=[W32R]::OpenThread(0x0002,$false,10616)
if($ht -ne [IntPtr]::Zero){
  $r=[W32R]::ResumeThread($ht); "ResumeThread -> $r"
  [W32R]::CloseHandle($ht) | Out-Null
} else { 'OpenThread failed' }
Start-Sleep -Seconds 4
$p.Refresh()
'after4s: resp=' + $p.Responding + ' cpu=' + $p.CPU + ' ws=' + [int]($p.WorkingSet64/1MB) + ' threads=' + $p.Threads.Count
$t = $p.Threads | Where-Object { $_.Id -eq 10616 }
if($t){ 'tid10616 state=' + $t.ThreadState + ' wr=' + $t.WaitReason + ' cpu=' + [int]$t.TotalProcessorTime.TotalSeconds } else { 'tid10616 gone' }
Start-Sleep -Seconds 12
$p.Refresh()
'after16s: resp=' + $p.Responding + ' cpu=' + $p.CPU + ' ws=' + [int]($p.WorkingSet64/1MB)
'gp_after=' + (StreamLen 'C:\Windows\Temp\game_plain.log') + ' ah_after=' + (StreamLen 'C:\Windows\Temp\archhook.log')
