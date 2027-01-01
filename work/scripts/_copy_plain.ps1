$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,$enc); $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
[IO.File]::WriteAllText('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_plain_now.log',$txt,[Text.Encoding]::UTF8)
Write-Output ("copied lines=" + ($txt -split "`r?`n").Count)
