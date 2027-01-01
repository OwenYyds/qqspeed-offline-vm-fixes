$ErrorActionPreference='Continue'
'=== agent_out tail ==='
try { Get-Content 'C:\Windows\Temp\agent_out.txt' -Tail 18 } catch { 'no agent_out' }
foreach($f in 'archhook.log','game_plain.log'){
  $src="C:\Windows\Temp\$f"
  if(Test-Path $src){
    try{ Copy-Item -LiteralPath $src -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v91_$f" -Force; "copied $f " + (Get-Item $src).Length }catch{ "copyfail $f : " + $_.Exception.Message }
  } else { "missing $f" }
}
'=== done ==='
