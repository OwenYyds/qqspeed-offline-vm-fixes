$p='C:\Windows\Temp\game_plain.log'
$lines=[IO.File]::ReadAllLines($p,[Text.Encoding]::GetEncoding(936))
$ids=@{}
foreach($l in $lines){ if($l -match '协议ID=(\d+)'){ $k=$Matches[1]; $ids[$k]=1+[int]$ids[$k] } }
$ids.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { "$($_.Key) x$($_.Value)" }
'--- encoder types ---'
$enc=@{}
foreach($l in $lines){ if($l -match '----([A-Za-z0-9_]+)-----\(sizeof = (\d+)\)'){ $k="$($Matches[1])($($Matches[2]))"; $enc[$k]=1+[int]$enc[$k] } }
$enc.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 30 | ForEach-Object { "$($_.Key) x$($_.Value)" }
