[Console]::OutputEncoding=[Text.Encoding]::UTF8
$roots = @('C:\Games\QQSpeed','C:\Mac\Home\Documents\QQ飞车','C:\Users\owen\AppData\Roaming','C:\Users\owen\AppData\Local\Tencent','C:\Users\owen\Documents')
$pat = '1223566602'
foreach ($root in $roots) {
  if (-not (Test-Path -LiteralPath $root)) { continue }
  $hits=0
  Get-ChildItem -LiteralPath $root -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 8MB } | ForEach-Object {
    try {
      $bytes=[IO.File]::ReadAllBytes($_.FullName)
      $s=[Text.Encoding]::ASCII.GetString($bytes)
      if ($s.Contains($pat)) { Write-Output ("HIT {0} size={1}" -f $_.FullName,$_.Length); $hits++ }
    } catch {}
  }
  Write-Output "root=$root hits=$hits"
}
