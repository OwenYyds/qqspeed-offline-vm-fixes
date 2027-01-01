$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\logs'
Get-ChildItem C:\Windows\Temp\*.log | Sort-Object LastWriteTime -Descending | Select-Object -First 15 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
foreach($f in 'archhook.log','game_plain.log','d3dcap.log','ace_stub.log'){
  $p=Join-Path C:\Windows\Temp $f
  if(Test-Path $p){
    $n=$f -replace '\.log$','_4692.log'
    Copy-Item $p (Join-Path $dst $n) -Force
    Write-Output "copied $f -> $n $((Get-Item $p).Length)"
  } else { Write-Output "missing $f" }
}
Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object Id,WorkingSet64,Threads,Responding,MainWindowTitle | Format-List | Out-String
