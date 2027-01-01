$dst='C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\server_files'
New-Item -ItemType Directory -Force -Path $dst | Out-Null
$src='C:\Games\QQSpeed\服务器\bin'
Get-ChildItem -LiteralPath $src -Force | Where-Object { $_.Name -notin @('Logs','x64') } | ForEach-Object {
  Copy-Item -LiteralPath $_.FullName -Destination $dst -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Output 'copied'
Write-Output "=== done"
