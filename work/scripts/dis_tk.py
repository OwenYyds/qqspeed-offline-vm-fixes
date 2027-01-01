import sys, struct, re
from capstone import *
from capstone.x86 import *
fn='/Users/owen/Downloads/PJs/TXtrash/work/evidence/TopKart_vm.dll'
d=open(fn,'rb').read()
pe=struct.unpack_from('<I',d,0x3c)[0]; nsec=struct.unpack_from('<H',d,pe+6)[0]; optsz=struct.unpack_from('<H',d,pe+20)[0]; sec=pe+24+optsz
secs=[]
for i in range(nsec):
    o=sec+i*40; name=d[o:o+8].rstrip(b'\0'); vs,va,rs,rp=struct.unpack_from('<IIII',d,o+8)
    secs.append((name,0x180000000+va,vs,rp,rs))
def rd(va,n=64):
    for name,b,vs,rp,rs in secs:
        if b<=va<b+max(vs,rs):
            off=rp+(va-b)
            if off<len(d): return d[off:off+n]
    return None
def cstr(va):
    b=rd(va,80)
    if not b: return None
    e=b.find(b'\0')
    if e<0: return None
    s=b[:e]
    if len(s)<2: return None
    try:
        t=s.decode('ascii')
        if all(32<=ord(c)<127 for c in t): return t
    except: pass
    try:
        t=s.decode('gbk')
        if sum(1 for c in t if '\u4e00'<=c<='\u9fff')>=1: return t
    except: pass
    return None
md=Cs(CS_ARCH_X86,CS_MODE_64); md.skipdata=True; md.detail=True
def dis(start,n=200,out=sys.stdout):
    b=rd(start,n*15)
    cnt=0
    for ins in md.disasm(b,start):
        note=''
        for op in ins.operands:
            if op.type==X86_OP_MEM and op.mem.base==X86_REG_RIP:
                va=ins.address+ins.size+op.mem.disp
                s=cstr(va)
                if s: note+=' ; "%s"'%s[:60]
                else: note+=' ; ->%x'%va
        print('%x  %-8s %s%s'%(ins.address,ins.mnemonic,ins.op_str,note),file=out)
        cnt+=1
        if cnt>=n: break
if __name__=='__main__':
    st=int(sys.argv[1],16); n=int(sys.argv[2]) if len(sys.argv)>2 else 200
    of=sys.argv[3] if len(sys.argv)>3 else None
    if of:
        with open(of,'w') as f: dis(st,n,f)
    else: dis(st,n)
