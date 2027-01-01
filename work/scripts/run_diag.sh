#!/bin/bash
# deploy new archhook + run GameApp, wait, capture evidence
set -u
H="/Users/owen/Downloads/PJs/TXtrash"
VM="Windows 11"
cp "$H/work/tests/deploy_and_run.ps1" "$H/work/scripts/_run_diag.ps1"
bash "$H/work/scripts/run_owen2.sh" "$H/work/scripts/_run_diag.ps1" 90 2>&1 | tail -15
sleep 6
for f in dbg.log render.log archhook.log; do
  prlctl exec "$VM" powershell -NoProfile -Command "if (Test-Path -LiteralPath 'C:\Windows\Temp\\$f') { Copy-Item -LiteralPath 'C:\Windows\Temp\\$f' -Destination '\\\\Mac\\Home\\Downloads\\PJs\\TXtrash\\work\\evidence\\diag_$f' -Force; Write-Output ('copied $f') } else { Write-Output ('missing $f') }" 2>&1 | tail -1
done
sleep 2
ls -la "$H/work/evidence/diag_"* 2>/dev/null
