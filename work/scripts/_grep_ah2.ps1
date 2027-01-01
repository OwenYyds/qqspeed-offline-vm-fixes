$p = 'C:\Windows\Temp\archhook.log'
$fs = [System.IO.File]::Open($p,'Open','Read','ReadWrite')
$sr = New-Object System.IO.StreamReader($fs, [System.Text.Encoding]::Default)
$out = New-Object System.Collections.ArrayList
while(($line = $sr.ReadLine()) -ne $null){
  if($line -match 'GOTO-SCREEN|KARTPHYS PATCH|DBPATCH #|DIRECT100|CONN2 SELF|W74 loaded'){ [void]$out.Add($line) }
}
$sr.Close(); $fs.Close()
"count=$($out.Count)"
($out | Select-Object -Last 60) -join "`n"
