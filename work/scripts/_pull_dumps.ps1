$ErrorActionPreference='SilentlyContinue'
$src='C:\Windows\Temp\agent_dumps'
$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps'
foreach($f in Get-ChildItem $src -File){ Copy-Item $f.FullName (Join-Path $dst $f.Name) -Force; Write-Output ("copied {0} {1}" -f $f.Name,$f.Length) }
