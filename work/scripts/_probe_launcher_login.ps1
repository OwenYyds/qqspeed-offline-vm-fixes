[Console]::OutputEncoding=[Text.Encoding]::UTF8
Write-Output '=== launcher-ish processes'
Get-CimInstance Win32_Process | Where-Object { $_.Name -match '启动|QQSpeedLauncher|GameApp|offline_server|Launcher' } | ForEach-Object { Write-Output ("{0} pid={1} ppid={2} cmd={3}" -f $_.Name,$_.ProcessId,$_.ParentProcessId,$_.CommandLine) }
Write-Output '=== registry 1223566602 hits'
$keys = @('HKCU:\Software\Tencent','HKCU:\Software\WOW6432Node\Tencent','HKLM:\Software\Tencent','HKLM:\Software\WOW6432Node\Tencent')
foreach ($k in $keys) {
  if (Test-Path $k) {
    Get-ChildItem $k -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
      $p = $_
      $props = Get-ItemProperty $p.PSPath -ErrorAction SilentlyContinue
      if ($props) {
        foreach ($n in $props.PSObject.Properties) {
          $v = [string]$n.Value
          if ($v -match '1223566602|10105') { Write-Output ("{0} :: {1} = {2}" -f $p.Name, $n.Name, $v) }
        }
      }
    }
  }
}
Write-Output '=== HKCU Tencent keys'
if (Test-Path 'HKCU:\Software\Tencent') { Get-ChildItem 'HKCU:\Software\Tencent' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name }
