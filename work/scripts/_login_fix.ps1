$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class WLoginFix {
 public delegate bool EP(IntPtr h, IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr h);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, string l);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public static IntPtr dlg=IntPtr.Zero, acc=IntPtr.Zero, pw=IntPtr.Zero, btn=IntPtr.Zero;
 public static string res="";
 public static string Txt(IntPtr h){ var sb=new StringBuilder(256); GetWindowText(h,sb,256); return sb.ToString(); }
 public static void DumpAll(uint pid){
   res="";
   EnumWindows((h,l)=>{
     uint p; GetWindowThreadProcessId(h,out p);
     if(p==pid && IsWindowVisible(h)){
       var cn=new StringBuilder(64); GetClassName(h,cn,64); var t=Txt(h); RECT r; GetWindowRect(h,out r);
       res += "TOP h="+h.ToInt64()+" cls="+cn+" title=["+t+"] rect="+r.L+","+r.T+","+r.R+","+r.B+"\n";
       EnumChildWindows(h,(c,cl)=>{
         var cs=new StringBuilder(64); GetClassName(c,cs,64); RECT cr; GetWindowRect(c,out cr);
         res += "   child cls="+cs+" id="+GetDlgCtrlID(c)+" txt=["+Txt(c)+"] h="+c.ToInt64()+" rect="+cr.L+","+cr.T+","+cr.R+","+cr.B+"\n";
         return true; }, IntPtr.Zero);
     }
     return true; }, IntPtr.Zero);
 }
 public static void Dismiss(){
   EnumWindows((h,l)=>{
     uint p; GetWindowThreadProcessId(h,out p);
     if(p==12168 && IsWindowVisible(h)){
       var cn=new StringBuilder(64); GetClassName(h,cn,64);
       if(cn.ToString()=="#32770" && Txt(h)=="登录"){
         EnumChildWindows(h,(c,cl)=>{
           var cs=new StringBuilder(64); GetClassName(c,cs,64);
           if(cs.ToString()=="Button"){ PostMessage(c,0x00F5,IntPtr.Zero,IntPtr.Zero); res += "clickedOK "+c.ToInt64()+" "; }
           return true; }, IntPtr.Zero);
       }
     }
     return true; }, IntPtr.Zero);
 }
 public static void Setup(){
   dlg=IntPtr.Zero; acc=IntPtr.Zero; pw=IntPtr.Zero; btn=IntPtr.Zero;
   EnumWindows((h,l)=>{
     uint p; GetWindowThreadProcessId(h,out p);
     if(p==12168 && IsWindowVisible(h) && Txt(h)=="登录器"){
       dlg=h;
       EnumChildWindows(h,(c,cl)=>{
         var cs=new StringBuilder(64); GetClassName(c,cs,64);
         if(cs.ToString()=="Edit" && GetDlgCtrlID(c)==1004) acc=c;
         if(cs.ToString()=="Edit" && GetDlgCtrlID(c)==1002) pw=c;
         if(cs.ToString()=="Button" && Txt(c)=="登录") btn=c;
         return true; }, IntPtr.Zero);
     }
     return true; }, IntPtr.Zero);
 }
}
"@
"--- windows before ---"
[WLoginFix]::DumpAll(12168)
[WLoginFix]::res
"--- dismiss messagebox ---"
[WLoginFix]::res=""
[WLoginFix]::Dismiss()
[WLoginFix]::res
Start-Sleep -Milliseconds 800
"--- setup + set text ---"
[WLoginFix]::Setup()
"dlg=" + [WLoginFix]::dlg.ToInt64() + " acc=" + [WLoginFix]::acc.ToInt64() + " pw=" + [WLoginFix]::pw.ToInt64() + " btn=" + [WLoginFix]::btn.ToInt64()
if ([WLoginFix]::acc -ne [IntPtr]::Zero) { [WLoginFix]::SendMessage([WLoginFix]::acc, 0x000C, [IntPtr]::Zero, '1') | Out-Null }
if ([WLoginFix]::pw -ne [IntPtr]::Zero) { [WLoginFix]::SendMessage([WLoginFix]::pw, 0x000C, [IntPtr]::Zero, '1') | Out-Null }
Start-Sleep -Milliseconds 500
"acc txt=[" + [WLoginFix]::Txt([WLoginFix]::acc) + "] pw txt=[" + [WLoginFix]::Txt([WLoginFix]::pw) + "]"
if ([WLoginFix]::btn -ne [IntPtr]::Zero) { [WLoginFix]::PostMessage([WLoginFix]::btn, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null }
"clicked login at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 3
"--- windows after 3s ---"
[WLoginFix]::DumpAll(12168)
[WLoginFix]::res
Start-Sleep -Seconds 15
"--- procs ---"
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle.ToInt64()) title=[$($_.MainWindowTitle)]" }
'--- newest server log copy ---'
$sd = 'C:\Games\QQSpeed\服务器\bin'
$lg = Get-ChildItem (Join-Path $sd 'Logs') -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) {
  "newest log: $($lg.Name) $($lg.Length) $($lg.LastWriteTime.ToString('HH:mm:ss'))"
  try { Copy-Item -LiteralPath $lg.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\orig_srvlog.bin' -Force; 'copied orig_srvlog.bin' } catch { 'copy log fail: ' + $_.Exception.Message }
}
"=== end $(Get-Date -Format 'HH:mm:ss') ==="
