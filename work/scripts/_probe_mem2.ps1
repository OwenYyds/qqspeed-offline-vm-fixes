$p=Get-Process -Id 10296 -ErrorAction SilentlyContinue
if($p){ Write-Output ("Base="+(('0x{0:X}' -f [int64]$p.Modules[0].BaseAddress))) } else { Write-Output 'no proc' }
Write-Output "=== done"
