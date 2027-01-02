"""Joins macOS libraries for different processors into one file (what Apple's lipo does).   python3 fat.py <out> <library> …"""
import struct, sys
out, parts = sys.argv[1], [open(p, 'rb').read() for p in sys.argv[2:]]
align, pos, head, body = 14, 1 << 14, b'', []
for p in parts:
    cpu, sub = struct.unpack('<II', p[4:12])
    head += struct.pack('>IIIII', cpu, sub, pos, len(p), align)
    body.append((pos, p)); pos = (pos + len(p) + (1 << align) - 1) >> align << align
with open(out, 'wb') as f:
    f.write(struct.pack('>II', 0xcafebabe, len(parts)) + head)
    for at, p in body: f.write(b'\0' * (at - f.tell()) + p)
