function TailGrep($path,$pat,$n){
  try {
    $fs = [System.IO.File]::Open($path,'Open','Read','ReadWrite')
    $len = $fs.Length
    $take = [Math]::Min($len, 2000000)
    $fs.Seek($len-$take,'Begin') | Out-Null
    $buf = New-Object byte[] $take
    [void]$fs.Read($buf,0,$take)
    $fs.Close()
    $txt = [System.Text.Encoding]::Default.GetString($buf)
    $lines = $txt -split "`n" | Where-Object { $_ -match $pat }
    "=== $path matches=$($lines.Count) ==="
    ($lines | Select-Object -Last $n) -join "`n"
  } catch { "ERR $path $_" }
}
TailGrep 'C:\Windows\Temp\render.log' 'Present|EndScene|Clear|Reset|DeviceLost' 25
