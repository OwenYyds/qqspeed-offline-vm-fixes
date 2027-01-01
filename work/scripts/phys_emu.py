import struct
from capstone import *
from capstone.x86 import *

DLL='work/evidence/TopKart_vm.dll'
d=open(DLL,'rb').read()
pe=struct.unpack_from('<I',d,0x3c)[0]; nsec=struct.unpack_from('<H',d,pe+6)[0]; optsz=struct.unpack_from('<H',d,pe+20)[0]; sec=pe+24+optsz
secs=[]
for i in range(nsec):
    o=sec+i*40; nm=d[o:o+8].rstrip(b'\0'); vs,va,rs,rp=struct.unpack_from('<IIII',d,o+8); secs.append((nm,va,vs,rp,rs))
def r2o(rva):
    for nm,va,vs,rp,rs in secs:
        if va<=rva<va+max(vs,rs): return rp+rva-va
def read(rva,n):
    o=r2o(rva); return d[o:o+n]
TAB_RVA=0x1abcf30
TAB=read(TAB_RVA,256)
md=Cs(CS_ARCH_X86,CS_MODE_64); md.detail=True

PARENT={}
for fam in ('rax','rbx','rcx','rdx','rsi','rdi','rbp','rsp','r8','r9','r10','r11','r12','r13','r14','r15'):
    PARENT[fam]=fam
for base,names in {
 'rax':['eax','ax','al','ah'],'rbx':['ebx','bx','bl','bh'],'rcx':['ecx','cx','cl','ch'],
 'rdx':['edx','dx','dl','dh'],'rsi':['esi','si','sil'],'rdi':['edi','di','dil'],'rbp':['ebp','bp','bpl'],
 'rsp':['esp','sp','spl'],'r8':['r8d','r8w','r8b'],'r9':['r9d','r9w','r9b'],'r10':['r10d','r10w','r10b'],
 'r11':['r11d','r11w','r11b'],'r12':['r12d','r12w','r12b'],'r13':['r13d','r13w','r13b'],'r14':['r14d','r14w','r14b'],
 'r15':['r15d','r15w','r15b']}.items():
    for x in names: PARENT[x]=base
def width(rn):
    if rn in ('rax','rbx','rcx','rdx','rsi','rdi','rbp','rsp') or rn.startswith('r') and rn[1:].isdigit(): return 64
    if rn.startswith('e'): return 32
    if rn.endswith('d') and rn.startswith('r'): return 32
    if rn.endswith('w'): return 16
    if rn.endswith('b') or rn in ('al','cl','dl','bl','ah','ch','dh','bh','sil','dil','bpl','spl'): return 8
    if rn in ('ax','cx','dx','bx','si','di','bp','sp'): return 16
    return 64

class Emu:
    def __init__(self, insns, tabregs, bufreg):
        self.ins=insns; self.tabregs=set(tabregs); self.bufreg=bufreg
    def run(self, x):
        regs={}
        for r in self.tabregs: regs[r]=0x100000
        regs[self.bufreg]=0x200000
        regs['rsp']=0x300000; regs['rbp']=0x400000
        mem={0x200000:x}
        def rd(addr):
            if 0x100000<=addr<0x100100: return TAB[addr-0x100000]
            if addr in mem: return mem[addr]
            return 0
        def wr(addr,v): mem[addr]=v&0xff
        def gv(rn):
            p=PARENT.get(rn,rn); w=width(rn); v=regs.get(p,0)
            if w==8:
                if rn in ('ah','ch','dh','bh'): return (v>>8)&0xff
                return v&0xff
            if w==16: return v&0xffff
            if w==32: return v&0xffffffff
            return v&0xffffffffffffffff
        def sv(rn,val):
            p=PARENT.get(rn,rn); w=width(rn); val&=0xffffffffffffffff
            if w==64: regs[p]=val
            elif w==32: regs[p]=val&0xffffffff
            elif w==16: regs[p]=(regs.get(p,0)&~0xffff)|(val&0xffff)
            else:
                if rn in ('ah','ch','dh','bh'): regs[p]=(regs.get(p,0)&~0xff00)|((val&0xff)<<8)
                else: regs[p]=(regs.get(p,0)&~0xff)|(val&0xff)
        for ins in self.ins:
            m=ins.mnemonic; ops=ins.operands
            def opval(op):
                if op.type==X86_OP_REG: return gv(ins.reg_name(op.reg))
                if op.type==X86_OP_IMM: return op.imm & 0xffffffffffffffff
                if op.type==X86_OP_MEM:
                    a=0
                    if op.mem.base!=0: a+=gv(ins.reg_name(op.mem.base))
                    if op.mem.index!=0: a+=gv(ins.reg_name(op.mem.index))*op.mem.scale
                    a+=op.mem.disp
                    return rd(a & 0xffffffffffffffff)
                raise Exception('op')
            if m=='mov':
                v=opval(ops[1])
                if ops[0].type==X86_OP_REG: sv(ins.reg_name(ops[0].reg), v)
                elif ops[0].type==X86_OP_MEM:
                    a=0
                    if ops[0].mem.base!=0: a+=gv(ins.reg_name(ops[0].mem.base))
                    if ops[0].mem.index!=0: a+=gv(ins.reg_name(ops[0].mem.index))*ops[0].mem.scale
                    a+=ops[0].mem.disp; wr(a,v)
            elif m in ('movzx','movsx','movsxd'):
                v=opval(ops[1])
                if ops[1].type==X86_OP_MEM:
                    sz=ops[1].size
                    if m=='movzx': v = v & ((1<<(sz*8))-1)
                    else:
                        v &= (1<<(sz*8))-1
                        if v>>(sz*8-1): v-= (1<<(sz*8))
                sv(ins.reg_name(ops[0].reg), v)
            elif m=='lea':
                a=ops[1].mem.disp
                if ops[1].mem.base!=0: a+=gv(ins.reg_name(ops[1].mem.base))
                if ops[1].mem.index!=0: a+=gv(ins.reg_name(ops[1].mem.index))*ops[1].mem.scale
                sv(ins.reg_name(ops[0].reg), a)
            elif m=='xor': sv(ins.reg_name(ops[0].reg), opval(ops[0]) ^ opval(ops[1]))
            elif m=='add': sv(ins.reg_name(ops[0].reg), opval(ops[0]) + opval(ops[1]))
            elif m=='sub': sv(ins.reg_name(ops[0].reg), opval(ops[0]) - opval(ops[1]))
            elif m=='and': sv(ins.reg_name(ops[0].reg), opval(ops[0]) & opval(ops[1]))
            elif m=='or': sv(ins.reg_name(ops[0].reg), opval(ops[0]) | opval(ops[1]))
            elif m=='shl': sv(ins.reg_name(ops[0].reg), opval(ops[0]) << (opval(ops[1])&63))
            elif m=='shr': sv(ins.reg_name(ops[0].reg), (opval(ops[0]) & 0xffffffffffffffff) >> (opval(ops[1])&63))
            elif m=='sar':
                v=opval(ops[0]); w=width(ins.reg_name(ops[0].reg))
                if w==8: v&=0xff; s=8
                elif w==16: v&=0xffff; s=16
                elif w==32: v&=0xffffffff; s=32
                else: s=64
                if v>>(s-1): v-=1<<s
                sv(ins.reg_name(ops[0].reg), v >> (opval(ops[1])&63))
            elif m=='ror':
                v=opval(ops[0]); r=opval(ops[1])&63
                sv(ins.reg_name(ops[0].reg), v ^ 0) # placeholder
                # do proper rotate by width
                rn=ins.reg_name(ops[0].reg); w=width(rn)
                mask=(1<<w)-1; v&=mask; r%=w
                sv(rn, ((v>>r)|(v<<(w-r)))&mask)
            elif m=='rol':
                rn=ins.reg_name(ops[0].reg); w=width(rn); mask=(1<<w)-1
                v=opval(ops[0])&mask; r=opval(ops[1])%w
                sv(rn, ((v<<r)|(v>>(w-r)))&mask)
            elif m=='not': sv(ins.reg_name(ops[0].reg), ~opval(ops[0]))
            elif m=='neg': sv(ins.reg_name(ops[0].reg), -opval(ops[0]))
            elif m=='inc': sv(ins.reg_name(ops[0].reg), opval(ops[0])+1)
            elif m=='dec': sv(ins.reg_name(ops[0].reg), opval(ops[0])-1)
            elif m=='imul':
                if len(ops)==3: sv(ins.reg_name(ops[0].reg), opval(ops[1])*opval(ops[2]))
                elif len(ops)==2: sv(ins.reg_name(ops[0].reg), opval(ops[0])*opval(ops[1]))
                else: raise Exception('imul1')
            elif m in ('cmp','test','nop','push','pop','cdqe','jmp','je','jne','jle','jg','jl','jge','ja','jb','jae','jbe','call','ret','int3','endbr64'):
                if m in ('push','pop'): pass
                else: continue
            else:
                raise Exception('unsupported '+m+' '+ins.op_str)
        return mem.get(0x200000,0), mem
