$ErrorActionPreference='SilentlyContinue'
$out='C:\Windows\Temp\agent_dumps'
New-Item -ItemType Directory -Force -Path $out | Out-Null
foreach($f in @('net_msg100.bin','inner_msg100.bin','expanded_msg100.bin','net_msg28346.bin','netbuf_1.bin','netbuf_2.bin','netbuf_3.bin')){
  $p=Join-Path 'C:\Windows\Temp' $f
  if(Test-Path $p){ Copy-Item $p (Join-Path $out $f) -Force; $i=Get-Item $p; Write-Output ("{0} {1} {2}" -f $f,$i.Length,$i.LastWriteTime) } else { Write-Output ("MISSING {0}" -f $f) }
}
