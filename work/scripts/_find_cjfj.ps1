[Console]::OutputEncoding=[Text.Encoding]::UTF8
$root='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\Res'
$hits = & findstr /s /m /c:"创建房间" "$root\*.luc" 2>$null
$hits | Select-Object -First 40
"count=" + ($hits | Measure-Object).Count
