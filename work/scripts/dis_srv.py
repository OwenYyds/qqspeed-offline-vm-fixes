#!/usr/bin/env python3
# usage: dis_srv.py <va_hex> <n_ins> [file]
import sys, struct
from capstone import *
from capstone.x86 import *
fn=sys.argv[3] if len(sys.argv)>3 else '/Users/owen/Downloads/PJs/TXtrash/work/evidence/offline_server_437.exe'
va=int(sys.argv[1],16); n=int(sys.argv[2])
d=open(fn,'rb').read()
def conv(v):
    if 0x401000<=v<0x662000: return v-0x400c00
    if 0x662000<=v<0x719000: return v-0x400e00
    if 0x719000<=v<0x728000: return v-0x401600
    return None
def cstr(v):
    o=conv(v)
    if o is None or o<0 or o>=len(d): return None
    b=d[o:o+100]; e=b.find(b'\0')
    if e<3: return None
    s=b[:e]
    if all(32<=c<127 for c in s): return s.decode()
    try:
        t=s.decode('gbk')
        if all(32<=ord(c) for c in t): return t
    except: pass
    return None
md=Cs(CS_ARCH_X86,CS_MODE_32); md.detail=True
code=d[conv(va):conv(va)+n*15]
cnt=0
for ins in md.disasm(code,va):
    note=''
    for op in ins.operands:
        if op.type==X86_OP_IMM:
            s=cstr(op.imm & 0xffffffff)
            if s: note+=' ; "%s"'%s[:90]
        if op.type==X86_OP_MEM and op.mem.base==0 and 0x401000<=(op.mem.disp&0xffffffff)<0x728000:
            t=op.mem.disp&0xffffffff
            s=cstr(t)
            note+=' ; [%x]%s'%(t, (' "%s"'%s[:60]) if s else '')
    print('%08x  %-7s %s%s'%(ins.address,ins.mnemonic,ins.op_str,note))
    cnt+=1
    if cnt>=n: break
