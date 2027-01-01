$ErrorActionPreference='SilentlyContinue'
$b='C:\Games\QQSpeed\服务器\bin\Config\'
foreach($f in @('LegendarySkin.yml','ShapeRefitCfg.yml')){
  '===== '+$f
  $lines = Get-Content -LiteralPath ($b+$f) -Encoding UTF8
  ('lines='+$lines.Count)
  ($lines | Select-Object -First 60) -join "`n"
}
