$ErrorActionPreference='Stop'
$d='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$bk='C:\Games\QQSpeed\backup'
New-Item -ItemType Directory -Force -Path $bk | Out-Null
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|点这个 别乱点' } | ForEach-Object { "stopping {0} pid={1}" -f $_.Name,$_.ProcessId; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 500
# remove .local dir (did not redirect)
$local="$d\GameApp.exe.local"
if (Test-Path -LiteralPath $local) { Remove-Item -LiteralPath $local -Recurse -Force; "removed GameApp.exe.local" }
# move original libtcmalloc out of game dir to backup
$orig="$d\libtcmalloc_minimal.dll"
if (Test-Path -LiteralPath $orig) {
  $h=(Get-FileHash -LiteralPath $orig -Algorithm SHA256).Hash
  "libtcmalloc in game dir hash=$h"
  if ($h -eq '2FECF9F8EA546A9FD6A701CAFA28959C917022C8EDFCCDFC05093CB4BB228B3E') {
    Copy-Item -LiteralPath $orig -Destination "$bk\libtcmalloc_minimal.dll.orig" -Force
    Remove-Item -LiteralPath $orig -Force
    "moved original libtcmalloc out of game dir"
  } else { "unexpected libtcmalloc hash, leaving as is" }
}
# copy ord1 stub to System32 as libtcmalloc_minimal.dll
Copy-Item -LiteralPath 'C:\Mac\Home\Downloads\PJs\TXtrash\work\tests\libtcmalloc_minimal_stub.dll' -Destination 'C:\Windows\System32\libtcmalloc_minimal.dll' -Force
"sys32 stub sha=" + (Get-FileHash -LiteralPath 'C:\Windows\System32\libtcmalloc_minimal.dll' -Algorithm SHA256).Hash
"--- game dir files ---"
Get-ChildItem -LiteralPath $d -Force | Where-Object { $_.Name -match 'GameAppBase|libtcmalloc|version\.dll|\.orig$|\.bak$|\.local' } | ForEach-Object {
  if ($_.PSIsContainer) { "{0} <DIR>" -f $_.Name } else { "{0} size={1} sha={2}" -f $_.Name,$_.Length,(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
}
"--- sys32 ---"
Get-ChildItem 'C:\Windows\System32' -Filter 'libtcmalloc*' | ForEach-Object { "{0} size={1} sha={2}" -f $_.Name,$_.Length,(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
"--- backup ---"
Get-ChildItem -LiteralPath $bk -Force | ForEach-Object { "{0} size={1} sha={2}" -f $_.Name,$_.Length,(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
