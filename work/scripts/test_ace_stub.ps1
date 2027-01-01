$Watch = 22
$ErrorActionPreference = 'Continue'
$game = 'C:\Games\QQSpeed\QQ飞车单机版'
$rel = Join-Path $game 'Releasephysx27_64'
$ace = Join-Path $rel 'AntiCheatExpert\ACE-Base64.dll'
$share = '\\Mac\Home\Downloads\PJs\TXtrash\work\tests'
Add-Type -TypeDefinition @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class WinProbe {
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
function Stop-All {
  Get-Process -Name GameApp,ACE-Helper,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill(); "stopped $($_.ProcessName) pid=$($_.Id)" } catch {} }
  Start-Sleep -Milliseconds 500
}
Stop-All
Copy-Item 'C:\Windows\System32\version.dll' (Join-Path $rel 'version.dll') -Force
Copy-Item (Join-Path $share 'libtcmalloc_minimal_stub.dll') 'C:\Windows\System32\libtcmalloc_minimal.dll' -Force
$bk='C:\Games\QQSpeed\backup\ACE-Base64.dll.real'
if (-not (Test-Path $bk)) { Copy-Item $ace $bk -Force; "backed up real ACE-Base64 -> $bk size=$((Get-Item $bk).Length)" }
Copy-Item (Join-Path $share 'ACE-Base64_stub.dll') $ace -Force
"ace stub size=$((Get-Item $ace).Length) sha=$((Get-FileHash $ace -Algorithm SHA256).Hash)"
"sys32 tcmalloc size=$((Get-Item 'C:\Windows\System32\libtcmalloc_minimal.dll').Length) sha=$((Get-FileHash 'C:\Windows\System32\libtcmalloc_minimal.dll' -Algorithm SHA256).Hash)"
"game version.dll size=$((Get-Item (Join-Path $rel 'version.dll')).Length) sha=$((Get-FileHash (Join-Path $rel 'version.dll') -Algorithm SHA256).Hash)"
foreach($f in 'C:\Windows\Temp\ace_stub.log','C:\Windows\Temp\ace_stub_ret.txt','C:\Windows\Temp\archhook.log'){ Remove-Item $f -ErrorAction SilentlyContinue }
[IO.File]::WriteAllText('C:\Windows\Temp\ace_stub_ret.txt','0',(New-Object Text.UTF8Encoding($false)))
$p = Start-Process -FilePath (Join-Path $game '点这个 别乱点.exe') -WorkingDirectory $game -PassThru
"launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss.fff')"
$seen=@{}; $dismissed=0
for($i=0;$i -lt ($Watch*2);$i++){
  Start-Sleep -Milliseconds 500
  foreach($d in [WinProbe]::Dialogs()){ $parts=$d.Split('|'); $key=$parts[0]; if(-not $seen.ContainsKey($key)){ $seen[$key]=1; "DIALOG t=$($i*0.5) hwnd=$($parts[0]) pid=$($parts[1]) title=[$($parts[2])] texts=[$($parts[4])]"; $n=[WinProbe]::Dismiss('*'); if($n -gt 0){$dismissed+=$n; "  dismissed buttons=$n"} } }
  if($i % 4 -eq 0){ $ga=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1; if($ga){ $mods=Get-Process -Id $ga.Id -Module -ErrorAction SilentlyContinue; "t=$($i*0.5) GameApp pid=$($ga.Id) wsMB=$([int]($ga.WorkingSet64/1MB)) threads=$($ga.Threads.Count) nmods=$($mods.Count) tail=[$((($mods | Select-Object -Last 6 | ForEach-Object {$_.ModuleName}) -join ', '))]" } }
}
"dismissed_total=$dismissed"
try { $ev=Get-WinEvent -FilterHashtable @{LogName='System';Id=26;StartTime=(Get-Date).AddMinutes(-2)} -ErrorAction SilentlyContinue | Select-Object -First 8; foreach($e in $ev){ "POPUP $($e.TimeCreated.ToString('HH:mm:ss')) $($e.Properties[0].Value) :: $($e.Properties[1].Value)" } } catch {}
Get-Process -Name GameApp,ACE-Helper,mysqld,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "proc $($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) title=[$($_.MainWindowTitle)]" }
if(Test-Path 'C:\Windows\Temp\ace_stub.log'){ "--- ace_stub.log ---"; Get-Content 'C:\Windows\Temp\ace_stub.log' | Select-Object -First 80 } else { "ace_stub.log missing" }
