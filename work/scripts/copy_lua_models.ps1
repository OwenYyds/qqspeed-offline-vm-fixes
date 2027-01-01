$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\lua_dump_v37'
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Copy-Item -LiteralPath 'C:\Users\owen\Desktop\lua_dump\L0930_Model.luc' -Destination ($dst+'\L0930_BuyMoney_Model.luc') -Force
Get-ChildItem -LiteralPath 'C:\Users\owen\Desktop\lua_dump' -Filter '*LobbyUI*' | Copy-Item -Destination $dst -Force
