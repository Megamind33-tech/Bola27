import bpy,numpy as np,json
A='/tmp/claude-0/s/111391841830/scratchpad/art/';P='/home/user/Bola27/game/assets/';J=json.load(open(P+'light.json'))
from PIL import Image
for n in('sky','sky_night'):
    i=bpy.data.images.load(A+f'old/{n}.exr');w,h=i.size;a=np.empty(w*h*4,'f4');i.pixels.foreach_get(a);a=a.reshape(h,w,4)[::-1,:,:3];g=1.;b=a if 'night' in n else 1-np.exp(-a*1.15);b=np.where((b:=b.clip(0,1))<.0031308,b*12.92,1.055*b**(1/2.4)-.055);Image.fromarray((b*255+np.random.default_rng(1).random(b.shape)).clip(0,255).astype('u1')).resize((2048,1024),Image.LANCZOS).save(P+f'textures/{n}.jpg',quality=94);(J['night'] if 'night' in n else J)['sky_gain']=g;print(n,(w,h),g)
json.dump(J,open(P+'light.json','w'))
