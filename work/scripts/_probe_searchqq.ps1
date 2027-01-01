$pat='1223566602'
$exts='.exe','.dll','.ini','.txt','.log','.dat','.db','.json','.cfg','.xml','.lua','.luc','.save','.spd','.sys','.bin'
$files = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed' -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in $exts -and $_.Length -lt 60000000 -and $_.Name -notmatch '^res\d*\.vfs$|^data\d*\.vfs$' }
Write-Output ("files to scan: " + $files.Count)
foreach($f in $files){
  try {
    $fs=[System.IO.File]::Open($f.FullName,'Open','Read','ReadWrite')
    $buf=New-Object byte[] 1048576
    $carry=''
    while(($n=$fs.Read($buf,0,$buf.Length)) -gt 0){
      $s=$carry+[System.Text.Encoding]::ASCII.GetString($buf,0,$n)
      if($s.Contains($pat)){ Write-Output ("HIT " + $f.FullName + " (" + $f.Length + ")"); break }
      $carry=$s.Substring([Math]::Max(0,$s.Length-32))
    }
    $fs.Close()
  } catch {}
}
Write-Output "=== Logs dir"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Logs' -Force -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 25 | ForEach-Object { Write-Output ($_.Length.ToString() + " " + $_.LastWriteTime.ToString('MM-dd HH:mm:ss') + " " + $_.Name) }
Write-Output "=== Releasephysx27_64 listing (top)"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64' -Force -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 40 | ForEach-Object { Write-Output ($_.Length.ToString() + " " + $_.LastWriteTime.ToString('MM-dd HH:mm') + " " + $_.Name) }
