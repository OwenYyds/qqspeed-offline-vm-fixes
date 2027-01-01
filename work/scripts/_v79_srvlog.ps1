[Console]::OutputEncoding=[Text.Encoding]::UTF8
$d='C:\Games\QQSpeed\服务器\bin\Logs'
$f = Get-ChildItem -LiteralPath $d -File | Sort-Object LastWriteTime | Select-Object -Last 2
$o=@()
$f | ForEach-Object { $o += ("FILE " + $_.Name + " size=" + $_.Length + " mtime=" + $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')) }
$newest=$f | Select-Object -Last 1
if($newest){
  $fs=[IO.File]::Open($newest.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
  $ms=New-Object IO.MemoryStream
  $fs.CopyTo($ms); $fs.Close()
  [IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\srvlog_v79.bin',$ms.ToArray())
  $o += ("COPIED " + $newest.Name + " " + $ms.Length)
}
$o
