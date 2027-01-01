$latin = [Text.Encoding]::GetEncoding(28591)
$needles = @('FillChannel','Delay Because','ResponseLogin','根据驾照等级','正在为您更新背包数据')
$nstr = @{}
foreach($n in $needles){
  if($n -match '[^\x00-\x7F]'){ $b = [Text.Encoding]::GetEncoding(936).GetBytes($n) } else { $b = [Text.Encoding]::ASCII.GetBytes($n) }
  $nstr[$n] = $latin.GetString($b)
}
$roots = @('C:\Games','C:\Users\owen\Documents','C:\Users\owen\AppData\Local\Temp')
$files = foreach($r in $roots){ Get-ChildItem -LiteralPath $r -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 400MB -and $_.Extension -match '\.(dll|exe|lua|luc|txt|ini|xml|json|cfg|dat|bin|log)$' } }
Write-Output ("files=" + $files.Count)
$lucCount = ($files | Where-Object { $_.Extension -eq '.luc' }).Count
Write-Output ("luc files=" + $lucCount)
foreach($f in $files){
  try {
    $b = [IO.File]::ReadAllBytes($f.FullName)
    $s = $latin.GetString($b)
    $hit=@()
    foreach($k in $nstr.Keys){ if($s.Contains($nstr[$k])){ $hit += $k } }
    if($hit.Count -gt 0){ Write-Output ($f.FullName + " :: " + ($hit -join ',')) }
  } catch {}
}
