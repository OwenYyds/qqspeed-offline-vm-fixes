$pat='1223566602'
foreach($hive in @('HKCU:\Software','HKLM:\Software\WOW6432Node','HKLM:\Software')){
  if(Test-Path $hive){
    Get-ChildItem -Path $hive -Recurse -ErrorAction SilentlyContinue -Depth 4 | Where-Object { $_.Name -match 'QQSpeed|Tencent|Speed|QQ飞车' } | ForEach-Object {
      Write-Output ("KEY " + $_.Name)
      try { $p = Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue; $p.PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' } | ForEach-Object { $v=[string]$_.Value; if($v.Length -gt 120){$v=$v.Substring(0,120)}; Write-Output ("   " + $_.Name + " = " + $v) } } catch {}
    }
  }
}
Write-Output "=== HKCU search values containing pat"
Get-ChildItem -Path 'HKCU:\Software' -Recurse -ErrorAction SilentlyContinue -Depth 5 | ForEach-Object {
  try { $p=Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue; $p.PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' -and ([string]$_.Value) -match $pat } | ForEach-Object { Write-Output ($_.Name + " @ " + $p.PSPath + " = " + $_.Value) } } catch {}
}
Write-Output "=== ClientRecords.ini"
Get-Content -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Userdata\ClientRecords.ini' -Raw -Encoding Default
Write-Output "=== QQSpeedRefit.ini"
Get-Content -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Userdata\QQSpeedRefit.ini' -Raw -Encoding Default
Write-Output "=== ReprotDataVFSData.ini"
Get-Content -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Userdata\ReprotDataVFSData.ini' -Raw -Encoding Default
Write-Output "=== strings of 点这个 别乱点.exe (ascii+utf16) matching QQ/uin/10105/1223"
$b=[System.IO.File]::ReadAllBytes('C:\Games\QQSpeed\QQ飞车单机版\点这个 别乱点.exe')
$asc=[System.Text.Encoding]::ASCII.GetString($b)
$uni=[System.Text.Encoding]::Unicode.GetString($b)
$gbk=[System.Text.Encoding]::GetEncoding(936).GetString($b)
foreach($s in @($asc,$uni,$gbk)){
  [regex]::Matches($s,'[ -~]{5,}') | ForEach-Object { $_.Value } | Where-Object { $_ -match 'QQ|Uin|UIN|10105|1223566602|login|Login|账号|密码|http|\.exe|\.ini' } | Select-Object -First 60 | ForEach-Object { Write-Output ("S: " + $_) }
  Write-Output "---"
}
