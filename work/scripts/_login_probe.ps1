$ErrorActionPreference='Continue'
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"launched pid=$($p.Id)"
Start-Sleep -Seconds 6
Add-Type @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public class ProbeWin {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr h);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, StringBuilder l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 public static string Dump(){
   var sb=new StringBuilder();
   EnumWindows((h,l)=>{
     var t=new StringBuilder(512); GetWindowText(h,t,512);
     var c=new StringBuilder(128); GetClassName(h,c,128);
     uint pid=0; GetWindowThreadProcessId(h,out pid);
     if(t.Length==0 && !IsWindowVisible(h)) return true;
     sb.AppendLine("TOP hwnd="+h.ToInt64()+" pid="+pid+" vis="+IsWindowVisible(h)+" cls=["+c+"] text=["+t+"]");
     if(t.ToString()=="登录器"){
       EnumChildWindows(h,(ch,cl)=>{
         var cc=new StringBuilder(128); GetClassName(ch,cc,128);
         var tx=new StringBuilder(1024); GetWindowText(ch,tx,1024);
         string extra="";
         if(cc.ToString()=="ComboBox"){
           int cnt=(int)SendMessage(ch,0x146,IntPtr.Zero,IntPtr.Zero).ToInt64();
           int sel=(int)SendMessage(ch,0x147,IntPtr.Zero,IntPtr.Zero).ToInt64();
           extra=" CBcount="+cnt+" sel="+sel;
           for(int i=0;i<cnt && i<20;i++){ var it=new StringBuilder(512); SendMessage(ch,0x148,(IntPtr)i,it); extra+=" | item["+i+"]=["+it+"]"; }
         }
         sb.AppendLine("   child hwnd="+ch.ToInt64()+" id="+GetDlgCtrlID(ch)+" vis="+IsWindowVisible(ch)+" cls=["+cc+"] text=["+tx+"]"+extra);
         return true; }, IntPtr.Zero);
     }
     return true; }, IntPtr.Zero);
   return sb.ToString();
 }
}
"@
$out=[ProbeWin]::Dump()
$out | Out-File -FilePath C:\Windows\Temp\login_probe.txt -Encoding UTF8
Write-Output $out
Copy-Item C:\Windows\Temp\login_probe.txt \\Mac\Home\Downloads\PJs\TXtrash\work\evidence\login_probe.txt -Force
# cleanup: stop launched loader/processes
Get-Process -Name '点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "stopping launcher pid=$($_.Id) title=[$($_.MainWindowTitle)]"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "stopping GameApp pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
"=== probe done ==="
