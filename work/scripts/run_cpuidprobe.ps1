$o='C:\Windows\Temp\cpuid.out'; Remove-Item $o -ErrorAction SilentlyContinue
$p=Start-Process -FilePath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\cpuidprobe.exe' -RedirectStandardOutput $o -PassThru -WindowStyle Hidden
$p.WaitForExit(10000) | Out-Null; Get-Content $o
