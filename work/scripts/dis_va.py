#!/usr/bin/env python3
import argparse, capstone, pefile
p=argparse.ArgumentParser()
p.add_argument('va', help='virtual address e.g. 0x1804a3500')
p.add_argument('size', help='byte length')
p.add_argument('--bin', default='work/evidence/vm_bins/Top-Kart.dll')
a=p.parse_args()
va=int(a.va,0); size=int(a.size,0)
pe=pefile.PE(a.bin,fast_load=True)
md=capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64); md.detail=True
data=pe.get_data(va-pe.OPTIONAL_HEADER.ImageBase,size)
for ins in md.disasm(data,va):
    print(f'{ins.address:016X}  {ins.bytes.hex():<24} {ins.mnemonic:<8} {ins.op_str}')
