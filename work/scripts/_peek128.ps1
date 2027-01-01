$ErrorActionPreference='Continue'
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB" }
if (-not (Get-Process -Name GameApp -ErrorAction SilentlyContinue)) { 'GameApp NOT RUNNING' }
foreach ($f in @('archhook.log','game_plain.log','render.log','dbg.log','snap.log','s2c_dump.bin','c2s_dump.bin')) {
  $src = "C:\Windows\Temp\$f"
  if (Test-Path $src) { try { Copy-Item -LiteralPath $src -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v128b_$f" -Force; "copied $f len=$((Get-Item $src).Length) mtime=$((Get-Item $src).LastWriteTime.ToString('HH:mm:ss'))" } catch { "copy fail $f : $($_.Exception.Message)" } }
}
