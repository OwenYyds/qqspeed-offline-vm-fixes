#!/usr/bin/env python3
"""Generic PE (x64) helper: disassemble at VA or find xrefs to a VA / GBK string.

Usage:
  dis_any.py <pe> dis <va_hex> [nbytes]
  dis_any.py <pe> xref <va_hex> [va_hex ...]
  dis_any.py <pe> str <gbk_text>        # prints raw offset + VA of each occurrence
  dis_any.py <pe> xrefstr <gbk_text>    # string VA + xrefs
"""
import sys, struct, pefile, capstone

def load(fn):
    pe = pefile.PE(fn, fast_load=True)
    d = open(fn, 'rb').read()
    return pe, d

def va2off(pe, va):
    rva = va - pe.OPTIONAL_HEADER.ImageBase
    for s in pe.sections:
        if s.VirtualAddress <= rva < s.VirtualAddress + max(s.Misc_VirtualSize, s.SizeOfRawData):
            return s.PointerToRawData + (rva - s.VirtualAddress)
    return None

def off2va(pe, off):
    base = pe.OPTIONAL_HEADER.ImageBase
    for s in pe.sections:
        if s.PointerToRawData <= off < s.PointerToRawData + s.SizeOfRawData:
            return base + s.VirtualAddress + (off - s.PointerToRawData)
    return None

def xrefs(pe, d, target):
    base = pe.OPTIONAL_HEADER.ImageBase
    out = []
    for s in pe.sections:
        if not (s.Characteristics & 0x20000000):  # IMAGE_SCN_MEM_EXECUTE
            continue
        data = s.get_data()
        va = base + s.VirtualAddress
        n = len(data)
        for i in range(n - 7):
            b0 = data[i]
            # REX.W + op with modrm mod=00 rm=101 (rip-rel) : 48 8d/8b/89/33/03/39/3b
            if b0 in (0x48, 0x4c) and data[i+1] in (0x8d, 0x8b, 0x89, 0x33, 0x03, 0x39, 0x3b) and (data[i+2] & 0xc7) == 0x05:
                disp = struct.unpack_from('<i', data, i+3)[0]
                if va + i + 7 + disp == target:
                    out.append(va + i)
            elif b0 in (0x8d, 0x8b, 0x89, 0x33, 0x03, 0x39, 0x3b) and (data[i+1] & 0xc7) == 0x05:
                disp = struct.unpack_from('<i', data, i+2)[0]
                if va + i + 6 + disp == target:
                    out.append(va + i)
            # also 32-bit rip-rel (44/41 prefixes skipped) and ff /2 call [rip+x] not needed
    return sorted(set(out))

def dis(pe, d, va, n):
    o = va2off(pe, va)
    mode = capstone.CS_MODE_32 if pe.FILE_HEADER.Machine == 0x14c else capstone.CS_MODE_64
    md = capstone.Cs(capstone.CS_ARCH_X86, mode)
    md.detail = True
    for ins in md.disasm(d[o:o+n], va):
        print('%x: %-8s %s' % (ins.address, ins.mnemonic, ins.op_str))

if __name__ == '__main__':
    fn = sys.argv[1]; cmd = sys.argv[2]
    pe, d = load(fn)
    if cmd == 'dis':
        va = int(sys.argv[3], 16)
        n = int(sys.argv[4],0) if len(sys.argv) > 4 else 160
        dis(pe, d, va, n)
    elif cmd == 'xref':
        for a in sys.argv[3:]:
            t = int(a, 16)
            print('== xrefs to %x' % t)
            for x in xrefs(pe, d, t):
                print('  %x' % x)
    elif cmd == 'abs':
        # search little-endian 32-bit absolute VA in executable sections
        for a in sys.argv[3:]:
            t = int(a, 16)
            pat = struct.pack('<I', t)
            for s in pe.sections:
                if not (s.Characteristics & 0x20000000): continue
                data = s.get_data(); base = pe.OPTIONAL_HEADER.ImageBase + s.VirtualAddress
                i = 0
                while True:
                    i = data.find(pat, i)
                    if i < 0: break
                    print('  %x' % (base + i)); i += 1
    elif cmd == 'str':
        b = sys.argv[3].encode('gbk')
        i = 0
        while True:
            i = d.find(b, i)
            if i < 0: break
            print('raw %x va %x' % (i, off2va(pe, i)))
            i += 1
    elif cmd == 'xrefstr':
        b = sys.argv[3].encode('gbk')
        i = 0
        while True:
            i = d.find(b, i)
            if i < 0: break
            va = off2va(pe, i)
            print('str raw %x va %x xrefs %s' % (i, va, [hex(x) for x in xrefs(pe, d, va)]))
            i += 1
