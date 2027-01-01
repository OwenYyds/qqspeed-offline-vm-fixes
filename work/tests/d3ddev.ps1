Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class D3DDev {
  [DllImport("d3d9.dll")] public static extern IntPtr Direct3DCreate9(uint ver);
  [DllImport("d3d9.dll")] public static extern int Direct3DCreate9Ex(uint ver, out IntPtr dev);
  [StructLayout(LayoutKind.Sequential)] public struct D3DPRESENT_PARAMETERS {
    public uint BackBufferWidth, BackBufferHeight;
    public int BackBufferFormat, BackBufferCount;
    public int MultiSampleType, MultiSampleQuality;
    public int SwapEffect;
    public IntPtr hDeviceWindow;
    public int Windowed;
    public int EnableAutoDepthStencil;
    public int AutoDepthStencilFormat;
    public uint Flags;
    public uint FullScreen_RefreshRateInHz;
    public uint PresentationInterval;
  }
  [UnmanagedFunctionPointer(CallingConvention.StdCall)] public delegate int CreateDeviceFn(IntPtr d3d, uint adapter, int devtype, IntPtr hwnd, uint flags, ref D3DPRESENT_PARAMETERS pp, out IntPtr dev);
  public static string Test() {
    var sb=new StringBuilder();
    IntPtr d3d=Direct3DCreate9(0x20);
    sb.AppendLine("Create9="+d3d.ToString("X"));
    if(d3d==IntPtr.Zero) return sb.ToString();
    IntPtr vt=Marshal.ReadIntPtr(d3d);
    IntPtr fn=Marshal.ReadIntPtr(vt, 16*IntPtr.Size);
    var create=(CreateDeviceFn)Marshal.GetDelegateForFunctionPointer(fn, typeof(CreateDeviceFn));
    var pp=new D3DPRESENT_PARAMETERS();
    pp.BackBufferWidth=800; pp.BackBufferHeight=600; pp.BackBufferFormat=22; pp.BackBufferCount=1;
    pp.MultiSampleType=0; pp.MultiSampleQuality=0; pp.SwapEffect=1; pp.hDeviceWindow=IntPtr.Zero;
    pp.Windowed=1; pp.EnableAutoDepthStencil=1; pp.AutoDepthStencilFormat=75; pp.Flags=0x40; pp.FullScreen_RefreshRateInHz=0; pp.PresentationInterval=0x80000000;
    IntPtr dev; int hr=create(d3d,0,1,IntPtr.Zero,0x20,ref pp,out dev);
    sb.AppendLine("CreateDevice(HAL,no-window) hr=0x"+hr.ToString("X")+" dev="+dev.ToString("X"));
    pp.hDeviceWindow=(IntPtr)0x1234;
    int hr2=create(d3d,0,1,(IntPtr)0x1234,0x20,ref pp,out dev);
    sb.AppendLine("CreateDevice(HAL,win) hr=0x"+hr2.ToString("X"));
    return sb.ToString();
  }
}
"@
[D3DDev]::Test()
