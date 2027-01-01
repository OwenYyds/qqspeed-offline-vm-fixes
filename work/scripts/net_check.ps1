foreach($id in 6412,9240,9968){ "--- pid $id ---"; Get-NetTCPConnection -OwningProcess $id -ErrorAction SilentlyContinue | ForEach-Object { "tcp $($_.LocalAddress):$($_.LocalPort) -> $($_.RemoteAddress):$($_.RemotePort) state=$($_.State)" } }
"--- launcher modules/ver ---"
Get-Process -Id 6412 -ErrorAction SilentlyContinue | ForEach-Object { $_.Modules | Where-Object { $_.ModuleName -match 'version|ws2|wininet|winhttp|Network' } | ForEach-Object { "$($_.ModuleName) $($_.FileName)" } }
