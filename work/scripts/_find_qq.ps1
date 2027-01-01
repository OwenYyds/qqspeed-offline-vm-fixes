$needle='1223566602'
'=== registry HKCU search ==='
try { $r = reg query HKCU /f $needle /s 2>$null; if($r){ $r | Select-Object -First 30 } else { 'none' } } catch { 'regerr ' + $_ }
'=== registry HKLM Tencent-ish ==='
try { $r = reg query HKLM\SOFTWARE /f $needle /s 2>$null; if($r){ $r | Select-Object -First 20 } else { 'none' } } catch { 'regerr ' + $_ }
'=== file search ==='
$roots=@('C:\Games\QQSpeed\QQ飞车单机版','C:\Mac\Home\Documents\QQ飞车','C:\Users\owen\Documents','C:\Users\owen\AppData\Roaming','C:\Users\owen\AppData\Local','C:\Users\owen\AppData\LocalLow','C:\Users\owen\Desktop','C:\ProgramData\QQSpeed')
$ext=@('.ini','.cfg','.txt','.xml','.json','.lua','.log','.dat','.save','.conf','.yaml','.yml','.db')
foreach($root in $roots){
  if(-not (Test-Path -LiteralPath $root)){ continue }
  try {
    $hits = Get-ChildItem -LiteralPath $root -Recurse -File -ErrorAction SilentlyContinue |
      Where-Object { $_.Length -lt 8MB -and ($ext -contains $_.Extension.ToLower()) -and ($_.FullName -notmatch '\\vfs\\|\\CDNCache\\|\\data\\') } |
      Select-String -SimpleMatch -Pattern $needle -List -ErrorAction SilentlyContinue | Select-Object -First 25
    foreach($h in $hits){ 'HIT ' + $h.Path + ':' + $h.LineNumber }
  } catch { 'err ' + $root + ' ' + $_ }
}
'=== special small dirs ==='
try { Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Userdata' -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 2MB -and $_.Name -match '\.(ini|txt|cfg|dat)$' } | Select-String -SimpleMatch -Pattern $needle -List -ErrorAction SilentlyContinue | ForEach-Object { 'HIT2 ' + $_.Path + ':' + $_.LineNumber } } catch { }
'=== done ==='
