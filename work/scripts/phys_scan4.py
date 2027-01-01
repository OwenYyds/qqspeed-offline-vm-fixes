import struct,sys,bisect
from capstone import *
from capstone.x86 import *
sys.path.insert(0,'/tmp')
from emu import *
from scan3 import FUNCS, func_of, perm_of, loop_body

CALLS=[0x18024367b,0x1804ff651,0x1804ff95c,0x1805ba566,0x1805c91fb,0x180730c1c,0x180741efc,0x180815f68,0x18081ff91,0x1808c0eda,0x180ab9176,0x180ac05c7,0x180ada0c5,0x180ada6e5,0x180ada9c9,0x180b1a75b,0x180b1b88e,0x180b90ae7,0x180bafd16,0x180bafe8f,0x180d86227,0x180ee9953,0x180fadbce,0x180fd2ab4,0x180feec5f,0x180feed75,0x181211bbc]

def disfunc(f):
    s,e=f
    o=r2o(s-0x180000000); code=d[o:o+(e-s)]
    return list(md.disasm(code, s))

def find_loop(insns, idx):
    """given index of movzx byte, find matching jne back-edge index"""
    st=insns[idx].address
    for j in range(idx, min(len(insns), idx+120)):
        ins=insns[j]
        if ins.mnemonic=='jne' and ins.operands[0].type==X86_OP_IMM and ins.operands[0].imm==st:
            return j
    return None

def src_of(insns, idx):
    """find source of the buffer for the loop starting at insns[idx]"""
    first=insns[idx]
    if first.operands[1].type!=X86_OP_MEM: return None
    bufreg=first.reg_name(first.operands[1].mem.base)
    # find last lea bufreg,[rsp/rbp+X] before idx
    li=None
    for i in range(idx-1, max(-1,idx-30), -1):
        ins=insns[i]
        if ins.mnemonic=='lea' and len(ins.operands)==2 and ins.reg_name(ins.operands[0].reg)==bufreg and ins.operands[1].type==X86_OP_MEM and ins.operands[1].mem.base!=0 and ins.reg_name(ins.operands[1].mem.base) in ('rsp','rbp'):
            li=i; base=ins.reg_name(ins.operands[1].mem.base); off=ins.operands[1].mem.disp; break
    if li is None:
        # direct read from [rbp+X] etc
        return ('direct', bufreg, first.operands[1].mem.disp)
    # search back for store into [base+off]
    for i in range(li-1, max(-1,li-25), -1):
        ins=insns[i]
        if ins.mnemonic=='mov' and len(ins.operands)==2 and ins.operands[0].type==X86_OP_MEM and ins.operands[1].type==X86_OP_REG:
            m=ins.operands[0].mem
            if m.base!=0 and ins.reg_name(m.base)==base and m.disp==off:
                reg=ins.reg_name(ins.operands[1].reg)
                for j in range(i-1, max(-1,i-12), -1):
                    p=insns[j]
                    if p.mnemonic in ('mov','movzx','movsx') and len(p.operands)==2 and p.operands[0].type==X86_OP_REG and p.reg_name(p.operands[0].reg)==reg and p.operands[1].type==X86_OP_MEM and p.operands[1].mem.base!=0 and p.reg_name(p.operands[1].mem.base) in ('rsp','rbp'):
                        return ('copy', p.reg_name(p.operands[1].mem.base), p.operands[1].mem.disp, base, off)
    return ('unk', base, off)

cache={}
for cs in CALLS:
    f=func_of(cs)
    if f not in cache:
        try: cache[f]=disfunc(f)
        except Exception as ex: cache[f]=None
    insns=cache[f]
    if not insns: continue
    # find call index
    ci=None
    for i,ins in enumerate(insns):
        if ins.address==cs: ci=i; break
    if ci is None: print(hex(cs),'no call'); continue
    # out base from lea rdx
    ob=None
    for i in range(ci-1,max(-1,ci-20),-1):
        ins=insns[i]
        if ins.mnemonic=='lea' and len(ins.operands)==2 and ins.reg_name(ins.operands[0].reg)=='rdx' and ins.operands[1].type==X86_OP_MEM and ins.operands[1].mem.base!=0 and ins.reg_name(ins.operands[1].mem.base) in ('rsp','rbp'):
            ob=(ins.reg_name(ins.operands[1].mem.base), ins.operands[1].mem.disp); break
    print('===',hex(cs),'func',hex(f[0]),hex(f[1]),'outbase',ob)
    for i in range(ci+1, len(insns)):
        ins=insns[i]
        if ins.mnemonic=='movzx' and len(ins.operands)==2 and ins.operands[1].type==X86_OP_MEM and ins.operands[1].size==1 and ins.operands[1].mem.base!=0 and ins.reg_name(ins.operands[1].mem.base) not in ('rsp','rbp'):
            j=find_loop(insns,i)
            if j is None: continue
            body=insns[i:j+1]
            perm=perm_of(body)
            if perm is None: continue
            so=src_of(insns,i)
            print('   loop',hex(ins.address),'src',so,'perm',perm[:6])
