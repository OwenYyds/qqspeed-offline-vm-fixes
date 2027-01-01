$dst='C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live_now_plain.log'
foreach ($p in 'C:\Windows\Temp\game_plain.log','C:\Windows\Temp\archhook.log') {
  if (Test-Path -LiteralPath $p) {
    $f = Get-Item -LiteralPath $p
    Write-Output "$p SIZE=$($f.Length) MTIME=$($f.LastWriteTime)"
  } else { Write-Output "$p MISSING" }
}
if (Test-Path -LiteralPath 'C:\Windows\Temp\game_plain.log') { Copy-Item -LiteralPath 'C:\Windows\Temp\game_plain.log' -Destination $dst -Force }
