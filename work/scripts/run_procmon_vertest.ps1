$ErrorActionPreference='Continue'
$out='C:\Windows\Temp\procmon_run.out'; Remove-Item $out -ErrorAction SilentlyContinue
Add-Type -TypeDefinition @'
using System; using System.Text; using System.Runtime.InteropServices;
public class WClickP {
 [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
 [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 delegate bool EnumProc(IntPtr h, IntPtr l);
 public static int Click(){
  int n=0;
  EnumWindows((h,l)=>{
    if(!IsWindowVisible(h)) return true;
    var sb=new StringBuilder(256); GetWindowText(h,sb,256); string t=sb.ToString();
    if(t.IndexOf("version.dll",StringComparison.OrdinalIgnoreCase)<0 && t.IndexOf("Fatal Error",StringComparison.OrdinalIgnoreCase)<0) return true;
    var cb=new StringBuilder(128); GetClassName(h,cb,128); if(cb.ToString()!="#32770") return true;
    EnumChildWindows(h,(c,l2)=>{ var cs=new StringBuilder(128); GetClassName(c,cs,128); var tx=new StringBuilder(128); GetWindowText(c,tx,128); string cn=cs.ToString(), tt=tx.ToString(); if(cn=="Button" && (tt=="OK"||tt=="确定")){ PostMessage(c,0x00F5,IntPtr.Zero,IntPtr.Zero); n++; } return true; },IntPtr.Zero);
    return true;
  },IntPtr.Zero);
  return n;
 }
}
'@
$pm='\\Mac\Home\Downloads\PJs\TXtrash\work\tools\procmon\Procmon64a.exe'
$vt='\\Mac\Home\Downloads\PJs\TXtrash\work\tests\vertest.exe'
$dll='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\version.dll'
& 'C:\Windows\System32\taskkill.exe' /f /im Procmon64a.exe 2>$null | Out-Null
Start-Sleep -Milliseconds 500
$pml='C:\Windows\Temp\vtest.pml'; Remove-Item $pml -ErrorAction SilentlyContinue
Start-Process -FilePath $pm -ArgumentList "/AcceptEula /Quiet /Minimized /BackingFile $pml" | Out-Null
Start-Sleep -Seconds 3
"procmon running: " + [bool](Get-Process Procmon64a -ErrorAction SilentlyContinue) | Add-Content $out
$o='C:\Windows\Temp\vertest.out'; Remove-Item $o -ErrorAction SilentlyContinue
$p=Start-Process -FilePath $vt -ArgumentList ('"'+$dll+'"') -RedirectStandardOutput $o -PassThru -WindowStyle Hidden
$sw=[Diagnostics.Stopwatch]::StartNew(); $clicks=0
while(-not $p.HasExited -and $sw.Elapsed.TotalSeconds -lt 12){ $clicks += [WClickP]::Click(); Start-Sleep -Milliseconds 200 }
"vertest exited=" + $p.HasExited + " clicks=$clicks ms=" + $sw.ElapsedMilliseconds | Add-Content $out
Start-Sleep -Seconds 2
& $pm /Terminate | Out-Null
Start-Sleep -Seconds 2
"pml exists: " + (Test-Path $pml) + " size=" + (Get-Item $pml -ErrorAction SilentlyContinue).Length | Add-Content $out
$csv='C:\Windows\Temp\vtest.csv'; Remove-Item $csv -ErrorAction SilentlyContinue
Start-Process -FilePath $pm -ArgumentList "/AcceptEula /OpenLog $pml /SaveAs $csv" -Wait -WindowStyle Hidden | Out-Null
Start-Sleep -Seconds 1
"csv exists: " + (Test-Path $csv) + " size=" + (Get-Item $csv -ErrorAction SilentlyContinue).Length | Add-Content $out
if(Test-Path $o){ Get-Content $o | Add-Content $out }
Get-Content $out
