$src='C:\Windows\Temp\game_plain.log'
$fs=[IO.File]::Open($src,'Open','Read','ReadWrite')
$dst=[IO.File]::Create('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_game_plain_v58.log')
$fs.CopyTo($dst)
$dst.Close(); $fs.Close()
'copied'
