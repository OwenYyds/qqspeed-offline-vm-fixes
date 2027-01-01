import sys,pefile,capstone
pe=pefile.PE('evidence/vm_bins/Top-Kart.dll',fast_load=True)
base=pe.OPTIONAL_HEADER.ImageBase
d=open('evidence/vm_bins/Top-Kart.dll','rb').read()
targets=[int(x,16) for x in sys.argv[1:]]
sec=[s for s in pe.sections if s.Name.startswith(b'.text')][0]
o=sec.PointerToRawData; n=sec.Misc_VirtualSize
code=d[o:o+n]; start=base+sec.VirtualAddress
md=capstone.Cs(capstone.CS_ARCH_X86,capstone.CS_MODE_64); md.detail=True; md.skipdata=True
hits={t:[] for t in targets}
for ins in md.disasm(code,start):
    if ins.id==0: continue
    if not ins.operands: continue
    for op in ins.operands:
        if op.type==capstone.x86.X86_OP_MEM and op.mem.base==capstone.x86.X86_REG_RIP:
            tgt=ins.address+ins.size+op.mem.disp
            if tgt in hits: hits[tgt].append((ins.address,ins.mnemonic,ins.op_str))
for t in targets:
    print('== target %x : %d hits'%(t,len(hits[t])))
    for a,m,o2 in hits[t][:20]: print('  %x: %s %s'%(a,m,o2))
