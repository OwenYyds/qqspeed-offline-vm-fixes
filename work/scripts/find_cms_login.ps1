Write-Output "START"
$root='C:\Games\QQSpeed\QQ飞车单机版'
Get-ChildItem -LiteralPath $root -Directory | ForEach-Object { "DIR $($_.Name)" }
$files=Get-ChildItem -LiteralPath $root -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 30MB }
"files=$($files.Count)"
$hits=@()
foreach($f in $files){
  try{
    $bytes=[IO.File]::ReadAllBytes($f.FullName)
    $a=[Text.Encoding]::ASCII.GetString($bytes)
    if($a.Contains('ID_CMS_REQUESTLOGIN') -or $a.Contains('CreateOtherModule')){ $hits += $f.FullName }
  }catch{}
}
"hits=$($hits.Count)"
$hits | Select-Object -First 50
Write-Output "END"
