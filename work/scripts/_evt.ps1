Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000; StartTime=(Get-Date).AddMinutes(-40)} -ErrorAction SilentlyContinue | Select-Object -First 5 | ForEach-Object {
  $m = $_.Message -split "`r?`n"
  ("{0} | {1} | {2}" -f $_.TimeCreated.ToString('HH:mm:ss'), $m[0], $m[1])
}
'evt-done'
