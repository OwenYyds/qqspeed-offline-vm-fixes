$b = 'C:\Games\QQSpeed\服务器\bin'
foreach ($sub in 'Kart','Kart28346') {
  $p = Join-Path $b $sub
  if (Test-Path -LiteralPath $p) {
    $f = Get-ChildItem -LiteralPath $p -File
    "$sub : $($f.Count) files"
    $f | Where-Object { $_.Name -match '129099|100039|^0A' } | ForEach-Object { '  ' + $_.Name + ' ' + $_.Length }
  } else { "$sub : not found" }
}
$k = Join-Path $b 'Kart\129099.yml'
if (Test-Path -LiteralPath $k) {
  'Kart\129099.yml exists len=' + (Get-Item -LiteralPath $k).Length
  Get-Content -LiteralPath $k -TotalCount 25 -Encoding Default | ForEach-Object { '   ' + $_ }
} else { 'Kart\129099.yml missing' }
