$ErrorActionPreference='SilentlyContinue'
$L=[System.Text.Encoding]::GetEncoding(28591)
$pats=@()
$pats += ,@('gbk_haoni','e0cbd8bcc4e3b5c4c0cfb9b7')
$pats += ,@('gbk_zuowu','d7edcee8beadb8f3b0ebbeedcae9')
$pats += ,@('gbk_shenda','c9eeb4f3b5dad2bbc9eec7e9')
$pats += ,@('ascii_1223566602','31323233353636363032')
$pats += ,@('u32_1223566602','0a25ee48')
$pats += ,@('u32_identity','0600d040')

function Find-Pat($path){
  try{
    $fi=Get-Item -LiteralPath $path
    if($fi.Length -gt 40MB){ return }
    $fs=[System.IO.File]::OpenRead($path)
    $ms=New-Object System.IO.MemoryStream
    $fs.CopyTo($ms); $fs.Close()
    $s=$L.GetString($ms.ToArray()); $ms.Close()
    foreach($p in $pats){
      $hex=$p[1]; $b=New-Object byte[] ($hex.Length/2)
      for($i=0;$i -lt $b.Length;$i++){$b[$i]=[Convert]::ToByte($hex.Substring($i*2,2),16)}
      $needle=$L.GetString($b)
      $idx=$s.IndexOf($needle)
      if($idx -ge 0){ Write-Output ("HIT {0} off=0x{1:x} in {2} (size {3})" -f $p[0],$idx,$path,$fi.Length) }
    }
  }catch{}
}
Write-Output "--- server bin listing"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin' -Force | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.Length,$_.LastWriteTime,$_.Name) }
Write-Output "--- scanning small files"
$roots=@('C:\Games\QQSpeed\服务器\bin','C:\ProgramData\MySQL\MySQL Server 8.0\Data')
foreach($d in $roots){
  Get-ChildItem -LiteralPath $d -File -Force -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.Length -le 40MB -and $_.FullName -notmatch 'Navicat' } | ForEach-Object { Find-Pat $_.FullName }
}
foreach($f in @('C:\Games\QQSpeed\QQ飞车单机版\User.db','C:\Games\QQSpeed\QQ飞车单机版\Player.db','C:\Games\QQSpeed\QQ飞车单机版\DirSvrInfo1.ini','C:\Games\QQSpeed\QQ飞车单机版\client.ini')){
  Find-Pat $f
}
Write-Output "=== done"
