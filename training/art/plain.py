# Takes the last marks of a maker off the street clothes: the print on the trainers, the sign at the neck, the one in the band of the track top. <python> plain.py <folder of wear*.png>; run after rocket.py wear
import sys,numpy as np
from PIL import Image
import scipy.ndimage as nd
O=sys.argv[1]
def rd(n):return np.asarray(Image.open(f'{O}/{n}')).copy()
def fill(a,hole,grain=.7): # from round about, smoothly, with the grain of the cloth beside it
    n=a.astype(float);k=(~hole).astype(float);w=nd.gaussian_filter(k,3)
    for c in range(3):
        s=nd.gaussian_filter(n[...,c]*k,3)/np.maximum(w,1e-4);g=n[...,c]-nd.gaussian_filter(n[...,c],3);n[...,c]=np.where(hole,s+np.roll(g,26,1)*grain,n[...,c])
    return np.clip(n,0,255).astype('u1')
a=rd('wear0_color.png');h=np.zeros(a.shape[:2],bool)
for x0,x1 in((327,354),(669,696)):b=a[918:960,x0:x1,:3].mean(2);h[918:960,x0:x1]=nd.binary_dilation(b>np.median(b)+14,iterations=2)
a[...,:3]=fill(a[...,:3],h,0);h[:]=False;h[432:452,502:524]=True;a[...,:3]=fill(a[...,:3],h);Image.fromarray(a).save(f'{O}/wear0_color.png')
c=rd('wear1_color.png');c[500:526,530:590,3]=0;Image.fromarray(c).save(f'{O}/wear1_color.png')
n=rd('wear1_normal.png');b=n[480:560,520:620,2];n[480:560,520:620,2]=np.maximum(b,np.where(nd.binary_closing(np.pad(b>128,20,mode='edge'),np.ones((1,31)))[20:-20,20:-20],255,0));Image.fromarray(n).save(f'{O}/wear1_normal.png')
