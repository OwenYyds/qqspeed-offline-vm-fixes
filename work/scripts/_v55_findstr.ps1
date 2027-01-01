$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$files=Get-ChildItem $rd -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 120MB -and $_.Extension -match '^\.(dll|exe|vfs|res|dat|pak|lua|luc)$' }
"files=$($files.Count)"
$enc=[System.Text.Encoding]::GetEncoding(936)
$lat=[System.Text.Encoding]::GetEncoding(28591)
$p1=$lat.GetString($enc.GetBytes('FillChannel'))
$p2=$lat.GetString($enc.GetBytes('根据驾照等级'))
$p3=$lat.GetString($enc.GetBytes('正在为您更新背包数据'))
$p4=$lat.GetString($enc.GetBytes('当前频道没有服务器'))
foreach($f in $files){
  try { $b=[System.IO.File]::ReadAllBytes($f.FullName); $s=$lat.GetString($b) } catch { continue }
  $h=@()
  if($s.IndexOf($p1,[System.StringComparison]::Ordinal) -ge 0){$h+='FillChannel'}
  if($s.IndexOf($p2,[System.StringComparison]::Ordinal) -ge 0){$h+='驾照等级'}
  if($s.IndexOf($p3,[System.StringComparison]::Ordinal) -ge 0){$h+='更新背包'}
  if($s.IndexOf($p4,[System.StringComparison]::Ordinal) -ge 0){$h+='频道无服'}
  if($h.Count -gt 0){ "$($f.Name) ($($f.Length)) :: $($h -join ',')" }
}
'search done'
