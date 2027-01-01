$ErrorActionPreference='SilentlyContinue'
$o=@()
$src='C:\Windows\Temp\game_plain.log'
if(Test-Path $src){
  Copy-Item $src '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\plain_v67.log' -Force
  $f=Get-Item $src
  $o += ("plain size=" + $f.Length + " mtime=" + $f.LastWriteTime.ToString('HH:mm:ss'))
} else { $o += 'no plain log' }
$ap='C:\Windows\Temp\archhook.log'
if(Test-Path $ap){ $f=Get-Item $ap; $o += ("arch size=" + $f.Length + " mtime=" + $f.LastWriteTime.ToString('HH:mm:ss')) }
$o += (Get-Process GameApp,QQSpeedMonitor,QQSpeedChatBrowser -ErrorAction SilentlyContinue | ForEach-Object { $_.Id.ToString() + ' ' + $_.ProcessName + ' ws=' + [int]($_.WorkingSet64/1MB) + ' start=' + $_.StartTime.ToString('HH:mm:ss') + ' thr=' + $_.Threads.Count })
$o | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v67_tail.txt' -Encoding UTF8
