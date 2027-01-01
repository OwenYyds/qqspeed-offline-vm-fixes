foreach($n in 'archhook.log','game_plain.log'){
  try{
    $src = 'C:\Windows\Temp\' + $n
    $dst = '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v129_live_' + $n
    $fs=[IO.File]::Open($src,'Open','Read','ReadWrite')
    $out=[IO.File]::Create($dst)
    $fs.CopyTo($out); $out.Close(); $fs.Close()
    'copied ' + $n + ' ' + (Get-Item $dst).Length
  } catch { 'fail ' + $n + ' ' + $_.Exception.Message }
}
$p=Get-Process GameApp -ErrorAction SilentlyContinue
if($p){ 'GameApp pid=' + $p.Id + ' ws=' + [int]($p.WorkingSet64/1MB) + 'MB' } else { 'GameApp not running' }
$lg=Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select -First 1
Copy-Item $lg.FullName '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v129_live_srvlog.bin' -Force
'srvlog ' + $lg.Name + ' ' + $lg.Length + ' ' + $lg.LastWriteTime.ToString('HH:mm:ss')
