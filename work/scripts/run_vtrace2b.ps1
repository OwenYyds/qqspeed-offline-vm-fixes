$rel = 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$host_share = '\\Mac\Home\Downloads\PJs\TXtrash\work\tests'
$dst = Join-Path $rel 'version.dll'
$out = 'C:\Windows\Temp\vtrace2.out'
$err = 'C:\Windows\Temp\vtrace2.err'
Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WClick {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EnumProc p, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  public static string ClickOne() {
    string res = "";
    EnumWindows((h,l) => {
      if(!IsWindowVisible(h)) return true;
      var c = new StringBuilder(64); GetClassName(h,c,64);
      var t = new StringBuilder(256); GetWindowText(h,t,256);
      if(c.ToString()=="#32770" && (t.ToString().IndexOf("version.dll", StringComparison.OrdinalIgnoreCase)>=0)) {
        uint pid; GetWindowThreadProcessId(h, out pid);
        EnumChildWindows(h,(ch,cl) => {
          var cc = new StringBuilder(64); GetClassName(ch,cc,64);
          var tt = new StringBuilder(64); GetWindowText(ch,tt,64);
          if(cc.ToString()=="Button" && (tt.ToString()=="OK"||tt.ToString()=="确定")) { PostMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero); res += "clicked hwnd="+h+" pid="+pid+" btn="+ch+" "; }
          return true;
        }, IntPtr.Zero);
        return false;
      }
      return true;
    }, IntPtr.Zero);
    return res;
  }
}
"@
Remove-Item $out,$err -ErrorAction SilentlyContinue
Get-Process vtrace,vtrace2 -ErrorAction SilentlyContinue | Stop-Process -Force
$argline = '"' + $dst + '"'
$p = Start-Process -FilePath (Join-Path $host_share 'vtrace2.exe') -ArgumentList $argline -WorkingDirectory $rel -RedirectStandardOutput $out -RedirectStandardError $err -PassThru -WindowStyle Hidden
"started pid=$($p.Id) at $(Get-Date -Format HH:mm:ss.fff)"
for($i=0;$i -lt 40;$i++){
  Start-Sleep -Milliseconds 400
  if($p.HasExited){ break }
  $r = [WClick]::ClickOne()
  if($r){ "t=$([math]::Round($i*0.4,1)) $r" }
}
if(-not $p.HasExited){ try { $p.Kill() } catch {}; "killed after timeout" } else { "exited code=$($p.ExitCode)" }
"--- out ---"; if(Test-Path $out){ Get-Content $out -Raw }
"--- err ---"; if(Test-Path $err){ Get-Content $err -Raw }
