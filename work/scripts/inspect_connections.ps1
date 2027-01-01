$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
Get-NetTCPConnection -RemotePort 27015,27016 -ErrorAction SilentlyContinue | ForEach-Object {
  $p=Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue
  "{0}:{1} -> {2}:{3} {4} pid={5} {6}" -f $_.LocalAddress,$_.LocalPort,$_.RemoteAddress,$_.RemotePort,$_.State,$_.OwningProcess,$p.ProcessName
}
"--- all local listeners 27xxx ---"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object {$_.LocalPort -ge 27000 -and $_.LocalPort -lt 28000} | ForEach-Object { $p=Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue; "{0}:{1} pid={2} {3}" -f $_.LocalAddress,$_.LocalPort,$_.OwningProcess,$p.ProcessName }
