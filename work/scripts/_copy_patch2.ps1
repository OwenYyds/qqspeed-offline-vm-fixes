$ErrorActionPreference='Stop'
$src='C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\offline_server_patched.exe'
$dst='C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe'
$bak='C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe.orig'
# exclude the pinned file section from moves
& robocopy $src $dst /B /NP /NFL /NDL | Out-Null
Write-Output ("robocopy exit=" + $LASTEXITCODE)
try{
  $s=[System.IO.File]::Open($dst,'Open','ReadWrite','None')
  $bytes=[System.IO.File]::ReadAllBytes($src)
  $s.Seek(0,'Begin')|Out-Null; $s.Write($bytes,0,$bytes.Length); $s.SetLength($bytes.Length); $s.Close()
  Write-Output 'overwrite open-none ok'
}catch{ Write-Output ("overwrite fail: "+$_.Exception.Message) }
Write-Output ("size="+(Get-Item -LiteralPath $dst).Length)
Write-Output ("hash="+(Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash)
Write-Output "=== done"
