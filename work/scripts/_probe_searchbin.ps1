function HexToBytes([string]$h){ $b=New-Object byte[] ($h.Length/2); for($i=0;$i -lt $b.Length;$i++){ $b[$i]=[Convert]::ToByte($h.Substring($i*2,2),16) }; return $b }
$pats = @(
  @('gbk_name_old','e0cbd8bcc4e3b5c4c0cfb9b7'),
  @('utf8_name_old','e597a8e4b8b6e4bda0e79a84e88081e78b97'),
  @('gbk_sig','d7edcee8beadb8f3b0ebbeedcae9'),
  @('utf8_sig','e98689e8889ee7bb8fe99881e58d8ae58db7e4b9a6'),
  @('gbk_name_new','c9eeb4f3b5dad2bbc9eec7e9'),
  @('u32_old_uin','0a25ee48'),
  @('u32_old_identity','0600d040'),
  @('ascii_old_uin','31323233353636363032')
)
$enc=[Text.Encoding]::GetEncoding(28591)
$latinPats=@()
foreach($p in $pats){ $bytes=HexToBytes $p[1]; $latinPats += ,@($p[0],$enc.GetString($bytes)) }
$roots = @('C:\Games\QQSpeed\QQ飞车单机版\Userdata','C:\Users\owen\AppData\Roaming\Tencent','C:\Users\owen\Documents')
$files = @()
foreach($r in $roots){ if(Test-Path $r){ $files += Get-ChildItem -LiteralPath $r -Recurse -File -ErrorAction SilentlyContinue } }
$g='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$files += Get-ChildItem -LiteralPath $g -File -ErrorAction SilentlyContinue
$files += Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版' -File -ErrorAction SilentlyContinue
Write-Output "files=$($files.Count)"
foreach($f in $files){
  if($f.Length -gt 300MB -or $f.Length -eq 0){ continue }
  try { $bytes=[IO.File]::ReadAllBytes($f.FullName) } catch { continue }
  $s=$enc.GetString($bytes)
  foreach($lp in $latinPats){
    $idx=$s.IndexOf($lp[1])
    if($idx -ge 0){
      $n=0; $pos=@(); while($idx -ge 0 -and $n -lt 5){ $pos+=$idx; $idx=$s.IndexOf($lp[1],$idx+1); $n++ }
      Write-Output ("HIT {0} at {1} size={2} :: {3}" -f $lp[0], ($pos -join ','), $f.Length, $f.FullName)
    }
  }
}
Write-Output "=== registry"
foreach($rk in @('HKCU:\Software\Tencent','HKLM:\SOFTWARE\WOW6432Node\Tencent','HKLM:\SOFTWARE\Tencent')){
  if(Test-Path $rk){ Get-ChildItem $rk -Recurse -ErrorAction SilentlyContinue | Select-Object -First 40 | ForEach-Object { Write-Output ("KEY " + $_.Name); $_.GetValueNames() | ForEach-Object { Write-Output ("   " + $_ + " = " + ($_.ToString())) } } }
}
Write-Output "=== done"
