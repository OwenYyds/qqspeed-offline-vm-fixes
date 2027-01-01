Write-Output "=== server Logs dir"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 6 | ForEach-Object { Write-Output ($_.LastWriteTime.ToString('HH:mm:ss') + " " + $_.Length + " " + $_.Name) }
$latest = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ("--- tail of " + $latest.Name)
Get-Content -LiteralPath $latest.FullName -Tail 15 -Encoding Default | ForEach-Object { Write-Output $_ }
Write-Output "=== procs"
Get-Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|server|MySQL|tcpproxy|launcher' -or $_.Id -eq 10296 } | ForEach-Object { Write-Output ($_.Id.ToString() + " " + $_.Name + " " + $_.StartTime.ToString('HH:mm:ss')) }
Write-Output "=== port 27015 owners over 15s"
$seen=@{}
for($i=0;$i -lt 60;$i++){
  Get-NetTCPConnection -LocalPort 27015 -ErrorAction SilentlyContinue | ForEach-Object {
    $k = ($_.State.ToString() + ":" + $_.RemotePort + ":" + $_.OwningProcess)
    if(-not $seen.ContainsKey($k)){ $seen[$k]=1; $p = Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue; Write-Output ("  " + $_.State + " l=" + $_.LocalPort + " r=" + $_.RemoteAddress + ":" + $_.RemotePort + " pid=" + $_.OwningProcess + " " + $p.Name) }
  }
  Start-Sleep -Milliseconds 200
}
Write-Output "=== scan 1223566602 in C:\Users\owen and C:\ProgramData (text+binary, <=80MB)"
$roots = @('C:\Users\owen','C:\ProgramData','C:\Games\QQSpeed')
$pat = [Text.Encoding]::ASCII.GetBytes('1223566602')
foreach($r in $roots){
  Get-ChildItem -LiteralPath $r -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 80MB } | ForEach-Object {
    try {
      $fs=[IO.File]::Open($_.FullName,'Open','Read','ReadWrite'); $buf=New-Object byte[] 1048576; $found=$false; $carry=0
      while(($n=$fs.Read($buf,$carry,$buf.Length-$carry)) -gt 0){
        $total=$carry+$n
        for($j=0;$j -le $total-10 -and -not $found;$j++){ if($buf[$j] -eq 0x31 -and $buf[$j+1] -eq 0x32 -and $buf[$j+2] -eq 0x32 -and $buf[$j+3] -eq 0x33 -and $buf[$j+4] -eq 0x35 -and $buf[$j+5] -eq 0x36 -and $buf[$j+6] -eq 0x36 -and $buf[$j+7] -eq 0x36 -and $buf[$j+8] -eq 0x30 -and $buf[$j+9] -eq 0x32){ $found=$true } }
        if($found){ break }
        $carry=9; [Array]::Copy($buf,$total-9,$buf,0,9)
      }
      $fs.Close()
      if($found){ Write-Output ("  HIT " + $_.FullName + " (" + $_.Length + ")") }
    } catch {}
  }
}
Write-Output "done"
