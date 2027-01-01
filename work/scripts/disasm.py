import sys, struct
from capstone import Cs, CS_ARCH_X86, CS_MODE_32
data=open('evidence/offline_server.exe','rb').read()
# sections from PE header
import pefile
pe=pefile.PE(data=data, fast_load=True)
secs=[]
for s in pe.sections:
    secs.append((s.VirtualAddress+pe.OPTIONAL_HEADER.ImageBase, s.Misc_VirtualSize, s.PointerToRawData, s.SizeOfRawData, s.Name.rstrip(b'\0').decode('latin1')))
def va2off(va):
    for base,vs,raw,rs,n in secs:
        if base<=va<base+max(vs,rs):
            return va-base+raw
    return None
def off2va(off):
    for base,vs,raw,rs,n in secs:
        if raw<=off<raw+rs:
            return base+off-raw
    return None
def dis(start,end=None,count=0):
    md=Cs(CS_ARCH_X86, CS_MODE_32); md.detail=True
    off=va2off(start)
    if end is None: end=start+count*5
    code=data[off:off+(end-start)]
    out=[]
    for ins in md.disasm(code,start):
        if ins.address>=end: break
        out.append(f'{ins.address:08x}: {ins.mnemonic:8s} {ins.op_str}')
        if ins.mnemonic=='ret' and count==0:
            pass
    return '\n'.join(out)
if __name__=='__main__':
    a=int(sys.argv[1],16); b=int(sys.argv[2],16) if len(sys.argv)>2 else a+0x100
    print(dis(a,b))
