# Deals the heads out again so that team-mates look like different men. python3 art/apart.py
# Each man keeps the family of heads and the depth of skin he had; within that family the best men choose first, and always take the scan, then the haircut, least used in their squad.
import json,random
P='game/data/clubs.json';raw=open(P).read();D=json.loads(raw)
FAIR=[0,2,3,6,8,9,10,11,12,14,15,18,20,21,22];DARK=[12,14,15,18,22,4,16];NORTH=[6,18,2,0,10,12];EAST=[7,19]
def family(m):
    n,t=m['look']
    if t<.62:return DARK
    if n in EAST:return EAST
    if m['nation'] in('Morocco','Algeria','Tunisia','Egypt','Libya'):return NORTH
    return FAIR if n in FAIR else [n]
def xi(c):
    r=sorted(c['men'],key=lambda m:-m['all']);keep=[m for m in r if m['pos']=='GK'][:1];return keep+[m for m in r if m['pos']!='GK'][:10],r
def twins(ms):return len(ms)-len({m['look'][0]%12 for m in ms})
a=[twins(xi(c)[0]) for c in D['clubs']];sa=[len(c['men'])-len({tuple(m['look']) for m in c['men']}) for c in D['clubs']]
for c in D['clubs']:
    e,r=xi(c);scan={};cut={};g=random.Random('apart'+c['name']);order=e+[m for m in r if m not in e]
    for block in(e,order[len(e):]): # those with the smallest choice go first
        for m in sorted(block,key=lambda m:len({x%12 for x in family(m)})):
            f=family(m);x=min(f,key=lambda x:(scan.get(x%12,0),cut.get(x,0),g.random()));scan[x%12]=scan.get(x%12,0)+1;cut[x]=cut.get(x,0)+1;m['look'][0]=x
b=[twins(xi(c)[0]) for c in D['clubs']]
print('men in the first eleven who start from a head already used: %.2f before, %.2f after (most %d, %d)'%(sum(a)/116,sum(b)/116,max(a),max(b)))
json.dump(D,open(P,'w'),ensure_ascii=False,separators=(',',':') if '": ' not in raw[:200] else None)
