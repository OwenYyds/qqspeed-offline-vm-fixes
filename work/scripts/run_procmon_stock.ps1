$ErrorActionPreference='Continue'
$out='C:\Windows\Temp\procmon_stock.out'; Remove-Item $out -ErrorAction SilentlyContinue
$pm='\\Mac\Home\Downloads\PJs\TXtrash\work\tools\procmon\Procmon64a.exe'
$vt='\\Mac\Home\Downloads\PJs\TXtrash\work\tests\vertest.exe'
& 'C:\Windows\System32\taskkill.exe' /f /im Procmon64a.exe 2>$null | Out-Null
Start-Sleep -Milliseconds 500
$pml='C:\Windows\Temp\vstock.pml'; Remove-Item $pml -ErrorAction SilentlyContinue
Start-Process -FilePath $pm -ArgumentList "/AcceptEula /Quiet /Minimized /BackingFile $pml" | Out-Null
Start-Sleep -Seconds 3
$o='C:\Windows\Temp\vstock.out'; Remove-Item $o -ErrorAction SilentlyContinue
$p=Start-Process -FilePath $vt -ArgumentList '"C:\Windows\System32\version.dll"' -RedirectStandardOutput $o -PassThru -WindowStyle Hidden
$p.WaitForExit(10000) | Out-Null
"vertest exited=" + $p.HasExited | Add-Content $out
Start-Sleep -Seconds 2
& $pm /Terminate | Out-Null
Start-Sleep -Seconds 2
$csv='C:\Windows\Temp\vstock.csv'; Remove-Item $csv -ErrorAction SilentlyContinue
Start-Process -FilePath $pm -ArgumentList "/AcceptEula /OpenLog $pml /SaveAs $csv" -Wait -WindowStyle Hidden | Out-Null
Start-Sleep -Seconds 1
$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vstock_procmon.csv'
$sr=New-Object IO.StreamReader($csv); $hdr=$sr.ReadLine(); $sw=New-Object IO.StreamWriter($dst,$false,[Text.UTF8Encoding]::new($false)); $sw.WriteLine($hdr); $n=0;$np=0
while(($line=$sr.ReadLine()) -ne $null){ $n++; if($line -match 'vertest\.exe'){ $np++; $sw.WriteLine($line) } }
$sr.Close(); $sw.Close(); "total=$n vertest=$np" | Add-Content $out
if(Test-Path $o){ Get-Content $o | Add-Content $out }
Get-Content $out
