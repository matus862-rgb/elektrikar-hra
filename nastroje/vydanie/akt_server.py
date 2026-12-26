#!/usr/bin/env python3
# akt_server.py priečinok port spôsob – server na skúšku aktualizácie: pomaly | trha (spojenie padá) | mlci (prestane posielať) | bez_casti (nepozná Range) | zly (prvý raz pokazený súbor) | nic (404)
import http.server, os, re, sys, time
KDE, PORT, AKO = sys.argv[1], int(sys.argv[2]), sys.argv[3]
pocet = {}
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s):
        c = s.path.split('?')[0].lstrip('/'); p = os.path.join(KDE, c)
        pocet[c] = n = pocet.get(c, 0) + 1
        if not os.path.isfile(p) or (AKO == 'nic' and c.endswith('.zip')):
            s.send_response(404); s.send_header('Content-Length', '9'); s.end_headers(); s.wfile.write(b'not found'); return
        d = open(p, 'rb').read(); od = 0
        m = re.match(r'bytes=(\d+)-', s.headers.get('Range', ''))
        if m and AKO != 'bez_casti':
            od = int(m.group(1))
        s.send_response(206 if od else 200); s.send_header('Content-Length', str(len(d) - od)); s.end_headers()
        if AKO == 'zly' and c.endswith('.zip') and n == 1:
            d = d[:-5] + b'XXXXX'
        if c.endswith('.json'):
            s.wfile.write(d); return
        print(c, 'pokus', n, 'od', od, flush=True)
        try:
            for i in range(od, len(d), 50000):
                s.wfile.write(d[i:i + 50000]); s.wfile.flush(); time.sleep(0.02 if AKO != 'pomaly' else 0.4)
                if AKO in ('trha', 'bez_casti') and n < 4 and i - od >= 600000 * n:
                    s.connection.close(); return
                if AKO == 'mlci' and n < 3 and i - od >= 500000:
                    time.sleep(60); return
        except OSError:
            pass
    def log_message(s, *a): pass
http.server.ThreadingHTTPServer(('127.0.0.1', PORT), H).serve_forever()
