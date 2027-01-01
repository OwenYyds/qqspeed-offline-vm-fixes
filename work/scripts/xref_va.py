import sys,pefile,struct
pe=pefile.PE('evidence/vm_bins/Top-Kart.dll',fast_load=True)
base=pe.OPTIONAL_HEADER.ImageBase
text=[s for s in pe.sections if s.Name.startswith(b'.text')][0]
data=text.get_data()
tva=base+text.VirtualAddress
targets=[int(x,16) for x in sys.argv[1:]]
for t in targets:
    print('== xrefs to %x'%t)
    for i in range(len(data)-7):
        # RIP-rel: modrm with mod=00 rm=101 (e.g. 0d,15,1d,25,2d,35,3d,05)
        b=data[i:i+7]
        if b[0] in (0x48,0x4c) and b[1] in (0x8d,0x8b,0x89,0x33,0x03,0x39,0x3b) and (b[2]&0xc7)==0x05:
            disp=struct.unpack('<i',b[3:7])[0]
            if tva+i+7+disp==t:
                print('  %x  bytes %s'%(tva+i, b.hex()))
        elif b[0] in (0x8d,0x8b,0x89,0x33,0x03,0x39,0x3b) and (b[1]&0xc7)==0x05:
            disp=struct.unpack('<i',b[2:6])[0]
            if tva+i+6+disp==t:
                print('  %x  bytes %s'%(tva+i, data[i:i+6].hex()))
