import sys,pefile,struct
pe=pefile.PE('evidence/vm_bins/Top-Kart.dll')
base=pe.OPTIONAL_HEADER.ImageBase
d=open('evidence/vm_bins/Top-Kart.dll','rb').read()
ex=pe.OPTIONAL_HEADER.DATA_DIRECTORY[3]
sec=[s for s in pe.sections if s.VirtualAddress<=ex.VirtualAddress<s.VirtualAddress+s.Misc_VirtualSize][0]
off=sec.PointerToRawData+(ex.VirtualAddress-sec.VirtualAddress)
va=int(sys.argv[1],16); rva=va-base
funcs=[]
for i in range(ex.Size//12):
    b,e,u=struct.unpack_from('<III',d,off+i*12)
    if b<=rva<e: funcs.append((b,e))
for b,e in funcs:
    print('func %x - %x (VA %x - %x) size %x'%(b,e,base+b,base+e,e-b))
    # find e8 callers of begin
    tgt=base+b
    hits=[]
    for j in range(len(d)-5):
        pass
