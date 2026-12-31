#!/usr/bin/env python3
"""brana.py PORT SERVER_PORT RIAD – TCP brána pred serverom. Súbor RIAD: 'ok' prepúšťa; 'mraz' = Wi-Fi zmizla ('mraz vie' = počítač to hneď zistí, 'mraz vie hned' = aj server) (nič neprejde, nikto sa to nedozvie,
nové spojenia sa nenadviažu); 'nova N' = internet je späť, no staré spojenia sú mŕtve a server ich zavrie až o N sekúnd."""
import asyncio, sys, time, os
P, S, R = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
gen = [0]; stav = ['ok']; koniec = {}
def citaj():
    try: return open(R).read().split() or ['ok']
    except OSError: return ['ok']
async def strazca():
    while True:
        s = citaj()
        if s != stav:
            print(time.strftime('%H:%M:%S'), 'brána', P, s, flush=True)
            if s[0] == 'mraz': gen[0] += 1
            if s[0] == 'nova': koniec[gen[0]] = time.time() + float(s[1])
            stav[:] = s
        await asyncio.sleep(0.05)
async def spoj(r, w):
    if stav[0] == 'mraz':
        await asyncio.sleep(0 if len(stav) > 1 else 30); w.close(); return
    g = gen[0]
    sr, sw = await asyncio.open_connection('127.0.0.1', S)
    async def prud(a, b):
        try:
            while True:
                d = await a.read(65536)
                if not d: break
                while g != gen[0] and not (g + 1 in koniec and time.time() >= koniec[g + 1]): await asyncio.sleep(0.1)
                if g != gen[0]: break
                b.write(d); await b.drain()
        except Exception: pass
    async def dozor():
        while not (g + 1 in koniec and time.time() >= koniec[g + 1]):
            if g != gen[0] and stav[0] == 'mraz' and len(stav) > 1 and not w.is_closing(): w.transport.abort()      # počítač o výpadku vie, server nie
            if g != gen[0] and stav[0] == 'mraz' and len(stav) > 2 and not sw.is_closing(): sw.transport.abort()      # ('mraz vie hned': zistí to hneď aj server)
            await asyncio.sleep(0.1)
    u = [asyncio.create_task(x) for x in (prud(r, sw), prud(sr, w), dozor())]
    # kým je spojenie mŕtve, zavretie z jednej strany sa na druhú nedostane
    done, _ = await asyncio.wait(u, return_when=asyncio.FIRST_COMPLETED)
    while g != gen[0] and not (g + 1 in koniec and time.time() >= koniec[g + 1]): await asyncio.sleep(0.1)
    for t in u: t.cancel()
    for x in (w, sw):
        try: x.close()
        except Exception: pass
async def main():
    s = await asyncio.start_server(spoj, '127.0.0.1', P)
    asyncio.create_task(strazca())
    async with s: await s.serve_forever()
asyncio.run(main())
