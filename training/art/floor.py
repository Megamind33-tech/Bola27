# looks straight down on the photographed ground: a tile of it that repeats without a seam
import sys, numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
b='/tmp/claude-0/s/633290598089/scratchpad/ph/'; name,cx,cz,size,h,out=sys.argv[1],*map(float,sys.argv[2:6]),sys.argv[6]
im=np.asarray(Image.open(b+'pano/'+name+'.jpg').convert('RGB')).astype(np.float32); H,W=im.shape[:2]; N=1024; m=N//4; M=N+m
u,v=np.meshgrid(np.arange(M),np.arange(M)); x=cx+(u/N-.5)*size; z=cz+(v/N-.5)*size; r=np.hypot(x,z); px=((np.arctan2(x,z)/(2*np.pi)+.5)%1)*(W-1); py=(np.arctan2(h,r)/np.pi+.5)*(H-1)
i=px.astype(int); j=py.astype(int); fx=(px-i)[...,None]; fy=(py-j)[...,None]; i2=(i+1)%W; j2=np.minimum(j+1,H-1)
t=(im[j,i]*(1-fx)+im[j,i2]*fx)*(1-fy)+(im[j2,i]*(1-fx)+im[j2,i2]*fx)*fy
# even light
from PIL import ImageFilter
def blur(a,s): return np.stack([np.asarray(Image.fromarray(a[...,k]).resize((M//8,M//8),Image.BILINEAR).filter(ImageFilter.GaussianBlur(s/8)) .resize((M,M),Image.BICUBIC)) for k in range(3)],-1) if False else np.stack([np.asarray(Image.fromarray(np.clip(a[...,k],0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(s))).astype(np.float32) for k in range(3)],-1)
t=t/np.maximum(blur(t,90),1)*t.mean((0,1))
w=np.linspace(0,1,m)[None,:,None]; t[:,:m]=t[:,:m]*w+t[:,N:]*(1-w); t=t[:,:N]; w=w.transpose(1,0,2); t[:m]=t[:m]*w+t[N:]*(1-w); t=t[:N]
Image.fromarray(np.clip(t,0,255).astype(np.uint8)).save(out); print(out,t.mean((0,1)))
