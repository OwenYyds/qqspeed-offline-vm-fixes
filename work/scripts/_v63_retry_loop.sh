#!/bin/bash
cd /Users/owen/Downloads/PJs/TXtrash/work
for attempt in $(seq 1 12); do
  echo "== attempt $attempt $(date +%H:%M:%S) =="
  ./scripts/run_owen2.sh scripts/_v59_deploy_login.ps1 120 2>&1 | grep -E "installed|started launcher|clicked|proc=GameApp" | head -4
  sleep 55
  out=$(./scripts/run_owen2.sh scripts/_enum_win.ps1 40 2>&1)
  echo "$out" | grep -E "cls=GAMEAPP|proc .*GameApp" | head -3
  if echo "$out" | grep -q "cls=GAMEAPP"; then echo "LOBBY REACHED $(date +%H:%M:%S)"; exit 0; fi
done
echo "GAVE UP"
