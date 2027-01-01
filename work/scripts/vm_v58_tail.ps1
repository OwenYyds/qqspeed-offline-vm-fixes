$gp='C:\Windows\Temp\game_plain.log'
if(Test-Path $gp){
  'lines=' + (Get-Content -LiteralPath $gp -Encoding UTF8 | Measure-Object -Line).Lines
  Get-Content -LiteralPath $gp -Encoding UTF8 -Tail 25 | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) }
}
Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB responding=$($_.Responding) title=[$($_.MainWindowTitle)]" }
$ah='C:\Windows\Temp\archhook.log'
if(Test-Path $ah){ 'archhook size=' + (Get-Item $ah).Length; Get-Content -LiteralPath $ah -Encoding UTF8 -Tail 8 | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) } }
