foreach($f in 'cap_pw.png','cap_scr.png'){ Copy-Item -LiteralPath ('C:\Windows\Temp\'+$f) -Destination ('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\cap35_'+$f) -Force }
