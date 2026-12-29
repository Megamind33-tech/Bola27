import sys,numpy as np,bpy
f=sys.argv[-1];n=f.split('/')[-1][3:-4]
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=f);sc=bpy.context.scene;a=[o for o in sc.objects if o.type=='ARMATURE'][0]
if 'list' in sys.argv: print([ (b.name,b.parent.name if b.parent else '') for b in a.data.bones]);print(a.animation_data.action.frame_range,sc.render.fps,a.matrix_world);sys.exit()
B=[b.name for b in a.data.bones if not any(x in b.name for x in ('Digit','humb','ndex','iddle','ing','inky','ittle','ace'))];M=np.array(a.matrix_world);C=np.array([[1,0,0],[0,0,1],[0,-1,0.]])
def rot(m): u,_,v=np.linalg.svd(m[:3,:3]);return u@v
rest={b:np.array(a.data.bones[b].matrix_local) for b in B};R0=np.stack([C@rot(M@rest[b]) for b in B]);P0=np.stack([C@(M@rest[b])[:3,3] for b in B])
f0,f1=[int(round(x)) for x in a.animation_data.action.frame_range];S=[];P=[]
for k in range(f0,f1+1):
    sc.frame_set(k);mm=[M@np.array(a.pose.bones[b].matrix) for b in B];S.append([C@rot(m)@R0[i].T for i,m in enumerate(mm)]);P.append([C@m[:3,3] for m in mm])
np.savez_compressed('out/rk_'+n+'.npz',B=B,S=np.array(S),P=np.array(P),P0=P0,fps=sc.render.fps);h=np.array(P)[:,0];print(n,len(S),'frames @',sc.render.fps,'hip y %.2f-%.2f'%(h[:,1].min(),h[:,1].max()),'path x %.2f..%.2f z %.2f..%.2f'%(h[:,0].min(),h[:,0].max(),h[:,2].min(),h[:,2].max()))
