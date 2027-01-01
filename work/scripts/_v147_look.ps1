function GrepLog($path, $pat, $max=25) {
  try {
    $fs=[IO.File]::Open($path,'Open','Read','ReadWrite')
    $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
    $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
    $lines=$txt -split "`n"
    $hit=@(); for($i=0;$i -lt $lines.Length;$i++){ if($lines[$i] -match $pat){ $hit += ("{0}: {1}" -f ($i+1), $lines[$i].TrimEnd()) } }
    "== $path lines=$($lines.Length) hits=$($hit.Count)"
    $hit | Select-Object -Last $max
  } catch { "ERR $path $_" }
}
GrepLog 'C:\Windows\Temp\game_plain.log' '28346|bad conversion|WriteKartPhys' 20
GrepLog 'C:\Windows\Temp\archhook.log' '28346|bad conversion|ByteP' 20
'--- tail game_plain'
try { $fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite'); $fs.Seek(-1500,'End')|Out-Null; $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $sr.ReadToEnd() } catch { $_ }
