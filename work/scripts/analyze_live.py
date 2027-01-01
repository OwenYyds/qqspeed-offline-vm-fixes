import struct, sys, bisect
from minidump.minidumpfile import MinidumpFile
DMP=sys.argv[1]
mf=MinidumpFile.parse(DMP)
segs=mf.memory_segments_64.memory_segments
starts=[s.start_virtual_address for s in segs]
FH=open(DMP,'rb')
def read_mem(addr,size):
    out=bytearray(); cur=addr; end=addr+size
    while cur<end:
        i=bisect.bisect_right(starts,cur)-1
        if i<0: break
        s=segs[i]
        if cur>=s.start_virtual_address+s.size:
            nxt=starts[i+1] if i+1<len(starts) else end
            n=min(nxt,end)-cur; out+=b'\0'*n; cur+=n; continue
        off=cur-s.start_virtual_address; n=min(s.size-off,end-cur)
        FH.seek(s.start_file_address+off); out+=FH.read(n); cur+=n
    return bytes(out)
mods=[(m.baseaddress,m.baseaddress+m.size,m.name.split('\\')[-1]) for m in mf.modules.modules]
def annot(a):
    for b,e,n in mods:
        if b<=a<e: return f'{n}+0x{a-b:x}'
    return ''
def u64(a):
    b=read_mem(a,8); return struct.unpack('<Q',b)[0] if len(b)==8 else None
for t in mf.threads.threads:
    ctx=t.ContextObject
    print(f'=== thread {t.ThreadId} rip=0x{ctx.Rip:x} {annot(ctx.Rip)} rsp=0x{ctx.Rsp:x} rbp=0x{ctx.Rbp:x} teb=0x{t.Teb:x}')
    if t.ThreadId==7604:
        rsp=ctx.Rsp
        for i in range(0,0x1800,8):
            v=u64(rsp+i)
            if v is None: break
            tag=annot(v)
            if tag or (v and i<0x100): print(f'  rsp+0x{i:04x} [0x{rsp+i:x}] = 0x{v:016x} {tag}')
print('=== search strings ===')
needles=[b'v\x00e\x00r\x00s\x00i\x00o\x00n\x00.\x00d\x00l\x00l\x00', b'N\x00t\x00R\x00a\x00i\x00s\x00e\x00H\x00a\x00r\x00d\x00E\x00r\x00r\x00o\x00r', b'R\x00a\x00i\x00s\x00e\x00H\x00a\x00r\x00d\x00E\x00r\x00r\x00o\x00r', b'NtRaiseHardError', b'RaiseHardError', b'T\x00e\x00n\x00P\x00r\x00o\x00t\x00e\x00c\x00t', b'l\x00i\x00b\x00t\x00c\x00m\x00a\x00l\x00l\x00o\x00c']
for n in needles:
    print('--- needle',n[:40])
    cnt=0
    for s in segs:
        try:
            FH.seek(s.start_file_address); data=FH.read(s.size)
        except Exception: continue
        pos=0
        while True:
            i=data.find(n,pos)
            if i<0: break
            addr=s.start_virtual_address+i
            print(f'  @0x{addr:x} {annot(addr)} seg=0x{s.start_virtual_address:x}')
            if n[0]==ord('v') or b'version' in n or n.startswith(b'v'):
                lo=max(0,i-32); print('    ctx:',data[lo:i+len(n)+64])
            cnt+=1; pos=i+1
            if cnt>40: break
        if cnt>40: break
