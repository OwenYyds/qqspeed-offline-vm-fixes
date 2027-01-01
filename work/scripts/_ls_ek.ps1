$b='C:\Games\QQSpeed\服务器\bin'
Get-ChildItem -LiteralPath $b -Directory | ForEach-Object { "DIR " + $_.Name + " count=" + (Get-ChildItem -LiteralPath $_.FullName -File).Count }
foreach($d in @('EncryptKart','28346')){
  $p=Join-Path $b $d
  if(Test-Path -LiteralPath $p){ Get-ChildItem -LiteralPath $p -File | Select-Object -First 12 | ForEach-Object { "  $d : " + $_.Name + ' ' + $_.Length } }
}
