$ErrorActionPreference="SilentlyContinue"
function FindBytes($hay,[byte[]]$needle){
  if($hay.Length -lt $needle.Length){return $false}
  $n=$needle.Length
  $first=$needle[0]
  $idx=0
  while($true){
    $i=[Array]::IndexOf($hay,$first,$idx)
    if($i -lt 0 -or $i -gt ($hay.Length-$n)){return $false}
    $ok=$true
    for($k=1;$k -lt $n;$k++){ if($hay[$i+$k] -ne $needle[$k]){$ok=$false;break} }
    if($ok){return $true}
    $idx=$i+1
  }
}
$pats=@(
  @{n='genjujiazhao'; b=[byte[]]@(0xb8,0xf9,0xbe,0xdd,0xbc,0xdd,0xd5,0xd5); u=[byte[]]@()},
  @{n='pindao_liebiao'; b=[byte[]]@(0xc6,0xb5,0xb5,0xc0,0xc1,0xd0,0xb1,0xed); u=[byte[]]@()},
  @{n='beibao_shuju'; b=[byte[]]@(0xb1,0xb3,0xb0,0xfc,0xca,0xfd,0xbe,0xdd); u=[byte[]]@()},
  @{n='shaohou_chongshi'; b=[byte[]]@(0xc9,0xd4,0xba,0xf3,0xd6,0xd8,0xca,0xd4); u=[byte[]]@()},
  @{n='meiyou_fuwuqi'; b=[byte[]]@(0xc3,0xbb,0xd3,0xd0,0xb7,0xfe,0xce,0xf1,0xc6,0xf7); u=[byte[]]@()},
  @{n='FillChannel'; b=[byte[]]@(0x46,0x69,0x6c,0x6c,0x43,0x68,0x61,0x6e,0x6e,0x65,0x6c); u=[byte[]]@()}
)
$roots=@(); foreach($d in Get-ChildItem -Path "C:\Games\QQSpeed" -Directory){ $p=Join-Path $d.FullName "Releasephysx27_64"; if(Test-Path $p){ $roots += $p } }; $roots += "C:\Games\QQSpeed\QQ*\Releasephysx27_64"
$files=@()
foreach($r in $roots){ $files += Get-ChildItem -Path $r -Recurse -Include *.dll,*.exe,*.lua,*.luc,*.txt,*.cfg,*.ini -File | Where-Object { $_.Length -lt 80MB } }
$out=@()
$out += ("files=" + $files.Count)
foreach($f in $files){
  try { $b=[System.IO.File]::ReadAllBytes($f.FullName) } catch { continue }
  foreach($p in $pats){
    if(FindBytes $b $p.b){ $out += ("HIT " + $p.n + " :: " + $f.FullName + " (" + $b.Length + ")") }
  }
}
$out | Set-Content -Path C:\Windows\Temp\_scan2.txt -Encoding UTF8
