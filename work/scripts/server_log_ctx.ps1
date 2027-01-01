$ErrorActionPreference='Continue'
$p='C:\Games\QQSpeed\服务器\bin\logs\20261226051922_log.txt'
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
$lines=@(); while(-not $sr.EndOfStream){ $lines+=$sr.ReadLine() }; $sr.Close(); $fs.Close()
Write-Output ("TOTAL="+$lines.Count)
for($i=0;$i -lt $lines.Count;$i++){
  if($lines[$i] -match '06:14:19|06:14:20|06:14:21|MsgID:100'){
    $a=[Math]::Max(0,$i-8); $b=[Math]::Min($lines.Count-1,$i+15)
    Write-Output ("---- idx=$i ----")
    for($j=$a;$j -le $b;$j++){ Write-Output ("{0}: {1}" -f $j,$lines[$j]) }
  }
}
