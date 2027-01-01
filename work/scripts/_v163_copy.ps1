$ErrorActionPreference='Continue'
foreach ($f in @('archhook.log','game_plain.log','s2c_dump.bin','c2s_dump.bin')) {
  $src = "C:\Windows\Temp\$f"
  if (Test-Path $src) { try { Copy-Item -LiteralPath $src -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v163final_$f" -Force; "copied $f " + (Get-Item $src).Length } catch { "copy fail $f : " + $_.Exception.Message } }
}
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB" }
