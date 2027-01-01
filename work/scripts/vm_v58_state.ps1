$ErrorActionPreference='Continue'
$gp='C:\Windows\Temp\game_plain.log'
if(Test-Path $gp){
  'lines=' + (Get-Content -LiteralPath $gp -Encoding UTF8 | Measure-Object -Line).Lines
  Select-String -LiteralPath $gp -Pattern 'MainFlow|ProcessLogin|GotoUIScreen|FillChannel|LoadRoomData|LoginGame in startmenu|Login Start' -Encoding UTF8 | Select-Object -Last 25 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(180,$_.Line.Length)) }
  '--- tail ---'
  Get-Content -LiteralPath $gp -Encoding UTF8 -Tail 6 | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) }
}
Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB responding=$($_.Responding) title=[$($_.MainWindowTitle)]" }
