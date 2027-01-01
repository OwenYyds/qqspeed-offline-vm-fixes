[Console]::OutputEncoding=[Text.Encoding]::UTF8
$root = 'C:\Games\QQSpeed'
$hits = Get-ChildItem -LiteralPath $root -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 3MB -and $_.Extension -notin '.dll','.exe','.vfs','.luc','.dat','.mp4','.png','.jpg','.db','.pdb','.zip' }
$n=0
foreach ($f in $hits) {
  try {
    $txt = [Text.Encoding]::GetEncoding(936).GetString([IO.File]::ReadAllBytes($f.FullName))
    if ($txt -match '1223566602') { Write-Output ("HIT {0} size={1}" -f $f.FullName,$f.Length); $n++ }
  } catch {}
}
Write-Output "done scanned=$($hits.Count) hits=$n"
Write-Output '=== HKCU Tencent QQ飞车'
Get-ChildItem 'HKCU:\Software\Tencent\QQ飞车' -Recurse -ErrorAction SilentlyContinue | ForEach-Object { $p=$_; $pr=Get-ItemProperty $p.PSPath -ErrorAction SilentlyContinue; if($pr){ $pr.PSObject.Properties | Where-Object {$_.Name -notlike 'PS*'} | ForEach-Object { Write-Output ("{0} :: {1} = {2}" -f $p.Name,$_.Name,$_.Value) } } }
