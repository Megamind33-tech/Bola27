from bvh import *;import sys,json,glob
out={}
for f in ['09_01','09_02','09_03','09_05','09_08','16_35','16_36','16_55','35_17','35_22','02_03','16_48','16_50']:
    m=load(f'mh/mc/{f}.bvh');P=lambda n:m['P'][:,m['ix'][n]];hip=P('Hips');v=vel(hip);sp=np.hypot(v[:,0],v[:,2]);mid=slice(15,-15)
    fl=min(P('LeftToeBase')[:,1].min(),P('RightToeBase')[:,1].min());r={'speed':sp[mid].mean()};ct=[];st=[]
    for s in('Left','Right'):
        t=P(s+'ToeBase');tv=np.linalg.norm(vel(t),axis=1);c=(t[:,1]<np.percentile(t[:,1],2)+.035);e=np.diff(c.astype(int));a=np.where(e==1)[0];b=np.where(e==-1)[0]
        for x in a:
            y=b[b>x]
            if len(y) and y[0]-x>5:ct.append((y[0]-x)/120);st.append((x,s))
    st.sort();r['contact']=np.mean(ct) if ct else 0
    if len(st)>1:d=[(b[0]-a[0])/120 for a,b in zip(st,st[1:]) if a[1]!=b[1]];r['step_t']=np.mean(d);r['cad']=60/np.mean(d);r['step_len']=r['speed']*np.mean(d)
    up=P('Neck')-hip;d=np.stack([v[:,0]/sp,0*sp,v[:,2]/sp],1);r['lean']=np.degrees(np.arctan2((up*d).sum(1),up[:,1]))[mid].mean()
    sh=P('RightArm')-P('LeftArm');hi=P('RightUpLeg')-P('LeftUpLeg');yaw=lambda q:np.degrees(np.unwrap(np.arctan2(q[:,2],q[:,0])));q=(yaw(sh)-yaw(hi))[mid];r['twist_range']=q.max()-q.min()
    r['elbow']=np.mean([ang(P(s+'Arm'),P(s+'ForeArm'),P(s+'Hand'))[mid].mean() for s in('Left','Right')]);r['knee_min']=min(ang(P(s+'UpLeg'),P(s+'Leg'),P(s+'Foot'))[mid].min() for s in('Left','Right'))
    r['bob']=np.ptp(smooth(hip[:,1:2],5)[mid]);out[f]=r;print(f,{k:round(float(x),2) for k,x in r.items()})
for f in ['10_01','10_02','10_03','10_05','10_06','11_01']:
    m=load(f'mh/mc/{f}.bvh');P=lambda n:m['P'][:,m['ix'][n]];tv={s:np.linalg.norm(vel(P(s+'ToeBase')),axis=1) for s in('Left','Right')};s=max(tv,key=lambda x:tv[x][20:-20].max());o='Left' if s=='Right' else 'Right';i=20+int(tv[s][20:-20].argmax())
    k=ang(P(s+'UpLeg'),P(s+'Leg'),P(s+'Foot'));ks=ang(P(o+'UpLeg'),P(o+'Leg'),P(o+'Foot'));hip=P('Hips');v=vel(hip);a=i-40
    d=vel(P(s+'ToeBase'))[i];d[1]=0;d/=np.linalg.norm(d);up=P('Neck')[i]-hip[i];side=np.cross(d,[0,1,0])
    kv=np.gradient(smooth(k[:,None],5)[:,0])*120;fl=P(o+'ToeBase')[max(0,i-60):i+30,1].min();c=(np.linalg.norm(vel(P(o+'ToeBase')),axis=1)<1.0)&(P(o+'ToeBase')[:,1]<fl+.05);j=i
    while j>0 and c[j-1]:j-=1
    e=i
    while e<m['n']-1 and c[e+1]:e+=1
    foot=P(s+'ToeBase')[i];pl=P(o+'ToeBase')[i];hi=P('RightUpLeg')-P('LeftUpLeg');y=np.degrees(np.unwrap(np.arctan2(hi[:,2],hi[:,0])))
    r=dict(frame=i,foot=s,toe_speed=tv[s][i],knee_kick=k[i],knee_min_back=k[max(0,i-40):i].min(),knee_vel=kv[max(0,i-10):i+8].max(),knee_support=ks[i],lean_back=-np.degrees(np.arctan2((up*d).sum(),up[1])),lean_side=np.degrees(np.arctan2((up*side).sum(),up[1])),plant_before=(i-j)/120,plant_after=(e-i)/120,plant_fwd=((pl-foot)*d).sum(),plant_side=abs(((pl-foot)*side).sum()),run_speed=np.linalg.norm(v[max(0,i-60),[0,2]]),pelvis_turn=abs(y[min(i+12,m['n']-1)]-y[max(0,i-24)]),follow_h=P(s+'ToeBase')[i:i+60,1].max()-fl)
    out[f]=r;print(f,{q:(round(float(x),2) if not isinstance(x,str) else x) for q,x in r.items()})
json.dump(out,open('out/measure.json','w'),default=float,indent=1)
