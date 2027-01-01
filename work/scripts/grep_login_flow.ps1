$p='C:\Windows\Temp\game_plain.log'
$lines=[IO.File]::ReadAllLines($p,[Text.Encoding]::GetEncoding(936))
$lines | Select-String -Pattern '\[初始化|CMsgDataCache|ProcessLogin|RequestLogin|ID_CMS|Login|login|登陆|登录|CreateOtherModule' | Select-Object -First 120 | ForEach-Object { $_.Line }
