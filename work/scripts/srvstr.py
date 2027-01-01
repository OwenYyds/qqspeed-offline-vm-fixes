import sys,pefile
pe=pefile.PE('evidence/offline_server.exe',fast_load=True)
d=open('evidence/offline_server.exe','rb').read()
def va2off(va):
    rva=va-0x400000
    for s in pe.sections:
        if s.VirtualAddress<=rva<s.VirtualAddress+max(s.Misc_VirtualSize,s.SizeOfRawData):
            return s.PointerToRawData+(rva-s.VirtualAddress)
for a in sys.argv[1:]:
    va=int(a,16); o=va2off(va)
    if o is None: print(hex(va),'unmapped'); continue
    e=d.index(b'\0',o)
    print(hex(va),repr(d[o:e][:120]))
