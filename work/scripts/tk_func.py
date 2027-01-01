#!/usr/bin/env python3
"""Given Top-Kart.dll VA: show pdata function bounds, callers (E8 rel32) and start disasm."""
import sys, struct, pefile, capstone
fn='evidence/vm_bins/Top-Kart.dll'
pe=pefile.PE(fn, fast_load=True); d=open(fn,'rb').read()
pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_EXCEPTION']])
BASE=pe.OPTIONAL_HEADER.ImageBase
ex=[(e.struct.BeginAddress+BASE,e.struct.EndAddress+BASE) for e in pe.DIRECTORY_ENTRY_EXCEPTION]
def va2off(va):
    rva=va-BASE
    for s in pe.sections:
        if s.VirtualAddress<=rva<s.VirtualAddress+max(s.Misc_VirtualSize,s.SizeOfRawData):
            return s.PointerToRawData+(rva-s.VirtualAddress)
def bounds(va):
    for a,b in ex:
        if a<=va<b: return a,b
def callers(target):
    res=[]
    for s in pe.sections:
        if not (s.Characteristics & 0x20000000): continue
        data=s.get_data(); va=BASE+s.VirtualAddress
        for i in range(len(data)-5):
            if data[i]==0xE8:
                rel=struct.unpack_from('<i',data,i+1)[0]
                if va+i+5+rel==target: res.append(va+i)
    return res
if __name__=='__main__':
    va=int(sys.argv[1],16)
    b=bounds(va); print('bounds', [hex(x) for x in b] if b else None)
    if len(sys.argv)>2 and sys.argv[2]=='callers':
        print('callers of',hex(va),[hex(x) for x in callers(va)])
        # show containing function of each caller
        for c in callers(va):
            print('  caller',hex(c),'in func',[hex(x) for x in bounds(c)])
    if len(sys.argv)>2 and sys.argv[2]=='dis':
        a=b[0] if b else va
        n=int(sys.argv[3],16) if len(sys.argv)>3 else 0x100
        md=capstone.Cs(capstone.CS_ARCH_X86,capstone.CS_MODE_64)
        o=va2off(a)
        for i in md.disasm(d[o:o+n],a): print('%x: %-8s %s'%(i.address,i.mnemonic,i.op_str))
