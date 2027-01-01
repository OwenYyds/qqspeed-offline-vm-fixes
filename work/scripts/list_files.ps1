$d='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
Get-ChildItem -LiteralPath $d -Force | Where-Object { $_.Name -match 'GameAppBase|libtcmalloc|version\.dll|\.orig$|\.bak$|\.local' } | ForEach-Object {
  $h=''
  if (-not $_.PSIsContainer) { $h=(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
  "{0} size={1} sha256={2} mtime={3}" -f $_.Name,$_.Length,$h,$_.LastWriteTime
}
"--- System32 ---"
Get-ChildItem 'C:\Windows\System32' -Filter 'tcstub*' -ErrorAction SilentlyContinue | ForEach-Object { "{0} size={1} sha={2}" -f $_.Name,$_.Length,(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
