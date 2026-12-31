# adds up the lines of tools/easy.gd: python3 easy.py files
import sys,json,collections
B=collections.defaultdict(collections.Counter);S=collections.Counter();n=0;score=[0,0];play=mine=box=0;sh=[0,0];sv=0;fr=[]
for f in sys.argv[1:]:
    for l in open(f):
        if not l.startswith('EASY'): continue
        d=json.loads(l[5:]);n+=1;S.update(d['shot']);score=[x+y for x,y in zip(score,d['score'])];play+=d['play'];mine+=d['mine'];box+=d['box'];sh=[x+y for x,y in zip(sh,d['shots'])];sv+=d['saves'];fr+=d['from']
        for k,v in d['balls'].items(): B[k].update(v)
print('%d matches, %.0f min of play, ball ours %d%%, within 20 m of goal with it %.0f s'%(n,play/3600,100*mine/play,box/60))
for k,v in B.items():
    t=sum(v.values()) or 1; print('  %-8s %3d: to a mate %d%%, theirs %d%%, OUT %d%%, lost before the kick %d%%'%(k,t,*(100*v[x]/t for x in ('mate','theirs','out','robbed'))))
print('  shots asked %d, struck %d, saved %d, goals %d : %d | all shots %s | from %s m'%(S['asked'],S['struck'],sv,*score,sh,sorted(int(x) for x in fr)))
