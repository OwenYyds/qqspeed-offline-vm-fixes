import sys, struct
from capstone import *
from capstone.x86 import *
fn=sys.argv[1]; st=int(sys.argv[2],16); n=int(sys.argv[3]) if len(sys.argv)>3 else 120
d=open(fn,'rb').read()
pe=struct.unpack_from('<I',d,0x3c)[0]; nsec=struct.unpack_from('<H',d,pe+6)[0]; optsz=struct.unpack_from('<H',d,pe+20)[0]; sec=pe+24+optsz
secs=[]
for i in range(nsec):
    o=sec+i*40; name=d[o:o+8].rstrip(b'\0'); vs,va,rs,rp=struct.unpack_from('<IIII',d,o+8)
    secs.append((name,va,vs,rp,rs))
def conv(rva):
    for name,va,vs,rp,rs in secs:
        if va<=rva<va+max(vs,rs): return rp+(rva-va)
def cstr(rva):
    o=conv(rva)
    if o is None: return None
    b=d[o:o+120]; e=b.find(b'\0')
    if e<2: return None
    s=b[:e]
    for enc in ('utf-8','gbk'):
        try:
            t=s.decode(enc)
            if len(t)>1 and sum(1 for c in t if ord(c)<32)==0: return t
        except: pass
    return None
md=Cs(CS_ARCH_X86,CS_MODE_64); md.skipdata=True; md.detail=True
o0=conv(st); code=d[o0:o0+n*15] if o0 is not None else None
cnt=0
for ins in md.disasm(code,0x180000000+st):
    note=''
    try:
        for op in ins.operands:
            if op.type==X86_OP_MEM and op.mem.base==X86_REG_RIP:
                t=ins.address+ins.size+op.mem.disp-0x180000000
                s=cstr(t)
                note+=' ; "%s"'%s[:70] if s else ' ; ->%x'%t
    except Exception: pass
    print('%x  %-8s %s%s'%(ins.address-0x180000000,ins.mnemonic,ins.op_str,note))
    cnt+=1
    if cnt>=n: break
