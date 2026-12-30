# The same places on our face and on the scan of a real one.
import numpy as np
from bake import raster,pull
PX=dict(eoB=(303,497),eiB=(398,515),eiA=(517,515),eoA=(612,497),upB=(350,478),upA=(565,478),loB=(350,520),loA=(565,520),tip=(455,604),sept=(455,641),wB=(384,612),wA=(527,610),mB=(372,738),mA=(549,738),ul=(455,690),ll=(458,784),gla=(456,470),earB=(206,575),earA=(699,575),topB=(185,480),topA=(716,480),lobB=(192,660),lobA=(714,655))
OLD=dict(eoA=(1708,958),eiA=(1722,1012),eiB=(1722,1108),eoB=(1708,1165),upA=(1701,980),upB=(1701,1137),loA=(1727,985),loB=(1727,1132),tip=(1778,1058),sept=(1822,1058),wA=(1800,1018),wB=(1800,1098),mA=(1860,1012),mB=(1860,1108),ul=(1836,1058),ll=(1898,1058),gla=(1690,1058),earA=(1745,776),earB=(1745,1344))
def front(V,x,y,r=.004): # the foremost point there
    k=np.where((abs(V[:,0]-x)<r)&(abs(V[:,1]-y)<r))[0];return V[k[V[k,2].argmax()]]
def marks(V,tri,tuv,UV,SV):
    P=pull(*raster(UV[tuv],2048),tri,V);our={k:P[y,x].astype(float) for k,(x,y) in OLD.items()};scan={}
    for k,(px,py) in PX.items():
        x,y=(px/900-.5)*.30,1.68+(.5-py/900)*.30
        if k[:3] in('ear','top','lob'):q=np.where((abs(SV[:,0]-x)<.004)&(abs(SV[:,1]-y)<.004)&(SV[:,2]>-.06))[0];q=SV[q[SV[q,2].argmax()]];scan[k]=q
        else:q=front(SV,x,y);scan[k]=np.array([x,y,q[2]])
    ear=V[(abs(V[:,0])>.0735)&(V[:,1]>1.60)&(V[:,1]<1.71)]
    for s,n in((1,'A'),(-1,'B')): # the ear: top, lobe, front, back
        for q,o,r in(('top',(.075,1.6930,.0445),(.088,1.676,-.004)),('lob',(.066,1.6350,.057),(.080,1.608,.0)),('fro',(.069,1.6550,.0625),(.079,1.638,.024)),('bac',(.079,1.6680,.029),(.095,1.646,-.026))):our[q+n]=np.array(o)*[s,1,1];scan[q+n]=np.array(r)*[s,1,1]
    def chin(M,lip): # the point of the chin, and the turn under the jaw
        q=M[(abs(M[:,0])<.005)&(M[:,1]<lip-.012)&(M[:,1]>lip-.055)];q=q[q[:,2]>q[:,2].max()-.03];return q[q[:,2].argmax()]
    our['chin']=chin(V,our['ll'][1]);scan['chin']=chin(SV,scan['ll'][1])
    for s,n in((1,'A'),(-1,'B')):
        our['brow'+n]=front(V,s*.030,our['gla'][1]+.0145,.006);scan['brow'+n]=front(SV,s*.0385,1.68+(.5-425/900)*.30)
        our['temp'+n]=front(V,s*.045,our['gla'][1]+.035,.007);scan['temp'+n]=front(SV,s*.052,1.68+(.5-372/900)*.30)
        our['chk'+n]=front(V,s*.045,our['tip'][1],.007);scan['chk'+n]=front(SV,s*.056,scan['tip'][1])
        our['jaw'+n]=front(V,s*.045,our['mA'][1]-.008,.007);scan['jaw'+n]=front(SV,s*.060,scan['mA'][1]-.008)
    our['fore']=front(V,0,our['gla'][1]+.04,.008);scan['fore']=front(SV,0,1.68+(.5-335/900)*.30)
    our['line']=front(V,0,our['gla'][1]+.047,.006);scan['line']=front(SV,0,scan['gla'][1]+.058)
    for s,n in((1,'A'),(-1,'B')):our['line'+n]=front(V,s*.035,our['gla'][1]+.045,.006);scan['line'+n]=front(SV,s*.042,scan['gla'][1]+.053)
    our['neck']=front(V,0,our['chin'][1]-.075,.008);scan['neck']=front(SV,0,scan['chin'][1]-.05)
    for q in('earA','earB'):our.pop(q);scan.pop(q)
    for q in():print('  %-5s ours %s real %s'%(q,our[q].round(3),scan[q].round(3)))
    return our,scan
