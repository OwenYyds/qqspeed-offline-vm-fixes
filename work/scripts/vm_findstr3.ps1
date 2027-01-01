$ErrorActionPreference='Continue'
$g=Get-Process GameApp -ErrorAction SilentlyContinue
foreach($p in $g){ "GameApp pid=$($p.Id) path=$($p.Path) start=$($p.StartTime)" }
$dirs=@()
if($g){ $dirs += (Split-Path $g[0].Path -Parent) }
$dirs += (Get-ChildItem -LiteralPath 'C:\Games\QQSpeed' -Directory | Where-Object { $_.Name -like 'QQ*' } | ForEach-Object { Join-Path $_.FullName 'Releasephysx27_64' })
foreach($d in ($dirs | Select-Object -Unique)){
  "DIR: $d exists=$(Test-Path -LiteralPath $d)"
  $tk=Join-Path $d 'Top-Kart.dll'
  if(Test-Path -LiteralPath $tk){
    $fs=[IO.File]::OpenRead($tk); $buf=New-Object byte[] 64MB; $n=$fs.Read($buf,0,$buf.Length); $fs.Close()
    $txt=[Text.Encoding]::GetEncoding(28591).GetString($buf,0,$n)
    foreach($k in @('OnResponseLogin2','FillChannel','OnCommonServerLogin','CResponseLoginPara','DreamlandLog')){
      $c=0; $i=0; while(($i=$txt.IndexOf($k,$i,[StringComparison]::Ordinal)) -ge 0){ $c++; $i++; if($c -ge 5){break} }
      "  $k hits=$c"
    }
  }
}
