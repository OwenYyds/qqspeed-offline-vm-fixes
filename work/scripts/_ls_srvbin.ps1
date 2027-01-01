$b='C:\Games\QQSpeed\服务器\bin'
Get-ChildItem -LiteralPath $b | ForEach-Object { ($(if($_.PSIsContainer){'DIR '}else{'FILE'})) + '|' + $_.Name + '|' + $_.Length }
foreach($d in @('EncryptKart','Kart','Kart28346','28346')){
  $p=Join-Path $b $d
  if(Test-Path -LiteralPath $p){
    $fs=Get-ChildItem -LiteralPath $p -File
    "== $d count=" + $fs.Count + " bytes=" + ($fs | Measure-Object Length -Sum).Sum
    $fs | Where-Object { $_.Name -notmatch '^\d+\.yml$' } | ForEach-Object { "  other: " + $_.Name + ' ' + $_.Length }
    $fs | Where-Object { $_.Name -match '^129099' -or $_.Name -match '^163029' -or $_.Name -match '^100039' } | ForEach-Object { "  hit: " + $_.Name + ' ' + $_.Length }
  } else { "== $d MISSING" }
}
