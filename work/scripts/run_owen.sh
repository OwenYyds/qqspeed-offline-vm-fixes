#!/bin/bash
# Usage: run_owen.sh <local_ps1> [timeout_seconds] [name]
# Runs PS1 as owen (highest privileges, interactive session) via schtasks, waits, prints output.
set -u
VM="Windows 11"
ps1="$1"; timeout="${2:-120}"; name="${3:-job}"
tag="agent_${name}_$(date +%s)_$RANDOM"
outwin="C:\\Windows\\Temp\\${tag}.out"
donewin="C:\\Windows\\Temp\\${tag}.done"
src=$(mktemp); if [ "$(head -c 3 "$ps1" | xxd -p)" = "efbbbf" ]; then tail -c +4 "$ps1" > "$src"; else cat "$ps1" > "$src"; fi
wrapped_host="work/scripts/_wrapped_${tag}.ps1"
{
  echo '$ErrorActionPreference = "Continue"'
  echo '$__out = & {'
  echo 'try {'
  cat "$src"
  echo '} catch {'
  echo '  Write-Output ("SCRIPT_ERROR: " + $_.Exception.Message)'
  echo '  Write-Output ($_.ScriptStackTrace)'
  echo '}'
  echo '} *>&1 | Out-String'
  echo "Set-Content -LiteralPath '$outwin' -Value \$__out -Encoding UTF8"
  echo "('DONE ' + (Get-Date -Format 'HH:mm:ss')) | Out-File -FilePath '$donewin' -Encoding ascii -Force"
} > "$wrapped_host"
python3 - "$wrapped_host" <<'PY'
import sys
p=sys.argv[1]; d=open(p,'rb').read()
if not d.startswith(b'\xef\xbb\xbf'): open(p,'wb').write(b'\xef\xbb\xbf'+d)
PY
cp_to_vm() { prlctl exec "$VM" powershell -NoProfile -Command "Copy-Item -LiteralPath 'C:\\Mac\\Home\\Downloads\\PJs\\TXtrash\\work\\scripts\\_wrapped_${tag}.ps1' -Destination 'C:\Windows\Temp\agent_task.ps1' -Force" 2>&1 | head -2; }
cp_to_vm
prlctl exec "$VM" cmd /c "schtasks /create /tn $tag /tr \"powershell -NoProfile -ExecutionPolicy Bypass -File C:\Windows\Temp\agent_task.ps1\" /sc once /st 23:59 /ru owen /rl HIGHEST /it /f" 2>&1 | grep -v '^SUCCESS' | head -2
prlctl exec "$VM" cmd /c "del /q $donewin 2>nul & schtasks /run /tn $tag" 2>&1 | grep -v '^SUCCESS' | head -2
t0=$(date +%s)
while true; do
  if prlctl exec "$VM" cmd /c "if exist $donewin (echo YES) else (echo NO)" 2>/dev/null | grep -q YES; then break; fi
  if [ $(( $(date +%s) - t0 )) -gt "$timeout" ]; then echo "[run_owen] TIMEOUT after ${timeout}s"; break; fi
  sleep 2
done
echo "[run_owen] finished in $(( $(date +%s) - t0 ))s"
prlctl exec "$VM" powershell -NoProfile -Command "[Console]::OutputEncoding=[Text.Encoding]::UTF8; Get-Content -LiteralPath '$outwin' -Encoding UTF8 -ErrorAction SilentlyContinue" 2>/dev/null
prlctl exec "$VM" cmd /c "del /q $donewin 2>nul & del /q $outwin 2>nul & schtasks /delete /tn $tag /f" >/dev/null 2>&1
rm -f "$src" "$wrapped_host"
