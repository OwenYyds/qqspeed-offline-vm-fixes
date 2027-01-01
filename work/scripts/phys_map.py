import struct,sys,bisect
from capstone import *
from capstone.x86 import *
sys.path.insert(0,'/tmp')
from emu import *
from scan3 import FUNCS, func_of

CALLS=[0x18024367b,0x1804ff651,0x1804ff95c,0x1805ba566,0x1805c91fb,0x180730c1c,0x180741efc,0x180815f68,0x18081ff91,0x1808c0eda,0x180ab9176,0x180ac05c7,0x180ada0c5,0x180ada6e5,0x180ada9c9,0x180b1a75b,0x180b1b88e,0x180b90ae7,0x180bafd16,0x180bafe8f,0x180d86227,0x180ee9953,0x180fadbce,0x180fd2ab4,0x180feec5f,0x180feed75,0x181211bbc]

def disfunc(f):
    s,e=f
    o=r2o(s-0x180000000); code=d[o:o+(e-s)]
    return list(md.disasm(code, s))

def frame_k(insns):
    """rbp - rsp constant for function"""
    K=None; X=None; Y=None
    for ins in insns[:25]:
        if ins.mnemonic=='lea' and len(ins.operands)==2 and ins.reg_name(ins.operands[0].reg)=='rbp' and ins.operands[1].type==X86_OP_MEM and ins.reg_name(ins.operands[1].mem.base)=='rsp':
            X=-ins.operands[1].mem.disp
        if ins.mnemonic=='mov' and len(ins.operands)==2 and ins.operands[0].type==X86_OP_REG and ins.reg_name(ins.operands[0].reg)=='eax' and ins.operands[1].type==X86_OP_IMM:
            Y=ins.operands[1].imm
        if ins.mnemonic=='mov' and len(ins.operands)==2 and ins.reg_name(ins.operands[0].reg)=='rbp' and ins.reg_name(ins.operands[1].reg)=='rsp':
            K=0
        if ins.mnemonic=='sub' and len(ins.operands)==2 and ins.reg_name(ins.operands[0].reg)=='rsp':
            if ins.operands[1].type==X86_OP_IMM:
                if X is not None: K=ins.operands[1].imm - X
            elif ins.operands[1].type==X86_OP_REG and ins.reg_name(ins.operands[1].reg)=='rax' and Y is not None and X is not None:
                K=Y - X
    return K

def find_loop(insns, idx):
    st=insns[idx].address
    for j in range(idx, min(len(insns), idx+120)):
        ins=insns[j]
        if ins.mnemonic=='jne' and ins.operands[0].type==X86_OP_IMM and ins.operands[0].imm==st:
            return j
    return None

def perm_of(body):
    pre=body[:1]
    # find table regs: need lea before loop; caller passes insns context
    return None

def compute_perm(insns, i, j):
    body=insns[i:j+1]
    # table regs from preceding 30 insns
    tabregs=set()
    for ins in insns[max(0,i-40):i]:
        if ins.mnemonic=='lea' and len(ins.operands)==2 and ins.operands[1].type==X86_OP_MEM and ins.operands[1].mem.base==X86_REG_RIP:
            tgt=ins.address+ins.size+ins.operands[1].mem.disp-0x180000000
            if tgt==TAB_RVA: tabregs.add(ins.reg_name(ins.operands[0].reg))
    first=body[0]
    if first.operands[1].type!=X86_OP_MEM: return None
    bufreg=first.reg_name(first.operands[1].mem.base)
    e=Emu(body[:-1], tabregs, bufreg)
    perm=[]
    for x in range(256):
        try: y,_=e.run(x)
        except Exception: return None
        perm.append(y)
    if len(set(perm))!=256 or perm==list(range(256)): return None
    return perm

def src_info(insns, i):
    first=insns[i]
    if first.operands[1].type!=X86_OP_MEM: return None
    bufreg=first.reg_name(first.operands[1].mem.base)
    li=None
    for k in range(i-1, max(-1,i-30), -1):
        ins=insns[k]
        if ins.mnemonic=='lea' and len(ins.operands)==2 and ins.reg_name(ins.operands[0].reg)==bufreg and ins.operands[1].type==X86_OP_MEM and ins.operands[1].mem.base!=0 and ins.reg_name(ins.operands[1].mem.base) in ('rsp','rbp'):
            li=k; base=ins.reg_name(ins.operands[1].mem.base); off=ins.operands[1].mem.disp; break
    if li is None: return None
    for k in range(li-1, max(-1,li-25), -1):
        ins=insns[k]
        if ins.mnemonic=='mov' and len(ins.operands)==2 and ins.operands[0].type==X86_OP_MEM and ins.operands[1].type==X86_OP_REG:
            m=ins.operands[0].mem
            if m.base!=0 and ins.reg_name(m.base)==base and m.disp==off:
                reg=ins.reg_name(ins.operands[1].reg)
                for j in range(k-1, max(-1,k-12), -1):
                    p=insns[j]
                    if p.mnemonic in ('mov','movzx','movsx') and len(p.operands)==2 and p.operands[0].type==X86_OP_REG and p.reg_name(p.operands[0].reg)==reg and p.operands[1].type==X86_OP_MEM and p.operands[1].mem.base!=0 and p.reg_name(p.operands[1].mem.base) in ('rsp','rbp'):
                        return (p.reg_name(p.operands[1].mem.base), p.operands[1].mem.disp)
    return None

seen=set(); results=[]
for cs in CALLS:
    f=func_of(cs)
    if f in seen: continue
    seen.add(f)
    insns=disfunc(f)
    K=frame_k(insns)
    # find all calls in function to 0x18071f470
    for ci,ins in enumerate(insns):
        if ins.mnemonic!='call': continue
        if ins.operands[0].type!=X86_OP_IMM or ins.operands[0].imm!=0x18071f470: continue
        ob=None
        for k in range(ci-1,max(-1,ci-25),-1):
            p=insns[k]
            if p.mnemonic=='lea' and len(p.operands)==2 and p.reg_name(p.operands[0].reg)=='rdx' and p.operands[1].type==X86_OP_MEM and p.operands[1].mem.base!=0 and p.reg_name(p.operands[1].mem.base) in ('rsp','rbp'):
                ob=(p.reg_name(p.operands[1].mem.base), p.operands[1].mem.disp); break
        print('=== call',hex(ins.address),'func',hex(f[0]),'K',K,'out',ob)
        for i in range(ci+1, len(insns)):
            x=insns[i]
            if x.mnemonic=='movzx' and len(x.operands)==2 and x.operands[1].type==X86_OP_MEM and x.operands[1].size==1 and x.operands[1].mem.base!=0 and x.reg_name(x.operands[1].mem.base) not in ('rsp','rbp'):
                j=find_loop(insns,i)
                if j is None: continue
                perm=compute_perm(insns,i,j)
                if perm is None: continue
                si=src_info(insns,i)
                off=None
                if ob and si and K is not None:
                    oreg,od=ob; sreg,sd=si
                    if oreg==sreg: off=sd-od
                    elif oreg=='rsp' and sreg=='rbp': off=K+sd-od
                    elif oreg=='rbp' and sreg=='rsp': off=sd-K-od
                print('   loop',hex(x.address),'src',si,'off',hex(off) if off is not None else None,'perm',perm[:6])
                results.append((hex(x.address), off, tuple(perm)))
# cross check: same offset same perm?
byoff={}
for a,o,p in results:
    if o is None: continue
    byoff.setdefault(o,set()).add(p)
bad=[o for o,s in byoff.items() if len(s)>1]
print('offsets',len(byoff),'conflicts',[hex(o) for o in bad])
