$out='C:\Windows\Temp\ntcmp.out'; Remove-Item $out -ErrorAction SilentlyContinue
$p=Start-Process -FilePath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\ntcmp.exe' -WorkingDirectory 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64' -RedirectStandardOutput $out -PassThru -WindowStyle Hidden
$p.WaitForExit(15000) | Out-Null; if(-not $p.HasExited){ $p.Kill(); 'killed' }
Get-Content $out -Raw
