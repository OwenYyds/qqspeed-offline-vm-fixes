$out='C:\Windows\Temp\ntcmp.out'; Remove-Item $out -ErrorAction SilentlyContinue
$p=Start-Process -FilePath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\ntcmp.exe' -ArgumentList '"\KnownDlls\ntdll.dll" "C:\Windows\Temp\ntdll_mapped.bin"' -RedirectStandardOutput $out -PassThru -WindowStyle Hidden
$p.WaitForExit(15000) | Out-Null; if(-not $p.HasExited){ $p.Kill(); 'killed' }
Get-Content $out -Tail 3
