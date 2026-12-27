# kamery pre kartičky kapitol (z polohy domov v dedina.gd) a uloženie obrázkov do menu
import math,re,sys,os
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/skripty/dedina.gd')).read()
B={}
for m in re.finditer(r'\{"id": "(\w+)", "kap": (-?\d+), "x": ([-\d.]+), "z": ([-\d.]+), "ry": ([^,]+), "w": ([\d.]+), "d": ([\d.]+), "h": ([\d.]+)',src):
    ry=eval(m[5].replace('PI','math.pi')); B[m[1]]=(int(m[2]),float(m[3]),float(m[4]),ry,float(m[6]),float(m[7]),float(m[8]))
# kapitola: (dom, bočný posun −1..1, násobok vzdialenosti, výška kamery, výška cieľa, fov)
N={0:('hrusova',-.25,1.0),1:('kovac',-.3,1.0),2:('zbrojnica',.2,1.0),3:('gregusova',-.3,1.05),4:('urad',.35,1.0),5:('kulturny',.3,.8),6:('fara',-.3,1.0),7:('dielna',.25,1.1),8:('skola',.3,.85),9:('novy',.4,1.0),10:('jano',-.35,.85),11:('skolka',-.35,.9),14:('dom_a',-.35,.9,3.0)}
VL={12:(-23.2,2.0,3.4,-26.2,1.45,13.0,46),13:(37.8,1.75,0.3,39.9,2.0,6.8,55),15:(-6.6,1.75,7.6,-1.4,1.0,12.4,50),16:(27.5,1.9,-3.5,20.4,9.6,-21.2,60)}
def kam(k):
    if k in VL:
        x,y,z,cx,cy,cz,fov=VL[k]
    else:
        id,b,v=N[k][:3]; _,X,Z,ry,w,d,h=B[id]; f=(math.sin(ry),math.cos(ry)); r=(f[1],-f[0])
        D=(w*0.62+5.0)*v; fov=50
        cx=X+f[0]*d/2; cz=Z+f[1]*d/2; cy=h*.62+.4
        x=cx+f[0]*D*math.cos(b)+r[0]*D*math.sin(b); z=cz+f[1]*D*math.cos(b)+r[1]*D*math.sin(b); y=2.5
        if len(N[k])>3: y=N[k][3]
    dx,dy,dz=cx-x,cy-y,cz-z
    return '%.2f,%.2f,%.2f,%.3f,%.3f,%g'%(x,y,z,math.atan2(-dx,-dz),math.atan2(dy,math.hypot(dx,dz)),fov)
def uloz(z,do):
    from PIL import Image
    for k in range(17):
        for f,c in ((f'{z}/ks_{k}.png',f'{do}/kap/{k+1}_svetlo.jpg'),(f'{z}/kt{k%2}_{k//2}.png',f'{do}/kap/{k+1}_tma.jpg')):
            Image.open(f).convert('RGB').resize((512,288),Image.LANCZOS).save(c,quality=88)
    for a,b in (('m0','0'),('m1','1'),('m2','2'),('m3','3'),('mt','tma')): Image.open(f'{z}/{a}_0.png').convert('RGB').save(f'{do}/lipovec_{b}.jpg',quality=86)
if __name__=='__main__':
    if len(sys.argv)>1 and sys.argv[1]=='uloz': uloz(*sys.argv[2:4]); sys.exit()
    L=[int(a) for a in sys.argv[1].split(',')] if len(sys.argv)>1 else range(17)
    print(';'.join(kam(k) for k in L))
