#!/usr/bin/env python3
# Regenerates testsuite/win_yj2_stream.mkf: python3 mayhem/fuzz-mkf/yj2enc.py yj1.c mayhem/fuzz-mkf/testsuite/win_yj2_stream.mkf
# (then delete the .expect0/.expect1 files it writes next to it: the decoded bytes, for checking).
# Offline YJ2 (sdlpal yj1.c) encoder: mirrors yj2_build_tree / yj2_adjust_tree exactly.
import re, sys, struct
src = open(sys.argv[1]).read()
def table(name):
    body = re.search(name + r'\[0x[0-9a-f]+\]\s*=\s*\{(.*?)\};', src, re.S).group(1)
    return [int(x, 16) for x in re.findall(r'0x[0-9a-fA-F]+', body)]
D1, D2 = table('yj2_data1'), table('yj2_data2')
assert len(D1) == 256 and len(D2) == 16

class Tree:
    def __init__(s):
        N = 641
        s.val = list(range(N)); s.w = [1]*N; s.par = [0]*N; s.l = [0]*N; s.r = [0]*N
        s.lst = list(range(0x141))
        s.par[0x280] = 0x280
        i = 0
        for p in range(0x141, 0x281):
            s.l[p] = i; s.r[p] = i+1; s.par[i] = s.par[i+1] = p
            s.w[p] = s.w[i] + s.w[i+1]; i += 2
    def adjust(s, value):
        node = s.lst[value]
        while s.val[node] != 0x280:
            temp = node + 1
            while s.w[node] == s.w[temp]: temp += 1
            temp -= 1
            if temp != node:
                s.par[node], s.par[temp] = s.par[temp], s.par[node]
                if s.val[node] > 0x140:
                    s.par[s.l[node]] = temp; s.par[s.r[node]] = temp
                else:
                    s.lst[s.val[node]] = temp
                if s.val[temp] > 0x140:
                    s.par[s.l[temp]] = node; s.par[s.r[temp]] = node
                else:
                    s.lst[s.val[temp]] = node
                for a in (s.val, s.w, s.par, s.l, s.r):
                    a[node], a[temp] = a[temp], a[node]
                node = temp
            s.w[node] += 1
            node = s.par[node]
        s.w[node] += 1
    def code(s, sym):
        bits = []; n = s.lst[sym]
        while n != 0x280:
            p = s.par[n]; bits.append(1 if s.r[p] == n else 0); n = p
        return bits[::-1]
    def tick(s, sym):
        if s.w[0x280] == 0x8000:
            for i in range(0x141):
                if s.w[s.lst[i]] & 1: s.adjust(i)
            for i in range(0x281): s.w[i] >>= 1
        s.adjust(sym)

def posbits(pos):
    # find bit string the decoder reads into `pos`
    for tmp in range(256):
        n = D2[tmp & 0xf] + 6
        for hi in range(1 << max(0, n - 8)):
            temp = tmp | (hi << 8)
            if temp & 0xff != tmp: continue
            t = temp >> D2[tmp & 0xf]
            if ((t & 0x3f) | (D1[tmp] << 6)) == pos:
                return [(temp >> i) & 1 for i in range(n)]
    raise ValueError(pos)

def encode(ops):
    """ops: ('lit', byte) | ('ref', dist, length)  (dist = pos+1, length 3..67)"""
    t = Tree(); bits = []; out = bytearray()
    for op in ops + [('end',)]:
        if op[0] == 'lit':
            sym = op[1]; bits += t.code(sym); t.tick(sym); out.append(sym)
        else:
            if op[0] == 'end': sym, pos = 0x100, 0xfff
            else:
                sym = op[2] + 0xfd; pos = op[1] - 1
                assert 0x100 <= sym <= 0x140 and pos <= len(out) - 1
            bits += t.code(sym); t.tick(sym); bits += posbits(pos)
            if op[0] == 'ref':
                for _ in range(op[2]): out.append(out[-op[1]])
    bits += [0] * 16
    data = bytearray((len(bits) + 7) // 8)
    for i, b in enumerate(bits):
        data[i >> 3] |= b << (i & 7)
    return struct.pack('<I', len(out)) + bytes(data), bytes(out)

c1, o1 = encode([('lit', b) for b in b'abc'] + [('ref', 3, 9)] + [('lit', b) for b in b'XYZ']
                + [('ref', 7, 3), ('ref', 15, 67), ('ref', 1, 20)]
                + [('lit', b) for b in b'Hello, YJ2!'] + [('ref', 0x45, 30), ('ref', 120, 5)])
c2, o2 = encode([('lit', 0x41)] * 33000 + [('lit', 0x42), ('ref', 2, 40)])
chunks = [c1, c2]
off = 4 * (len(chunks) + 1); idx = []
for c in chunks: idx.append(off); off += len(c)
idx.append(off)
mkf = b''.join(struct.pack('<I', x) for x in idx) + b''.join(chunks)
open(sys.argv[2], 'wb').write(b'\x03' + mkf)
open(sys.argv[2] + '.expect0', 'wb').write(o1)
open(sys.argv[2] + '.expect1', 'wb').write(o2)
print(len(mkf) + 1, 'bytes;', len(o1), len(o2), 'decoded bytes')
