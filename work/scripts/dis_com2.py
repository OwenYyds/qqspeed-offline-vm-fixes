import struct, bisect
from minidump.minidumpfile import MinidumpFile
from capstone import Cs, CS_ARCH_X86, CS_MODE_64
DMP='work/evidence/dumps/GameApp.exe.7884.dmp'
mf=MinidumpFile.parse(DMP); segs=mf.memory_segments_64.memory_segments; starts=[s.start_virtual_address for s in segs]; FH=open(DMP,'rb')
def read_mem(addr,size):
    out=bytearray(); cur=addr; end=addr+size
    while cur<end:
        i=bisect.bisect_right(starts,cur)-1
        if i<0: break
        s=segs[i]
        if cur>=s.start_virtual_address+s.size:
            nxt=starts[i+1] if i+1<len(starts) else end; n=min(nxt,end)-cur; out+=b'\x00'*n; cur+=n; continue
        off=cur-s.start_virtual_address; n=min(s.size-off,end-cur); FH.seek(s.start_file_address+off); out+=FH.read(n); cur+=n
    return bytes(out)
mods=[(m.baseaddress,m.baseaddress+m.size,m.name) for m in mf.modules.modules]
def annot(a):
    for b,e,n in mods:
        if b<=a<e: return f"{n.split(chr(92))[-1]}+0x{a-b:x}"
    return ''
md=Cs(CS_ARCH_X86,CS_MODE_64)
combase=[m for m in mods if m[2].endswith('combase.dll')][0][0]
for rva,n in [(0x3d5330,160),(0x344198,40),(0x3d53fc,40),(0x3d7fdc,40),(0x344174,40),(0x3d78b4,40),(0x4a6030,40),(0x4a5f2c,40),(0x290ff0,40),(0x340cd0,40),(0x343b10,40),(0x33db74,40)]:
    print(f"=== combase+0x{rva:x} ===")
    for ins in md.disasm(read_mem(combase+rva,n),combase+rva):
        t=''
        if 'rip' in ins.op_str:
            try:
                # parse [rip + disp]
                import re
                m=re.search(r'rip ([+-]) (0x[0-9a-f]+)', ins.op_str)
                if m:
                    disp=int(m.group(2),16)*(1 if m.group(1)=='+' else -1)
                    tgt=ins.address+ins.size+disp
                    t=annot(tgt) or hex(tgt)
            except Exception: pass
        print(f"0x{ins.address:x}: {ins.mnemonic:8s} {ins.op_str:45s} {t}")
