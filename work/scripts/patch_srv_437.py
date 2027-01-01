#!/usr/bin/env python3
"""Patch offline_server.exe: add msgid 437 (CResponseGetPlayerItemPara) handler.
Dispatcher (0x4f11c0) jump-table slot 38 (0x4f38b8) -> stub at 0x661d6a (.text slack).
Stub: if msgid==0x1b5 -> send 6-byte payload [BE u32 uin][BE u16 count=0] via 0x4f4180.
NOTE: 0x4f4180 itself prepends BE u16 (len+2) as the first body field, so client sees
[00 08][00 00 27 79][00 00] = CResponseGetPlayerItemPara{total=8, uin=10105, count=0}.
"""
import struct, shutil, sys, os
SRC='evidence/offline_server.exe'
DST='evidence/offline_server_437.exe'
STUB_VA=0x661d6a
JMPTBL_SLOT38_VA=0x4f38b8
DEFAULT_VA=0x4f35b4
SEND_VA=0x4f4180
CONT_VA=0x4f365a

def va2raw(va):
    rva=va-0x400000
    if 0x1000<=rva<0x1000+0x260e00: return 0x400+(rva-0x1000)
    raise ValueError(hex(va))

d=bytearray(open(SRC,'rb').read())
assert struct.unpack_from('<I',d,va2raw(JMPTBL_SLOT38_VA))[0]==DEFAULT_VA, 'slot38 unexpected'

code=bytearray()
def emit(*b): code.extend(b)
def rel32(from_va, target): return struct.pack('<i', target-(from_va+5))

# cmp word ptr [ebp+0xc], 0x1b5
emit(0x66,0x81,0x7d,0x0c,0xb5,0x01)
# jne default (rel8) - patch later
jne_pos=len(code); emit(0x75,0x00)
# sub esp,0x10
emit(0x83,0xec,0x10)
# mov word ptr [esp+4], 0        ; count = 0 (BE u16 at bytes 4..5)
emit(0x66,0xc7,0x44,0x24,0x04,0x00,0x00)
# mov eax,[ebp+8]; mov eax,[eax+0x50]; bswap eax; mov [esp],eax  ; uin BE u32 at bytes 0..3
emit(0x8b,0x45,0x08, 0x8b,0x40,0x50, 0x0f,0xc8, 0x89,0x04,0x24)
# push 1 (arg9)
emit(0x6a,0x01)
# push 1 (arg8)
emit(0x6a,0x01)
# mov ecx,[ebp+8]; movzx eax,word ptr [ecx+0x50]; push eax (arg7)
emit(0x8b,0x4d,0x08, 0x0f,0xb7,0x41,0x50, 0x50)
# push 1 (arg6)
emit(0x6a,0x01)
# push eax (arg5)
emit(0x50)
# push 6 (arg4)
emit(0x6a,0x06)
# lea eax,[esp+0x18]; push eax (arg3)
emit(0x8d,0x44,0x24,0x18, 0x50)
# push 0x1b5 (arg2)
emit(0x68,0xb5,0x01,0x00,0x00)
# push dword [ebp+8] (arg1)
emit(0xff,0x75,0x08)
# call 0x4f4180
call_pos=len(code); emit(0xe8,0,0,0,0)
# add esp,0x34
emit(0x83,0xc4,0x34)
# jmp CONT_VA
jmp_pos=len(code); emit(0xe9,0,0,0,0)

# fixups
default_off=len(code)
code[jne_pos+1]=default_off-(jne_pos+2)
struct.pack_into('<i',code,call_pos+1, SEND_VA-(STUB_VA+call_pos+5))
struct.pack_into('<i',code,jmp_pos+1, CONT_VA-(STUB_VA+jmp_pos+5))
# append default jump: jmp DEFAULT_VA (rel32)
emit(0xe9, *rel32(STUB_VA+len(code), DEFAULT_VA))

print('stub len',len(code))
assert len(code)<=150, 'stub too big'
off=va2raw(STUB_VA)
assert all(b==0 for b in d[off:off+len(code)]), 'slack not zero'
d[off:off+len(code)]=code
struct.pack_into('<I',d,va2raw(JMPTBL_SLOT38_VA), STUB_VA)
open(DST,'wb').write(d)
print('wrote',DST,hex(len(d)))
