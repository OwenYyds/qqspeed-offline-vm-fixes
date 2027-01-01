"--- Program Files AntiCheatExpert ---"
Get-ChildItem 'C:\Program Files\AntiCheatExpert' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 30 | ForEach-Object { "$($_.FullName) size=$($_.Length) mtime=$($_.LastWriteTime.ToString('HH:mm:ss'))" }
"--- ProgramData AntiCheatExpert ---"
Get-ChildItem 'C:\ProgramData\AntiCheatExpert' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 30 | ForEach-Object { "$($_.FullName) size=$($_.Length) mtime=$($_.LastWriteTime.ToString('HH:mm:ss'))" }
"--- ACE services ---"
Get-CimInstance Win32_Service | Where-Object { $_.Name -match 'ACE|AntiCheat|SGuard|TGuard' } | ForEach-Object { "name=$($_.Name) state=$($_.State) start=$($_.StartMode) path=[$($_.PathName)] pid=$($_.ProcessId) exit=$($_.ExitCode)" }
"--- ACE-BASE registry full ---"
& reg.exe query 'HKLM\SYSTEM\CurrentControlSet\Services\ACE-BASE' /s 2>&1 | Out-String
"--- ACE-BASE.sys signature ---"
$f='C:\Windows\System32\drivers\ACE-BASE.sys'
if(Test-Path $f){ $fi=Get-Item $f; "size=$($fi.Length) sha=$((Get-FileHash $f -Algorithm SHA256).Hash) version=$($fi.VersionInfo.FileVersion) company=$($fi.VersionInfo.CompanyName)"; (Get-AuthenticodeSignature $f | Format-List Status,StatusMessage,SignerCertificate | Out-String) }
"--- recent files created in Program Files/ProgramData/Windows Temp around 03:31 ---"
Get-ChildItem 'C:\Program Files\AntiCheatExpert','C:\ProgramData\AntiCheatExpert','C:\Windows\Temp' -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-8) } | Sort-Object LastWriteTime -Descending | Select-Object -First 20 | ForEach-Object { "$($_.FullName) size=$($_.Length) mtime=$($_.LastWriteTime.ToString('HH:mm:ss'))" }
