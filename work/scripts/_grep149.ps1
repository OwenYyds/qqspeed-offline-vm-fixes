$m = Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'PHYS149','PHYSLOOKUP','PHYSGET' -Encoding Default -ErrorAction SilentlyContinue
"matches=" + @($m).Count
@($m) | Select-Object -Last 80 | ForEach-Object { $l=$_.Line; if($l.Length -gt 250){$l=$l.Substring(0,250)}; "$($_.LineNumber): $l" }
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($gp){ "GameApp pid=$($gp.Id) ws=$([int]($gp.WorkingSet64/1MB))MB" } else { "GameApp not running" }
$ah = Get-Item 'C:\Windows\Temp\archhook.log'; "ah len=$($ah.Length) mtime=$($ah.LastWriteTime.ToString('HH:mm:ss'))"
