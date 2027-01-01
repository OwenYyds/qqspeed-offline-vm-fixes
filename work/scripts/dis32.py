import sys, struct
from capstone import *
fn=sys.argv[1]; va=int(sys.argv[2],16); n=int(sys.argv[3]) if len(sys.argv)>3 else 100
d=open(fn,'rb').read()
pe=struct.unpack_from('<I',d,0x3c)[0]; nsec=struct.unpack_from('<H',d,pe+6)[0]; optsz=struct.unpack_from('<H',d,pe+20)[0]
ib=struct.unpack_from('<I',d,pe+24+28)[0]; sec=pe+24+optsz
secs=[]
for i in range(nsec):
    o=sec+i*40; name=d[o:o+8].rstrip(b'\0'); vs,v,rs,rp=struct.unpack_from('<IIII',d,o+8); secs.append((name,v,vs,rp,rs))
def conv(v):
    rva=v-ib
    for name,a,vs,rp,rs in secs:
        if a<=rva<a+max(vs,rs): return rp+(rva-a)
md=Cs(CS_ARCH_X86,CS_MODE_32); md.skipdata=True
o=conv(va); code=d[o:o+n*12]
c=0
for ins in md.disasm(code,va):
    print('%08x  %-8s %s'%(ins.address,ins.mnemonic,ins.op_str)); c+=1
    if c>=n: break
