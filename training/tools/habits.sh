#!/bin/bash
# seconds seeds [habits...] : every habit of the rivals side by side, per minute of play; the lines show whether a habit can be told from the others.
cd "$(dirname "$0")/.."; export G=${WORK:-/tmp/bola27}/godot O=$(mktemp -d) T=$1; n=$2; shift 2; H=${@:-none wings wall break solo far hunt lock hard}
for s in $(seq $n); do for h in $H; do echo $h $s; done; done | xargs -P4 -L1 bash -c 'timeout 170 $G --headless --fixed-fps 60 --path . -s res://tools/habits.gd -- $0 $T $1 2>&1 | grep -E "^HABIT|SCRIPT ERROR" -A2 | grep -E "HABIT|SCRIPT|at:" > $O/$0.$1'
python3 -I - $O $T $n $H <<'P'
import sys,json,glob
O,T,n,H=sys.argv[1],float(sys.argv[2]),int(sys.argv[3]),sys.argv[4:]
print(f"{'':6} {'has ball':>8} {'passes':>6} {'returned':>8} {'wide':>5} {'star':>5} {'gains 3s':>8} {'won in 5s':>9} {'near ball':>9} {'their depth':>11} {'slides':>6} {'fouls':>5} {'shots':>5} {'far':>4} {'goals':>9}")
for h in H:
    r=[]
    for s in range(1,n+1):
        t=open(f'{O}/{h}.{s}').read()
        if 'SCRIPT' in t or not t: print(h,s,t[:300]); continue
        r.append(json.loads(t.split(' ',2)[2].split('\n')[0]))
    if not r: continue
    S=lambda k:sum(x[k] for x in r); m=len(r)*T/60; f=[v for x in r for v in x['fast']]; c=max(S('have'),1); d=max(S('nears'),1)
    print(f"{h:6} {100*S('have')/(S('have')+d):7.0f}% {S('passes')/m:6.1f} {100*S('back')/max(S('passes'),1):7.0f}% {100*S('wide')/c:4.0f}% {100*S('star')/c:4.0f}% {sum(f)/max(len(f),1):8.1f} {100*S('quick')/max(S('won'),1):8.0f}% {S('near')/d:9.2f} {S('deep')/d:11.1f} {S('slides')/m:6.2f} {sum(x['fouls'][1] for x in r)/m:5.2f} {S('shots')/m:5.1f} {100*S('far')/max(S('shots'),1):3.0f}% {sum(x['score'][1] for x in r)}:{sum(x['score'][0] for x in r):<4}")
P
