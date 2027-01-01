$d='C:\ProgramData\Microsoft\Windows\WER\ReportArchive'
Get-ChildItem $d -Directory | Where-Object { $_.Name -like 'AppCrash_GameApp*' -and $_.LastWriteTime -gt (Get-Date).AddMinutes(-20) } | Sort-Object LastWriteTime -Descending | Select-Object -First 3 | ForEach-Object {
  "DIR $($_.FullName) mtime=$($_.LastWriteTime.ToString('HH:mm:ss'))"
  Get-ChildItem $_.FullName -File | ForEach-Object { "  $($_.Name) size=$($_.Length)" }
}
$latest=Get-ChildItem $d -Directory | Where-Object { $_.Name -like 'AppCrash_GameApp*' -and $_.LastWriteTime -gt (Get-Date).AddMinutes(-20) } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if($latest){
  $dmp=Get-ChildItem $latest.FullName -Filter '*.dmp' | Sort-Object Length -Descending | Select-Object -First 1
  if($dmp){ Copy-Item $dmp.FullName 'C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\dumps\GameApp.exe.2020.wer.dmp' -Force; "copied $($dmp.Name) $($dmp.Length)" } else { "no dmp" }
  $wer=Get-ChildItem $latest.FullName -Filter '*.wer' | Select-Object -First 1
  if($wer){ Copy-Item $wer.FullName 'C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\dumps\GameApp.exe.2020.wer.txt' -Force; "copied wer" }
}
