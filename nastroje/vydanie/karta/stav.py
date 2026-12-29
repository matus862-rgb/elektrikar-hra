import struct,sys
f=sys.argv[1] if len(sys.argv)>1 else '/dev/shm/mock_stat'
v=struct.unpack('10Q',open(f,'rb').read(80)); n=['odoslaní','čakaní','snímok','kópií','bajtov','pamäť MB','najviac MB','alokácií','odmietnuté','-']
print({a:(round(b/1048576) if 'MB' in a or a=='bajtov' else b) for a,b in zip(n,v)})
