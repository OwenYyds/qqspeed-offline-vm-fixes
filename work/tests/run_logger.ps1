$ErrorActionPreference='Continue'
$out = & {
  Start-Sleep -Seconds 40
  Copy-Item C:\Windows\Temp\archhook.log '//Mac/TXtrash/work/evidence/archhook_render_probe2.log' -Force -ErrorAction SilentlyContinue
  Copy-Item C:\Windows\Temp\render.log '//Mac/TXtrash/work/evidence/render_probe2.log' -Force -ErrorAction SilentlyContinue
  Copy-Item C:\Windows\Temp\game_plain.log '//Mac/TXtrash/work/evidence/game_plain_render_probe2b.log' -Force -ErrorAction SilentlyContinue
  $p = Get-Process -Name GameApp -ErrorAction SilentlyContinue
  if($p){ "GAMEALIVE pid="+$p.Id+" start="+$p.StartTime } else { "GAMEDEAD" }
  Set-Content -LiteralPath C:\Windows\Temp\logger_out.txt -Value ($out -join "`n") -Encoding UTF8
}
