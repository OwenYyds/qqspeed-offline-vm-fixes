$ErrorActionPreference='SilentlyContinue'
$dest='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence'
$plain='C:\Windows\Temp\game_plain.log'
$fi=Get-Item $plain; "plain size=$($fi.Length) mtime=$($fi.LastWriteTime.ToString('HH:mm:ss'))"
Copy-Item -LiteralPath $plain -Destination (Join-Path $dest 'plain_v68.log') -Force
$arch='C:\Windows\Temp\archhook.log'
$fs=[IO.File]::Open($arch,'Open','Read','ReadWrite')
$len=$fs.Length; "arch size=$len"
$n=[Math]::Min([long]4000000,$len)
$fs.Seek(-$n,'End')|Out-Null
$buf=New-Object byte[] $n
$got=$fs.Read($buf,0,[int]$n)
$fs.Close()
[IO.File]::WriteAllBytes((Join-Path $dest 'arch_v68_tail4m.bin'),$buf[0..($got-1)])
$txt=[Text.Encoding]::ASCII.GetString($buf,0,$got)
$lines=$txt -split "`n"
"arch tail lines=$($lines.Count)"
$hits=@()
foreach($l in $lines){ if($l -match 'RGS #|RGS-OUT|GSS #|GSS-OUT|WRAPCHK|ENC437|SZ|STACK'){ $hits += $l } }
"hits=$($hits.Count)"
[IO.File]::WriteAllLines((Join-Path $dest 'arch_v68_hits.txt'),$hits)
$hits | Select-Object -First 80 | ForEach-Object { $_.Substring(0,[Math]::Min(400,$_.Length)) }
'--- end reads ---'
