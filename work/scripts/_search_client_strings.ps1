$root = 'C:\Games\QQSpeed\QQ飞车单机版'
$latin = [Text.Encoding]::GetEncoding(28591)
$gbk = [Text.Encoding]::GetEncoding(936)
$needles = @{}
$needles['upd_bag'] = $gbk.GetBytes('正在为您更新背包数据')
$needles['fillchannel'] = $gbk.GetBytes('根据驾照等级没有可以打开的频道列表')
$needles['nosrv'] = $gbk.GetBytes('当前频道没有服务器')
$needles['zhuabao'] = $gbk.GetBytes('抓包')
$needles['FillChannel'] = [Text.Encoding]::ASCII.GetBytes('FillChannel')
$needles['RespLogin'] = [Text.Encoding]::ASCII.GetBytes('ResponseLogin')
$needles['DelayBecause'] = [Text.Encoding]::ASCII.GetBytes('Delay Because')
$needles['10053'] = [Text.Encoding]::ASCII.GetBytes('|10053|')
$needles['10054'] = [Text.Encoding]::ASCII.GetBytes('|10054|')
$nstr = @{}
foreach ($k in $needles.Keys) { $nstr[$k] = $latin.GetString($needles[$k]) }
$files = Get-ChildItem -LiteralPath $root -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 300MB -and $_.Extension -match '\.(dll|exe|lua|luc|ini|txt|xml|yml|json|cfg|dat|bin)$' }
Write-Output ("scan files: " + $files.Count)
foreach ($f in $files) {
  try {
    $b = [IO.File]::ReadAllBytes($f.FullName)
    $s = $latin.GetString($b)
    $hit = @()
    foreach ($k in $nstr.Keys) { if ($s.Contains($nstr[$k])) { $hit += $k } }
    if ($hit.Count -gt 0) { Write-Output ($f.FullName.Replace($root,'') + " :: " + ($hit -join ',')) }
  } catch {}
}
