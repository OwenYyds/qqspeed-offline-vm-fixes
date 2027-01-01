Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class D3DEnum {
  [DllImport("d3d9.dll")] public static extern int Direct3DCreate9Ex(uint ver, out IntPtr dev);
  [DllImport("d3d9.dll")] public static extern IntPtr Direct3DCreate9(uint ver);
  [UnmanagedFunctionPointer(CallingConvention.StdCall)] public delegate int GetCountFn(IntPtr p);
  [UnmanagedFunctionPointer(CallingConvention.StdCall)] public delegate int GetIdentFn(IntPtr p, uint adapter, byte[] id);
  public static string Run() {
    var sb = new StringBuilder();
    IntPtr p; int hr = Direct3DCreate9Ex(0x2100, out p);
    sb.AppendLine("Create9Ex hr="+hr.ToString("X"));
    if (hr==0 && p!=IntPtr.Zero) {
      IntPtr vt = Marshal.ReadIntPtr(p);
      IntPtr fnCount = Marshal.ReadIntPtr(vt, 4*IntPtr.Size);
      var getCount = (GetCountFn)Marshal.GetDelegateForFunctionPointer(fnCount, typeof(GetCountFn));
      int n = getCount(p); sb.AppendLine("adapterCount="+n);
      for (int i=0;i<n;i++){
        byte[] id = new byte[0x400];
        IntPtr fnIdent = Marshal.ReadIntPtr(vt, 5*IntPtr.Size);
        var getIdent = (GetIdentFn)Marshal.GetDelegateForFunctionPointer(fnIdent, typeof(GetIdentFn));
        hr = getIdent(p, (uint)i, id);
        if(hr==0){
          string desc=Encoding.ASCII.GetString(id,0,512).TrimEnd('\0');
          string drv=Encoding.ASCII.GetString(id,512,512).TrimEnd('\0');
          sb.AppendLine("adapter["+i+"] desc="+desc+" drv="+drv);
          int off=512+512+32+8;
          uint vendor=BitConverter.ToUInt32(id, off+8+0);
          uint device=BitConverter.ToUInt32(id, off+8+4);
          sb.AppendLine("  vendorId=0x"+vendor.ToString("X")+" deviceId=0x"+device.ToString("X"));
        } else sb.AppendLine("ident hr="+hr.ToString("X"));
      }
    } else {
      IntPtr p9=Direct3DCreate9(0x20);
      sb.AppendLine("Create9="+p9.ToString("X"));
    }
    return sb.ToString();
  }
}
"@
[D3DEnum]::Run()
