#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Build the 0x973-byte plaintext KartPhysParam row (table B row format, consumed by
Top-Kart GetKartPhysParam generic branch 0x180728bee) from a Kart/<id>.yml file.

Layout derived from the decoder reads in TopKart_vm.dll (0x180728bee..0x180730834) and from
the live table B row0 (work/evidence/v157_tabB12.bin)."""
import struct, re, sys, os

ROW_SIZE = 0x973

SCALARS = ["BaseTurnRate","VolatileTurnRate","MaxTurnSpeed","MinTurnSpeed","MaxAccuTime",
           "BaseAccuRate","MaxAffectSpeed","Gravity","AdditionalLocalZSpeed","StartVec",
           "EndVecFist","EndVecSecon","DirKeyForce","DirKeyTwist","BannerTwist",
           "BannerKeyTwist","BannerVecForce","BannerHeadForce","SlidFricForce",
           "RollFricForce","StartWec","MaxWec","SuaiJianTwist","DirUpKeyForce"]
COLLBOX = ["BoxLength","BoxWidth","BoxHeight","AdjustOffset","AdjustPickGap",
           "AdjustRemoteOffset","AdjustBevelOffset","ControllerOffset"]
CARTOCAR = ["CollisionRadius","CollisionLength","CollisionWidth","CollisionHeight",
            "CollisionLostCtrlTime"]

def parse_yml(text):
    """Indentation-aware tiny yaml subset parser."""
    out = {}
    cur = None
    for raw in text.splitlines():
        line = raw.rstrip('\r\n')
        if not line.strip(): continue
        st = line.lstrip()
        if st.startswith('#'): continue
        indent = len(line) - len(st)
        if indent == 0:
            s = st.split('#',1)[0].strip()
            if ':' not in s: continue
            k, v = s.split(':',1)
            k = k.strip(); v = v.strip()
            if v == '':
                cur = k
                out[k] = {}
            else:
                out[k] = parse_val(v); cur = None
            continue
        if cur is None: continue
        if st.startswith('- '):
            body = st[2:].strip()
            if not isinstance(out[cur], list):
                out[cur] = []
            item = {}
            out[cur].append(item)
            if ':' in body:
                k, v = body.split(':',1)
                item[k.strip()] = parse_val(v)
            continue
        # indented key: value
        s = st.split('#',1)[0].strip()
        if ':' not in s: continue
        k, v = s.split(':',1)
        k = k.strip(); v = parse_val(v)
        if isinstance(out[cur], list):
            if out[cur]:
                out[cur][-1][k] = v
        else:
            out[cur][k] = v
    return out

def parse_val(v):
    v = v.strip()
    if v.startswith('[') and v.endswith(']'):
        return [int(x.strip()) for x in v[1:-1].split(',') if x.strip()!='']
    try:
        return int(v)
    except ValueError:
        return v

def build_row(yml):
    row = bytearray(ROW_SIZE)
    def u32(off, v): struct.pack_into('<i', row, off, int(v))
    u32(0, yml.get('KartID', 0))
    ph = yml.get('PhysInfo', [])
    if isinstance(ph, dict): ph = []
    row[4] = len(ph) & 0xff
    for i, e in enumerate(ph[:10]):
        base = 5 + i*0x39
        u32(base+0, e.get('PID', 0))
        u32(base+4, e.get('AffectID', 0))
        u32(base+8, e.get('Param', 0))
        u32(base+12, e.get('LifeTime', 0))
    cp = yml.get('CompensateParam', [])
    if isinstance(cp, dict): cp = []
    row[0x23f] = len(cp) & 0xff
    for i, e in enumerate(cp[:20]):
        base = 0x240 + i*8
        u32(base+0, e.get('Percent', 0))
        u32(base+4, e.get('Value', 0))
    cb = yml.get('CollisionBoxParam', {}) or {}
    for i,k in enumerate(COLLBOX): u32(0x2e0 + i*4, cb.get(k, 0))
    cc = yml.get('CarToCarCollisionParam', {}) or {}
    for i,k in enumerate(CARTOCAR): u32(0x300 + i*4, cc.get(k, 0))
    for i,k in enumerate(SCALARS): u32(0x314 + i*4, yml.get(k, 0))
    acc = yml.get('AccelStatus', []) or []
    row[0x374] = len(acc) & 0xff
    for i,v in enumerate(acc[:6]): u32(0x375 + i*4, v)
    slots = [('ForwardAccel',0x38d),('ForwardDecel',0x47e),('BackwardAccel',0x56f),('BackwardDecel',0x660)]
    for name, off in slots:
        lst = yml.get(name, []) or []
        if isinstance(lst, dict): lst = []
        row[off] = len(lst) & 0xff
        for i,e in enumerate(lst[:30]):
            base = off + 1 + i*8
            u32(base+0, e.get('Key', 0))
            u32(base+4, e.get('Value', 0))
    u32(0x751, yml.get('CollisionLoseRate', 0))
    return bytes(row)

if __name__ == '__main__':
    if len(sys.argv) >= 3 and sys.argv[1] == '--check':
        # build from a yml and compare with a raw row dump
        t = open(sys.argv[2],'rb').read().decode('utf-8-sig', errors='replace')
        row = build_row(parse_yml(t))
        ref = open(sys.argv[3],'rb').read()
        if len(ref) > ROW_SIZE and ref[:4] == b'\x0c\x00\x00\x00':
            ref = ref[4:4+ROW_SIZE]
        nd = sum(1 for a,b in zip(row,ref) if a!=b)
        print('diff bytes', nd, 'of', ROW_SIZE)
        for i in range(0, ROW_SIZE, 16):
            if row[i:i+16] != ref[i:i+16]:
                print(hex(i), row[i:i+16].hex(), ref[i:i+16].hex())
        sys.exit(0)
    print('usage: kartphys_build.py --check <yml> <rowdump>')
