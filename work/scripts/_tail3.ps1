function Tail($path,$n){
  try {
    $fs = [System.IO.File]::Open($path,'Open','Read','ReadWrite')
    $len = $fs.Length
    $take = [Math]::Min($len, 60000)
    $fs.Seek($len-$take,'Begin') | Out-Null
    $buf = New-Object byte[] $take
    [void]$fs.Read($buf,0,$take)
    $fs.Close()
    $txt = [System.Text.Encoding]::Default.GetString($buf)
    $lines = $txt -split "`n"
    "=== $path len=$len ==="
    ($lines | Select-Object -Last $n) -join "`n"
  } catch { "ERR $path $_" }
}
Tail 'C:\Windows\Temp\archhook.log' 25
Tail 'C:\Windows\Temp\game_plain.log' 15
