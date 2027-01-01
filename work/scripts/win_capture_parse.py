#!/usr/bin/env python3
"""Parse Windows session_A conn_*.bin sequentially: [double ts][u32 len][payload] -> transport frames."""
import struct, os, glob, pickle, datetime

BASE = "/Users/owen/Downloads/QQ飞车-Windows抓取-20261227-2/session_A"

def read_records(binp):
    data = open(binp, "rb").read()
    recs = []
    off = 0
    n = len(data)
    while off + 12 <= n:
        ts = struct.unpack_from("<d", data, off)[0]
        ln = struct.unpack_from("<I", data, off + 8)[0]
        if off + 12 + ln > n:
            print("  !! truncated record at", off, "ln", ln, "remain", n - off - 12)
            break
        recs.append((ts, data[off+12:off+12+ln]))
        off += 12 + ln
    if off != n:
        print("  !! leftover bytes", n - off)
    return recs

def split_frames(recs):
    stream = b"".join(p for _, p in recs)
    bounds = []
    o = 0
    for ts, p in recs:
        bounds.append((o, o + len(p), ts))
        o += len(p)
    def ts_at(x):
        for a, b, t in bounds:
            if a <= x < b:
                return t
        return bounds[-1][2] if bounds else 0.0
    frames = []
    i = 0
    n = len(stream)
    while i + 4 <= n:
        L = struct.unpack_from(">I", stream, i)[0]
        if L < 18 or i + L > n:
            frames.append({"off": i, "bad": True, "len": L, "ts": ts_at(i), "rem": n - i})
            break
        d = stream[i:i+L]
        fr = {"off": i, "len": L, "ts": ts_at(i), "data": d}
        if len(d) >= 18:
            fr["magic"] = d[4:6].hex()
            fr["f6"] = d[6:8].hex()
            fr["f8"] = d[8:10].hex()
            fr["seq"] = struct.unpack_from(">H", d, 10)[0]
            fr["uin"] = struct.unpack_from(">I", d, 12)[0]
            fr["b16"] = d[16]
            fr["b17"] = d[17]
            fr["body"] = d[18:]
        frames.append(fr)
        i += L
    return frames, stream

def main():
    prefixes = sorted(set(os.path.basename(p)[:-4] for p in glob.glob(os.path.join(BASE, "conn_*_*.bin"))))
    out = {}
    for pre in prefixes:
        recs = read_records(os.path.join(BASE, pre + ".bin"))
        frames, stream = split_frames(recs)
        out[pre] = frames
        print(f"== {pre}: records={len(recs)} stream={len(stream)} frames={len(frames)}")
        for k, f in enumerate(frames[:80]):
            if f.get("bad"):
                print(f"   #{k} BAD off={f['off']} len={f['len']} rem={f['rem']} ts={f['ts']:.3f}")
                continue
            print(f"   #{k:3d} t={f['ts']:.3f} len={f['len']:6d} m={f['magic']} f6={f['f6']} f8={f['f8']} seq={f['seq']:5d} uin={f['uin']} b16={f['b16']} b17={f['b17']} body0={f['body'][:8].hex()}")
        if len(frames) > 80:
            print(f"   ... ({len(frames)-80} more)")
    with open("/tmp/win_frames.pkl", "wb") as fp:
        pickle.dump(out, fp)

if __name__ == "__main__":
    main()
