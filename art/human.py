# Builds an original athletic footballer from CC0 MakeHuman parts. Units: metres, y up, facing +z.
import numpy as np, json, os
D='mh/'
def obj(p,groups=None):
    v,vt,f,ft,g=[],[],[],[],[];cur=''
    for l in open(p,errors='ignore'):
        t=l.split()
        if not t:continue
        if t[0]=='v':v.append([float(x) for x in t[1:4]])
        elif t[0]=='vt':vt.append([float(x) for x in t[1:3]])
        elif t[0]=='g':cur=l[2:].strip()
        elif t[0]=='f':
            q=[x.split('/') for x in t[1:]];f.append([int(x[0])-1 for x in q]);ft.append([int(x[1])-1 if len(x)>1 and x[1] else 0 for x in q]);g.append(cur)
    return np.array(v),np.array(vt) if vt else np.zeros((1,2)),f,ft,g
BV,BT,BF,BFT,BG=obj(D+'base.obj')
def target(n):
    d=np.zeros_like(BV)
    for l in open(f'{D}tg/{n}.target'):
        if l[0]!='#' and l.strip():a=l.split();d[int(a[0])]=[float(x) for x in a[1:4]]
    return d
def person(race,muscle=.75,lean=.55,height=.25,ideal=.5):
    v=BV.copy()
    for k,w in race.items():v+=w*target(k+'-male-young')
    U='universal-male-young-'
    for m,mw in(('averagemuscle',1-muscle),('maxmuscle',muscle)):
        for a,aw in(('minweight',lean),('averageweight',1-lean)):v+=mw*aw*target(f'{U}{m}-{a}')
    v+=height*target('male-young-maxmuscle-averageweight-maxheight')+ideal*target('male-young-maxmuscle-averageweight-idealproportions')
    return v
def fit(path,V):
    s=np.ones(3);rows=[];mode=0;ob=None;mat=None;dele=[]
    for l in open(path,errors='ignore'):
        t=l.split()
        if not t or t[0][0]=='#':continue
        if t[0] in('x_scale','y_scale','z_scale'):i='xyz'.index(t[0][0]);s[i]=abs(V[int(t[1])][i]-V[int(t[2])][i])/float(t[3])
        elif t[0]=='obj_file':ob=t[1]
        elif t[0]=='material':mat=t[1]
        elif t[0]=='verts':mode=1
        elif t[0]=='delete_verts':mode=2
        elif mode==1 and t[0].lstrip('-').isdigit():
            if len(t)==1:rows.append(V[int(t[0])])
            else:
                a=[int(x) for x in t[:3]];w=[float(x) for x in t[3:6]];o=np.array([float(x) for x in t[6:9]]) if len(t)>8 else np.zeros(3);rows.append(w[0]*V[a[0]]+w[1]*V[a[1]]+w[2]*V[a[2]]+o*s)
    v,vt,f,ft,g=obj(os.path.join(os.path.dirname(path),ob));r=np.array(rows);assert len(r)==len(v),(len(r),len(v));return r,vt,f,ft
SK=json.load(open(D+'default.mhskel'));WT=json.load(open(D+'default_weights.mhw'))['weights']
