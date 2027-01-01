$game = 'C:\Games\QQSpeed\QQ飞车单机版'
$rel = Join-Path $game 'Releasephysx27_64'
$host_share = '\\Mac\Home\Downloads\PJs\TXtrash\work\tests'
$out = 'C:\Windows\Temp\vertest.out'
$err = 'C:\Windows\Temp\vertest.err'
Add-Type -TypeDefinition @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class VWin {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EnumProc p, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr p);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  public static string Text(IntPtr h){ var sb=new StringBuilder(2048); GetWindowText(h,sb,2048); return sb.ToString(); }
  public static string Cls(IntPtr h){ var sb=new StringBuilder(256); GetClassName(h,sb,256); return sb.ToString(); }
  public static List<string> List(){
    var res=new List<string>();
    EnumWindows((h,l)=>{
      if(!IsWindowVisible(h)) return true;
      string t=Text(h), c=Cls(h); uint pid; GetWindowThreadProcessId(h, out pid);
      if(c=="#32770" || t.IndexOf("version",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Error",StringComparison.OrdinalIgnoreCase)>=0) {
        var texts=new List<string>(); var btns=new List<IntPtr>();
        EnumChildWindows(h,(ch,l2)=>{ string ct=Text(ch), cc=Cls(ch); if(ct.Length>0 && texts.Count<8) texts.Add(ct.Replace("\r"," ").Replace("\n"," ")); if(cc=="Button") btns.Add(ch); return true; },IntPtr.Zero);
        res.Add(string.Format("{0}|{1}|{2}|{3}|{4}", h.ToInt64(), pid, t, c, string.Join(" / ", texts)));
      }
      return true;
    }, IntPtr.Zero);
    return res;
  }
  public static int Click(){
    int n=0;
    EnumWindows((h,l)=>{
      if(!IsWindowVisible(h)) return true;
      string t=Text(h), c=Cls(h); if(c!="#32770") return true;
      if(t.IndexOf("version.dll",StringComparison.OrdinalIgnoreCase)<0) return true;
      IntPtr btn=IntPtr.Zero;
      EnumChildWindows(h,(ch,l2)=>{ if(Cls(ch)=="Button"){ string ct=Text(ch); if(ct=="OK"||ct=="确定"){ PostMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero); btn=ch; } } return true; },IntPtr.Zero);
      if(btn!=IntPtr.Zero){
        SetForegroundWindow(h);
        uint pid; uint tid=GetWindowThreadProcessId(h, out pid);
        AttachThreadInput(GetCurrentThreadId(), tid, true);
        SetForegroundWindow(h);
        keybd_event(0x0D,0,0,UIntPtr.Zero); keybd_event(0x0D,0,2,UIntPtr.Zero);
        AttachThreadInput(GetCurrentThreadId(), tid, false);
        n++;
      }
      return true;
    }, IntPtr.Zero);
    return n;
  }
}
"@
Get-Process -Name GameApp,ACE-Helper,'点这个 别乱点',QQSpeedLauncher,vertest -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill(); "stopped $($_.ProcessName) pid=$($_.Id)" } catch {} }
Start-Sleep -Milliseconds 600
$orig = 'C:\Games\QQSpeed\backup\version.dll.orig'
$dst = Join-Path $rel 'version.dll'
Copy-Item -LiteralPath $orig -Destination $dst -Force
$h = Get-FileHash -LiteralPath $dst -Algorithm SHA256
"version.dll restored size=$((Get-Item -LiteralPath $dst).Length) sha=$($h.Hash)"
Remove-Item $out,$err -ErrorAction SilentlyContinue
$p = Start-Process -FilePath (Join-Path $host_share 'vertest.exe') -ArgumentList ('"' + $dst + '"') -WorkingDirectory $rel -RedirectStandardOutput $out -RedirectStandardError $err -PassThru
"started vertest pid=$($p.Id) at $(Get-Date -Format HH:mm:ss.fff)"
for($i=0;$i -lt 6;$i++){
  Start-Sleep -Milliseconds 500
  $wins = [VWin]::List()
  "t+$($i*0.5+0.5)s pid=$($p.Id) exited=$($p.HasExited) wins=$($wins.Count) :: $($wins -join ' ## ')"
}
"clicked=$([VWin]::Click())"
Start-Sleep -Milliseconds 1500
$wins2 = [VWin]::List()
"after click pid=$($p.Id) exited=$($p.HasExited) wins=$($wins2.Count) :: $($wins2 -join ' ## ')"
if(-not $p.HasExited){ Start-Sleep -Seconds 2 }
"final exited=$($p.HasExited)"
if(Test-Path $out){ "--- stdout ---"; Get-Content $out -Raw }
if(Test-Path $err){ "--- stderr ---"; Get-Content $err -Raw }
Get-WinEvent -FilterHashtable @{LogName='System';Id=26;StartTime=(Get-Date).AddMinutes(-2)} -ErrorAction SilentlyContinue | Select-Object -First 4 | ForEach-Object { "POPUP $($_.TimeCreated.ToString('HH:mm:ss')) $($_.Message)" }
