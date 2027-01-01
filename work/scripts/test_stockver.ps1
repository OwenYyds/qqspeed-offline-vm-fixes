$ErrorActionPreference='Continue'
$d='C:\Games\QQSpeed\QQ飞车单机版'
$rel=Join-Path $d 'Releasephysx27_64'
$ver=Join-Path $rel 'version.dll'
$bk='C:\Games\QQSpeed\backup'
New-Item -ItemType Directory -Force -Path $bk | Out-Null
"now=$(Get-Date -Format 'HH:mm:ss.fff')"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|点这个 别乱点' } | ForEach-Object { "pre-stop {0} pid={1}" -f $_.Name,$_.ProcessId; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 500
$hv=(Get-FileHash -LiteralPath $ver -Algorithm SHA256).Hash
"version.dll before: size=$((Get-Item -LiteralPath $ver).Length) sha256=$hv"
if ($hv -ne '82BB1933F98A96367784D62F8B40C635C30B9A3D70280463868A8803E3A8CC3B') { "ERROR: version.dll is not original custom; abort"; exit 1 }
Copy-Item -LiteralPath $ver -Destination (Join-Path $bk 'version.dll.orig') -Force
Copy-Item -LiteralPath 'C:\Windows\System32\version.dll' -Destination $ver -Force
"version.dll after: size=$((Get-Item -LiteralPath $ver).Length) sha256=$((Get-FileHash -LiteralPath $ver -Algorithm SHA256).Hash)"
"backup: $((Get-Item -LiteralPath (Join-Path $bk 'version.dll.orig')).Length) sha256=$((Get-FileHash -LiteralPath (Join-Path $bk 'version.dll.orig') -Algorithm SHA256).Hash)"
$launcher=Join-Path $d '点这个 别乱点.exe'
$lp = Start-Process -FilePath $launcher -WorkingDirectory $d -PassThru
$t0=Get-Date
"launcher pid=$($lp.Id) at $($t0.ToString('HH:mm:ss.000'))"
$curPid=0; $prevSig=''; $prevNames=@()
for ($i=0; $i -lt 70; $i++) {
  Start-Sleep -Milliseconds 500
  $off=[math]::Round(((Get-Date)-$t0).TotalSeconds,1)
  $gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($gp) {
    if ($gp.Id -ne $curPid) { $curPid=$gp.Id; $prevSig=''; $prevNames=@(); "[+$off" + "s] GameApp START pid=$curPid" }
    try {
      $mods=@($gp.Modules)
      $names=@($mods | ForEach-Object { $_.ModuleName } | Sort-Object)
      $sig="$($names.Count)|"+($names -join ',')
      if ($sig -ne $prevSig) {
        $added=@($names | Where-Object { $prevNames -notcontains $_ })
        $removed=@($prevNames | Where-Object { $names -notcontains $_ })
        $extra=''
        foreach ($mn in @('libtcmalloc_minimal.dll','GameAppBase.dll','version.dll','Top-Kart.dll','Network.dll','AuroraRoomEditor.dll','ACE-Base64.dll')) {
          $m=$mods | Where-Object { $_.ModuleName -eq $mn } | Select-Object -First 1
          if ($m) { $extra += " $mn=>$($m.FileName)" }
        }
        "[+$off" + "s] pid=$curPid wsMB=$([int]($gp.WorkingSet64/1MB)) threads=$($gp.Threads.Count) nmods=$($names.Count) added=[$($added -join ',')] removed=[$($removed -join ',')]$extra"
        $prevSig=$sig; $prevNames=$names
      }
    } catch { "[+$off" + "s] mods ERR: $_" }
  } elseif ($curPid -ne 0) {
    "[+$off" + "s] GameApp pid=$curPid EXITED"
    $curPid=0; $prevSig=''; $prevNames=@()
  }
}
"--- final ---"
$gp=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($gp) {
  $mods=@($gp.Modules)
  "GameApp ALIVE pid=$($gp.Id) wsMB=$([int]($gp.WorkingSet64/1MB)) threads=$($gp.Threads.Count) nmods=$($mods.Count)"
  foreach ($t in $gp.Threads) { "  tid=$($t.Id) state=$($t.ThreadState) wait=$($t.WaitReason) cpu=$([math]::Round($t.TotalProcessorTime.TotalSeconds,3))" }
  $mods | Where-Object { $_.ModuleName -match 'Top-Kart|Network|Aurora|version|tcstub|libtcmalloc|GameApp|d3d|dxgi|PhysX|fmodex|GCloud|TenKart|TerSafe|ACE|combase|ole32' } | ForEach-Object { "  MOD {0}  {1}" -f $_.ModuleName,$_.FileName }
} else { "GameApp NOT RUNNING" }
"--- processes ---"
Get-Process -Name GameApp,'点这个 别乱点',mysql,mysqld -ErrorAction SilentlyContinue | ForEach-Object { "  {0} pid={1} title=[{2}]" -f $_.ProcessName,$_.Id,$_.MainWindowTitle }
"--- visible top windows (selected) ---"
Add-Type @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public class WTop {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  public static string[] List(){
    var r=new List<string>();
    EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; var t=new StringBuilder(300); GetWindowText(h,t,300); if(t.Length==0) return true; var c=new StringBuilder(128); GetClassName(h,c,128); uint p; GetWindowThreadProcessId(h,out p); r.Add(h.ToInt64()+" pid="+p+" class="+c+" title=["+t+"]"); return true; }, IntPtr.Zero);
    return r.ToArray();
  }
}
"@
[WTop]::List() | Where-Object { $_ -match '32770|QQSpeed|#32770|Fatal|version|Warning|Error' } | Select-Object -First 25
"--- System id26 last 2 min ---"
Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-2)} -ErrorAction SilentlyContinue | ForEach-Object { "{0} {1}" -f $_.TimeCreated,($_.Message -replace '\s+',' ') }
"--- Application 1000/1001 last 2 min ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-2)} -ErrorAction SilentlyContinue | Select-Object -First 4 | ForEach-Object { $m=($_.Message -replace '\s+',' '); "{0} id={1} {2}" -f $_.TimeCreated,$_.Id,$m.Substring(0,[Math]::Min(360,$m.Length)) }
