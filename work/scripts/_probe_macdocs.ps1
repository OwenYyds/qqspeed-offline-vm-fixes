$roots=@('C:\Mac\Home\Documents\QQ飞车','C:\Mac\Home\AppData\Roaming\Tencent','C:\Mac\Home\AppData\Local\Tencent')
foreach($r in $roots){
  Write-Output "=== $r"
  if(Test-Path -LiteralPath $r){
    Get-ChildItem -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue | Select-Object -First 200 | ForEach-Object { Write-Output ("{0}`t{1}`t{2}" -f $_.Length,$_.LastWriteTime,$_.FullName.Substring($r.Length)) }
  } else { Write-Output "MISSING" }
}
Write-Output "=== done"
