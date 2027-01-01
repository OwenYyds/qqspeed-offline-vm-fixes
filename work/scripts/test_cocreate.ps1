"PS version: $($PSVersionTable.PSVersion) 64bit=$([Environment]::Is64BitProcess) ptr=$([IntPtr]::Size) PROCESSOR_ARCHITECTURE=$env:PROCESSOR_ARCHITECTURE PROCESSOR_ARCHITEW6432=$env:PROCESSOR_ARCHITEW6432"
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class ComTest {
  [DllImport("ole32.dll", PreserveSig=true)]
  public static extern int CoInitializeEx(IntPtr pvReserved, uint dwCoInit);
  [DllImport("ole32.dll", PreserveSig=true)]
  public static extern int CoCreateInstance(ref Guid rclsid, IntPtr pUnkOuter, uint dwClsContext, ref Guid riid, out IntPtr ppv);
  public static string Run(string clsid, string iid) {
    Guid c = new Guid(clsid), i = new Guid(iid); IntPtr p;
    int hr = CoCreateInstance(ref c, IntPtr.Zero, 0x17, ref i, out p);
    return String.Format("CoCreateInstance hr=0x{0:X8} ppv=0x{1:X}", hr, p.ToInt64());
  }
}
"@
"CoInitializeEx: 0x{0:X8}" -f [ComTest]::CoInitializeEx([IntPtr]::Zero, 0)
[ComTest]::Run('6962a8a2-bf55-4246-ad5d-9d26e0c1e1ce','a09760c9-6974-4ebc-b43f-e03b9cae27ff')
[ComTest]::Run('00000000-0000-0000-0000-000000000000','00000000-0000-0000-C000-000000000046')
"alive after"
