Add-Type @"
using System; using System.Runtime.InteropServices;
public class Disp {
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Ansi)]
  public struct DEVMODE {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmDeviceName;
    public short dmSpecVersion; public short dmDriverVersion; public short dmSize; public short dmDriverExtra; public int dmFields;
    public int dmPositionX; public int dmPositionY; public int dmDisplayOrientation; public int dmDisplayFixedOutput;
    public short dmColor; public short dmDuplex; public short dmYResolution; public short dmTTOption; public short dmCollate;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmFormName;
    public short dmLogPixels; public int dmBitsPerPel; public int dmPelsWidth; public int dmPelsHeight;
    public int dmDisplayFlags; public int dmDisplayFrequency; public int dmICMMethod; public int dmICMIntent; public int dmMediaType; public int dmDitherType; public int dmReserved1; public int dmReserved2; public int dmPanningWidth; public int dmPanningHeight;
  }
  [DllImport("user32.dll", CharSet=CharSet.Ansi)] public static extern bool EnumDisplaySettings(string dev, int mode, ref DEVMODE dm);
  [DllImport("user32.dll", CharSet=CharSet.Ansi)] public static extern int ChangeDisplaySettings(ref DEVMODE dm, int flags);
  public static string List(){
    var sb=new System.Text.StringBuilder(); var dm=new DEVMODE(); dm.dmSize=(short)Marshal.SizeOf(typeof(DEVMODE));
    for(int i=0; EnumDisplaySettings(null,i,ref dm); i++){ sb.Append(dm.dmPelsWidth+"x"+dm.dmPelsHeight+"@"+dm.dmDisplayFrequency+"("+dm.dmBitsPerPel+") "); }
    return sb.ToString();
  }
  public static int Set(int w,int h){
    var dm=new DEVMODE(); dm.dmSize=(short)Marshal.SizeOf(typeof(DEVMODE));
    for(int i=0; EnumDisplaySettings(null,i,ref dm); i++){ if(dm.dmPelsWidth==w && dm.dmPelsHeight==h && dm.dmBitsPerPel==32){ dm.dmFields=0x80000|0x100000|0x40000; return ChangeDisplaySettings(ref dm,0); } }
    return -99;
  }
}
"@
"cur: " + [Disp]::List()
