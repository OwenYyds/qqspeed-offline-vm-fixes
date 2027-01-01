import struct,sys,bisect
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
md=Cs(CS_ARCH_X86,CS_MODE_64)
base=0x140000000
start=int(sys.argv[1],16) if len(sys.argv)>1 else 0xe120
end=int(sys.argv[2],16) if len(sys.argv)>2 else 0xe9a0
blob=read_mem(base+start,end-start)
for ins in md.disasm(blob,base+start):
    a=ins.address-base
    if ins.mnemonic in ('call','jmp'):
        tgt=''
        try:
            if ins.operands and ins.operands[0].type==2: tgt='-> '+hex(ins.operands[0].imm)
        except: pass
        print(f"{a:08x}: {ins.mnemonic} {ins.op_str} {tgt}")
    elif ins.mnemonic.startswith('j'):
        pass
