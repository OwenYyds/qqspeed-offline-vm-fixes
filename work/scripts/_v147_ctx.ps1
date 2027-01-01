function Ctx($path,$a,$b){
  $fs=[IO.File]::Open($path,'Open','Read','ReadWrite')
  $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
  $n=0
  while(($line=$sr.ReadLine()) -ne $null){ $n++; if($n -ge $a -and $n -le $b){ "{0}: {1}" -f $n,$line } }
  $sr.Close();$fs.Close()
}
'=== archhook 321958-321975'
Ctx 'C:\Windows\Temp\archhook.log' 321958 321975
'=== game_plain 19718-19740'
Ctx 'C:\Windows\Temp\game_plain.log' 19718 19740
