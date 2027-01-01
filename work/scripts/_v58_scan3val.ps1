$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Collections.Generic; using System.IO; using System.Text;
public class BScan {
  static byte[] Hex(string h){ byte[] b=new byte[h.Length/2]; for(int i=0;i<b.Length;i++) b[i]=Convert.ToByte(h.Substring(i*2,2),16); return b; }
  static int Idx(byte[] d, byte[] p, int start){ int n=d.Length-p.Length; for(int i=start;i<=n;i++){ if(d[i]==p[0]){ int j=1; while(j<p.Length && d[i+j]==p[j]) j++; if(j==p.Length) return i; } } return -1; }
  static string Ctx(byte[] d, int off, int n){ int s=Math.Max(0,off-n/2); int e=Math.Min(d.Length,off+n); var sb=new StringBuilder(); for(int i=s;i<e;i++){ byte c=d[i]; sb.Append(c>=32&&c<127?(char)c:'.'); } return sb.ToString(); }
  public static string Scan(string root, string[] exts){
    var sb=new StringBuilder();
    var pats=new Dictionary<string,byte[]>();
    pats["GBK_licenselist"]=Hex("b8f9beddbcddd5d5b5c8bcb6c3bbd3d0bfc9d2d4b4f2bfaab5c4c6b5b5c0c1d0b1ed");
    pats["FillChannel"]=Hex("46696c6c4368616e6e656c");
    pats["FillChannelU16"]=Hex("460069006c006c004300680061006e006e0065006c00");
    pats["GBK_updatebag"]=Hex("d5fdd4daceaac4fab8fcd0c2b1b3b0fccafdbedd");
    pats["GBK_nochansvr"]=Hex("b5b1c7b0c6b5b5c0c3bbd3d0b7fecef1c6f7");
    pats["GBK_licenselist2"]=Hex("b8f9beddbcddd5d5b5c8bcb6");
    int files=0;
    foreach(var f in Directory.GetFiles(root,"*",SearchOption.AllDirectories)){
      string e=Path.GetExtension(f).ToLower();
      bool ok=false; foreach(var x in exts){ if(e==x){ ok=true; break; } }
      if(!ok) continue;
      long len=new FileInfo(f).Length; if(len>200L*1024*1024) continue;
      byte[] d; try{ d=File.ReadAllBytes(f); }catch{ continue; }
      files++;
      foreach(var kv in pats){
        int at=0; int cnt=0;
        while((at=Idx(d,kv.Value,at))>=0 && cnt<6){
          sb.AppendLine(kv.Key+" | "+f+" | off=0x"+at.ToString("X")+" | "+Ctx(d,at,56));
          at++; cnt++;
        }
      }
    }
    sb.AppendLine("scanned_files="+files);
    return sb.ToString();
  }
}
"@
$root='C:\Users\owen\Desktop\lua_dump'
$out=[BScan]::Scan($root, @('.dll','.exe','.luc','.lua','.txt','.ini','.cfg','.vfs','.dat','.xml','.json','.gsa','.bin'))
$out | Out-File -FilePath 'C:\Windows\Temp\scan3_val.txt' -Encoding UTF8
$out
