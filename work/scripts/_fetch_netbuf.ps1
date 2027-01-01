$out = 'C:\Windows\Temp\agent_out.txt'
$err = 'C:\Windows\Temp\agent_err.txt'
$ErrorActionPreference = 'Continue'
Start-Transcript -Path $out -Force | Out-Null
Get-ChildItem 'C:\Windows\Temp\netbuf_*.bin','C:\Windows\Temp\inner_msg100.bin','C:\Windows\Temp\expanded_msg100.bin' -ErrorAction SilentlyContinue | ForEach-Object { "{0} size={1} time={2}" -f $_.Name,$_.Length,$_.LastWriteTime }
$dst = 'C:\Windows\Temp\agent_artifacts'
New-Item -ItemType Directory -Path $dst -Force | Out-Null
Get-ChildItem 'C:\Windows\Temp\netbuf_*.bin' -ErrorAction SilentlyContinue | ForEach-Object { Copy-Item $_.FullName (Join-Path $dst $_.Name) -Force }
Stop-Transcript | Out-Null
Set-Content -Path 'C:\Windows\Temp\agent_done.txt' -Value ('done ' + (Get-Date).ToString('HH:mm:ss'))
