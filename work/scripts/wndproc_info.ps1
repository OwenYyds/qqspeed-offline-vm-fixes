Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public class WInfo3 {
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
 [DllImport("user32.dll", EntryPoint="GetClassLongPtrW")] public static extern IntPtr GetClassLongPtr(IntPtr h, int idx);
 [DllImport("user32.dll", EntryPoint="GetWindowLongPtrW")] public static extern IntPtr GetWindowLongPtr(IntPtr h, int idx);
 public static string Dump() {
  var sb=new StringBuilder();
  EnumWindows((h,l)=>{
   var c=new StringBuilder(128); GetClassName(h,c,128);
   if(c.ToString()=="GAMEAPP") {
    sb.AppendLine("hwnd=0x"+h.ToInt64().ToString("X")+" classProc=0x"+GetClassLongPtr(h,-24).ToInt64().ToString("X")+" wndProc=0x"+GetWindowLongPtr(h,-4).ToInt64().ToString("X"));
   }
   return true;
  }, IntPtr.Zero);
  return sb.ToString();
 }
}
"@
[WInfo3]::Dump()
