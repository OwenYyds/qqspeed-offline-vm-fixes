$ErrorActionPreference='Continue'
$since=(Get-Date).AddMinutes(-40)
"=== Event ID 1000 Raw ==="
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000; StartTime=$since} -ErrorAction SilentlyContinue | ForEach-Object { $_.TimeCreated.ToString('HH:mm:ss') + " " + ($_.Properties | ForEach-Object { $_.Value }) -join ' | ' } | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\wer_events.txt' -Encoding UTF8
$dirs = Get-ChildItem 'C:\ProgramData\Microsoft\Windows\WER\ReportArchive' -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'AppCrash_GameApp*' } | Sort-Object LastWriteTime -Descending | Select-Object -First 3
foreach($d in $dirs){
  "=== " + $d.FullName + " " + $d.LastWriteTime.ToString('HH:mm:ss')
  Get-ChildItem $d.FullName -Force -ErrorAction SilentlyContinue | ForEach-Object { "  F " + $_.Name + " len=" + $_.Length }
  $w = Join-Path $d.FullName 'Report.wer'
  if(Test-Path -LiteralPath $w){
    $dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\wer_latest.wer'
    Copy-Item -LiteralPath $w -Destination $dst -Force
    "copied report to $dst"
    break
  }
}
"=== dumps anywhere ==="
Get-ChildItem 'C:\ProgramData\Microsoft\Windows\WER','C:\Users\owen\AppData\Local\CrashDumps','C:\Windows\Minidump' -Recurse -Include *.dmp -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { $_.FullName + " len=" + $_.Length + " " + $_.LastWriteTime.ToString('HH:mm:ss') }
"=== done ==="
