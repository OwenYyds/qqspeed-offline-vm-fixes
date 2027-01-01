#!/usr/bin/env python3
# Minimal x64 minidump parser: exception, modules, threads, crashing stack scan
import struct, sys, bisect
def parse(path):
    data=open(path,"rb").read()
    sig,ver,nstreams,dirrva=struct.unpack_from("<IIII",data,0)
    assert sig==0x504d444d, "not MDMP"
    dirs={}
    for i in range(nstreams):
        t,sz,rva=struct.unpack_from("<III",data,dirrva+i*12)
        if t: dirs[t]=(sz,rva)
    return data, dirs
def rstr(data,rva):
    n=struct.unpack_from("<I",data,rva)[0]
    return data[rva+4:rva+4+n].decode("utf-16-le","replace")
def modules(data,dirs):
    sz,rva=dirs[4]
    n=struct.unpack_from("<I",data,rva)[0]
    out=[]
    for i in range(n):
        o=rva+4+i*108
        base,size,chk,ts,nrva=struct.unpack_from("<QIIII",data,o)
        out.append((base,size,rstr(data,nrva)))
    return sorted(out)
def threads(data,dirs):
    sz,rva=dirs[3]
    n=struct.unpack_from("<I",data,rva)[0]
    out=[]
    for i in range(n):
        o=rva+4+i*48
        tid,susp,pc,pri,teb,st,ssz,srva,csz,crva=struct.unpack_from("<IIIIQQIIII",data,o)
        out.append(dict(tid=tid,teb=teb,stack_start=st,stack_size=ssz,stack_rva=srva,ctx_rva=crva))
    return out
def ctx(data,crva):
    names=["Rax","Rcx","Rdx","Rbx","Rsp","Rbp","Rsi","Rdi","R8","R9","R10","R11","R12","R13","R14","R15","Rip"]
    return dict(zip(names,struct.unpack_from("<17Q",data,crva+0x78)))
def mod_of(mods,addr):
    for base,size,name in mods:
        if base<=addr<base+size:
            return name,addr-base
    return None,None
def main():
    path=sys.argv[1]
    data,dirs=parse(path)
    mods=modules(data,dirs)
    ths=threads(data,dirs)
    sz,rva=dirs[6]
    tid,align=struct.unpack_from("<II",data,rva)
    code,eflags,erec,eaddr,nparams,unused=struct.unpack_from("<IIQQII",data,rva+8)
    csz,crva=struct.unpack_from("<II",data,rva+160)
    regs=ctx(data,crva)
    n,d=mod_of(mods,eaddr)
    print("EXC tid=%d code=%#010x flags=%#x addr=%#x %s+%#x nparams=%d"%(tid,code,eflags,eaddr,n or "?",d or 0,nparams))
    for k in ["Rip","Rsp","Rbp","Rax","Rbx","Rcx","Rdx","Rsi","Rdi","R8","R9","R12","R13","R15"]:
        m,o=mod_of(mods,regs[k]); print("  %-3s %#018x %s"%(k,regs[k],("%s+%#x"%(m,o)) if m else ""))
    t=[x for x in ths if x["tid"]==tid][0]
    rsp=regs["Rsp"]; ss=t["stack_start"]; ssz=t["stack_size"]; srva=t["stack_rva"]
    print("stack thread %d: %#x-%#x size=%#x rva=%#x (rsp in=%s)"%(tid,ss,ss+ssz,ssz,srva,ss<=rsp<ss+ssz))
    stk=data[srva:srva+ssz]
    # scan qwords that point into modules, print those >= rsp
    hits=[]
    for off in range(0,ssz-8,8):
        v=struct.unpack_from("<Q",stk,off)[0]
        m,o=mod_of(mods,v)
        if m and (v>=rsp or abs(v-rsp)<0x4000):
            hits.append((off,v,m,o))
    print("--- stack module pointers (off, addr, sym) ---")
    for off,v,m,o in hits[:80]:
        print("  rsp%+#x [%#x] %s+%#x" % ((ss+off)-rsp, v, m, o))
if __name__=="__main__":
    main()
