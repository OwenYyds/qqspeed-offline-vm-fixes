$ErrorActionPreference='SilentlyContinue'
$o=@()
$p='C:\Windows\Temp\archhook.log'
foreach($pat in @('FORCE flag4cf20','CLEAR bit3','SKIP msgid','INJECT msgid','NET EXPAND #','NET DECODE #','WRAPCHK','WRAPSKIP','ENC437','WRAP437','TK437','DEC437','RGS #','GSS #')){
  $c=(Select-String -Path $p -Pattern $pat -Encoding ascii -SimpleMatch).Count
  $o += ("COUNT " + $pat + " = " + $c)
}
$o += '--- FORCE/CLEAR/SKIP/INJECT/EXPAND lines ---'
$o += Select-String -Path $p -Pattern 'FORCE flag4cf20','CLEAR bit3','SKIP msgid','INJECT msgid','NET EXPAND #' -Encoding ascii | ForEach-Object { $_.Line } | Select-Object -First 40
$o | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v66_arch_stats2.txt' -Encoding UTF8
