import sys
src=open('athlete.py').read();exec(src[:src.index("def load(p")])
i=int(sys.argv[-1]);HEADS=['Professions/Sports_Male_02','Professions/Sports_Male_03','Professions/Sports_Male_01','Professions/Sports_Male_04']+['Adults/Male_Adult_'+x for x in('12','04','07','10','11','16','20','01')]
h=HEADS[i];n=h.split('/')[1];bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=f'{RB}{h}/Export/{n}_facial.fbx')
o=[o for o in bpy.context.scene.objects if o.type=='MESH'][0];K=o.data.shape_keys.key_blocks;M=np.array(o.matrix_world.to_3x3());get=lambda k:np.array([v.co for v in k.data]);b=get(K[0]);D={'_base':fz(np.array([o.matrix_world@v.co for v in o.data.vertices]))}
for k in K:
    if k.name[:3] in('AK_','AU_'):D[k.name]=fz((get(k)-b)@M.T).astype('f4')
np.savez_compressed(f'out/fk_{i}.npz',**D);print('ok',i,len(D),len(b))
