import struct,sys
from capstone import *
from capstone.x86 import *
sys.path.insert(0,'/tmp')
from emu import *

def dis(va, n=200):
    o=r2o(va-0x180000000); code=d[o:o+n*15]
    return list(md.disasm(code, va))

def analyze_loop(start_va, count):
    """start_va: address of movzx eax, byte ptr [reg] ; count: number of bytes (1 or 4)"""
    insns=dis(start_va, 120)
    body=[]; store_i=None
    for i,ins in enumerate(insns):
        body.append(ins)
        if ins.mnemonic=='mov' and len(ins.operands)==2 and ins.operands[0].type==X86_OP_MEM and ins.operands[0].size==1 and ins.operands[1].type==X86_OP_REG:
            store_i=i; break
    if store_i is None: return None
    # find table regs: scan previous instructions for lea reg,[rip+...] -> 0x181abcf30
    pre=dis(start_va-0x300, 120)
    tabregs=set(); 
    for ins in pre:
        if ins.mnemonic=='lea' and len(ins.operands)==2 and ins.operands[1].type==X86_OP_MEM and ins.operands[1].mem.base==X86_REG_RIP:
            tgt=ins.address+ins.size+ins.operands[1].mem.disp
            if tgt-0x180000000==TAB_RVA:
                tabregs.add(ins.reg_name(ins.operands[0].reg))
    # buffer reg from first movzx
    first=insns[0]
    bufreg=first.reg_name(first.operands[1].mem.base)
    e=Emu(body, tabregs, bufreg)
    perm=[]
    for x in range(256):
        try: y,_=e.run(x)
        except Exception as ex:
            return ('ERR',str(ex))
        perm.append(y)
    return perm, bufreg, tabregs

if __name__=='__main__':
    va=int(sys.argv[1],16)
    r=analyze_loop(va,4)
    if isinstance(r[0],str): print(r)
    else:
        perm,bufreg,tabregs=r
        print('bufreg',bufreg,'tabregs',tabregs,'bijective',len(set(perm))==256)
        print('perm[:16]',perm[:16])
        # check against known: row0 out+0x684 bytes etc
