foreach ($f in @('net_msg100.bin','net_msg28346.bin','inner_msg100.bin','expanded_msg100.bin')) {
  $src = "C:\Windows\Temp\$f"
  try { $i=Get-Item -LiteralPath $src -ErrorAction Stop; Copy-Item -LiteralPath $src -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v85exp_$f" -Force; "copied $f len=$($i.Length) mtime=$($i.LastWriteTime.ToString('HH:mm:ss'))" } catch { "fail $f : " + $_.Exception.Message }
}
