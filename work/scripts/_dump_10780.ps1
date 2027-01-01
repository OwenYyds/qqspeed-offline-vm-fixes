$ErrorActionPreference='SilentlyContinue'
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
$out=New-Object System.Collections.Generic.List[string]
$in=$false
foreach($l in $lines){
  if($l -match '^\[10780\]'){ $in=$true }
  elseif($l -match '^\[\d+\]'){ $in=$false }
  if($in){ $out.Add($l) }
}
[IO.File]::WriteAllLines('C:\Windows\Temp\p10780.txt',$out,[Text.Encoding]::UTF8)
"count=" + $out.Count
Copy-Item 'C:\Windows\Temp\p10780.txt' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\p10780_utf8.txt' -Force
"copied"
