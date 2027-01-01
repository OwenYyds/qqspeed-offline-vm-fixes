$ErrorActionPreference='Stop'
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.Text; using System.Collections.Generic;
public static class MemScan {
 [StructLayout(LayoutKind.Sequential)] public struct MBI { public UIntPtr Base; public UIntPtr Alloc; public uint AllocProt; public UIntPtr Size; public uint State; public uint Protect; public uint Type; }
 [DllImport("kernel32.dll",SetLastError=true)] public static extern UIntPtr VirtualQueryEx(IntPtr h, UIntPtr a, out MBI m, UIntPtr len);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h, UIntPtr a, byte[] b, UIntPtr n, out UIntPtr got);
 public static string Scan(int pid, string outp) {
  var p=System.Diagnostics.Process.GetProcessById(pid); IntPtr hp=p.Handle; ulong cur=0; var sb=new StringBuilder(); int hits=0, regs=0, total=0; long scanned=0;
  string[] pats={"UI.LobbyUI","LobbyUI","EnterMainUI","OnAfterBind","UI.RoomChat","Lua 5.4"};
  byte[][] pbs=new byte[pats.Length][]; for(int i=0;i<pats.Length;i++) pbs[i]=Encoding.UTF8.GetBytes(pats[i]);
  byte[] luaSig={0x1b,0x4c,0x75,0x61,0x54,0x00}; int luaHits=0;
  while(true){
   MBI m; UIntPtr n=VirtualQueryEx(hp,new UIntPtr(cur),out m,(UIntPtr)Marshal.SizeOf(typeof(MBI))); if(n==UIntPtr.Zero) break;
   ulong bs=(ulong)m.Base.ToUInt64(), sz=(ulong)m.Size.ToUInt64(); total++; if(sz==0){cur=bs+0x1000; continue;}
   bool priv=m.Type==0x20000 && m.State==0x1000 && (m.Protect&0x100)==0 && ((m.Protect&0xff)==2||(m.Protect&0xff)==4||(m.Protect&0xff)==8||(m.Protect&0xff)==0x20||(m.Protect&0xff)==0x40||(m.Protect&0xff)==0x80);
   if(priv){regs++; ulong a=bs,end=bs+sz; while(a<end){int want=(int)Math.Min((ulong)0x10000,end-a); byte[] buf=new byte[want]; UIntPtr got; if(ReadProcessMemory(hp,new UIntPtr(a),buf,(UIntPtr)want,out got)){int g=(int)got.ToUInt64(); scanned+=g;
      for(int pi=0;pi<pbs.Length;pi++){byte[] pat=pbs[pi]; for(int off=0;off+pat.Length<=g;off++){bool ok=true; for(int j=0;j<pat.Length;j++) if(buf[off+j]!=pat[j]){ok=false;break;} if(ok){string asc=Encoding.ASCII.GetString(buf,Math.Max(0,off-48),Math.Min(220,g-Math.Max(0,off-48))).Replace("\0",".").Replace("\r"," ").Replace("\n"," "); sb.AppendLine("HIT "+pats[pi]+" "+(a+(ulong)off).ToString("X")+" "+asc); hits++; off+=pat.Length-1;}}}
      for(int off=0;off+luaSig.Length<=g;off++){bool ok=true; for(int j=0;j<luaSig.Length;j++) if(buf[off+j]!=luaSig[j]){ok=false;break;} if(ok){sb.AppendLine("LUASIG "+(a+(ulong)off).ToString("X")); luaHits++; off+=5;}}
   } a+=(ulong)want; }}
   cur=bs+sz; if(cur<=bs)break;
  }
  sb.Insert(0,"pid="+pid+" hits="+hits+" luasig="+luaHits+" regs="+regs+" total="+total+" scanned="+scanned+"\r\n"); System.IO.File.WriteAllText(outp,sb.ToString(),Encoding.UTF8); return "pid="+pid+" hits="+hits+" luasig="+luaHits+" regs="+regs+" total="+total+" scanned="+scanned;
 }
}
'@
$p=Get-Process GameApp -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1; if(!$p){throw 'GameApp not found'}; [MemScan]::Scan($p.Id,'C:\Users\owen\Desktop\lua_heap_hits.txt')
