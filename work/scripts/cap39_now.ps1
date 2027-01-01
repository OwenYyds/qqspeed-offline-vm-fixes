& 'C:\Users\owen\Desktop\cap_now.ps1'
foreach($f in 'cap_pw.png','cap_scr.png'){ Copy-Item -LiteralPath ('C:\Windows\Temp\'+$f) -Destination ('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\cap39_'+$f) -Force }
