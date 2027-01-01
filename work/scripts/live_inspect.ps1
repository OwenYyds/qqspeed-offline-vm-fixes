$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class Live {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint acc, bool inh, int pid);
 [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, int sz, out IntPtr rd);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public struct RECT{public int L,T,R,B;}
 public static IntPtr Find(uint pid){ IntPtr f=IntPtr.Zero; EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); var c=new StringBuilder(64); GetClassName(h,c,64); if(p==pid&&c.ToString()=="GAMEAPP"){f=h;return false;} return true;},IntPtr.Zero); return f; }
 public static byte[] Read(IntPtr hp, long addr, int n){ var b=new byte[n]; IntPtr rd; if(!ReadProcessMemory(hp,(IntPtr)addr,b,n,out rd)) return null; return b; }
 public static ulong U64(byte[] b,int o){ return BitConverter.ToUInt64(b,o); }
 public static uint U32(byte[] b,int o){ return BitConverter.ToUInt32(b,o); }
}
"@
$out=@()
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(!$g){ 'NO GameApp alive'; exit }
$out += "GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) responding=$($g.Responding) start=$($g.StartTime.ToString('HH:mm:ss'))"
$out += "MainWindowTitle=$($g.MainWindowTitle)"
$tk=$g.Modules | Where-Object { $_.ModuleName -ieq 'Top-Kart.dll' } | Select-Object -First 1
$out += "TopKart base=0x$($tk.BaseAddress.ToInt64().ToString('X')) size=0x$($tk.ModuleMemorySize.ToString('X'))"
$hp=[Live]::OpenProcess(0x0410,$false,$g.Id)
$gptr=0L
if($tk){
  $b=[Live]::Read($hp,$tk.BaseAddress.ToInt64()+0x2134038,8)
  if($b){ $gptr=[BitConverter]::ToInt64($b,0); $out += "global cgm=0x$($gptr.ToString('X'))" } else { $out += "read global failed" }
}
if($gptr -ne 0){
  $o=[Live]::Read($hp,$gptr,0x1300)
  if($o){
    $vt=[BitConverter]::ToInt64($o,0); $rnd=[BitConverter]::ToInt64($o,0x18)
    $out += "cgm vt=0x$($vt.ToString('X')) rnd=0x$($rnd.ToString('X')) b289=$($o[0x289]) b1290=$($o[0x1290]) field170=$([BitConverter]::ToInt32($o,0x170)) field700=$($o[0x700]) de2=$([BitConverter]::ToUInt16($o,0xde2)) a8=$([BitConverter]::ToUInt32($o,0xa8)) 90=0x$([BitConverter]::ToUInt64($o,0x90).ToString('X')) 98=0x$([BitConverter]::ToUInt64($o,0x98).ToString('X'))"
    if($rnd -ne 0){
      $r=[Live]::Read($hp,$rnd,0x1000)
      if($r){
        $rvt=[BitConverter]::ToInt64($r,0)
        $out += "rnd vt=0x$($rvt.ToString('X')) b0=$($r[0]) b1=$($r[1]) f170=$([BitConverter]::ToInt32($r,0x170)) f700=$($r[0x700]) fde2=$([BitConverter]::ToUInt16($r,0xde2))"
        $v=[Live]::Read($hp,$rvt,0x420)
        if($v){
          foreach($off in 0x2f8,0x300,0x2f0,0x308,0x110,0x118,0x160,0x168,0x170,0x180,0x200,0x310,0x320,0x328,0x330,0x338,0x340,0x348,0x350){
            if($off+8 -le $v.Length){ $fn=[BitConverter]::ToInt64($v,$off); $mn='?'; $mo=0L; foreach($m in $g.Modules){ $b0=$m.BaseAddress.ToInt64(); if($fn -ge $b0 -and $fn -lt ($b0+$m.ModuleMemorySize)){ $mn=$m.ModuleName; $mo=$fn-$b0; break } }; $out += ("rvt+0x{0:X}=0x{1:X} {2}+0x{3:X}" -f $off,$fn,$mn,$mo) }
          }
        } else { $out += 'read rvt failed' }
      } else { $out += 'read rnd failed' }
    }
  } else { $out += 'read cgm failed' }
}
[Live]::CloseHandle($hp) | Out-Null
$h=[Live]::Find([uint32]$g.Id); $out += "hwnd=$($h.ToInt64())"
if($h -ne [IntPtr]::Zero){
  $r=New-Object Live+RECT; [Live]::GetWindowRect($h,[ref]$r)|Out-Null; $w=$r.R-$r.L; $hh=$r.B-$r.T; $out += "rect=$($r.L),$($r.T),$($r.R),$($r.B) size=${w}x${hh}"
  $bmp=New-Object System.Drawing.Bitmap $w,$hh; $gr=[System.Drawing.Graphics]::FromImage($bmp); $hdc=$gr.GetHdc(); $ok=[Live]::PrintWindow($h,$hdc,2); $gr.ReleaseHdc($hdc); $gr.Dispose();
  $bmp.Save('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live_pw.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); $out += "pw_ok=$ok"
}
$bmp=New-Object System.Drawing.Bitmap 1280,600; $gr=[System.Drawing.Graphics]::FromImage($bmp); $gr.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 1280,600)); $gr.Dispose(); $bmp.Save('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live_screen.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); $out += 'screen saved'
foreach($f in 'render.log','archhook.log','game_plain.log'){ Copy-Item -LiteralPath (Join-Path 'C:\Windows\Temp' $f) -Destination ('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live_' + $f) -Force -ErrorAction SilentlyContinue; $out += "copied $f" }
$out | Set-Content -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live_inspect_out.txt' -Encoding UTF8
$out
