$dirs=@('C:\Windows\Temp','C:\ProgramData','C:\Program Files','C:\Program Files (x86)','C:\Users\Public','C:\Games\QQSpeed','C:\')
$since=(Get-Date).AddHours(-14)
foreach($d in $dirs){
  try{
    Get-ChildItem -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $since -and $_.FullName -notmatch '\\Windows\\WinSxS\\|\\Program Files\\WindowsApps|Microsoft\\Windows\\|\\Qt\\|\\node_modules\\|\\Users\\owen\\AppData' } | Select-Object -First 400 | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.LastWriteTime.ToString('HH:mm:ss'),$_.Length,$_.FullName) }
  }catch{}
}
Write-Output "=== done"
