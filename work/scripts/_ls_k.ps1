$o=New-Object System.Collections.ArrayList
foreach($d in @('C:\Games\QQSpeed\服务器\bin\Kart28346','C:\Games\QQSpeed\服务器\bin\Kart')){
  if(Test-Path -LiteralPath $d){
    foreach($f in Get-ChildItem -LiteralPath $d -File){ [void]$o.Add(($d + '|' + $f.Name + '|' + $f.Length)) }
    "DIR $d count=" + (Get-ChildItem -LiteralPath $d -File).Count
  } else { "DIR $d MISSING" }
}
$txt = $o -join "`n"
[IO.File]::WriteAllText('C:\Windows\Temp\ls_k.txt', $txt, (New-Object Text.UTF8Encoding($false)))
Copy-Item 'C:\Windows\Temp\ls_k.txt' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\ls_k.txt' -Force
"total=" + $o.Count
