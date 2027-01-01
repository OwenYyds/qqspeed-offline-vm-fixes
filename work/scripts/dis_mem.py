import sys,bisect
from minidump.minidumpfile import MinidumpFile
from capstone import Cs,CS_ARCH_X86,CS_MODE_64
DMP='work/evidence/dumps/GameApp.exe.4512.live2.dmp'
mf=MinidumpFile.parse(DMP); segs=mf.memory_segments_64.memory_segments; starts=[s.start_virtual_address for s in segs]; FH=open(DMP,'rb')
def read_mem(addr,size):
    out=bytearray(); cur=addr; end=addr+size
    while cur<end:
        i=bisect.bisect_right(starts,cur)-1
        if i<0: break
        s=segs[i]
        if cur>=s.start_virtual_address+s.size:
            nxt=starts[i+1] if i+1<len(starts) else end
            n=min(nxt,end)-cur; out+=b'\0'*n; cur+=n; continue
        off=cur-s.start_virtual_address; n=min(s.size-off,end-cur)
        FH.seek(s.start_file_address+off); out+=FH.read(n); cur+=n
    return bytes(out)
mods=[(m.baseaddress,m.baseaddress+m.size,m.name) for m in mf.modules.modules]
def mod_of(a):
    for b,e,n in mods:
        if b<=a<e: return n,a-b
    return None
md=Cs(CS_ARCH_X86,CS_MODE_64); md.detail=True
base=int(sys.argv[1],16); start=int(sys.argv[2],16); size=int(sys.argv[3],16)
blob=read_mem(base+start,size)
for ins in md.disasm(blob,base+start):
    a=ins.address-base
    extra=''
    for op in ins.operands:
        if op.type==2:
            t=op.imm; m=mod_of(t)
            extra+=f' -> {hex(t)}' + (f' ({m[0]}+{m[1]:x})' if m else '')
    print(f"{a:08x}: {ins.mnemonic} {ins.op_str}{extra}")
