Get-Process -Name GameApp -ErrorAction SilentlyContinue | Stop-Process -Force
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$log=Join-Path $rd 'game_plain.log'
"exists before: $(Test-Path -LiteralPath $log)"
$p = Start-Process -FilePath (Join-Path $rd 'GameApp.exe') -WorkingDirectory $rd -PassThru
Start-Sleep -Seconds 4
"proc: $(Get-Process -Id $p.Id -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })"
if (Test-Path -LiteralPath $log) {
  $fs=[IO.File]::Open($log,'Open','Read','ReadWrite')
  $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
  $all=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
  $all = $all -replace '[^\x09\x0A\x0D\x20-\x7E]','?'
  "LOGSTART>>>`n$all`n<<<LOGEND"
} else { "no log at $log" }
Start-Sleep -Seconds 4
"after8s alive: $(Get-Process -Id $p.Id -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })"
Get-Process -Id $p.Id -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
