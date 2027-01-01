$ErrorActionPreference='SilentlyContinue'
$o=@()
$ap='C:\Windows\Temp\archhook.log'
$si=New-Object System.IO.StreamReader($ap,[System.Text.Encoding]::ASCII)
$n=0; $hit=0
while(!$si.EndOfStream){
  $l=$si.ReadLine(); $n++
  if($l -match 'RGS #|RGS-OUT|GSS #|GSS-OUT|FORCE flag|WRAPCHK|ENC437'){
    $hit++
    if($hit -le 400){ $o += $l }
  }
}
$si.Close()
$o += ("TOTAL_LINES=$n HIT=$hit")
[System.IO.File]::WriteAllLines('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\probe_rgs_all.txt',$o)
