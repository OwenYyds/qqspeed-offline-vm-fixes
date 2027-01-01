import sys,pefile,struct
mod=sys.argv[1]; pe=pefile.PE(mod,fast_load=True); base=pe.OPTIONAL_HEADER.ImageBase
text=[s for s in pe.sections if s.Name.startswith(b'.text')][0]
data=text.get_data(); tva=base+text.VirtualAddress
targets=[int(x,16) for x in sys.argv[2:]]
for t in targets:
    print('== xrefs to %x in %s'%(t,mod))
    for i in range(len(data)-7):
        b=data[i:i+7]
        hit=False
        if b[0] in (0x48,0x4c) and b[1] in (0x8d,0x8b,0x89,0x33,0x03,0x39,0x3b,0x8d) and (b[2]&0xc7)==0x05:
            disp=struct.unpack('<i',b[3:7])[0]
            if tva+i+7+disp==t: hit=True
        elif b[0] in (0x8d,0x8b,0x89,0x33,0x03,0x39,0x3b) and (b[1]&0xc7)==0x05:
            disp=struct.unpack('<i',b[2:6])[0]
            if tva+i+6+disp==t: hit=True
        if hit: print('  %x  %s'%(tva+i,b[:7].hex()))
