#!/usr/bin/env python3
"""Lua 5.4 bytecode disassembler (varint dumpSize: last byte has 0x80 set)."""
import struct, sys

OPS = """MOVE LOADI LOADF LOADK LOADKX LOADFALSE LFALSESKIP LOADTRUE LOADNIL GETUPVAL SETUPVAL
GETTABUP GETTABLE GETI GETFIELD SETTABUP SETTABLE SETI SETFIELD NEWTABLE SELF ADDI ADDK SUBK
MULK MODK POWK DIVK IDIVK BANDK BORK BXORK SHRI SHLI ADD SUB MUL MOD POW DIV IDIV BAND BOR
BXOR SHL SHR MMBIN MMBINI MMBINK UNM BNOT NOT LEN CONCAT CLOSE TBC JMP EQ LT LE EQK EQI LTI
LEI GTI GEI TEST TESTSET CALL TAILCALL RETURN RETURN0 RETURN1 FORLOOP FORPREP TFORPREP
TFORCALL TFORLOOP SETLIST CLOSURE VARARG VARARGPREP EXTRAARG""".split()
assert len(OPS) == 83, len(OPS)

# opcodes with which following opcode executes right after (for conditional-skip annotations)
def is_test_op(op):
    return 56 <= op <= 67  # JMP..TESTSET


class R:
    def __init__(self, d):
        self.d = d
        self.p = 0

    def u8(self):
        v = self.d[self.p]
        self.p += 1
        return v

    def i64(self):
        v = struct.unpack_from('<q', self.d, self.p)[0]
        self.p += 8
        return v

    def f64(self):
        v = struct.unpack_from('<d', self.d, self.p)[0]
        self.p += 8
        return v

    def raw(self, n):
        v = self.d[self.p:self.p + n]
        if len(v) != n:
            raise EOFError('raw %d at %x' % (n, self.p))
        self.p += n
        return v

    def size(self):
        # lua 5.4 dumpSize: big-endian 7-bit chunks, last byte has high bit set
        x = 0
        while True:
            b = self.u8()
            x = (x << 7) | (b & 0x7f)
            if b & 0x80:
                return x

    def string(self):
        n = self.size()
        if n == 0:
            return None
        # lua 5.4: size includes the '\0' but the byte itself is not dumped
        b = self.raw(n - 1)
        return b.decode('utf-8', 'replace')


def load(d):
    r = R(d)
    sig = r.raw(4)
    assert sig == b'\x1bLua', sig
    ver = r.u8()
    assert ver == 0x54, hex(ver)
    fmt = r.u8()
    assert fmt == 0
    assert r.raw(6) == b'\x19\x93\r\n\x1a\n'
    isz, ksz, nsz = r.u8(), r.u8(), r.u8()
    assert (isz, ksz, nsz) == (4, 8, 8), (isz, ksz, nsz)
    assert r.i64() == 0x5678
    assert abs(r.f64() - 370.5) < 1e-6
    nup = r.u8()

    def func(parent_source=None):
        src = r.string()
        if src is None:
            src = parent_source
        linedef = r.size()
        lastline = r.size()
        numparams = r.u8()
        is_vararg = r.u8()
        maxstack = r.u8()
        ncode = r.size()
        code = list(struct.unpack_from('<%dI' % ncode, d, r.p))
        r.p += 4 * ncode
        nk = r.size()
        ks = []
        for _ in range(nk):
            t = r.u8()
            if t in (0x00, 0x01, 0x11):
                ks.append((t, None if t == 0 else (t == 0x11)))
            elif t == 0x03:
                ks.append((t, r.i64()))
            elif t == 0x13:
                ks.append((t, r.f64()))
            elif t in (0x04, 0x14):
                ks.append((t, r.string()))
            else:
                raise ValueError('bad const tag %x at %x' % (t, r.p))
        nups = r.size()
        ups = [(r.u8(), r.u8(), r.u8()) for _ in range(nups)]
        np = r.size()
        ps = [func(src) for _ in range(np)]
        # debug
        nline = r.size()
        lineinfo = r.raw(nline)
        nabs = r.size()
        absline = [(r.size(), r.size()) for _ in range(nabs)]
        nloc = r.size()
        locs = [(r.string(), r.size(), r.size()) for _ in range(nloc)]
        nupn = r.size()
        upnames = [r.string() for _ in range(nupn)]
        return dict(source=src, linedef=linedef, lastline=lastline, numparams=numparams,
                    is_vararg=is_vararg, maxstack=maxstack, code=code, ks=ks, ups=ups,
                    ps=ps, lineinfo=lineinfo, absline=absline, locs=locs, upnames=upnames)

    fs = [func() for _ in range(nup)]
    assert r.p == len(d), (r.p, len(d))
    return fs


def kstr(proto, idx):
    if idx >= len(proto['ks']):
        return '?'
    t, v = proto['ks'][idx]
    if t in (0x04, 0x14):
        return repr(v)
    if t == 0x13:
        return repr(v)
    if t == 0:
        return 'nil'
    if t == 0x03:
        return str(v)
    return repr(v)


def disasm(proto, out, addr='main', depth=0):
    ind = '  ' * depth
    out.write('%s; ==== %s  lines %d-%d params=%d vararg=%d maxstack=%d ncode=%d nk=%d nup=%d nproto=%d\n' % (
        ind, addr, proto['linedef'], proto['lastline'], proto['numparams'], proto['is_vararg'],
        proto['maxstack'], len(proto['code']), len(proto['ks']), len(proto['ups']), len(proto['ps'])))
    if proto['locs']:
        out.write('%s; locals: %s\n' % (ind, ', '.join('%s[%d-%d]' % (n, a, b) for n, a, b in proto['locs'])))
    if proto['upnames']:
        out.write('%s; upnames: %s\n' % (ind, ', '.join(str(n) for n in proto['upnames'])))
    for pc, ins in enumerate(proto['code']):
        op = ins & 0x7F
        A = (ins >> 7) & 0xFF
        k = (ins >> 15) & 1
        B = (ins >> 16) & 0xFF
        C = (ins >> 24) & 0xFF
        Bx = (ins >> 15) & 0x1FFFF
        sBx = Bx - 65535
        Ax = ins >> 7
        sJ = (ins >> 7) & 0xffffff
        if sJ & 0x800000:
            sJ -= 0x1000000
        name = OPS[op] if op < len(OPS) else 'OP%d' % op
        s = ''
        if name == 'LOADK':
            s = 'R%d = K%d %s' % (A, Bx, kstr(proto, Bx))
        elif name == 'GETTABUP':
            s = 'R%d = Up%d[%s]' % (A, B, kstr(proto, C))
        elif name == 'GETFIELD':
            s = 'R%d = R%d.%s' % (A, B, kstr(proto, C))
        elif name == 'GETTABLE':
            s = 'R%d = R%d[R%d]' % (A, B, C)
        elif name == 'GETI':
            s = 'R%d = R%d[%d]' % (A, B, C)
        elif name == 'SETTABUP':
            s = 'Up%d[%s] = R%d' % (A, kstr(proto, B), C)
        elif name == 'SETFIELD':
            s = 'R%d.%s = R%d' % (A, kstr(proto, B), C)
        elif name == 'SETTABLE':
            s = 'R%d[R%d] = R%d' % (A, B, C)
        elif name == 'SETI':
            s = 'R%d[%d] = R%d' % (A, B, C)
        elif name == 'SELF':
            s = 'R%d = R%d[%s]; call R%d' % (A + 1, B, kstr(proto, C), A)
        elif name == 'MOVE':
            s = 'R%d = R%d' % (A, B)
        elif name == 'LOADI':
            s = 'R%d = %d' % (A, B + 1) if not k else 'R%d = %d' % (A, B + 1)
        elif name == 'LOADF':
            s = 'R%d = %d' % (A, B + 1)
        elif name in ('LOADFALSE', 'LFALSESKIP', 'LOADTRUE'):
            s = 'R%d = %s' % (A, name == 'LOADTRUE')
        elif name == 'LOADNIL':
            s = 'R%d..R%d = nil' % (A, A + B)
        elif name in ('GETUPVAL', 'SETUPVAL'):
            s = 'R%d %s Up%d' % (A, '=' if name == 'GETUPVAL' else '->', B)
        elif name in ('ADDK', 'SUBK', 'MULK', 'MODK', 'POWK', 'DIVK', 'IDIVK', 'BANDK', 'BORK', 'BXORK', 'SHRI', 'SHLI'):
            s = 'R%d = R%d %s K%d %s' % (A, B, name[:-1], C, kstr(proto, C))
        elif name in ('ADDI',):
            s = 'R%d = R%d + %d' % (A, B, C - 127)
        elif name in ('ADD', 'SUB', 'MUL', 'MOD', 'POW', 'DIV', 'IDIV', 'BAND', 'BOR', 'BXOR', 'SHL', 'SHR'):
            s = 'R%d = R%d %s R%d' % (A, B, name, C)
        elif name in ('UNM', 'BNOT', 'NOT', 'LEN'):
            s = 'R%d = %s R%d' % (A, name, B)
        elif name == 'CONCAT':
            s = 'R%d = concat R%d..R%d' % (A, B, C)
        elif name == 'JMP':
            s = '-> %d (line %s)' % (pc + 1 + sJ, pc + 1 + sJ)
        elif name in ('EQ', 'LT', 'LE'):
            s = 'if (%s R%d R%d) ~= %d -> skip next' % (name, A, B, k)
        elif name == 'EQK':
            s = 'if (R%d == K%d %s) ~= %d -> skip next' % (A, B, kstr(proto, B), k)
        elif name in ('EQI', 'LTI', 'LEI', 'GTI', 'GEI'):
            s = 'if (R%d %s %d) ~= %d -> skip next' % (A, {'EQI': '==', 'LTI': '<', 'LEI': '<=', 'GTI': '>', 'GEI': '>='}[name], B, k)
        elif name == 'TEST':
            s = 'if (R%d %s) ~= %d -> skip next' % (A, 'truthy' if k else 'falsy', k)
        elif name == 'TESTSET':
            s = 'if (R%d %s) ~= %d -> skip next else R%d = R%d' % (B, 'truthy' if k else 'falsy', k, A, B)
        elif name == 'CALL':
            if B == 0:
                args = 'R%d..top' % (A + 1)
            else:
                args = ','.join('R%d' % (A + i) for i in range(1, B))
            if C == 0:
                rets = 'R%d..top' % A
            elif C == 1:
                rets = '(no ret)'
            else:
                rets = ','.join('R%d' % (A + i) for i in range(C - 1))
            s = '%s = R%d(%s)' % (rets, A, args)
        elif name == 'TAILCALL':
            s = 'tailcall R%d(%s)' % (A, 'R%d..' % (A + 1))
        elif name in ('RETURN',):
            rets = ','.join('R%d' % (A + i) for i in range(B - 1)) if B > 1 else ('R%d..top' % A if B == 0 else '(none)')
            s = 'return %s' % rets
        elif name == 'RETURN0':
            s = 'return'
        elif name == 'RETURN1':
            s = 'return R%d' % A
        elif name in ('FORLOOP', 'FORPREP'):
            s = 'R%d %s -> %d' % (A, name, pc + 1 + sBx)
        elif name == 'TFORPREP':
            s = 'R%d -> %d' % (A, pc + 1 + sBx)
        elif name == 'TFORCALL':
            s = 'R%d.. = R%d()' % (A, A)
        elif name == 'TFORLOOP':
            s = 'if R%d < R%d then R%d=R%d; goto %d' % (A + 2, A, A + 1 + 2, A + 2, pc + 1 + sBx)
        elif name == 'SETLIST':
            s = 'R%d[...] = R%d.. (C=%d, k=%d)' % (A, A + 1, C, k)
        elif name == 'CLOSURE':
            s = 'R%d = proto#%d' % (A, Bx)
        elif name == 'NEWTABLE':
            s = 'R%d = {} (B=%d C=%d k=%d)' % (A, B, C, k)
        elif name in ('VARARG', 'VARARGPREP'):
            s = 'A=%d B=%d C=%d' % (A, B, C)
        elif name in ('CLOSE', 'TBC'):
            s = 'R%d' % A
        elif name in ('MMBIN', 'MMBINI', 'MMBINK'):
            s = 'A=%d B=%d C=%d k=%d' % (A, B, C, k)
        elif name == 'EXTRAARG':
            s = 'Ax=%d' % Ax
        else:
            s = 'A=%d B=%d C=%d k=%d Bx=%d' % (A, B, C, k, Bx)
        out.write('%s  %4d [%04x] %-11s %s\n' % (ind, pc + 1, pc, name, s))
    for i, p in enumerate(proto['ps']):
        disasm(p, out, '%s.%d' % (addr, i), depth + 1)


def collect_consts(proto, acc=None, path='main'):
    if acc is None:
        acc = []
    ks = []
    for t, v in proto['ks']:
        if t in (0x04, 0x14) and isinstance(v, str):
            ks.append(v)
    acc.append((path, proto, ks))
    for i, p in enumerate(proto['ps']):
        collect_consts(p, acc, '%s.%d' % (path, i))
    return acc


if __name__ == '__main__':
    data = open(sys.argv[1], 'rb').read()
    fs = load(data)
    with open(sys.argv[2], 'w') as out:
        for i, f in enumerate(fs):
            out.write('==== proto %d ====\n' % i)
            disasm(f, out)
    print('ok protos', len(fs))
