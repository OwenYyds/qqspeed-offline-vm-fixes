$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WLoginType {
 public delegate bool EP(IntPtr h, IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool ScreenToClient(IntPtr h, ref POINT p);
 [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X,Y; }
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,IntPtr e);
 [DllImport("user32.dll")] public static extern void keybd_event(byte vk,byte scan,uint flags,IntPtr e);
 [DllImport("user32.dll")] public static extern IntPtr GetFocus();
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
 public static IntPtr dlg=IntPtr.Zero, acc=IntPtr.Zero, pw=IntPtr.Zero, btn=IntPtr.Zero;
 public static string res="";
 public static void Find(){
   res="";
   EnumWindows((h,l)=>{
     var t=new StringBuilder(256); GetWindowText(h,t,256);
     if(t.ToString()=="登录器"){
       dlg=h;
       EnumChildWindows(h,(c,cl)=>{
         var cls=new StringBuilder(64); GetClassName(c,cls,64); var x=new StringBuilder(256); GetWindowText(c,x,256);
         RECT r; GetWindowRect(c,out r);
         res += "child "+cls+" id="+GetDlgCtrlID(c)+" h="+c.ToInt64()+" txt=["+x+"] rect="+r.L+","+r.T+","+r.R+","+r.B+"\n";
         if(cls.ToString()=="Edit" && GetDlgCtrlID(c)==1004) acc=c;
         if(cls.ToString()=="Edit" && GetDlgCtrlID(c)==1002) pw=c;
         if(cls.ToString()=="Button" && x.ToString()=="登录") btn=c;
         return true; }, IntPtr.Zero);
     }
     return true; }, IntPtr.Zero);
 }
 public static void Click(IntPtr h){
   RECT r; GetWindowRect(h,out r);
   int x=(r.L+r.R)/2, y=(r.T+r.B)/2;
   SetCursorPos(x,y); System.Threading.Thread.Sleep(120);
   mouse_event(2,0,0,0,IntPtr.Zero); System.Threading.Thread.Sleep(60);
   mouse_event(4,0,0,0,IntPtr.Zero); System.Threading.Thread.Sleep(180);
 }
 public static void Type(IntPtr h, string s){
   Click(h);
   foreach(char ch in s){
     keybd_event(0,0,0,IntPtr.Zero);
     byte vk=(byte)(0x30 + (ch-'0'));
     keybd_event(vk,0,0,IntPtr.Zero); System.Threading.Thread.Sleep(40);
     keybd_event(vk,0,2,IntPtr.Zero); System.Threading.Thread.Sleep(40);
   }
 }
 public static string Txt(IntPtr h){ var sb=new StringBuilder(256); GetWindowText(h,sb,256); return sb.ToString(); }
}
"@
[WLoginType]::Find()
[WLoginType]::res
"dlg=" + [WLoginType]::dlg.ToInt64() + " acc=" + [WLoginType]::acc.ToInt64() + " pw=" + [WLoginType]::pw.ToInt64() + " btn=" + [WLoginType]::btn.ToInt64()
$d = [WLoginType]::dlg
if ($d -ne [IntPtr]::Zero) {
  [WLoginType]::ShowWindow($d, 9) | Out-Null
  [WLoginType]::BringWindowToTop($d) | Out-Null
  [WLoginType]::SetForegroundWindow($d) | Out-Null
  Start-Sleep -Milliseconds 400
  [WLoginType]::Type([WLoginType]::acc, '1')
  Start-Sleep -Milliseconds 300
  [WLoginType]::Type([WLoginType]::pw, '1')
  Start-Sleep -Milliseconds 300
  "after type: acc=[" + [WLoginType]::Txt([WLoginType]::acc) + "] pw=[" + [WLoginType]::Txt([WLoginType]::pw) + "]"
  [WLoginType]::Click([WLoginType]::btn)
  "clicked btn at $(Get-Date -Format 'HH:mm:ss')"
  Start-Sleep -Seconds 3
  "post: acc=[" + [WLoginType]::Txt([WLoginType]::acc) + "] pw=[" + [WLoginType]::Txt([WLoginType]::pw) + "] dlgStill=" + [WLoginType]::dlg.ToInt64()
}
Start-Sleep -Seconds 15
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle.ToInt64()) title=[$($_.MainWindowTitle)]" }
'--- newest server log copy ---'
$sd = 'C:\Games\QQSpeed\服务器\bin'
$lg = Get-ChildItem (Join-Path $sd 'Logs') -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) {
  "newest log: $($lg.Name) $($lg.Length) $($lg.LastWriteTime.ToString('HH:mm:ss'))"
  try { Copy-Item -LiteralPath $lg.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\orig_srvlog.bin' -Force; 'copied orig_srvlog.bin' } catch { 'copy log fail: ' + $_.Exception.Message }
}
"=== end $(Get-Date -Format 'HH:mm:ss') ==="
