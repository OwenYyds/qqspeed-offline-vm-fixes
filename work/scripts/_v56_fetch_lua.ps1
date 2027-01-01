$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\lua_dump_lua'
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Copy-Item -Path 'C:\Users\owen\Desktop\lua_dump\LUA_*.lua' -Destination $dst -Force
Copy-Item -Path 'C:\Users\owen\Desktop\lua_dump\L*.luc' -Destination $dst -Force
Copy-Item -LiteralPath 'C:\Windows\Temp\game_plain.log' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_game_plain_v56.log' -Force
Copy-Item -LiteralPath 'C:\Windows\Temp\archhook.log' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_archhook_v56.log' -Force
Get-ChildItem $dst -Filter 'LUA_*' | ForEach-Object { "$($_.Name) $($_.Length)" }
