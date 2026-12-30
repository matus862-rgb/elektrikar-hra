#!/usr/bin/env python3
# Miestny server pre skúšku hry vo dvojici – robí to isté čo mp/worker.js (len preposiela správy),
# navyše vie správy zdržať ako na internete.  mp_server.py [port] [oneskorenie v ms]
import asyncio, base64, hashlib, json, random, struct, sys
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8787
LAT = float(sys.argv[2]) / 1000 if len(sys.argv) > 2 else 0.0
izby, hry = {}, {}

def ramec(data, op=1):
    n = len(data)
    h = bytes([0x80 | op]) + (bytes([n]) if n < 126 else bytes([126]) + struct.pack('>H', n) if n < 65536 else bytes([127]) + struct.pack('>Q', n))
    return h + data

class Hrac:
    def __init__(s, w): s.w = w; s.f = asyncio.Queue(); s.u = asyncio.create_task(s.posielaj())
    def daj(s, data, op=1): s.f.put_nowait((asyncio.get_running_loop().time() + LAT * random.uniform(0.7, 1.4), data, op))
    async def posielaj(s):
        try:
            while True:
                t, data, op = await s.f.get()
                await asyncio.sleep(max(0, t - asyncio.get_running_loop().time()))
                s.w.write(ramec(data, op)); await s.w.drain()
        except Exception: pass

async def citaj(r):
    telo = b''
    while True:
        a, b = await r.readexactly(2)
        n = b & 127
        if n == 126: n = struct.unpack('>H', await r.readexactly(2))[0]
        elif n == 127: n = struct.unpack('>Q', await r.readexactly(8))[0]
        m = await r.readexactly(4) if b & 128 else b'\0\0\0\0'
        d = await r.readexactly(n)
        d = (int.from_bytes(d, 'little') ^ int.from_bytes((m * (n // 4 + 1))[:n], 'little')).to_bytes(n, 'little') if n else b''
        op = a & 15
        if op >= 8: return op, d
        telo += d
        if a & 128: return 1, telo

async def spoj(r, w):
    try:
        hl = (await r.readuntil(b'\r\n\r\n')).decode('latin1').split('\r\n')
        met, cesta, _ = hl[0].split(' ')
        h = {x.split(':', 1)[0].lower(): x.split(':', 1)[1].strip() for x in hl[1:] if ':' in x}
        if cesta.startswith('/lobby'):
            o = {'rooms': list(hry.values())}
            if met == 'POST':
                b = json.loads(await r.readexactly(int(h.get('content-length', 0))) or b'{}')
                if b.get('close'): hry.pop(b.get('code'), None)
                else: hry[b.get('code')] = {x: b.get(x) for x in ('code', 'name', 'ch', 'chn')}
                o = {'ok': True}
            t = json.dumps(o).encode()
            w.write(b'HTTP/1.1 200 OK\r\ncontent-type: application/json\r\nconnection: close\r\ncontent-length: %d\r\n\r\n' % len(t) + t); await w.drain(); w.close(); return
        cesta, _, dotaz = cesta.partition('?')
        izba = izby.setdefault(cesta, [])
        oz = dotaz[2:] if dotaz.startswith('h=') else ''
        for x in [x for x in izba if oz and x.oz == oz]:      # vrátil sa po výpadku: staré spojenie sa vyradí (ako na serveri)
            izba.remove(x); x.u.cancel()
        if len(izba) >= 2:
            w.write(b'HTTP/1.1 409 Conflict\r\ncontent-length: 0\r\nconnection: close\r\n\r\n'); await w.drain(); w.close(); return
        k = base64.b64encode(hashlib.sha1((h['sec-websocket-key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').encode()).digest())
        w.write(b'HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ' + k + b'\r\n\r\n')
        ja = Hrac(w); ja.oz = oz; izba.append(ja)
        for x in izba: x.daj(json.dumps({'t': 'peers', 'n': len(izba)}).encode())
        try:
            while True:
                op, d = await citaj(r)
                if op == 8: break
                if op == 9: ja.daj(d, 10); continue
                if op == 1:
                    for x in izba:
                        if x is not ja: x.daj(d)
        finally:
            ja.u.cancel()
            if ja in izba: izba.remove(ja)
            else: w.close(); return
            for x in izba: x.daj(json.dumps({'t': 'peers', 'n': len(izba)}).encode())
            w.close()
    except Exception: 
        try: w.close()
        except Exception: pass

async def main():
    s = await asyncio.start_server(spoj, '127.0.0.1', PORT)
    print('server beží na', PORT, 'oneskorenie', LAT * 1000, 'ms', flush=True)
    async with s: await s.serve_forever()
asyncio.run(main())
