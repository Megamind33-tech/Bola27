# Reads Rocketbox clips onto the 23 game bones: rotation from the rest pose, and hip position.
import sys,glob,numpy as np;sys.argv=['x'];exec(open('athlete.py').read().split('body,BB=')[0])
O=['Pelvis','Spine','Spine2','Neck','Head']
def bone(n):
    b=n[:-2] if n[-2:] in('.L','.R') else n;s=n[-1]+' ' if b!=n else '';return 'Bip01 '+s+{'hips':'Pelvis','spine':'Spine','chest':'Spine2','neck':'Neck','head':'Head','clav':'Clavicle','uparm':'UpperArm','loarm':'Forearm','hand':'Hand','thigh':'Thigh','shin':'Calf','foot':'Foot','toe':'Toe0'}[b]
_,B0=load('Professions/Sports_Male_02');a0=[o for o in bpy.context.scene.objects if o.type=='ARMATURE'][0]
C=np.array([[1,0,0],[0,0,1],[0,-1,0.]]);nr=lambda M:np.linalg.qr(M)[0]*np.sign(np.diag(np.linalg.qr(M)[1]))
R0={n:C@nr(np.array((a0.matrix_world@a0.data.bones[bone(n)].matrix_local).to_3x3())) for n in BN}
out={}
for f in sorted(glob.glob('/home/user/microsoft/microsoft-rocketbox/Assets/Animations/*/m_*.fbx')):
    n=f.split('/')[-1][:-8];bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=f);sc=bpy.context.scene;a=[o for o in sc.objects if o.type=='ARMATURE'][0]
    ac_=a.animation_data.action;f0,f1=[int(round(x)) for x in ac_.frame_range];fps=sc.render.fps/sc.render.fps_base;S=[];P=[];T=[]
    for k in range(f0,f1+1):
        sc.frame_set(k);M=a.matrix_world;S.append([C@nr(np.array((M@a.pose.bones[bone(b)].matrix).to_3x3()))@R0[b].T for b in BN]);P.append([fz(np.array(M@a.pose.bones[bone(b)].head)) for b in BN])
    S=np.array(S);P=np.array(P);h=P[:,0];d=h[-1]-h[0];L=P[:,IX['foot.L']];R=P[:,IX['foot.R']];out[n+'_S']=S;out[n+'_P']=P;out[n+'_fps']=fps
    print(n,'frames',len(S),'fps',fps,'len %.2f'%((len(S)-1)/fps),'move',d.round(2),'speed %.2f'%(np.hypot(d[0],d[2])/((len(S)-1)/fps)),'hip %.2f-%.2f'%(h[:,1].min(),h[:,1].max()),'foot min %.3f'%min(L[:,1].min(),R[:,1].min()),'width %.2f'%np.abs((L-R)[:,0]).mean(),'loop err %.1f'%np.degrees(np.arccos(np.clip((np.einsum('bij,bij->b',S[0],S[-1])-1)/2,-1,1))).mean())
np.savez_compressed('out/rb.npz',**out)
