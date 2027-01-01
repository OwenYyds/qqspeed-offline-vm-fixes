$ErrorActionPreference='SilentlyContinue'
$root='C:\Games\QQSpeed\QQ飞车单机版'
Write-Output "=== find 1223566602 in game dir ==="
Get-ChildItem -Path $root -Recurse -File -Include *.ini,*.cfg,*.txt,*.xml,*.json,*.dat,*.lua,*.luc,*.log | ForEach-Object {
  $f=$_
  try {
    $fs=[System.IO.File]::Open($f.FullName,'Open','Read','ReadWrite')
    $sr=New-Object System.IO.StreamReader($fs,[System.Text.Encoding]::GetEncoding(936))
    $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
    if($txt -match '1223566602'){ Write-Output ("HIT: " + $f.FullName + " (" + $f.Length + ")") }
  } catch {}
}
Write-Output "=== Userdata listing ==="
Get-ChildItem -Path "$root\Userdata" -Recurse -File | Select-Object FullName,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 300
Write-Output "=== root listing ==="
Get-ChildItem -Path $root | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 300
Write-Output "=== reg search ==="
Get-ChildItem -Path 'HKCU:\Software' -Recurse | ForEach-Object {
  $k=$_; $p=$k.Name
  $props=$k.GetValueNames()
  foreach($n in $props){
    $v=$k.GetValue($n)
    if("$v" -match '1223566602' -or $p -match 'QQSpeed|Speed|飞车|Tencent'){ Write-Output ("$p :: $n = $v") }
  }
}
Write-Output "=== done ==="
