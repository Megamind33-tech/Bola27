# Skin under faded hair: where the photograph only shows hair (sides and back of the head) carry the nearest real skin on, instead of a dark smudge.
import os,numpy as np;from PIL import Image
G=os.path.dirname(os.path.abspath(__file__))+'/../game/assets/athlete/'
def gf(a,s):
    r=int(3*s);k=np.exp(-.5*(np.arange(-r,r+1)/s)**2);k/=k.sum()
    for ax in(0,1):a=np.apply_along_axis(lambda v:np.convolve(np.pad(v,r,mode='edge'),k,'valid'),ax,a)
    return a
for i in range(12):
    im=np.array(Image.open(G+f'head_{i}.jpg').convert('RGB').resize((256,256),Image.LANCZOS))/255.;L=im**2.2;fade=np.array(Image.open(G+f'fade_{i}.png').resize((256,256)))/255.;hide=fade[...,3];y,x=np.mgrid[:256,:256]/256.
    lum=L.sum(2);md=np.median(lum[75:90,105:118]);ok=(hide<.03)&(np.abs(np.log(lum/md+1e-3))<.40)&(y<.62)&(y>.12);ok&=~((y>.24)&(y<.42)&(np.abs(x-.5)<.13)) # not eyes, nose or mouth
    acc=np.zeros_like(L);w=np.zeros_like(lum);left=np.ones_like(lum)
    for s in(6,14,32,70):
        a=gf(ok.astype(float),s);c=np.stack([gf(L[...,k]*ok,s) for k in range(3)],-1)/(a[...,None]+1e-9);t=left*np.clip(a/.25,0,1) if s<70 else left;acc+=c*t[...,None];w+=t;left=left-t
    Image.fromarray((np.clip(acc/w[...,None],0,1)**(1/2.2)*255).astype('u1')).resize((128,128),Image.LANCZOS).save(G+f'bare_{i}.png')
    # a curl of the old haircut left on the temple goes too
    F=Image.open(G+f'fade_{i}.png');f=np.array(F).astype(float);n=len(f);b=np.array(Image.open(G+f'bare_{i}.png').resize((n,n),Image.BICUBIC))/255.;p=np.array(Image.open(G+f'head_{i}.jpg').convert('RGB').resize((n,n),Image.LANCZOS))/255.;yy,xx=np.mgrid[:n,:n]/n;u=np.abs(xx-.5);S=lambda a,b_,v:np.clip((v-a)/(b_-a),0,1)
    zone=S(.120,.135,u)*S(.232,.218,u)*S(.10,.14,yy)*S(.40,.36,yy);k=gf(((p.sum(2)/b.sum(2))<.90)*zone,4*n/512);f[...,3]=np.maximum(f[...,3],255*np.clip(k*2.6,0,1)*zone);Image.fromarray(f.clip(0,255).astype('u1')).save(G+f'fade_{i}.png')
