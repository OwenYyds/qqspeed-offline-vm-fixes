$ErrorActionPreference='Continue'
$d='C:\Games\QQSpeed\QQ飞车单机版'
$rel=Join-Path $d 'Releasephysx27_64'
$bk='C:\Games\QQSpeed\backup'
$aceBk=Join-Path $bk 'ace_removed'
New-Item -ItemType Directory -Force -Path $aceBk | Out-Null
"now=$(Get-Date -Format 'HH:mm:ss.fff')"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|点这个 别乱点' } | ForEach-Object { "pre-stop {0} pid={1}" -f $_.Name,$_.ProcessId; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 500
# restore custom version.dll
$ver=Join-Path $rel 'version.dll'
$orig=Join-Path $bk 'version.dll.orig'
if (Test-Path -LiteralPath $orig) {
  Copy-Item -LiteralPath $orig -Destination $ver -Force
  "restored version.dll: size=$((Get-Item -LiteralPath $ver).Length) sha256=$((Get-FileHash -LiteralPath $ver -Algorithm SHA256).Hash)"
} else { "ERROR: backup version.dll.orig missing"; exit 1 }
# move ACE remnants out of game dir
$items=@(
  'Releasephysx27_64\AntiCheatExpert',
  'Releasephysx27_64\ACE-Helper.exe',
  'Releasephysx27_64\ACE-Helper.dat',
  'Releasephysx27_64\TGuard\ACECheck.dll',
  'Releasephysx27_64\TGuard\ace-ats32.dll',
  'Releasephysx27_64\TGuard\aceats.dll',
  'Releasephysx27\AntiCheatExpert',
  'Releasephysx27\ACE-DFS32.dll',
  'Releasephysx27\ACE-Helper.exe',
  'Releasephysx27\ACE-Helper.dat',
  'Releasephysx27\ace-ats32.dll',
  'Releasephysx27\TGuard\ACECheck.dll',
  'Releasephysx27\TGuard\ace-ats32.dll',
  'Releasephysx27\TGuard\aceats.dll'
)
foreach ($it in $items) {
  $src=Join-Path $d $it
  if (Test-Path -LiteralPath $src) {
    $dst=Join-Path $aceBk $it
    $dstDir=Split-Path -Parent $dst
    New-Item -ItemType Directory -Force -Path $dstDir | Out-Null
    if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Recurse -Force }
    Move-Item -LiteralPath $src -Destination $dst -Force
    "moved: $it"
  }
}
"--- remaining ACE-related in game dir (depth<=2) ---"
Get-ChildItem -LiteralPath $d -Recurse -Depth 2 -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'ACE|AntiCheat|SGuard' } | ForEach-Object { "  $($_.FullName)" }
"--- Releasephysx27_64 key files ---"
Get-ChildItem -LiteralPath $rel -Force -File | Where-Object { $_.Name -match '^(GameApp\.exe|GameAppBase\.dll|version\.dll|libtcmalloc_minimal\.dll|Top-Kart\.dll|Network\.dll)$' } | ForEach-Object { "  {0} size={1} sha={2}" -f $_.Name,$_.Length,(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
"--- dirs ---"
Get-ChildItem -LiteralPath $rel -Force -Directory | Where-Object { $_.Name -match 'ACE|AntiCheat|TGuard|Logs' } | ForEach-Object { "  DIR $($_.Name)" }
"--- backup ace_removed ---"
Get-ChildItem -LiteralPath $aceBk -Recurse -Depth 2 -Force -ErrorAction SilentlyContinue | Select-Object -First 30 | ForEach-Object { "  $($_.FullName)" }
