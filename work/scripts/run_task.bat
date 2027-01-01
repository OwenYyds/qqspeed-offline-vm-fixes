@echo off
del /q C:\Windows\Temp\agent_done.txt C:\Windows\Temp\agent_out.txt 2>nul
schtasks /create /tn agent_task_run /tr "powershell -NoProfile -ExecutionPolicy Bypass -File C:\Windows\Temp\agent_task.ps1" /sc once /st 23:59 /ru owen /rl HIGHEST /it /f >nul 2>&1
schtasks /run /tn agent_task_run >nul 2>&1
