#!/bin/bash
# Helpers for controlling the Parallels Windows 11 VM from the Mac host.
VM="${VM:-Windows 11}"
WORK_HOST="/Users/owen/Downloads/PJs/TXtrash/work"

vm_cmd() { prlctl exec "$VM" cmd /c "$1"; }
vm_ps()  { prlctl exec "$VM" powershell -NoProfile -ExecutionPolicy Bypass -Command "$1"; }

# Run a local PowerShell script inside the VM as interactive user owen with Highest privileges.
# Usage: vm_run_as_owen /path/on/host/script.ps1 [timeout_sec]
vm_run_as_owen() {
  local local_ps1="$1"; local timeout="${2:-300}"
  local base; base=$(basename "$local_ps1" .ps1)
  local tag="agent_${base}_$$"
  local done_host="$WORK_HOST/logs/${tag}.done"
  local tmpwin='C:\Windows\Temp\agent_task.ps1'
  local donewin="C:\\Windows\\Temp\\${tag}.done"
  rm -f "$done_host"
  # build wrapper: script content + done marker + error capture
  local src="$local_ps1"
  if head -c 3 "$local_ps1" | od -An -tx1 | grep -q "ef bb bf"; then src=$(mktemp); tail -c +4 "$local_ps1" > "$src"; fi
  local wrapped; wrapped=$(mktemp)
  {
    echo '$ErrorActionPreference = "Continue"'
    echo "try {"
    cat "$src"
    echo "} catch {"
    echo "  Write-Output ('SCRIPT_ERROR: ' + \$_.Exception.Message)"
    echo "}"
    echo "'DONE' | Out-File -FilePath '$donewin' -Encoding ascii -Force"
  } > "$wrapped"
  local b64; b64=$(base64 -i "$wrapped" | tr -d '\n')
  rm -f "$wrapped"
  prlctl exec "$VM" powershell -NoProfile -Command "Set-Content -Path '$tmpwin' -Value ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('$b64'))) -Encoding UTF8" >/dev/null 2>&1
  prlctl exec "$VM" cmd /c "del /q \"$donewin\" 2>nul" >/dev/null 2>&1
  prlctl exec "$VM" cmd /c "schtasks /create /tn $tag /tr \"powershell -NoProfile -ExecutionPolicy Bypass -File $tmpwin\" /sc once /st 23:59 /ru owen /rl HIGHEST /it /f" >/dev/null 2>&1
  prlctl exec "$VM" cmd /c "schtasks /run /tn $tag" >/dev/null 2>&1
  local waited=0
  while [ $waited -lt "$timeout" ]; do
    sleep 2; waited=$((waited+2))
    if prlctl exec "$VM" cmd /c "if exist \"$donewin\" (echo YES) else (echo NO)" 2>/dev/null | grep -q YES; then
      break
    fi
  done
  prlctl exec "$VM" cmd /c "schtasks /delete /tn $tag /f" >/dev/null 2>&1
  prlctl exec "$VM" cmd /c "del /q \"$donewin\" 2>nul" >/dev/null 2>&1
  return 0
}
