# Encode baked data and textures for the game.
import numpy as np,json,shutil,random,os
from PIL import Image
from build import seat_col,NB,BAY,UPP
G='/home/user/Bola27/game/assets/';rng=random.Random(27)
import struct
from stand import *
def name_materials(n): # the exporter drops slot names, so write them back in slot order
    if n in('ball','blades'):shutil.copy(f'g/{n}.glb',G+f'models/{n}.glb');return
    m={'bay':lambda:bay(0)[0],'bay_vom':lambda:bay(1)[0],'board':board,'dugout':dugout,'end':end}.get(n,lambda:seat(int(n[-1])))().mats
    d=open(f'g/{n}.glb','rb').read();L=struct.unpack('<I',d[12:16])[0];j=json.loads(d[20:20+L]);p=j['meshes'][0]['primitives'];assert len(p)==len(m),(n,len(p),len(m))
    j['materials']=[{'name':x} for x in m]
    for i,q in enumerate(p):q['material']=i
    t=json.dumps(j,separators=(',',':')).encode();t+=b' '*(-len(t)%4);r=d[20+L:]
    open(G+f'models/{n}.glb','wb').write(struct.pack('<4sII',b'glTF',2,20+len(t)+len(r))+struct.pack('<I4s',len(t),b'JSON')+t+r)
sv=lambda a,n:Image.fromarray((np.clip(a,0,1)*255+.5).astype('u1')).save(G+'textures/'+n)
for v,n in((0,'bay'),(1,'bay_vom'),('n0','bay_night'),('n1','bay_vom_night')):
    a=np.load(f'g/lm{v}.npy' if v in(0,1) else f'g/nlm{v[1]}.npy').astype('f4');sv(np.sqrt(np.clip(a,0,4)/4),f'light_{n}.png')
srgb=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.clip(c,1e-6,1)**(1/2.4)-.055)
sv(srgb(np.load('g/turf.npy')),'turf.png')
S=[json.load(open(f'g/seats{v}.json')) for v in(0,1)];out=[]
Q=[json.load(open(f'g/nseats{v}.json')) for v in(0,1)]
for i in range(NB):
    X=-NB*BAY/2+i*BAY;row=[]
    for (x,y,z,r,k,*l),q in zip(S[i%2],Q[i%2]):
        c=seat_col(X+x,r,z>UPP['z0']-.01,rng);row.append([round(t,4) for t in(X+x,z,-y,rng.gauss(0,.012),rng.gauss(0,.008),*c,*l,*q[5:])])
    out.append(row)
json.dump(out,open(G+'seats.json','w'),separators=(',',':'))
for n in('tread','wall','cast'):
    for s in('col','nor'):Image.open(f'src/{n}_{s}.jpg').convert('RGB').resize((1024,1024),3).save(G+f'textures/{n}_{s}.jpg',quality=93)
for f in('ball_col.png','ball_nor.png','ball_orm.png','ads.png'):shutil.copy('src/'+f,G+'textures/'+f)
for f in os.listdir('g'):
    if f.endswith('.glb') and f!='ball_lod1.glb':name_materials(f[:-4])
# tileable cloud noise
r=np.random.default_rng(3);f=np.fft.fftfreq(512)*512;k=np.hypot(*np.meshgrid(f,f));k[0,0]=1
n=np.fft.ifft2(np.fft.fft2(r.normal(size=(512,512)))*k**-1.35*(k>1.5)).real;n=(n-n.mean())/n.std();sv(np.repeat((.5+n*.2)[...,None],3,2),'stain.png')
# sky rolled so its sun matches the bake
import bpy
L=json.load(open('g/light.json'));L['night']=dict(sun=[1.05,1.02,.95],sky=[.40,.40,.41]);json.dump(L,open(G+'light.json','w'))
i=bpy.data.images.load(os.path.abspath('src/sky.hdr'));w,h=i.size;a=np.empty(w*h*4,'f4');i.pixels.foreach_get(a);a=a.reshape(h,w,4)
want=np.arctan2(-.4384,-.5091)/(2*np.pi)+.5;a=np.roll(a,int(round((want-L['u'])*w)),1);a=np.minimum(a,12)
a=a.reshape(h//2,2,w//2,2,4).mean((1,3));o=bpy.data.images.new('s',w//2,h//2,float_buffer=True);o.pixels.foreach_set(a.ravel().astype('f4'))
s=bpy.context.scene.render.image_settings;s.file_format='OPEN_EXR';s.color_mode='RGB';s.color_depth='16';s.exr_codec='ZIP';o.save_render(G+'textures/sky.exr')
lum=a[...,:3].sum(-1);el=np.linspace(-1,1,h//2)[:,None];cl=np.clip(lum/2.2,0,1.6)*np.clip(el*2.2+.25,.12,1) # moonlit cloud deck from the same sky
b=np.ones_like(a);b[...,:3]=(cl[...,None]**1.35)*np.array([.020,.030,.066])+np.exp(-np.clip(el,0,1)*7)[...,None]*np.array([.030,.032,.045])+.0015;o.pixels.foreach_set(b.ravel().astype('f4'));o.save_render(G+'textures/sky_night.exr')
c=Image.open('out/crowd.png');q=np.asarray(c).astype('f4')/255;al=q[...,3:];rgb=q[...,:3]/np.maximum(al,.02)
from scipy.ndimage import distance_transform_edt
ii=distance_transform_edt(al[...,0]<.6,return_distances=False,return_indices=True);rgb=rgb[ii[0],ii[1]];Image.fromarray((np.clip(np.concatenate([rgb,al],-1),0,1)*255).astype('u1')).save(G+'textures/crowd.png')
sv(np.repeat(np.full((256,256,1),.1),3,2)*0+np.array([.02,.09,.055]),'../../icon.png')
