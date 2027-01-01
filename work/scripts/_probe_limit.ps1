$enc=[Text.Encoding]::GetEncoding(936)
$files=Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Config' -Recurse -File -ErrorAction SilentlyContinue
Write-Output ("config files=" + $files.Count)
foreach($f in $files){
  $t=[IO.File]::ReadAllText($f.FullName,$enc)
  if($t -match 'LimitMsgID'){
    Write-Output ("HIT " + $f.FullName + " size=" + $f.Length)
    $ls=$t -split "`r?`n"
    for($i=0;$i -lt $ls.Count;$i++){ if($ls[$i] -match 'LimitMsgID'){ $a=[Math]::Max(0,$i-1); $b=[Math]::Min($ls.Count-1,$i+40); $ls[$a..$b] | ForEach-Object { Write-Output ("  " + $_.Substring(0,[Math]::Min(160,$_.Length))) }; break } }
  }
}
