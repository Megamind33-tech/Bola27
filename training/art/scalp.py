# python3 art/scalp.py (in training/), once, after more.py: man 31 was photographed in a woollen cap. His picture gets the scalp of man 6, whose skull he has, in the colour of his own skin. The dirt on his cheeks goes too.
import numpy as np
from PIL import Image,ImageFilter
A='assets/men/';st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def tile(im,cols,k):n=im.width//cols;return (k%cols*n,k//cols*n,k%cols*n+n,k//cols*n+n)
hc,hn,mc,mn=(Image.open(A+f) for f in('heads_color.jpg','heads_normal.jpg','more_color.jpg','more_normal.jpg'))
a=np.asarray(mc.crop(tile(mc,4,7))).astype(float);b=np.asarray(hc.crop(tile(hc,6,6))).astype(float);n=len(a);v,u=np.mgrid[0:n,0:n]/n
m=lambda x:np.median(x[(v>.33)&(v<.36)&(abs(u-.5)>.06)&(abs(u-.5)<.10)],0);tone=m(a)/m(b) # cheeks
r6=np.asarray(hn.crop(tile(hn,6,6)).resize((n,n))).astype(float);grow=r6[...,2:]/255
half=np.interp(v,[0,.195,.215,.24,.27,.36,.42,1],[-.05,-.05,.10,.19,.235,.275,.34,.34]);w=(st(-.018,.018,abs(u-.5)-half)*(1-st(.46,.51,v)))[...,None] # all but his face, his beard and his neck
soft=lambda x:np.asarray(Image.fromarray(x.clip(0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(n*.011))).astype(float)
clean=(st(.17,.20,v)*(1-st(.37,.41,v))*(1-st(.23,.27,abs(u-.5))))[...,None]*.9;a=a*(1+clean*((soft(b)*tone+4)/(soft(a)+4)-1)) # the dirt he was photographed with
new=a*(1-w)+np.clip(b*(tone*(1-grow)+grow),0,255)*w
print('wool left, share of grey points above the ears',((new[...,0]-new[...,2])/np.maximum(new[...,0],8)<.14)[int(.1*n):int(.3*n)].mean().round(3))
def put(im,cols,k,x,f):
    q=im.quantization;o=im.copy();t=tile(im,cols,k);o.paste(Image.fromarray(x.clip(0,255).round().astype(np.uint8)).resize((t[2]-t[0],)*2),t[:2]);o.save(A+f,qtables=q,subsampling=0)
an=np.asarray(mn.crop(tile(mn,4,7)).resize((n,n))).astype(float);put(mc,4,7,new,'more_color.jpg');put(mn,4,7,an*(1-w)+r6*w,'more_normal.jpg')
