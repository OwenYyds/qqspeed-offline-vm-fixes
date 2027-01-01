$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence'
foreach ($n in 'game_plain.log','archhook.log','dbg.log','render.log','snap.log','s2c_dump.bin','c2s_dump.bin') {
  try { Copy-Item -LiteralPath "C:\Windows\Temp\$n" -Destination "$dst\v158_$n" -Force -ErrorAction Stop } catch { "FAIL $n $_" }
}
'copied'
