$ErrorActionPreference='Continue'
$out = & {
  try { & C:\Windows\Temp\d3denum.ps1 } catch { "ERR d3denum: $_" }
  try { & C:\Windows\Temp\d3ddev.ps1 } catch { "ERR d3ddev: $_" }
} 2>&1 | Out-String
Set-Content -LiteralPath C:\Windows\Temp\d3dtest_out.txt -Value $out -Encoding UTF8
