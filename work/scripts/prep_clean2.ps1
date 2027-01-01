$ErrorActionPreference='Stop'
$d='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$bk='C:\Games\QQSpeed\backup'
New-Item -ItemType Directory -Force -Path $bk | Out-Null
# stop launcher + GameApp (keep server)
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|点这个 别乱点' } | ForEach-Object { "stopping {0} pid={1}" -f $_.Name,$_.ProcessId; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 500
# restore original GameAppBase from .bak
$bak="$d\GameAppBase.dll.bak"
if (Test-Path -LiteralPath $bak) {
  $h=(Get-FileHash -LiteralPath $bak -Algorithm SHA256).Hash
  if ($h -ne '936FB3ABAFABD39DDBC75B1ED32BA524DE13B21D6DD078376A4A7B14483EBC04') { throw "bak hash mismatch $h" }
  Copy-Item -LiteralPath $bak -Destination "$d\GameAppBase.dll" -Force
  Remove-Item -LiteralPath $bak -Force
  "restored GameAppBase.dll from bak"
}
# ensure libtcmalloc original, move .orig backup out of game dir
$orig="$d\libtcmalloc_minimal.dll.orig"
if (Test-Path -LiteralPath $orig) {
  $h=(Get-FileHash -LiteralPath $orig -Algorithm SHA256).Hash
  if ($h -ne '2FECF9F8EA546A9FD6A701CAFA28959C917022C8EDFCCDFC05093CB4BB228B3E') { throw "orig hash mismatch $h" }
  Copy-Item -LiteralPath $orig -Destination "$bk\libtcmalloc_minimal.dll.orig" -Force
  Remove-Item -LiteralPath $orig -Force
  "moved .orig backup to $bk"
}
if (-not (Test-Path -LiteralPath "$d\libtcmalloc_minimal.dll")) { Copy-Item -LiteralPath "$bk\libtcmalloc_minimal.dll.orig" -Destination "$d\libtcmalloc_minimal.dll" -Force }
# remove tcstubx from System32
Remove-Item -LiteralPath 'C:\Windows\System32\tcstubx.dll' -Force -ErrorAction SilentlyContinue
"tcstubx in system32 exists? " + (Test-Path 'C:\Windows\System32\tcstubx.dll')
# set up GameApp.exe.local redirection dir with stub named libtcmalloc_minimal.dll
$local="$d\GameApp.exe.local"
New-Item -ItemType Directory -Force -Path $local | Out-Null
Copy-Item -LiteralPath 'C:\Mac\Home\Downloads\PJs\TXtrash\work\tests\libtcmalloc_minimal_stub.dll' -Destination "$local\libtcmalloc_minimal.dll" -Force
"local stub sha=" + (Get-FileHash -LiteralPath "$local\libtcmalloc_minimal.dll" -Algorithm SHA256).Hash
"--- final files ---"
Get-ChildItem -LiteralPath $d -Force | Where-Object { $_.Name -match 'GameAppBase|libtcmalloc|version\.dll|\.orig$|\.bak$|\.local' } | ForEach-Object {
  if ($_.PSIsContainer) { "{0} <DIR>" -f $_.Name }
  else { "{0} size={1} sha={2}" -f $_.Name,$_.Length,(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
}
Get-ChildItem -LiteralPath $local -Force | ForEach-Object { "local: {0} size={1} sha={2}" -f $_.Name,$_.Length,(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
"--- game dir top-level recent files ---"
Get-ChildItem -LiteralPath $d -Force | Sort-Object LastWriteTime -Descending | Select-Object -First 12 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
