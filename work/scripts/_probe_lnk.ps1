$ErrorActionPreference='Continue'
$sh = New-Object -ComObject WScript.Shell
$paths = @('C:\Users\owen\Desktop','C:\Users\Public\Desktop','C:\Users\owen\AppData\Roaming\Microsoft\Windows\Start Menu')
foreach($p in $paths){
  Get-ChildItem -LiteralPath $p -Recurse -Filter *.lnk -ErrorAction SilentlyContinue | ForEach-Object {
    try { $l=$sh.CreateShortcut($_.FullName); if($l.TargetPath -match 'QQSpeed|点我|GameApp|服务器'){ "LNK=$($_.FullName) -> $($l.TargetPath) args=$($l.Arguments) cwd=$($l.WorkingDirectory)" } } catch {}
  }
}
"--- all desktop lnk:"
Get-ChildItem -LiteralPath 'C:\Users\owen\Desktop' -Filter *.lnk -ErrorAction SilentlyContinue | ForEach-Object { try { $l=$sh.CreateShortcut($_.FullName); "D=$($_.Name) -> $($l.TargetPath)" } catch {} }
