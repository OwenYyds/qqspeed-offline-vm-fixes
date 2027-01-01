$src='C:\Games\QQSpeed\服务器\bin\Kart28346'
$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\kcfg2'
$names=@('0A.yml','0D.yml','129099.yml','129099原装适配数据.yml','100039.yml','100041.yml','手感调节.txt','速度调节.txt','赛车属性模板.yml','218A车模板.yml','225模板.yml','157778 - 副本.yml','74362_.yml','EncryptKart.7z','定制车辆数据.zip')
foreach($n in $names){ $p=Join-Path $src $n; if(Test-Path -LiteralPath $p){ Copy-Item -LiteralPath $p -Destination $dst -Force; "copied $n" } else { "MISSING $n" } }
