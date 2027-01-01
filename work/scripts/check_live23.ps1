$ErrorActionPreference = 'Continue'
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(!$g){ 'NO GameApp'; exit }
"pid=$($g.Id) start=$($g.StartTime.ToString('yyyy-MM-dd HH:mm:ss')) cpu=$([math]::Round($g.CPU,1)) wsMB=$([math]::Round($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) responding=$($g.Responding) title=[$($g.MainWindowTitle)]"
foreach($f in 'archhook.log','render.log','dbg.log','snap.log','game_plain.log','d3dcap.log'){
  $p = Join-Path 'C:\Windows\Temp' $f
  if(Test-Path -LiteralPath $p){
    $i=Get-Item -LiteralPath $p
    "$($i.Name) size=$($i.Length) last=$($i.LastWriteTime.ToString('HH:mm:ss.fff'))"
    $dst = '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live23_' + $f
    Copy-Item -LiteralPath $p -Destination $dst -Force
  } else { "$f MISSING" }
}
"now=" + (Get-Date -Format 'HH:mm:ss.fff')
