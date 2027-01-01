$enc=[Text.Encoding]::GetEncoding(936)
function Tail($p,$n){ try { $fs=[IO.File]::Open($p,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,$enc); $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close(); ($txt -split "`n") | Select-Object -Last $n } catch { "ERR $p " + $_.Exception.Message } }
'--- GameApp ---'
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB start=$($_.StartTime.ToString('HH:mm:ss'))" }
'--- game_plain tail ---'
Tail 'C:\Windows\Temp\game_plain.log' 12
'--- grep game_plain ---'
$t = Tail 'C:\Windows\Temp\game_plain.log' 100000
$t | Select-String -Pattern 'UpdateMoney|GotoUIScreen|FillChannel|LoadRoomData|Socket send some data|Unable to connnect|ProcessLogin End|OnResponseLogin2' | Select-Object -Last 12 | ForEach-Object { $_.Line }
'--- srvlog newest ---'
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
"newest=$($lg.Name) len=$($lg.Length) mtime=$($lg.LastWriteTime.ToString('HH:mm:ss'))"
Tail $lg.FullName 25
