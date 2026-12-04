#!/usr/bin/env python3
"""
Spribe BGS wire-format decoder for Reqable flattened-HAR exports.

Parses Reqable's flattened HAR text (log.entries[N]._webSocketMessages[M].*)
extracts WebSocket binary frames (payload.type: 3, payload.buffer: base64),
decodes Spribe's self-describing tagged wire format observed on
app[-demo].spribegaming.com/BlueBox/websocket:

  header   : [0x80 0x00][len]  (small frames) / [hdr 3B] + zlib body (large)
  envelope : [0x12][count:u16be]{fields}   (c / a / p)
  field    : [0x00][len:u8][name][type][value]
  types    : 01 bool:1   02 int8:1   03 int16be:2   04 int32be:4   05/06 u64be:8
             07 float64be:8   08 str:[u16be len]+bytes
             0c int32-array:[u16 count][n x int32be]
             0f f64-array:[u16 count][n x float64be]
             10 string-array:[u16 count][n x (u16 len + bytes)]
             11 list:[u16 count] + items (each a 12-object or bare value)
             12 object:[u16 count] + fields

Usage: python3 spribe_har_decode.py <reqable-flattened-har.txt>
"""
import base64
import binascii
import bz2
import gzip
import lzma
import re
import struct
import sys
import zlib


def f64(b):
    return struct.unpack(">d", b)[0]


def parse_value(buf, pos, end, t, depth):
    """Value for type t at pos -> (val, newpos) or None."""
    if t in (0x01, 0x02):
        if pos + 1 > end:
            return None
        return buf[pos], pos + 1
    if t == 0x03:
        if pos + 2 > end:
            return None
        return struct.unpack(">h", buf[pos:pos + 2])[0], pos + 2
    if t in (0x05, 0x06):
        if pos + 8 > end:
            return None
        return struct.unpack(">Q", buf[pos:pos + 8])[0], pos + 8
    if t == 0x04:
        if pos + 4 > end:
            return None
        return struct.unpack(">i", buf[pos:pos + 4])[0], pos + 4
    if t == 0x07:
        if pos + 8 > end:
            return None
        return f64(buf[pos:pos + 8]), pos + 8
    if t == 0x08:
        if pos + 2 > end:
            return None
        n = struct.unpack(">H", buf[pos:pos + 2])[0]
        pos += 2
        if pos + n > end:
            return None
        return buf[pos:pos + n].decode("latin1"), pos + n
    if t == 0x0C:
        if pos + 2 > end:
            return None
        n = struct.unpack(">H", buf[pos:pos + 2])[0]
        pos += 2
        if n > 8192 or pos + 4 * n > end:
            return None
        return [struct.unpack(">i", buf[pos + 4 * i:pos + 4 * i + 4])[0] for i in range(n)], pos + 4 * n
    if t == 0x0F:
        if pos + 2 > end:
            return None
        n = struct.unpack(">H", buf[pos:pos + 2])[0]
        pos += 2
        if n > 8192 or pos + 8 * n > end:
            return None
        return [f64(buf[pos + 8 * i:pos + 8 * i + 8]) for i in range(n)], pos + 8 * n
    if t == 0x10:
        if pos + 2 > end:
            return None
        n = struct.unpack(">H", buf[pos:pos + 2])[0]
        pos += 2
        if n > 8192:
            return None
        vals = []
        for _ in range(n):
            if pos + 2 > end:
                return None
            ln = struct.unpack(">H", buf[pos:pos + 2])[0]
            pos += 2
            if pos + ln > end:
                return None
            vals.append(buf[pos:pos + ln].decode("latin1"))
            pos += ln
        return vals, pos
    if t == 0x11:
        if pos + 2 > end:
            return None
        n = struct.unpack(">H", buf[pos:pos + 2])[0]
        pos += 2
        if n > 8192:
            return None
        items = []
        for _ in range(n):
            if pos < end and buf[pos] == 0x12:
                r = parse_object(buf, pos, end, depth + 1)
                if r is None:
                    return None
                obj, pos = r
                items.append(obj)
            else:
                r = parse_bare(buf, pos, end, depth + 1)
                if r is None:
                    return None
                val, pos = r
                items.append(val)
        return items, pos
    if t == 0x12:
        if pos + 2 > end:
            return None
        cnt = struct.unpack(">H", buf[pos:pos + 2])[0]
        pos += 2
        if cnt > 8192:
            return None
        fields = []
        for _ in range(cnt):
            r = parse_one_field(buf, pos, end, depth)
            if r is None:
                return None
            fields.append((r[0], r[1], r[2]))
            pos = r[3]
        return fields, pos
    return None


def parse_one_field(buf, pos, end, depth):
    """One field: [00][len:u8][name][type][value] -> (name, t, val, newpos) or None."""
    if pos >= end or buf[pos] != 0x00:
        return None
    pos += 1
    if pos >= end:
        return None
    nl = buf[pos]
    pos += 1
    if nl == 0 or pos + nl > end:
        return None
    name = buf[pos:pos + nl].decode("latin1")
    pos += nl
    if pos >= end:
        return None
    t = buf[pos]
    pos += 1
    r = parse_value(buf, pos, end, t, depth)
    if r is None:
        return None
    val, pos = r
    return name, t, val, pos


def parse_bare(buf, pos, end, depth):
    """Bare typed value (list item): [type][value] -> (val, newpos) or None."""
    if pos >= end:
        return None
    t = buf[pos]
    pos += 1
    return parse_value(buf, pos, end, t, depth)


def parse_object(buf, pos, end, depth):
    """Object: [0x12][count:u16be]{fields...} -> (fields, newpos) or None."""
    if pos >= end or buf[pos] != 0x12:
        return None
    pos += 1
    if pos + 2 > end:
        return None
    cnt = struct.unpack(">H", buf[pos:pos + 2])[0]
    pos += 2
    if cnt > 8192:
        return None
    fields = []
    for _ in range(cnt):
        r = parse_one_field(buf, pos, end, depth)
        if r is None:
            return None
        fields.append((r[0], r[1], r[2]))
        pos = r[3]
    return fields, pos


def parse_frame(payload):
    best = None
    for start in range(0, min(9, len(payload))):
        r = parse_object(payload, start, len(payload), 0)
        if r and r[1] >= len(payload) - 2:
            return r[0], r[1], start
        if r and best is None:
            best = (r[0], r[1], start)
    for start in range(0, min(9, len(payload))):
        r = parse_free(payload, start, len(payload), 0)
        if r and r[1] >= len(payload) - 2:
            return r[0], r[1], start
        if r and best is None:
            best = (r[0], r[1], start)
    return best


def parse_free(buf, pos, end, depth):
    """Fallback: walk fields until end/failure (no envelope)."""
    fields = []
    while pos < end:
        r = parse_one_field(buf, pos, end, depth)
        if r is None:
            break
        fields.append((r[0], r[1], r[2]))
        pos = r[3]
    return (fields, pos) if fields else None


def strings_scan(buf, minlen=3):
    return [s.decode("latin1") for s in re.findall(rb"[ -~]{%d,}" % minlen, buf)]


def try_decompress(buf):
    outs = []
    for off in range(0, min(16, len(buf))):
        for name, fn in (
            ("zlib", lambda b: zlib.decompress(b)),
            ("raw-deflate", lambda b: zlib.decompress(b, -15)),
            ("gzip", lambda b: gzip.decompress(b)),
            ("bz2", lambda b: bz2.decompress(b)),
            ("lzma", lambda b: lzma.decompress(b)),
        ):
            try:
                d = fn(buf[off:])
                if len(d) > 16:
                    outs.append((name, off, d))
            except Exception:
                pass
    return outs


def fmt(v, indent=0):
    pad = "  " * indent
    if isinstance(v, list) and v and isinstance(v[0], tuple):
        lines = []
        for name, t, val in v:
            if isinstance(val, list):
                lines.append(f"{pad}{name}:")
                lines.append(fmt(val, indent + 1))
            else:
                if isinstance(val, str) and len(val) > 70:
                    val = val[:67] + "..."
                lines.append(f"{pad}{name} [{t:#04x}] = {val!r}")
        return "\n".join(lines)
    if isinstance(v, list):
        return "\n".join(f"{pad}- {item!r}" if not isinstance(item, list) else f"{pad}-\n{fmt(item, indent + 1)}" for item in v)
    return f"{pad}{v!r}"


def parse_reqable(path):
    txt = open(path, "r", encoding="utf-8", errors="replace").read()
    entries = {}
    for m in re.finditer(r"log\.entries\[(\d+)\]\.request\.url: (\S+)", txt):
        entries[int(m.group(1))] = {"url": m.group(2), "msgs": []}
    for m in re.finditer(
        r"log\.entries\[(\d+)\]\.request\.headers\[(\d+)\]\.name: Origin\n"
        r"log\.entries\[\1\]\.request\.headers\[\2\]\.value: (\S+)", txt
    ):
        if int(m.group(1)) in entries:
            entries[int(m.group(1))]["origin"] = m.group(3)
    for m in re.finditer(
        r"log\.entries\[(\d+)\]\._webSocketMessages\[(\d+)\]\.flow: (\d+)\n"
        r"log\.entries\[\1\]\._webSocketMessages\[\2\]\.timestamp: (\d+)\n"
        r"log\.entries\[\1\]\._webSocketMessages\[\2\]\.payload\.type: (\d+)\n"
        r"log\.entries\[\1\]\._webSocketMessages\[\2\]\.payload\.buffer: ([A-Za-z0-9+/=]+)",
        txt,
    ):
        e = int(m.group(1))
        if e in entries:
            entries[e]["msgs"].append(
                {"flow": int(m.group(3)), "ts": int(m.group(4)),
                 "ptype": int(m.group(5)), "b64": m.group(6)}
            )
    return entries


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else "/tmp/arena-coding-uploads/555.txt"
    entries = parse_reqable(path)
    t0 = None
    n = 0
    for eid in sorted(entries):
        e = entries[eid]
        if not e["msgs"]:
            continue
        print(f"\n===== entry {eid}: {e['url']}  Origin: {e.get('origin', '?')} =====")
        for msg in e["msgs"]:
            n += 1
            if t0 is None:
                t0 = msg["ts"]
            rel = (msg["ts"] - t0) / 1000.0
            direction = "C->S" if msg["flow"] == 0 else "S->C"
            print(f"\n--- frame #{n} t=+{rel:.3f}s {direction}")
            if msg["ptype"] != 3:
                print("    (non-binary frame, skipped)")
                continue
            try:
                raw = base64.b64decode(msg["b64"])
            except binascii.Error:
                print("    (bad base64)")
                continue
            print(f"    {len(raw)} bytes")
            parsed = parse_frame(raw)
            if parsed:
                tree, consumed, start = parsed
                print(f"    [parsed from offset {start}, {consumed}/{len(raw)} bytes]")
                print(fmt(tree, 1))
                continue
            decs = try_decompress(raw)
            if decs:
                name, off, d = decs[0]
                print(f"    [zlib-family={name} at offset {off}: {len(d)} bytes decompressed]")
                inner = parse_frame(d)
                if inner:
                    print(fmt(inner[0], 1))
                else:
                    print("    head hex: " + d[:64].hex())
                    print("    strings: " + " | ".join(strings_scan(d, 5)[:30]))
                continue
            print("    [no parse] strings: " + " | ".join(strings_scan(raw)[:40]))
            print("    head hex: " + raw[:48].hex())
    print(f"\n=== total frames: {n} ===")


if __name__ == "__main__":
    main()
