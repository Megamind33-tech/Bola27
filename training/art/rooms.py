# The rooms of a career: one look out of each of ten photographed rooms (Poly Haven, CC0, 360-degree pictures), softly out of focus as behind somebody a camera looks at.
# python rooms.py <folder with the pictures> <assets/rooms>
import sys,numpy as np
from PIL import Image,ImageFilter
Image.MAX_IMAGE_PIXELS=None
ROOMS=dict(office=('poly_haven_studio',45,0,56,2.2),club=('lythwood_lounge',45,0,56,2.0),cafe=('comfy_cafe',110,0,56,2.2),garage=('parking_garage',0,0,58,1.6),gym=('gym_01',180,0,56,2.0),locker=('newman_locker_room',225,0,58,1.8),clinic=('hospital_room',0,-4,58,1.8),dinner=('warm_restaurant_night',0,0,56,2.4),home=('relax_inn_seaview_suite',225,-3,58,1.8),lounge=('aft_lounge',0,0,56,2.0))
W,H=1680,760
def view(a,yaw,pitch,hfov,w,h):
    f=.5*w/np.tan(np.radians(hfov)/2);x,y=np.meshgrid(np.arange(w)-w/2+.5,h/2-np.arange(h)-.5);d=np.stack([x,y,np.full_like(x,f)],-1).astype(np.float64);d/=np.linalg.norm(d,axis=-1,keepdims=True);p=np.radians(pitch);c,s=np.cos(p),np.sin(p);d=np.stack([d[...,0],d[...,1]*c+d[...,2]*s,-d[...,1]*s+d[...,2]*c],-1)
    lon=np.arctan2(d[...,0],d[...,2])+np.radians(yaw);lat=np.arcsin(np.clip(d[...,1],-1,1));u=(lon/(2*np.pi))%1*a.shape[1]-.5;v=np.clip((.5-lat/np.pi)*a.shape[0]-.5,0,a.shape[0]-1.001);x0=np.floor(u).astype(int);y0=np.floor(v).astype(int);fx=(u-x0)[...,None];fy=(v-y0)[...,None];g=lambda yy,xx:a[yy,xx%a.shape[1]].astype(np.float32);return (g(y0,x0)*(1-fx)+g(y0,x0+1)*fx)*(1-fy)+(g(y0+1,x0)*(1-fx)+g(y0+1,x0+1)*fx)*fy
if __name__=='__main__':
    only=sys.argv[3:]
    for n,(f,yaw,pitch,fov,soft) in ROOMS.items():
        if only and n not in only:continue
        a=np.asarray(Image.open(f'{sys.argv[1]}/{f}.jpg').convert('RGB').resize((6144,3072),Image.LANCZOS));v=view(a,yaw,pitch,fov,W,H);im=Image.fromarray(np.clip(v,0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(soft*2.3));im.save(f'{sys.argv[2]}/{n}.jpg',quality=84);print(n,np.asarray(im).mean((0,1)).round())
