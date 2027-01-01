"--- archhook exit lines ---"
Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'CALL NtTerminateProcess|CALL RtlExitUserProcess|CALL NtRaiseHardError|=== native' | ForEach-Object { $_.Line }
"--- last 80 lines before dbghelp ---"
$lines = Get-Content 'C:\Windows\Temp\archhook.log'
$idx = -1
for($i=$lines.Count-1; $i -ge 0; $i--){ if($lines[$i] -match 'dbghelp\.dll\+0x756ce'){ $idx=$i; break } }
"idx=$idx total=$($lines.Count)"
if($idx -ge 0){ $s=[Math]::Max(0,$idx-60); $lines[$s..$idx] | Select-Object -Last 60 }
