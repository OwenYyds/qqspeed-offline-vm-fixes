import pefile, sys
from capstone import *
pe=pefile.PE('/Users/owen/Downloads/PJs/TXtrash/work/evidence/offline_server.exe', fast_load=True)
base=pe.OPTIONAL_HEADER.ImageBase
data=open('/Users/owen/Downloads/PJs/TXtrash/work/evidence/offline_server.exe','rb').read()
secs=[(s.PointerToRawData,s.SizeOfRawData,s.VirtualAddress) for s in pe.sections]
def va2fo(va):
    rva=va-base
    for s in pe.sections:
        if s.VirtualAddress<=rva<s.VirtualAddress+max(s.Misc_VirtualSize,s.SizeOfRawData):
            fo=rva-s.VirtualAddress+s.PointerToRawData
            if fo < s.PointerToRawData+s.SizeOfRawData: return fo
    return None
md=Cs(CS_ARCH_X86,CS_MODE_32)
def dis(va,n):
    fo=va2fo(va)
    code=data[fo:fo+n]
    for ins in md.disasm(code,va):
        print('%08x  %-24s %s' % (ins.address, ins.bytes.hex(), ins.mnemonic+' '+ins.op_str))
if __name__=='__main__':
    va=int(sys.argv[1],16); n=int(sys.argv[2],0) if len(sys.argv)>2 else 200
    dis(va,n)
