# Shared: painting triangles into a texture, wrapping one head on another, noise in space.
import numpy as np,json,struct
from scipy.ndimage import gaussian_filter,map_coordinates,distance_transform_edt
def raster(uv,n):
    """for every texel the triangle that covers it and where in it"""
    T=np.full((n,n),-1,np.int32);B=np.zeros((n,n,3),np.float32);p=uv*[n,-n]+[0,n]-.5
    for i,t in enumerate(p):
        a,b=np.floor(t.min(0)).astype(int),np.ceil(t.max(0)).astype(int);x0,y0=max(a[0],0),max(a[1],0);x1,y1=min(b[0],n-1),min(b[1],n-1)
        if x1<x0 or y1<y0:continue
        x,y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1));e,f=t[1]-t[0],t[2]-t[0];d=e[0]*f[1]-e[1]*f[0]
        if abs(d)<1e-12:continue
        u=((x-t[0,0])*f[1]-(y-t[0,1])*f[0])/d;v=((y-t[0,1])*e[0]-(x-t[0,0])*e[1])/d;k=(u>=-.02)&(v>=-.02)&(u+v<=1.02);T[y[k],x[k]]=i;B[y[k],x[k]]=np.stack([1-u-v,u,v],-1)[k]
    return T,B
def pull(T,B,tri,A): # a value of the points, over the texture
    k=T>=0;o=np.zeros(T.shape+A.shape[1:],np.float32);t=tri[T[k]];w=B[k];o[k]=(A[t]*w.reshape(w.shape+(1,)*(A.ndim-1))).sum(1);return o
def pad(img,k): # colours run on past the edge of the layout
    i=distance_transform_edt(~k,return_distances=False,return_indices=True);return img[i[0],i[1]]
class Noise:
    def __init__(s,seed=1,n=48):s.g=np.random.default_rng(seed).normal(size=(n,n,n)).astype(np.float32);s.n=n
    def __call__(s,P,size):return map_coordinates(s.g,np.moveaxis(P/size+s.n*7.3,-1,0),order=1,mode='grid-wrap')
    def fbm(s,P,size,o=4):return sum(s(P+k*.37,size/2**k)/2**k for k in range(o))/1.2
def look(img,xy,n=None): # bilinear, xy in texels
    c=[xy[...,1],xy[...,0]];return np.stack([map_coordinates(img[...,i],c,order=1,mode='nearest') for i in range(img.shape[-1])],-1) if img.ndim==3 else map_coordinates(img,c,order=1,mode='nearest')
def glb(p):
    b=open(p,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);b=b[28+n:];ty={5126:np.float32,5123:np.uint16,5125:np.uint32}
    def acc(i):a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];c=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4)[a['type']];return np.frombuffer(b,ty[a['componentType']],a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
    q=j['meshes'][0]['primitives'][0];return acc(q['attributes']['POSITION']).astype(float),acc(q['attributes']['TEXCOORD_0']).astype(float),acc(q['indices']).reshape(-1,3).astype(int)
