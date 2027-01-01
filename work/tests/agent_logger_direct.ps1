Get-Process -Name GameApp -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 800
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
foreach ($f in 'archhook.log','game_plain.log','render.log','d3dcap.log') {
  $p = Join-Path 'C:\Windows\Temp' $f
  if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
}
$p = Start-Process -FilePath (Join-Path $rd 'GameApp.exe') -WorkingDirectory $rd -PassThru
"started pid=$($p.Id) at $(Get-Date -Format HH:mm:ss)"
