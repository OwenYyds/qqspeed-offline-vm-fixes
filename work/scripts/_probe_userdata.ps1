[Console]::OutputEncoding=[Text.Encoding]::UTF8
foreach ($d in @('C:\Games\QQSpeed\QQ飞车单机版\Userdata','C:\Mac\Home\Documents\QQ飞车','C:\Users\owen\Documents\QQ飞车')) {
  Write-Output "=== $d"
  if (Test-Path -LiteralPath $d) { Get-ChildItem -LiteralPath $d -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 40 | ForEach-Object { Write-Output ("{0} size={1} mtime={2}" -f $_.FullName,$_.Length,$_.LastWriteTime) } } else { Write-Output 'missing' }
}
