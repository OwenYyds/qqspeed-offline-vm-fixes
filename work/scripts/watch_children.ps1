$Watch = 14
$ErrorActionPreference = 'Continue'
$log = 'C:\Windows\Temp\archhook.log'
$game = 'C:\Games\QQSpeed\QQ飞车单机版'
$host_share = '\\Mac\Home\Downloads\PJs\TXtrash\work\tests'
Add-Type -TypeDefinition @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class WinProbe2 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EnumProc p, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static string Text(IntPtr h){ var sb=new StringBuilder(1024); GetWindowText(h,sb,1024); return sb.ToString(); }
  public static string Cls(IntPtr h){ var sb=new StringBuilder(256); GetClassName(h,sb,256); return sb.ToString(); }
  public static List<string> Dialogs() {
    var res=new List<string>();
    EnumWindows((h,l)=>{
      if(!IsWindowVisible(h)) return true;
      string t=Text(h), c=Cls(h);
      if(c=="#32770" && (t.IndexOf("version.dll",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Fatal Error",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Application Error",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Warning",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("ACE Center",StringComparison.OrdinalIgnoreCase)>=0)) {
        uint pid; GetWindowThreadProcessId(h, out pid);
        var texts=new List<string>(); EnumChildWindows(h,(ch,l2)=>{ string ct=Text(ch); if(ct.Length>0 && texts.Count<8) texts.Add(ct.Replace("\r"," ").Replace("\n"," ")); return true; },IntPtr.Zero);
        res.Add(string.Format("{0}|{1}|{2}|{3}|{4}", h.ToInt64(), pid, t, c, string.Join(" / ", texts)));
      }
      return true;
    }, IntPtr.Zero);
    return res;
  }
  public static int Dismiss(string titlePart) {
    int n=0;
    EnumWindows((h,l)=>{
      if(!IsWindowVisible(h)) return true;
      string t=Text(h), c=Cls(h);
      if(c!="#32770") return true;
      bool match = (titlePart=="*") || (t.IndexOf(titlePart,StringComparison.OrdinalIgnoreCase)>=0);
      if(!match) return true;
      EnumChildWindows(h,(ch,l2)=>{ if(Cls(ch)=="Button"){ string ct=Text(ch); if(ct=="OK"||ct=="确定"){ PostMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero); n++; } } return true; },IntPtr.Zero);
      return true;
    }, IntPtr.Zero);
    return n;
  }
}
"@
Get-Process -Name GameApp,ACE-Helper,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill(); "stopped $($_.ProcessName) pid=$($_.Id)" } catch {} }
Start-Sleep -Milliseconds 500
Copy-Item (Join-Path $host_share 'libtcmalloc_minimal_hook.dll') 'C:\Windows\System32\libtcmalloc_minimal.dll' -Force
if (Test-Path $log) { Remove-Item $log -Force }
$known = @{}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | ForEach-Object { $known[[int]$_.ProcessId] = 1 }
$launcher = Join-Path $game '点这个 别乱点.exe'
$p = Start-Process -FilePath $launcher -WorkingDirectory $game -PassThru
"launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss.fff')"
$seenDlg=@{}; $dismissed=0
$sw=[Diagnostics.Stopwatch]::StartNew()
while($sw.Elapsed.TotalSeconds -lt $Watch){
  Start-Sleep -Milliseconds 150
  $procs = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue
  foreach($pr in $procs){
    $id=[int]$pr.ProcessId
    if(-not $known.ContainsKey($id)){
      $known[$id]=1
      $n=$pr.Name
      if($n -match 'ACE|Helper|SGuard|GameApp|点这个|点我|WerFault|conhost|cmd|powershell|Uninstaller|service|Service'){
        $ct = if($pr.CommandLine){ if($pr.CommandLine.Length -gt 240){$pr.CommandLine.Substring(0,240)}else{$pr.CommandLine} } else { '' }
        "NEWPROC +$([math]::Round($sw.Elapsed.TotalSeconds,2))s pid=$id ppid=$($pr.ParentProcessId) name=$n cmd=[$ct]"
      }
    }
  }
  foreach($d in [WinProbe2]::Dialogs()){
    $parts=$d.Split('|'); $key=$parts[0]
    if(-not $seenDlg.ContainsKey($key)){ $seenDlg[$key]=1; "DIALOG +$([math]::Round($sw.Elapsed.TotalSeconds,2))s hwnd=$($parts[0]) pid=$($parts[1]) title=[$($parts[2])] texts=[$($parts[4])]"; $n=[WinProbe2]::Dismiss('*'); if($n -gt 0){$dismissed+=$n; "  dismissed=$n"} }
  }
}
"dismissed_total=$dismissed"
"--- archhook.log service/pipe lines ---"
if(Test-Path $log){ Get-Content $log | Select-String -Pattern 'Service|DeviceIoControl|CreateFile|pipe|NtLoad|LoadLibrary|GetProcAddress' | Select-Object -Last 30 | ForEach-Object { $_.Line } }
