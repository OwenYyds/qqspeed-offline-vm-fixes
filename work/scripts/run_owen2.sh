#!/bin/bash
# Usage: run_owen2.sh <local_ps1> [timeout_seconds]
# Runs PS1 as owen (highest privileges, interactive session 1) via a fixed scheduled task.
set -u
VM="Windows 11"
ps1="$1"; timeout="${2:-90}"
hostdir="/Users/owen/Downloads/PJs/TXtrash"
wrapped_host="$hostdir/work/scripts/_wrapped_task.ps1"
src=$(mktemp)
if [ "$(head -c 3 "$ps1" | xxd -p)" = "efbbbf" ]; then tail -c +4 "$ps1" > "$src"; else cat "$ps1" > "$src"; fi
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
  echo "Set-Content -LiteralPath 'C:\\Windows\\Temp\\agent_out.txt' -Value \$__out -Encoding UTF8"
  echo "('DONE ' + (Get-Date -Format 'HH:mm:ss')) | Out-File -FilePath 'C:\\Windows\\Temp\\agent_done.txt' -Encoding ascii -Force"
} > "$wrapped_host"
python3 - "$wrapped_host" <<'PY'
import sys
p=sys.argv[1]; d=open(p,'rb').read()
if not d.startswith(b'\xef\xbb\xbf'): open(p,'wb').write(b'\xef\xbb\xbf'+d)
PY
cat > "$hostdir/work/scripts/run_task.bat" <<'BAT'
@echo off
del /q C:\Windows\Temp\agent_done.txt C:\Windows\Temp\agent_out.txt 2>nul
schtasks /create /tn agent_task_run /tr "powershell -NoProfile -ExecutionPolicy Bypass -File C:\Windows\Temp\agent_task.ps1" /sc once /st 23:59 /ru owen /rl HIGHEST /it /f >nul 2>&1
schtasks /run /tn agent_task_run >nul 2>&1
BAT
want=$(shasum -a 256 "$wrapped_host" | awk '{print $1}')
for try in 1 2 3 4 5; do
  prlctl exec "$VM" powershell -NoProfile -Command "Copy-Item -LiteralPath 'C:\\Mac\\Home\\Downloads\\PJs\\TXtrash\\work\\scripts\\_wrapped_task.ps1' -Destination 'C:\Windows\Temp\agent_task.ps1' -Force" 2>&1 | head -2
  got=$(prlctl exec "$VM" powershell -NoProfile -Command "(Get-FileHash -LiteralPath 'C:\Windows\Temp\agent_task.ps1' -Algorithm SHA256).Hash" 2>/dev/null | tr -d '\r\n ' | tr 'a-f' 'A-F')
  if [ "$got" = "$(echo "$want" | tr 'a-f' 'A-F')" ]; then break; fi
  sleep 1
done
# kill stale agent_task.ps1 powershell (stuck previous run blocks the scheduled task)
prlctl exec "$VM" powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { \$_.CommandLine -like '*agent_task.ps1*' } | ForEach-Object { Stop-Process -Id \$_.ProcessId -Force -ErrorAction SilentlyContinue }" >/dev/null 2>&1
sleep 1
prlctl exec "$VM" cmd /c 'C:\Mac\Home\Downloads\PJs\TXtrash\work\scripts\run_task.bat' 2>&1 | head -2
t0=$(date +%s)
while true; do
  if prlctl exec "$VM" cmd /c "if exist C:\Windows\Temp\agent_done.txt (echo YES) else (echo NO)" 2>/dev/null | grep -q YES; then break; fi
  if [ $(( $(date +%s) - t0 )) -gt "$timeout" ]; then echo "[run_owen2] TIMEOUT after ${timeout}s"; break; fi
  sleep 2
done
echo "[run_owen2] finished in $(( $(date +%s) - t0 ))s"
prlctl exec "$VM" cmd /c 'type C:\Windows\Temp\agent_out.txt' 2>/dev/null
rm -f "$src"
