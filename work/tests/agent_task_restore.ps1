$ErrorActionPreference = "Continue"
$__out = & {
try {
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WLogin4 {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static string CloseStale() {
    string res="";
    EnumWindows((h,l)=>{
      var sb=new StringBuilder(512); GetWindowText(h,sb,512);
      var cn=new StringBuilder(128); GetClassName(h,cn,128);
      string t=sb.ToString(), c=cn.ToString();
      if(IsWindowVisible(h) && ((c=="#32770" && t.Contains("System Error")) || t.Contains("登录器") || c=="QQSpeed")) {
        bool ok=PostMessage(h,0x0010,IntPtr.Zero,IntPtr.Zero);
        res += "closed h="+h.ToInt64()+" class=["+c+"] title=["+t+"] ok="+ok+"; ";
      }
      return true; }, IntPtr.Zero);
    return res;
  }
  public static string Dump() {
    var res = new StringBuilder();
    EnumWindows((h,l)=>{
      var sb=new StringBuilder(512); GetWindowText(h,sb,512);
      var cn=new StringBuilder(128); GetClassName(h,cn,128);
      if(IsWindowVisible(h)) {
        RECT r; GetWindowRect(h,out r);
        res.AppendLine("WIN h="+h.ToInt64()+" class=["+cn+"] title=["+sb+"] rect="+r.L+","+r.T+","+r.R+","+r.B);
        if(cn.ToString().IndexOf("QQSpeed",StringComparison.OrdinalIgnoreCase)>=0 || sb.ToString().IndexOf("QQ",StringComparison.OrdinalIgnoreCase)>=0) {
          EnumChildWindows(h,(ch,cl)=>{ var x=new StringBuilder(256); GetWindowText(ch,x,256); var y=new StringBuilder(64); GetClassName(ch,y,64); RECT cr; GetWindowRect(ch,out cr); res.AppendLine("  CH h="+ch.ToInt64()+" class=["+y+"] text=["+x+"] vis="+IsWindowVisible(ch)+" rect="+cr.L+","+cr.T+","+cr.R+","+cr.B); return true; }, IntPtr.Zero);
        }
      }
      return true; }, IntPtr.Zero);
    return res.ToString();
  }
  public static string Click() {
    string res="";
    EnumWindows((h,l)=>{
      var sb=new StringBuilder(512); GetWindowText(h,sb,512);
      var cn=new StringBuilder(128); GetClassName(h,cn,128);
      if(IsWindowVisible(h) && (cn.ToString().IndexOf("QQSpeed",StringComparison.OrdinalIgnoreCase)>=0 || sb.ToString().IndexOf("登录",StringComparison.Ordinal)>=0 || sb.ToString().IndexOf("飞车",StringComparison.Ordinal)>=0)) {
        EnumChildWindows(h,(ch,cl)=>{
          var x=new StringBuilder(256); GetWindowText(ch,x,256); var y=new StringBuilder(64); GetClassName(ch,y,64);
          string t=x.ToString();
          if(t.Contains("开始游戏") || t.Contains("登录") || t.Contains("进入游戏") || t.Contains("启动游戏")) {
            IntPtr rr = SendMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero);
            bool ok = PostMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero);
            res += "clicked h="+ch.ToInt64()+" class=["+y+"] text=["+t+"] send="+rr+" post="+ok+"; ";
          }
          return true; }, IntPtr.Zero);
      }
      return true; }, IntPtr.Zero);
    return res;
  }
}
"@
"=== CLOSE STALE ==="
[WLogin4]::CloseStale()
Get-Process -Name GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | Stop-Process -Force
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like '*点这个 别乱点.exe' -or $_.Name -eq 'GameApp.exe' } | ForEach-Object { "kill pid=" + $_.ProcessId; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
$gameDir = 'C:\Games\QQSpeed\QQ飞车单机版'
$launcher = Join-Path $gameDir '点这个 别乱点.exe'
foreach ($f in 'archhook.log','game_plain.log','inner_msg100.bin','net_msg100.bin','net_msg28346.bin','netbuf_1.bin','netbuf_2.bin','d3dcap.log') {
  $p = Join-Path 'C:\Windows\Temp' $f
  if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
}
$p = Start-Process -FilePath $launcher -WorkingDirectory $gameDir -PassThru
"launcher pid=" + $p.Id + " at " + (Get-Date -Format 'HH:mm:ss')
Start-Sleep -Seconds 25
"=== WINDOWS ==="
[WLogin4]::Dump()
"=== CLICK ==="
[WLogin4]::Click()
"click time " + (Get-Date -Format 'HH:mm:ss')
Start-Sleep -Seconds 30
"=== PROCS ==="
Get-Process -Name GameApp,QQSpeedMonitor,点这个*,点我启动服务器* -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) responding=$($_.Responding) title=[$($_.MainWindowTitle)]" }
"=== LOGS ==="
Get-ChildItem C:\Windows\Temp\archhook.log,C:\Windows\Temp\game_plain.log,C:\Windows\Temp\d3dcap.log -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + " " + $_.Length + " " + $_.LastWriteTime }
} catch {
  Write-Output ("SCRIPT_ERROR: " + $_.Exception.Message)
  Write-Output ($_.ScriptStackTrace)
}
} *>&1 | Out-String
Set-Content -LiteralPath 'C:\Windows\Temp\agent_out.txt' -Value $__out -Encoding UTF8
('DONE ' + (Get-Date -Format 'HH:mm:ss')) | Out-File -FilePath 'C:\Windows\Temp\agent_done.txt' -Encoding ascii -Force
