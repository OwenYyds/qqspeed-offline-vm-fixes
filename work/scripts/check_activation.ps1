$ErrorActionPreference='Continue'
Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object Id,WorkingSet64,Threads,Responding,MainWindowHandle,MainWindowTitle | Format-List | Out-String
$log='C:\Windows\Temp\archhook.log'
if(Test-Path $log){
  $lines=Get-Content $log
  "archhook lines=$($lines.Count)"
  "--- DISPATCHA msg summary ---"
  $lines | Where-Object {$_ -match 'DISPATCHA'} | ForEach-Object { if($_ -match 'msg=([0-9A-Fa-f]+)'){ $Matches[1].ToUpper() } } | Group-Object | Sort-Object Count -Descending | Select-Object -First 20 | ForEach-Object { "  msg=$($_.Name) count=$($_.Count)" }
  "--- activation lines ---"
  $lines | Where-Object {$_ -match 'DISPATCHA.*msg=(0006|001C|0007|0008|0086|0021|0005)' } | Select-Object -Last 20
  "--- tail ---"
  $lines | Select-Object -Last 15
}
$d='C:\Windows\Temp\d3dcap.log'
if(Test-Path $d){ "--- d3dcap.log ($((Get-Content $d).Count) lines) ---"; Get-Content $d | Select-Object -Last 15 }
