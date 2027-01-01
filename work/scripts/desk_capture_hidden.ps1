Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CHide {
 [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int cmd);
}
"@
$ch=[CHide]::GetConsoleWindow(); [CHide]::ShowWindow($ch,0)|Out-Null
Start-Sleep -Milliseconds 700
$bmp=New-Object System.Drawing.Bitmap 1280,600
$gr=[System.Drawing.Graphics]::FromImage($bmp)
$gr.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 1280,600))
$gr.Dispose(); $bmp.Save('C:\Windows\Temp\desk_hidden.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); 'HIDDEN_CAP_OK'
