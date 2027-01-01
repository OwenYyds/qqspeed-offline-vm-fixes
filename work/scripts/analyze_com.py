import struct, sys, bisect
from minidump.minidumpfile import MinidumpFile
from capstone import Cs, CS_ARCH_X86, CS_MODE_64
DMP='work/evidence/dumps/GameApp.exe.7884.dmp'
mf=MinidumpFile.parse(DMP)
segs=mf.memory_segments_64.memory_segments; starts=[s.start_virtual_address for s in segs]; FH=open(DMP,'rb')
def read_mem(addr,size):
    out=bytearray(); cur=addr; end=addr+size
    while cur<end:
        i=bisect.bisect_right(starts,cur)-1
        if i<0: break
        s=segs[i]
        if cur>=s.start_virtual_address+s.size:
            nxt=starts[i+1] if i+1<len(starts) else end
            n=min(nxt,end)-cur; out+=b'\x00'*n; cur+=n; continue
        off=cur-s.start_virtual_address; n=min(s.size-off,end-cur)
        FH.seek(s.start_file_address+off); out+=FH.read(n); cur+=n
    return bytes(out)
def u64(a):
    b=read_mem(a,8); return struct.unpack('<Q',b)[0] if len(b)==8 else None
modules=[(m.baseaddress,m.baseaddress+m.size,m.name) for m in mf.modules.modules]
def mod_of(a):
    for b,e,n in modules:
        if b<=a<e: return n,a-b,e-b
    return None
def annot(a):
    m=mod_of(a)
    if not m: return None
    return f"{m[0].split(chr(92))[-1]}+0x{m[1]:x}"
md=Cs(CS_ARCH_X86,CS_MODE_64)
def dis(a,n=120):
    print(f"--- 0x{a:x} {annot(a)} ---")
    for ins in md.disasm(read_mem(a,n),a):
        print(f"0x{ins.address:x}: {ins.mnemonic:8s} {ins.op_str}")
for m in modules:
    if any(k in m[2].lower() for k in ('combase','clbcatq')):
        print("MODULE",hex(m[0]),hex(m[1]-m[0]),m[2])
        # disasm target
        dis(m[0]+0x21d0, 100)
print("=== stack all qwords 0x97df900..0x97e0000 ===")
for a in range(0x97df900,0x97e0000,8):
    v=u64(a)
    t=annot(v) if v else ''
    if v and (t or (0x97d0000<=v<0x97f0000)):
        print(f"0x{a:x}: 0x{v:016x} {t or ''}")
