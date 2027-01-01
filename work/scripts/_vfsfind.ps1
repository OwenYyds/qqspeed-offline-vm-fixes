$ErrorActionPreference='Continue'
$base='C:\Games\QQSpeed\QQ飞车单机版'
$needle='mapsel.luc'
foreach ($n in 'res.vfs','res1.vfs','res2.vfs','res3.vfs') {
  $p=Join-Path $base $n
  if (-not (Test-Path -LiteralPath $p)) { "MISSING $n"; continue }
  $fs=[System.IO.File]::OpenRead($p)
  $buf=New-Object byte[] (16MB)
  $enc=[System.Text.Encoding]::ASCII
  $off=0; $found=@()
  while (($r=$fs.Read($buf,0,$buf.Length)) -gt 0) {
    $s=$enc.GetString($buf,0,$r)
    $i=$s.IndexOf($needle)
    while ($i -ge 0) { $found += ($off+$i); $i=$s.IndexOf($needle,$i+1) }
    $off+=$r
    if ($found.Count -gt 5) { break }
  }
  $fs.Close()
  "$n len=$off found=$($found.Count) at=$($found -join ',')"
}
