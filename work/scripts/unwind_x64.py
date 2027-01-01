#!/usr/bin/env python3
import struct, bisect, sys
from minidump.minidumpfile import MinidumpFile

class DumpMem:
    def __init__(self, path):
        self.mf=MinidumpFile.parse(path)
        self.segs=self.mf.memory_segments_64.memory_segments
        self.starts=[s.start_virtual_address for s in self.segs]
        self.fh=open(path,'rb')
        self.mods={m.name.split('\\')[-1]:m for m in self.mf.modules.modules}
    def read(self,addr,size):
        out=bytearray(); cur=addr; end=addr+size
        while cur<end:
            i=bisect.bisect_right(self.starts,cur)-1
            if i<0: return None
            s=self.segs[i]
            if cur>=s.start_virtual_address+s.size:
                nxt=self.starts[i+1] if i+1<len(self.starts) else end
                n=min(nxt,end)-cur; out+=b'\0'*n; cur+=n; continue
            off=cur-s.start_virtual_address; n=min(s.size-off,end-cur)
            self.fh.seek(s.start_file_address+off); out+=self.fh.read(n); cur+=n
        return bytes(out)
    def mod_of(self,a):
        for n,m in self.mods.items():
            if m.baseaddress<=a<m.baseaddress+m.size: return n,m
        return None,None
    def annot(self,a):
        n,m=self.mod_of(a)
        return f"{n}+0x{a-m.baseaddress:x}" if m else f"0x{a:x}"

class PEUnwind:
    def __init__(self, mem, name, mod):
        self.mem=mem; self.name=name; self.base=mod.baseaddress; self.size=mod.size
        hdr=mem.read(self.base,0x1000)
        if not hdr or hdr[:2]!=b'MZ': self.entries=[]
        else:
            pe=struct.unpack_from('<I',hdr,0x3c)[0]
            opt=pe+24
            magic=struct.unpack_from('<H',hdr,opt)[0]
            dd=opt+(112 if magic==0x20b else 96)
            exc_rva,exc_size=struct.unpack_from('<II',hdr,dd+3*8)
            data=mem.read(self.base+exc_rva,exc_size) if exc_rva else b''
            self.entries=[]
            if data:
                for i in range(0,len(data)-11,12):
                    b,e,u=struct.unpack_from('<III',data,i)
                    if b==0 and e==0: break
                    self.entries.append((b,e,u))
        self.starts=[e[0] for e in self.entries]
    def find(self,rva):
        i=bisect.bisect_right(self.starts,rva)-1
        if i>=0:
            b,e,u=self.entries[i]
            if b<=rva<e: return (b,e,u)
        return None
    def unwind_info(self,pc):
        rva=pc-self.base; ent=self.find(rva)
        if not ent: return None
        b,e,u=ent; info=self.mem.read(self.base+u,4)
        if not info: return None
        ver_flags,prolog,codes=struct.unpack('<BBH',info)
        ver=ver_flags&7; flags=ver_flags>>3
        nslots=(codes+1)&~1
        data=self.mem.read(self.base+u+4,nslots*2+ (16 if flags&4 else 0) + (16 if flags&1 else 0))
        return dict(ent=ent,ver=ver,flags=flags,prolog=prolog,codes=codes,raw=data,u=u)

def apply_unwind(mem, u, pc, regs):
    # regs: dict name->val; modifies rsp and nonvol; returns new rip
    # returns (rip, rsp, changed)
    base=self._pe.base if False else None
    return None

def decode_codes(mem, pe, pc, ui):
    ver=ui['ver']; flags=ui['flags']; prolog=ui['prolog']; cnt=ui['codes']; raw=ui['raw']
    nslots=cnt
    slots=0; pos=0; codes=[]
    while slots<nslots and pos+2<=nslots*2:
        off=raw[pos]; b=raw[pos+1]; op=b&0xf; info=b>>4; pos+=2; slots+=1
        if op==0: codes.append(('push',off,info,None))
        elif op==1:
            if info==0:
                v=struct.unpack_from('<H',raw,pos)[0]*8; pos+=2; slots+=1
            else:
                v=struct.unpack_from('<I',raw,pos)[0]; pos+=4; slots+=2
            codes.append(('alloc',off,info,v))
        elif op==2: codes.append(('alloc',off,info,info*8+8))
        elif op==3: codes.append(('setfp',off,info,None))
        elif op==4:
            v=struct.unpack_from('<H',raw,pos)[0]*8; pos+=2; slots+=1
            codes.append(('save',off,info,v))
        elif op==5:
            v=struct.unpack_from('<I',raw,pos)[0]; pos+=4; slots+=2
            codes.append(('save',off,info,v))
        elif op==6: pass
        elif op==7: pass
        elif op==8:
            v=struct.unpack_from('<H',raw,pos)[0]*16; pos+=2; slots+=1
            codes.append(('savexmm',off,info,v))
        elif op==9:
            v=struct.unpack_from('<I',raw,pos)[0]; pos+=4; slots+=2
            codes.append(('savexmm',off,info,v))
        elif op==10: pos+=2; slots+=1
        else: break
    return codes

def walk(mem, pe_map, max_frames=40):
    ex=mem.mf.exception.exception_records[0]
    t=[x for x in mem.mf.threads.threads if x.ThreadId==ex.ThreadId][0]; ctx=t.ContextObject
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
            flags=cur_ui['flags']; codes=decode_codes(mem,pe,cur_pc,cur_ui); raw=cur_ui['raw']; cnt=cur_ui['codes']; u=cur_ui['u']
            # if in prologue (pc < begin + prolog), only apply codes with code offset <= pc-begin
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
                # chained unwind info at ru: read its header
                info=mem.read(pe.base+ru,4)
                if not info: break
                vf,pr,cn=struct.unpack('<BBH',info); byte3=mem.read(pe.base+ru+3,1)[0]
                nsl=(cn+1)&~1
                rd=mem.read(pe.base+ru+4,nsl*2+16)
                cur_ui=dict(ent=(rb,re,ru),ver=vf&7,flags=vf>>3,prolog=pr,codes=cn,raw=rd,u=ru)
                # chain continues with same rsp? For chained unwind, parent unwind applies to same frame after child codes; RA read after parent processed
                cur_pc=pe.base+rb
                continue
            ra=mem.read(ra_addr,8)
            if not ra: ra_val=0
            else: ra_val=struct.unpack('<Q',ra)[0]
            regs['rsp']=ra_addr+8
            regs['rip']=ra_val
            break
        if regs['rip']==0: break
    return frames

if __name__=='__main__':
    mem=DumpMem(sys.argv[1])
    pes={}
    for n,m in mem.mods.items():
        try: pes[n]=PEUnwind(mem,n,m)
        except Exception as e: pass
    frames=walk(mem,pes)
    for i,(rip,rsp,regs,name) in enumerate(frames):
        print(f"#{i:02d} {rip:#x} {mem.annot(rip)} rsp={rsp:#x} rbp={regs['rbp']:#x} rbx={regs['rbx']:#x} rsi={regs['rsi']:#x} rdi={regs['rdi']:#x}")
