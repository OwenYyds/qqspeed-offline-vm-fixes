import struct, sys, bisect
from minidump.minidumpfile import MinidumpFile
from capstone import Cs, CS_ARCH_X86, CS_MODE_64

DMP = sys.argv[1] if len(sys.argv) > 1 else 'work/evidence/dumps/GameApp.exe.7884.dmp'
mf = MinidumpFile.parse(DMP)
segs = mf.memory_segments_64.memory_segments
starts = [s.start_virtual_address for s in segs]
FH = open(DMP, 'rb')

def read_mem(addr, size):
    out = bytearray()
    cur = addr
    end = addr + size
    while cur < end:
        i = bisect.bisect_right(starts, cur) - 1
        if i < 0: break
        s = segs[i]
        if cur >= s.start_virtual_address + s.size:
            # gap: fill zero up to next segment
            nxt = starts[i+1] if i+1 < len(starts) else end
            n = min(nxt, end) - cur
            out += b'\x00' * n; cur += n; continue
        off = cur - s.start_virtual_address
        n = min(s.size - off, end - cur)
        FH.seek(s.start_file_address + off); out += FH.read(n)
        cur += n
    return bytes(out)

def u64(addr):
    b = read_mem(addr, 8)
    return struct.unpack('<Q', b)[0] if len(b) == 8 else None

modules = [(m.baseaddress, m.baseaddress + m.size, m.name) for m in mf.modules.modules]
def mod_of(addr):
    for b, e, n in modules:
        if b <= addr < e: return n, addr - b, e - b
    return None

# parse exports of a module from dump memory
def parse_exports(base):
    try:
        hdr = read_mem(base, 0x400)
        if hdr[:2] != b'MZ': return []
        e_lfanew = struct.unpack_from('<I', hdr, 0x3c)[0]
        pe = read_mem(base + e_lfanew, 0x108)
        if pe[:4] != b'PE\0\0': return []
        nsec = struct.unpack_from('<H', pe, 6)[0]
        opt = pe[24:]
        magic = struct.unpack_from('<H', opt, 0)[0]
        ddoff = 112 if magic == 0x20b else 96
        exp_rva, exp_size = struct.unpack_from('<II', opt, ddoff)
        if exp_rva == 0: return []
        ed = read_mem(base + exp_rva, 40)
        nfunc, nnames, afun, aname, aord = struct.unpack_from('<IIIII', ed, 20)
        names_b = read_mem(base + aname, 4*nnames)
        ords_b = read_mem(base + aord, 2*nnames)
        funcs_b = read_mem(base + afun, 4*nfunc)
        res = []
        for i in range(nnames):
            nrva = struct.unpack_from('<I', names_b, 4*i)[0]
            nm = read_mem(base + nrva, 128).split(b'\0')[0].decode('ascii', 'replace')
            o = struct.unpack_from('<H', ords_b, 2*i)[0]
            if o < nfunc:
                frva = struct.unpack_from('<I', funcs_b, 4*o)[0]
                res.append((frva, nm))
        res.sort()
        return res
    except Exception as e:
        return []

exp_cache = {}
def nearest_export(base, name, rva):
    if base not in exp_cache:
        exp_cache[base] = parse_exports(base)
    exps = exp_cache[base]
    if not exps: return ''
    i = bisect.bisect_right(exps, (rva, '\uffff')) - 1
    if i < 0: return ''
    frva, nm = exps[i]
    return f" {nm}+0x{rva-frva:x}"

def annot(addr):
    m = mod_of(addr)
    if not m: return None
    name, off, sz = m
    short = name.split('\\')[-1]
    base = addr - off
    return f"{short}+0x{off:x}{nearest_export(base, name, off)}"

ex = mf.exception.exception_records[0]
t = [t for t in mf.threads.threads if t.ThreadId == ex.ThreadId][0]
ctx = t.ContextObject
print("=== EXCEPTION ===")
er = ex.ExceptionRecord
print(f"code=0x{er.ExceptionCode_raw:x} flags=0x{er.ExceptionFlags:x} addr=0x{er.ExceptionAddress:x} -> {annot(er.ExceptionAddress)}")
print(f"param0=0x{er.ExceptionInformation[0]:x} -> {annot(er.ExceptionInformation[0])}")
print(f"thread={ex.ThreadId} RIP=0x{ctx.Rip:x} ({annot(ctx.Rip)}) RSP=0x{ctx.Rsp:x} RBP=0x{ctx.Rbp:x}")
print(f"RAX=0x{ctx.Rax:x} RBX=0x{ctx.Rbx:x} RCX=0x{ctx.Rcx:x} RDX=0x{ctx.Rdx:x} RSI=0x{ctx.Rsi:x} RDI=0x{ctx.Rdi:x} R8=0x{ctx.R8:x} R9=0x{ctx.R9:x} R10=0x{ctx.R10:x} R11=0x{ctx.R11:x} R12=0x{ctx.R12:x} R13=0x{ctx.R13:x} R14=0x{ctx.R14:x} R15=0x{ctx.R15:x}")

md = Cs(CS_ARCH_X86, CS_MODE_64)
def dis(addr, n=80):
    print(f"--- disasm @0x{addr:x} ({annot(addr)}) ---")
    code = read_mem(addr, n)
    for ins in md.disasm(code, addr):
        tag = annot(ins.address) or ''
        print(f"0x{ins.address:016x}: {ins.mnemonic:8s} {ins.op_str:40s} ; {tag}")
dis(ctx.Rip, 80)
dis(er.ExceptionAddress, 48)

print("=== PARAM0 memory @0x%x ===" % er.ExceptionInformation[0])
b = read_mem(er.ExceptionInformation[0], 64)
print(b.hex())
print("qwords:", [hex(x) for x in struct.unpack('<8Q', b)])

print("=== STACK (exception thread) ===")
rsp = ctx.Rsp
for i in range(0, 0x300, 8):
    a = rsp + i
    v = u64(a)
    if v is None: break
    tag = annot(v)
    if tag or v != 0:
        print(f"rsp+0x{i:03x} [0x{a:x}] = 0x{v:016x} {tag or ''}")
