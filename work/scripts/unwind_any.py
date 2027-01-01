#!/usr/bin/env python3
import sys, struct
sys.path.insert(0,'work/scripts')
from unwind_x64 import DumpMem, PEUnwind, decode_codes

def unwind_thread(mem, pe_map, tid, max_frames=30):
    t=[x for x in mem.mf.threads.threads if x.ThreadId==tid][0]; ctx=t.ContextObject
    regs={'rip':ctx.Rip,'rsp':ctx.Rsp,'rbp':ctx.Rbp,'rbx':ctx.Rbx,'rsi':ctx.Rsi,'rdi':ctx.Rdi,'r12':ctx.R12,'r13':ctx.R13,'r14':ctx.R14,'r15':ctx.R15,'rax':ctx.Rax,'rcx':ctx.Rcx,'rdx':ctx.Rdx,'r8':ctx.R8,'r9':ctx.R9,'r10':ctx.R10,'r11':ctx.R11}
    regidx=['rax','rcx','rdx','rbx','rsp','rbp','rsi','rdi','r8','r9','r10','r11','r12','r13','r14','r15']
    frames=[]
    for depth in range(max_frames):
        rip=regs['rip']; rsp=regs['rsp']
        name,mod=mem.mod_of(rip)
        frames.append((rip,rsp,regs.copy(),name))
        if not mod: break
        pe=pe_map.get(name)
        if not pe: break
        ui=pe.unwind_info(rip)
        if not ui:
            ra=mem.read(rsp,8)
            if not ra: break
            ra=struct.unpack('<Q',ra)[0]
            if ra==0: break
            regs['rip']=ra; regs['rsp']=rsp+8
            continue
        cur_ui=ui; cur_pc=rip; loops=0
        while cur_ui and loops<4:
            loops+=1
            flags=cur_ui['flags']; codes=decode_codes(mem,pe,cur_pc,cur_ui); raw=cur_ui['raw']; cnt=cur_ui['codes']
            ent=cur_ui['ent']; pc_off=cur_pc-ent[0]
            in_prolog=pc_off < cur_ui['prolog']
            total_alloc=0; pushed=[]
            for c in codes:
                if in_prolog and c[1] > pc_off: continue
                if c[0]=='alloc': total_alloc+=c[3]
                elif c[0]=='push': pushed.append(c[2])
            rsp_after_alloc=rsp
            for c in codes:
                if in_prolog and c[1] > pc_off: continue
                if c[0]=='save':
                    val=mem.read(rsp_after_alloc+c[3],8)
                    if val: regs[regidx[c[2]]]=struct.unpack('<Q',val)[0]
            ra_addr=rsp_after_alloc+total_alloc+8*len(pushed)
            if flags & 4:
                nslots=(cnt+1)&~1
                rb,re,ru=struct.unpack_from('<III',raw,nslots*2)
                info=mem.read(pe.base+ru,4)
                if not info: break
                vf,pr,cn=struct.unpack('<BBH',info)
                nsl=(cn+1)&~1
                rd=mem.read(pe.base+ru+4,nsl*2+16)
                cur_ui=dict(ent=(rb,re,ru),ver=vf&7,flags=vf>>3,prolog=pr,codes=cn,raw=rd,u=ru)
                cur_pc=pe.base+rb
                continue
            ra=mem.read(ra_addr,8)
            ra_val=struct.unpack('<Q',ra)[0] if ra else 0
            regs['rsp']=ra_addr+8; regs['rip']=ra_val
            break
        if regs['rip']==0: break
    return frames

if __name__=='__main__':
    path=sys.argv[1]; tids=[int(x) for x in sys.argv[2:]]
    mem=DumpMem(path)
    pes={}
    for n,m in mem.mods.items():
        try: pes[n]=PEUnwind(mem,n,m)
        except Exception: pass
    if not tids:
        tids=sorted(mem.mf.threads.threads, key=lambda t:-t.ThreadId)
    for tid in tids:
        print(f'=== tid {tid} ===')
        try:
            for i,(rip,rsp,regs,name) in enumerate(unwind_thread(mem,pes,tid)):
                print(f"#{i:02d} {rip:#x} {mem.annot(rip)} rsp={rsp:#x} rbp={regs['rbp']:#x} rbx={regs['rbx']:#x} rsi={regs['rsi']:#x} rdi={regs['rdi']:#x}")
        except Exception as e:
            print('ERR',e)
