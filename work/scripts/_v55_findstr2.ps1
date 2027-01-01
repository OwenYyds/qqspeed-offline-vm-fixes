$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$files=Get-ChildItem $rd -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 60MB -and $_.Extension -match '^\.(dll|exe)$' }
"files=$($files.Count)"
$lat=[System.Text.Encoding]::GetEncoding(28591)
$p1='FillChannel'
$p2=$lat.GetString([System.Text.Encoding]::GetEncoding(936).GetBytes('根据驾照等级'))
$p3=$lat.GetString([System.Text.Encoding]::GetEncoding(936).GetBytes('正在为您更新背包数据'))
$p4=$lat.GetString([System.Text.Encoding]::GetEncoding(936).GetBytes('房间信息异常'))
foreach($f in $files){
  try { $b=[System.IO.File]::ReadAllBytes($f.FullName); $s=$lat.GetString($b) } catch { continue }
  $h=@()
  if($s.IndexOf($p1,[System.StringComparison]::Ordinal) -ge 0){$h+='FillChannel'}
  if($s.IndexOf($p2,[System.StringComparison]::Ordinal) -ge 0){$h+='驾照等级'}
  if($s.IndexOf($p3,[System.StringComparison]::Ordinal) -ge 0){$h+='更新背包'}
  if($s.IndexOf($p4,[System.StringComparison]::Ordinal) -ge 0){$h+='房间信息异常'}
  if($h.Count -gt 0){ "$($f.Name) ($($f.Length)) :: $($h -join ',')" }
}
'search done'
