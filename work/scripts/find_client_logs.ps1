$ErrorActionPreference='Continue'
$p = Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($p) {
  $dir = Split-Path $p.Path -Parent
  Write-Output ("EXE " + $p.Path)
  Get-ChildItem $dir -Recurse -Include *.log -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 15 FullName,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 250 | Write-Output
}
