$ErrorActionPreference='Continue'
$dirs = Get-ChildItem 'C:\ProgramData\Microsoft\Windows\WER\ReportArchive' -Directory | Where-Object { $_.Name -like 'AppCrash_GameApp*' } | Sort-Object LastWriteTime -Descending | Select-Object -First 6
foreach($d in $dirs){
  "=== " + $d.Name + " " + $d.LastWriteTime.ToString('HH:mm:ss')
  $w = Join-Path $d.FullName 'Report.wer'
  if(Test-Path $w){ (Get-Content $w | Select-String '^(Sig\[|DynamicSig\[|EventType|AppPath|AppName|Exception|LoadedModule)' | Select-Object -First 30) -replace "`0","" | ForEach-Object { $_.Line } }
}
"=== temp dmp ==="
Get-ChildItem 'C:\ProgramData\Microsoft\Windows\WER\Temp' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { $_.Name + " " + $_.Length + " " + $_.LastWriteTime.ToString('HH:mm:ss') }
Get-ChildItem 'C:\ProgramData\Microsoft\Windows\WER\ReportQueue' -Directory -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 4 | ForEach-Object { "Q " + $_.Name + " " + $_.LastWriteTime.ToString('HH:mm:ss') }
"=== d3d9 info ==="
$d='C:\Windows\System32\d3d9.dll'; $fi=Get-Item $d; "size=$($fi.Length) ver=$($fi.VersionInfo.FileVersion)"; Copy-Item $d '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\d3d9_vm.dll' -Force
"=== d3dx/dinput modules loaded? ==="
