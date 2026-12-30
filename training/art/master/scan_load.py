# Reads one HSRD-100 scan into s<pose>.npz and c<pose>.npy: python3 scan_load.py 045
import sys,numpy as np
from PIL import Image;Image.MAX_IMAGE_PIXELS=None
p=sys.argv[1];d=f'./z{p}/HSR0042-Body-{p}_LOD0'
v=[];t=[];f=[]
for l in open(d+'.obj'):
    if l[:2]=='v ':v.append(l[2:].split()[:3])
    elif l[:3]=='vt ':t.append(l[3:].split()[:2])
    elif l[:2]=='f ':f.append([q.split('/')[:2] for q in l[2:].split()[:3]])
f=np.array(f,int)-1;v=np.array(v,float);t=np.array(t,float);np.savez(f'./s{p}.npz',v=v,t=t,f=f[...,0],ft=f[...,1]);print(p,v.shape,v.min(0),v.max(0),f.shape)
a=Image.open(d+'_u0_v0_diffuse.png').convert('RGB');print(a.size,a.info.keys());np.save(f'./c{p}.npy',np.asarray(a))
