[Console]::OutputEncoding=[Text.Encoding]::UTF8
Add-Type @"
using System; using System.Runtime.InteropServices;
public class Mv2 { [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y); }
"@
[Mv2]::SetCursorPos(40,269) | Out-Null
'Moved to 40,269'
Start-Sleep -Milliseconds 300
[Mv2]::SetCursorPos(42,269) | Out-Null
Start-Sleep -Milliseconds 1200
'Done'
