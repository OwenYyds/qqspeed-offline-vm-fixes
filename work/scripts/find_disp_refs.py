import pefile,capstone,struct,sys,bisect,time
path='work/evidence/vm_bins/Top-Kart.dll'; want={0x5f0,0x5f4,0x5d4}
pe=pefile.PE(path); base=pe.OPTIONAL_HEADER.ImageBase; text=[s for s in pe.sections if s.Name.rstrip(b'\0')==b'.text'][0]; code=text.get_data(); va=base+text.VirtualAddress
pd=[s for s in pe.sections if s.Name.rstrip(b'\0')==b'.pdata'][0].get_data(); funcs=[]
for i in range(0,len(pd)-11,12):
 a,e,u=struct.unpack_from('<III',pd,i); funcs.append((base+a,base+e))
starts=[x[0] for x in funcs]
md=capstone.Cs(capstone.CS_ARCH_X86,capstone.CS_MODE_64);md.skipdata=True;md.detail=True
out=[];t=time.time()
for ins in md.disasm(code,va):
 if ins.id==0: continue
 for op in ins.operands:
  if op.type==capstone.x86.X86_OP_MEM and op.mem.disp in want and op.access & capstone.CS_AC_WRITE:
   fi=bisect.bisect_right(starts,ins.address)-1; f=funcs[fi] if fi>=0 else (0,0)
   out.append(f'{ins.address:#x} {ins.mnemonic} {ins.op_str} func={f[0]:#x} disp={op.mem.disp:#x}')
open('work/evidence/disp_5f0_5f4_5d4_writes.txt','w').write('\n'.join(out)+'\n')
print('writes',len(out),'time',time.time()-t)
for x in out: print(x)
