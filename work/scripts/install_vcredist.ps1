$ErrorActionPreference = 'Continue'
$log = 'C:\Windows\Temp\agent_vcredist.log'
function Log($m) { Add-Content -Path $log -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) }
Log "start install_vcredist"
$gameRoot = Get-ChildItem '\\Mac\TXtrash' -Directory | Where-Object { $_.Name -like 'QQ*' } | Select-Object -First 1
if (-not $gameRoot) { Log "game root not found"; exit 1 }
$src = Get-ChildItem -LiteralPath $gameRoot.FullName -Directory -Recurse -Filter 'VSDependency' -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $src) { Log "VSDependency not found"; exit 1 }
Log ("src=" + $src.FullName)
$dst = 'C:\Windows\Temp\vcredist'
New-Item -ItemType Directory -Path $dst -Force | Out-Null
foreach ($n in @('VC_redist.x64.exe','VC_redist.x86.exe')) {
  $s = Join-Path $src.FullName $n
  $d = Join-Path $dst $n
  if (Test-Path -LiteralPath $s) {
    Copy-Item -LiteralPath $s -Destination $d -Force
    Log ("copied " + $n + " size=" + (Get-Item -LiteralPath $d).Length)
    $p = Start-Process -FilePath $d -ArgumentList '/install','/quiet','/norestart' -Wait -PassThru
    Log ("installed " + $n + " exit=" + $p.ExitCode)
  } else { Log ("missing " + $s) }
}
Log "check dlls"
foreach ($f in @('C:\Windows\System32\vcruntime140.dll','C:\Windows\System32\msvcp140.dll','C:\Windows\System32\vcruntime140_1.dll','C:\Windows\SysWOW64\vcruntime140.dll','C:\Windows\SysWOW64\msvcp140.dll')) {
  Log ("$f exists=" + (Test-Path -LiteralPath $f))
}
Log "done"
