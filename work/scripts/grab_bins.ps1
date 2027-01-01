$share = '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_bins'
New-Item -ItemType Directory -Force -Path $share | Out-Null
$d = 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
foreach($n in 'Top-Kart.dll','Network.dll','GameAppBase.dll','GameApp.exe'){
  $src = Join-Path $d $n
  if(Test-Path -LiteralPath $src){ Copy-Item -LiteralPath $src -Destination (Join-Path $share $n) -Force; "copied $n $((Get-Item -LiteralPath $src).Length)" } else { "missing $n" }
}
foreach($n in 'game_plain.log','d3dcap.log','archhook.log'){
  $src = "C:\Windows\Temp\$n"
  if(Test-Path $src){ Copy-Item $src -Destination (Join-Path $share $n) -Force; "copied $n $((Get-Item $src).Length)" }
}
