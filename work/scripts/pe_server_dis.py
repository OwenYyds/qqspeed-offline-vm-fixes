import sys
from capstone import *
data=open('evidence/offline_server.exe','rb').read()
def va2raw(va):
    if 0x401000<=va<0x401000+0x260e00: return 0x400+(va-0x401000)
    if 0x662000<=va<0x662000+0xb6800: return 0x261200+(va-0x662000)
    if 0x719000<=va<0x719000+0x6000: return 0x317a00+(va-0x719000)
md=Cs(CS_ARCH_X86,CS_MODE_32)
va=int(sys.argv[1],16); n=int(sys.argv[2]) if len(sys.argv)>2 else 80
off=va2raw(va)
for i,ins in enumerate(md.disasm(data[off:off+n*10],va)):
    print(f'{ins.address:08x}: {ins.bytes.hex():24s} {ins.mnemonic} {ins.op_str}')
    if i>=n: break
