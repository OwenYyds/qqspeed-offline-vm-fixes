$d='C:\Users\owen\Desktop\lua_dump'
$all=Get-ChildItem $d -File -ErrorAction SilentlyContinue
"total=$($all.Count) newest=$((($all | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime))"
$pat='FillChannel'
$pat2='根据驾照等级'
$hits=@()
foreach($f in $all){
  $b=[System.IO.File]::ReadAllBytes($f.FullName)
  $s=[System.Text.Encoding]::GetEncoding(936).GetString($b)
  if($s.Contains($pat) -or $s.Contains($pat2)){ $hits += $f.Name }
}
"hits=$($hits.Count)"
$hits | Select-Object -First 20
