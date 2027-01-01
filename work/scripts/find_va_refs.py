import pefile,capstone,sys,time
pe=pefile.PE('work/evidence/vm_bins/Top-Kart.dll'); base=pe.OPTIONAL_HEADER.ImageBase
text=next(s for s in pe.sections if s.Name.rstrip(b'\0')==b'.text')
raw=pe.get_data(text.VirtualAddress,text.Misc_VirtualSize)
want={int(x,0) for x in sys.argv[1:]}
cs=capstone.Cs(capstone.CS_ARCH_X86,capstone.CS_MODE_64); cs.detail=True; cs.skipdata=True
t=time.time(); hits=[]
for ins in cs.disasm(raw,base+text.VirtualAddress):
 if ins.id==0: continue
 for op in ins.operands:
  if op.type==capstone.x86.X86_OP_MEM and op.mem.base==capstone.x86.X86_REG_RIP:
   tgt=ins.address+ins.size+op.mem.disp
   if tgt in want: hits.append((ins.address,ins.mnemonic,ins.op_str,tgt))
print('done',time.time()-t,'hits',len(hits))
for h in hits: print(hex(h[0]),h[1],h[2],'->',hex(h[3]))
