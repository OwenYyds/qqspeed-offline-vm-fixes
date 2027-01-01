import pefile,capstone,struct,bisect,sys,time,json
from collections import defaultdict
path='work/evidence/vm_bins/Top-Kart.dll'
pe=pefile.PE(path)
base=pe.OPTIONAL_HEADER.ImageBase
text=next(s for s in pe.sections if s.Name.rstrip(b'\0')==b'.text')
raw=pe.get_data(text.VirtualAddress,text.Misc_VirtualSize)
data=pe.get_data()
# pdata
pd=[s for s in pe.sections if s.Name.rstrip(b'\0')==b'.pdata'][0]
praw=pe.get_data(pd.VirtualAddress,pd.Misc_VirtualSize)
funcs=[]
for off in range(0,len(praw)-11,12):
    st,en,uw=struct.unpack_from('<III',praw,off)
    if st and en>st and st<text.Misc_VirtualSize+0x1000: funcs.append((base+st,base+en))
funcs.sort(); starts=[x[0] for x in funcs]
def containing(va):
    i=bisect.bisect_right(starts,va)-1
    if i>=0 and funcs[i][0]<=va<funcs[i][1]: return funcs[i]
    return None
want={int(x,0) for x in sys.argv[1:]} or {0x2c8,0x178,0xa38,0x170,0x174,0x700,0xde2,0xb68,0xd90,0xae0,0xa98,0xa30,0xb50,0x30,0x48,0x3a,0x52,0xc4d,0x530,0x18,0x1d8,0x289,0x1290}
cs=capstone.Cs(capstone.CS_ARCH_X86,capstone.CS_MODE_64); cs.detail=True; cs.skipdata=True
hits=defaultdict(list); t=time.time(); count=0
for ins in cs.disasm(raw,base+text.VirtualAddress):
    count+=1
    if ins.id==0: continue
    for op in ins.operands:
        if op.type==capstone.x86.X86_OP_MEM and op.mem.disp in want:
            bn=ins.reg_name(op.mem.base) if op.mem.base else ''
            if bn in ('rsp','rbp','rip'): continue
            f=containing(ins.address)
            if not f: continue
            hits[(op.mem.disp,f[0])].append((ins.address,bn,ins.mnemonic,ins.op_str))
            break
print('insns',count,'sec',time.time()-t,'funcs',len(funcs),'hitgroups',len(hits))
for (disp,fs),lst in sorted(hits.items(),key=lambda kv:(kv[0][0],kv[0][1])):
    fe=next((e for s,e in funcs if s==fs),None)
    print(f'\nDISP {disp:#x} FUNC {fs:#x}-{fe:#x} ({fe-fs:#x}) hits={len(lst)}')
    for a,bn,m,o in lst[:30]: print(f'  {a:#x}: {m} {o}')
