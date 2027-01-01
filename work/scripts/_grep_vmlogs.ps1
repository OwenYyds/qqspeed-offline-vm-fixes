$paths = @('C:\Games\QQSpeed\QQ飞车单机版\Logs','C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\Logs','C:\Windows\Temp\game_plain.log')
foreach($p in $paths){ if(Test-Path -LiteralPath $p){ $i=Get-Item -LiteralPath $p; '{0}  {1}  {2}' -f $i.Length,$i.LastWriteTime,$p } }
$files = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Logs' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 6
foreach($f in $files){ '=== '+$f.Name+'  '+$f.Length+'  '+$f.LastWriteTime; Select-String -LiteralPath $f.FullName -Pattern 'FillChannel|频道|ResponseLogin|背包' -Encoding Default | Select-Object -Last 12 | ForEach-Object { $_.Line } }
'=== plain tail matches'
if(Test-Path -LiteralPath 'C:\Windows\Temp\game_plain.log'){ Select-String -LiteralPath 'C:\Windows\Temp\game_plain.log' -Pattern 'FillChannel|频道|ResponseLogin|背包|登录流程|ProcessLogin' -Encoding Default | Select-Object -Last 30 | ForEach-Object { $_.Line } }
