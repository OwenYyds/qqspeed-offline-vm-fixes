$ErrorActionPreference='SilentlyContinue'
for($k=0;$k -lt 40;$k++){
  $g=@(Get-Process -Name GameApp)
  if($g.Count -eq 0){
    $rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
    try { [IO.File]::Copy('C:\Windows\Temp\archhook_v74.dll',(Join-Path $rd 'libtcmalloc_minimal.dll'),$true); "copied swap at round $k"; break } catch { "swap retry $k : $($_.Exception.Message)" }
  }
  Start-Sleep -Milliseconds 500
}
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
'swap archhook sha=' + (Get-FileHash (Join-Path $rd 'libtcmalloc_minimal.dll') -Algorithm SHA256).Hash
$g=@(Get-Process -Name GameApp -ErrorAction SilentlyContinue); "gameapp count=$($g.Count)"
'swap end'
