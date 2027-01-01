$ErrorActionPreference='SilentlyContinue'
$root='C:\Games\QQSpeed\QQ飞车单机版'
"--- logic dir"
Get-ChildItem (Join-Path $root 'logic') -Recurse -File | Select-Object -First 30 | ForEach-Object { $_.FullName.Substring($root.Length) + ' ' + $_.Length }
"--- search lua files in game dir for 'ResponseLogin' (size < 5MB)"
$hits=@()
Get-ChildItem $root -Recurse -File -Include '*.lua','*.luc','*.txt','*.cfg','*.ini' | Where-Object { $_.Length -lt 5000000 } | ForEach-Object {
  try {
    $b=[IO.File]::ReadAllBytes($_.FullName)
    $s=[Text.Encoding]::GetEncoding(936).GetString($b)
    if($s -match 'startMenu Delay|LoginGame in startmenu|ResponseLogin--'){ $hits += $_.FullName }
  } catch {}
}
"hits=" + $hits.Count
$hits | Select-Object -First 20
