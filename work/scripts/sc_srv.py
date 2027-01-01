#!/usr/bin/env python3
# usage: sc_srv.py <va_hex> [file]  -> list code refs (imm operands) to VA
import sys, struct
from capstone import *
from capstone.x86 import *
fn='/Users/owen/Downloads/PJs/TXtrash/work/evidence/offline_server_437.exe'
targ=int(sys.argv[1],16)
if len(sys.argv)>2: fn=sys.argv[2]
d=open(fn,'rb').read()
code=d[0x400:0x400+0x260d6a]
md=Cs(CS_ARCH_X86,CS_MODE_32); md.detail=True; md.skipdata=True
hits=[]
for ins in md.disasm(code,0x401000):
    if ins.id==0: continue
    for op in ins.operands:
        if op.type==X86_OP_IMM and (op.imm & 0xffffffff)==targ:
            hits.append((ins.address,ins.mnemonic,ins.op_str))
        elif op.type==X86_OP_MEM and op.mem.base==0 and (op.mem.disp&0xffffffff)==targ:
            hits.append((ins.address,ins.mnemonic,ins.op_str))
print(len(hits),'refs to',hex(targ))
for a,m,o in hits[:60]: print('%08x  %s %s'%(a,m,o))
