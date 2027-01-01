$log = '\\Mac\TXtrash\work\logs\power_setup.log'
function Log($m) { Add-Content -LiteralPath $log -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) -Encoding UTF8 }
Log ("user=" + [Security.Principal.WindowsIdentity]::GetCurrent().Name)
Log ("elevated=" + (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
powercfg /change monitor-timeout-ac 0
powercfg /change standby-timeout-ac 0
powercfg /change disk-timeout-ac 0
powercfg /change monitor-timeout-dc 0
powercfg /change standby-timeout-dc 0
Log "powercfg done"
Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'ScreenSaveActive' -Value '0' -ErrorAction SilentlyContinue
Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'ScreenSaveTimeOut' -Value '0' -ErrorAction SilentlyContinue
Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'SCRNSAVE.EXE' -Value '' -ErrorAction SilentlyContinue
Log "screensaver disabled"
Set-ItemProperty -Path 'HKCU:\Console' -Name 'QuickEdit' -Value 0 -Type DWord -ErrorAction SilentlyContinue
Log ("QuickEdit=" + (Get-ItemProperty -Path 'HKCU:\Console' -Name 'QuickEdit' -ErrorAction SilentlyContinue).QuickEdit)
Log "done"
