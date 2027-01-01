$src='C:\Windows\Temp\game_plain.log'
$fs=[IO.File]::Open($src,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
$ms=New-Object IO.MemoryStream; $fs.CopyTo($ms); $fs.Close()
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v79b_game_plain.log',$ms.ToArray())
"copied $($ms.Length) at $(Get-Date -Format 'HH:mm:ss')"
