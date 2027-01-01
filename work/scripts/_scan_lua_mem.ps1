$ErrorActionPreference = "Continue"
$outdir = "C:\Windows\Temp\lua_mem"
if (Test-Path $outdir) { Remove-Item $outdir -Recurse -Force }
New-Item -ItemType Directory -Path $outdir | Out-Null
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class MemScan2 {
  [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, IntPtr size, out IntPtr read);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool VirtualQueryEx(IntPtr h, IntPtr addr, out MEMORY_BASIC_INFORMATION mbi, IntPtr len);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct MEMORY_BASIC_INFORMATION {
    public IntPtr BaseAddress; public IntPtr AllocationBase; public uint AllocationProtect; public IntPtr RegionSize;
    public uint State; public uint Protect; public uint Type;
  }
  public static string Scan(int pid, byte[][] pats, string outdir, int maxHits) {
    StringBuilder sb = new StringBuilder();
    IntPtr h = OpenProcess(0x0410, false, pid);
    if (h == IntPtr.Zero) { sb.AppendLine("OpenProcess failed " + Marshal.GetLastWin32Error()); return sb.ToString(); }
    long addr = 0x10000; long max = 0x7ffffff0000L;
    int hits = 0; int fidx = 0;
    byte[] chunk = new byte[4*1024*1024];
    while (addr < max && hits < maxHits) {
      MEMORY_BASIC_INFORMATION mbi;
      if (!VirtualQueryEx(h, new IntPtr(addr), out mbi, new IntPtr(48))) { break; }
      long baseA = mbi.BaseAddress.ToInt64(); long size = mbi.RegionSize.ToInt64();
      uint pr = mbi.Protect & 0xff;
      bool readable = (mbi.State == 0x1000) && ((mbi.Protect & 0x100)==0) && ((mbi.Protect & 0x200)==0) && (pr == 0x02 || pr == 0x04 || pr == 0x08 || pr == 0x20 || pr == 0x40 || pr == 0x80);
      if (readable && size > 0) {
        long off = 0;
        while (off < size) {
          int want = (int)Math.Min((long)chunk.Length, size - off);
          IntPtr rd;
          if (!ReadProcessMemory(h, new IntPtr(baseA+off), chunk, new IntPtr(want), out rd) || rd.ToInt64() == 0) break;
          int got = (int)rd.ToInt64();
          for (int p=0; p<pats.Length; p++) {
            int idx = 0;
            while ((idx = IndexOf(chunk, got, pats[p], idx)) >= 0) {
              long va = baseA + off + idx;
              sb.AppendLine("HIT pat=" + p + " va=0x" + va.ToString("x") + " region=0x" + baseA.ToString("x") + "+0x" + size.ToString("x"));
              long wstart = va - 0x8000; if (wstart < baseA) wstart = baseA;
              long wlen = 0x18000; if (wstart + wlen > baseA + size) wlen = baseA + size - wstart;
              byte[] win = new byte[wlen];
              IntPtr rd2;
              if (ReadProcessMemory(h, new IntPtr(wstart), win, new IntPtr((int)wlen), out rd2)) {
                string fn = outdir + "\\mem_" + fidx + "_p" + p + "_" + va.ToString("x") + ".bin";
                System.IO.File.WriteAllBytes(fn, win);
                sb.AppendLine("  dumped " + fn + " start=0x" + wstart.ToString("x") + " len=" + wlen);
                fidx++;
              }
              hits++;
              idx += 1;
              if (hits >= maxHits) break;
            }
            if (hits >= maxHits) break;
          }
          off += got;
          if (got < want) break;
        }
      }
      if (size <= 0) size = 0x1000;
      addr = baseA + size;
    }
    CloseHandle(h);
    sb.AppendLine("TOTAL HITS " + hits);
    return sb.ToString();
  }
  static int IndexOf(byte[] hay, int hlen, byte[] needle, int start) {
    int n = needle.Length;
    for (int i=start; i <= hlen - n; i++) {
      if (hay[i] != needle[0]) continue;
      int j=1; while (j<n && hay[i+j]==needle[j]) j++;
      if (j==n) return i;
    }
    return -1;
  }
}
"@
$procs = Get-Process -Name GameApp -ErrorAction SilentlyContinue
if (-not $procs) { "NO GAMEAPP"; exit }
foreach ($p in $procs) {
  $pat0 = [byte[]](0xCA,0xC7,0xB2,0xBB,0xCA,0xC7,0xB7,0xBF,0xD6,0xF7,0xC4,0xD8)  # GBK 是不是房主呢
  $pat1 = [System.Text.Encoding]::ASCII.GetBytes("MySeat.Refresh")
  $pat2 = [System.Text.Encoding]::ASCII.GetBytes("OnResponseEnterRoom")
  $pat3 = [System.Text.Encoding]::ASCII.GetBytes("roomMediator")
  $pat4 = [byte[]](0xE6,0x98,0xAF,0xE4,0xB8,0x8D,0xE6,0x98,0xAF,0xE6,0x88,0xBF,0xE4,0xB8,0xBB,0xE5,0x91,0xA2) # UTF-8 是不是房主呢
  $res = [MemScan2]::Scan($p.Id, @($pat0,$pat1,$pat2,$pat3,$pat4), $outdir, 150)
  "=== PID " + $p.Id
  $res
}
$zip = "C:\Windows\Temp\lua_mem.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path "$outdir\*" -DestinationPath $zip -Force
Copy-Item -LiteralPath $zip -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\lua_mem.zip' -Force
"zip copied: " + (Get-Item $zip).Length
