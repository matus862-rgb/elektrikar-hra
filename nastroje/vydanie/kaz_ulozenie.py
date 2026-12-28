import random,sys,os,shutil,re,glob
# kaz.py zdroj ciel seed – skopíruje profil a náhodne ho pokazí
src,dst,seed=sys.argv[1],sys.argv[2],int(sys.argv[3]); R=random.Random(seed)
shutil.rmtree(dst,ignore_errors=True); shutil.copytree(src,dst); shutil.rmtree(dst+'/logs',ignore_errors=True)
HOD=['null','""','"abc"','-1','999999','0.5','1e308','nan','inf','[]','{}','[1,2,3]','{"a":1}','true','"'+'x'*5000+'"','Vector2(1,2)','-9223372036854775808','&"meno"','Color(1,1,1,1)']
JH=['null','""','"abc"','-1','999999','0.5','[]','{}','[1,2,3]','{"a":1}','true','1e999','[[[[]]]]']
fs=[f for f in glob.glob(dst+'/**/*',recursive=True) if os.path.isfile(f) and f.endswith(('.cfg','.json'))]
co=[]
for f in fs:
    if R.random()<0.35: continue
    b=open(f,'rb').read(); k=R.choice(['orez','bajty','hodnota','hodnota','hodnota','hodnota','nuly','prazdny','riadok','dvojity'])
    if k=='orez': b=b[:R.randrange(len(b)+1)]
    elif k=='bajty':
        b=bytearray(b)
        for _ in range(R.randint(1,20)):
            if b: b[R.randrange(len(b))]=R.randrange(256)
        b=bytes(b)
    elif k=='nuly': b=b'\0'*len(b)
    elif k=='prazdny': b=b''
    elif k=='riadok':
        L=b.split(b'\n'); R.shuffle(L); b=b'\n'.join(L)
    elif k=='dvojity': b=b+b
    else:
        t=b.decode('utf8','replace')
        if f.endswith('.cfg'):
            L=t.split('\n'); idx=[i for i,l in enumerate(L) if '=' in l]
            for i in R.sample(idx,min(len(idx),R.randint(1,4))): L[i]=L[i].split('=')[0]+'='+R.choice(HOD)
            t='\n'.join(L)
        else:
            for _ in range(R.randint(1,3)):
                m=list(re.finditer(r'(?<=[:\[,])("(?:[^"\\]|\\.)*"|-?\d+\.?\d*|true|false|null)(?=[,\]}])',t))
                if m: q=R.choice(m); t=t[:q.start()]+R.choice(JH)+t[q.end():]
        b=t.encode()
    open(f,'wb').write(b); co.append(os.path.basename(f)+':'+k)
if R.random()<0.15:
    for f in fs:
        if 'postup' in f and os.path.exists(f): os.remove(f); os.mkdir(f); co.append('priečinok namiesto '+os.path.basename(f)); break
print(' '.join(co))
