$ErrorActionPreference='SilentlyContinue'
$o=@()
$ap='C:\Windows\Temp\archhook.log'
$fi=Get-Item $ap
$o += ("arch size=" + $fi.Length + " mtime=" + $fi.LastWriteTime.ToString('HH:mm:ss'))
$fs=$fi.Open('Open','Read','ReadWrite')
if($fi.Length -gt 3000000){ $fs.Seek($fi.Length-3000000,'Begin') | Out-Null }
$br=New-Object System.IO.StreamReader($fs,[System.Text.Encoding]::ASCII)
$n=0; $hit=0
while(!$br.EndOfStream){
  $l=$br.ReadLine(); $n++
  if($l -match 'RGS #|RGS-OUT|GSS #|GSS-OUT|FORCE flag|WRAPCHK|ENC437'){
    $hit++
    if($hit -le 300){ $o += $l }
  }
}
$br.Close(); $fs.Close()
$o += ("TAIL_LINES=$n HIT=$hit")
[System.IO.File]::WriteAllLines('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\probe_tail.txt',$o)
