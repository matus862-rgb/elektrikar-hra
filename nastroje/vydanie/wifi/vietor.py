import random,sys,time,os
# vietor.py seed riad_h riad_g znacka – náhodné výpadky internetu, kým obaja nedohrajú
r=random.Random(int(sys.argv[1])); R={'h':sys.argv[2],'g':sys.argv[3]}; Z=sys.argv[4]
def pis(w,t): open(R[w]+'.n','w').write(t); os.replace(R[w]+'.n',R[w]); print(time.strftime('%H:%M:%S'),w,t,flush=True)
hotovo=lambda: all(os.path.exists(Z+'_'+w+'1') for w in 'hg')
def spi(s):
    k=time.time()+s
    while time.time()<k and not hotovo(): time.sleep(.2)
spi(22)
while not hotovo():
    kto=r.choice(['h','g','g','h','hg'])
    d=r.choice([1,3,3,6,10,20,33,45,70]); m=r.choice(['mraz','mraz vie','mraz vie hned']); n=r.choice([0,1,3,10,30,60,100])
    for w in kto: pis(w,m); spi(r.choice([0,0,1,4]))
    spi(d)
    for w in kto: pis(w,'nova %d'%n); spi(r.choice([0,0,1,4]))
    spi(r.choice([1,3,8,15,25]))
for w in 'hg': pis(w,'nova 1')
