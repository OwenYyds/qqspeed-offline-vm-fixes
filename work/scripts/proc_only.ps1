Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object Id,CPU,WorkingSet,Responding,MainWindowTitle,StartTime | Format-List
