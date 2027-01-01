import struct,re,sys
from capstone import *
data=open('evidence/offline_server.exe','rb').read()
sections=[(0x400,0x260e00,0x1000),(0x261200,0xb6800,0x262000),(0x317a00,0x6000,0x319000),(0x31da00,0x200,0x328000)]
IB=0x400000
def raw2va(off):
    for ro,sz,va in sections:
        if ro<=off<ro+sz: return IB+va+(off-ro)
def va2raw(va):
    rva=va-IB
    for ro,sz,sva in sections:
        if sva<=rva<sva+sz: return ro+(rva-sva)
md=Cs(CS_ARCH_X86,CS_MODE_32); md.detail=True
def dis(va,n=40):
    off=va2raw(va)
    for i,ins in enumerate(md.disasm(data[off:off+n*8],va)):
        print(f'{ins.address:08x}: {ins.bytes.hex():20s} {ins.mnemonic} {ins.op_str}')
        if i>=n: break
if __name__=='__main__':
    if sys.argv[1]=='str':
        s=sys.argv[2].encode('gbk') if not sys.argv[2].startswith('hex:') else bytes.fromhex(sys.argv[2][4:])
        for m in re.finditer(re.escape(s),data):
            off=m.start(); va=raw2va(off); print('str raw',hex(off),'va',hex(va) if va else None, repr(data[off:off+80]))
            if va:
                imm=struct.pack('<I',va)
                for r in re.finditer(re.escape(imm),data[0x400:0x261200]):
                    print('   ref va',hex(0x400+r.start()+0xc00))
    elif sys.argv[1]=='dis':
        dis(int(sys.argv[2],16), int(sys.argv[3]) if len(sys.argv)>3 else 40)
