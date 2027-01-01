import struct,sys
from capstone import *
from capstone.x86_const import X86_OP_IMM, X86_OP_MEM
d=open('work/evidence/offline_server_437.exe','rb').read()
pe=struct.unpack_from('<I',d,0x3c)[0]
nsec=struct.unpack_from('<H',d,pe+6)[0]; opt=struct.unpack_from('<H',d,pe+20)[0]
base=struct.unpack_from('<I',d,pe+0x34)[0]
secs=[]
for i in range(nsec):
    o=pe+24+opt+i*40
    vs,va,rs,ro=struct.unpack_from('<IIII',d,o+8); secs.append((base+va,vs,ro,rs))
def va2off(va):
    for b,vs,ro,rs in secs:
        if b<=va<b+max(vs,rs): return ro+(va-b)
def off2va(off):
    for b,vs,ro,rs in secs:
        if ro<=off<ro+rs: return b+(off-ro)
def readstr(va,lim=60):
    o=va2off(va)
    if o is None: return None
    e=d.find(b'\0',o,o+lim)
    s=d[o:e]
    if len(s)<2: return None
    try:
        t=s.decode('gbk')
        if all(31<ord(c)<127 or ord(c)>127 for c in t): return t
    except: pass
    return None
md=Cs(CS_ARCH_X86,CS_MODE_32); md.detail=True
a=int(sys.argv[1],16); b=int(sys.argv[2],16)
o=va2off(a); code=d[o:o+(b-a)]
for i in md.disasm(code,a):
    note=''
    for op in i.operands:
        if op.type==X86_OP_IMM and 0x400000<op.imm<0x800000:
            s=readstr(op.imm)
            if s and len(s)>=3 and all(32<=ord(c)<127 for c in s): note=' ; "%s"'%s
        if op.type==X86_OP_MEM and op.mem.base==0 and 0x400000<op.mem.disp<0x800000:
            s=readstr(op.mem.disp)
            if s and len(s)>=3 and all(32<=ord(c)<127 for c in s): note=' ; ["%s"]'%s
    print('%08x  %-30s %s%s'%(i.address,i.mnemonic+' '+i.op_str,'',note))
