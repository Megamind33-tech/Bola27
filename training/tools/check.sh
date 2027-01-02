#!/bin/bash
# Every check, four at a time, in about two minutes. Prints what fails; everything is kept in $WORK/check.
export WORK=${WORK:-/tmp/bola27}; cd "$(dirname "$0")/.."; export G="$WORK/godot" O="$WORK/check"; rm -rf "$O"; mkdir -p "$O"
[ -x "$G" ] || { echo "run tools/setup.sh first"; exit 1; }
o=$(timeout 40 "$G" --headless --path . --quit-after 60 2>&1 | grep -A3 "SCRIPT ERROR"); [ -z "$o" ] || { echo "$o" | head -20; exit 1; }
one(){ n=$1; s=$2; shift 2; timeout 150 "$G" --headless --fixed-fps 60 --path . -s "res://tools/$s.gd" -- "$@" > "$O/$n.txt" 2>&1; echo "$? $n" >> "$O/ends"; }; export -f one
drawn(){ command -v xvfb-run > /dev/null || { echo "SHADERS not drawn: no screen here"; return; }; mkdir -p "$O/seen"; timeout 110 xvfb-run -a -s "-screen 0 640x288x24" "$G" --rendering-method gl_compatibility --fixed-fps 60 --resolution 640x288 --path . -s res://tools/people.gd -- "$O/seen" estate $1 4 7 2>&1 | grep -E "men against|SHADER ERROR|SCRIPT ERROR"; }; export -f drawn # without a screen no shader is ever compiled, and a broken one would pass
(drawn rain; drawn night) > "$O/drawn.txt" &
xargs -P4 -I{} bash -c 'one {}' <<'L'
acts0 acts_all 0 4
acts1 acts_all 1 4
acts2 acts_all 2 4
acts3 acts_all 3 4
fit_pass fit pass 50 2
fit_keep fit keep 60 3
fit_run fit run 35 1
fit_warm fit warm 60 1
deep_high depth high 1 45
deep_keep depth keep 3 50
air1 airt 1 free
air2 airt 2 free
air3 airt 1 side
air4 airt 1 hard
duel1 duel 1 v
duel2 duel 2 v
duel3 duel 3 v
duel4 duel 4 v
neck5 neck 0.5
neck8 neck 0.88
drag12 dragt 0.12 0.85 150
drag88 dragt 0.88 0.85 150
kicks63 kicks63
drib drib
kwild kwild 1 60
kwild2 kwild 2 30
wild1 wild 1 60
wild2 wild 2 30
wild3 wild 3 45
pals1 pals 60 1 60
pals2 pals 60 2 30
upass upass 1 60 18
ppops ppops 40 1
sticks sticks
trail trail
edge edge
warms warms 110
dm dm 1 60 r 0.88
ankles ankles
shield shield 1 24 let
turns turns 11 90
desk desk
settle settle 5 150 1.25
race race 6
inball inball play 2 45
inball2 inball play 3 45
show show 2 3
frame frame
net net
feel1 feel 1 man 38 1.0
feel2 feel 2 man 38 1.0
feel3 feel 3 man 38 0.5
heard heard 4 90 roof
jumps jumps 80 2
boots boots 75 3
lazy lazy 25 6
pace pace 75 2
skate1 skate 1 50
skate2 skate 5 50
team1 team 60 2 1
rush1 rush 1 60 1.25
spin spin
lobs lobs 1 200 lob
rush2 rush 2 60 1.25
rush3 rush 3 60 1.25
curtain curtain estate
bodies1 bodies 1 45 street
bodies2 bodies 5 45 street
reb rebound 1 70 1.25
reb2 rebound 2 70 1.25
shots1 shots 2 144 1.25
shots2 shots 3 144 1.25
team2 team 60 2 7
team3 team 60 2 21
lift lift
final final
words words
world world
duty duty
road road
back1 back 1 40
back2 back 2 40
meets meets 1 24
turnback turnback 1 18
switch switch 1 30
tricks tricks
ledger1 ledger 1 draws 130
ledger2 ledger 2 draws 130
ledger3 ledger 3 draws 130
ledger4 ledger 4 draws 130
ledger5 ledger 5 play 1
ledger6 ledger 6 play 2
cards ledger 7 cards 2
slow1 slow 1 60
slow2 slow 2 60
slow3 slow 3 60
slow4 slow 4 60
universe1 universe 1 10
universe2 universe 2 4
globe1 globe 1 8
globe2 globe 2 8
start_a start roof beach
start_b start estate school
start_c start stadium arena
L
wait
python3 -I - "$O" <<'P'
import glob,re,subprocess,sys
O=sys.argv[1];bad=[];t={f.split('/')[-1][:-4]:open(f,errors='ignore').read() for f in glob.glob(O+'/*.txt')}
for l in open(O+'/ends'):
    c,n=l.split()
    if c!='0':bad.append(f'{n}: ended with {c}')
for n,x in t.items():
    if 'SCRIPT ERROR' in x or 'Parse Error' in x:bad.append(n+': script error')
moves=0;top={}
def most(k,v,w,limit,low=False):
    if k not in top or (v<top[k][0] if low else v>top[k][0]):top[k]=(v,w)
    if (v<limit if low else v>limit):bad.append(f'{k}: {v} (limit {limit}) in {w}')
for n,x in t.items():
    for m in re.finditer(r'^(\S+)\s+under\s+(-?[\d.]+) cm \S+\s+toe\s+([\d.]+)',x,re.M):moves+=1;most("in the grass, cm",-float(m[2]),m[1],4)
    for m in re.finditer(r'in grass cm\s+worst\s+([\d.]+) at (.*?)\s+mean',x):most('in the grass in play, cm',float(m[1]),n+' '+m[2],4.5)
    for m in re.finditer(r'^\S+\s+under.*stretch\s+([\d.]+) cm (.*)',x,re.M):most('stretched, cm',float(m[1]),m[0].split()[0]+' '+m[2],16)
    for m in re.finditer(r'extra jump deg\s+worst\s+([\d.]+) at (.*?)\s+mean',x):most('joint jump, degrees',float(m[1]),n+' '+m[2],30)
    for m in re.finditer(r'^SQ\s+(\d+)% (.*)',x,re.M):most('squeezed to, %',int(m[1]),n+' '+m[2],70,True)
if 'none tripped' not in t.get('race',''):bad.append('threads that trip over each other while a man is made (tools/race.gd)')
import json
m=re.search(r'SHIELD .*?kept to the end (\d+) of (\d+).*?body between (\d+) %',t.get('shield',''))
if not m or int(m[1])<0.8*int(m[2]) or int(m[3])<80:bad.append('he does not keep his body between ball and man: '+(m[0] if m else 'no answer'))
m=re.search(r'TURNS never (\d+)',t.get('turns',''));q=re.search(r'TURNS run \d+: middle ([\d.]+), 1 in 10 ([\d.]+)',t.get('turns',''))
if not m or not q or int(m[1])>2 or float(q[2])>0.9:bad.append('sharp turns with the ball: '+str([x and x[0] for x in(m,q)]))
m=re.search(r'^SETTLE (.*)',t.get('settle',''),re.M);q=json.loads(m[1]) if m else None
if not q or sum(q['treads'].values())>0.25*sum(q['n'].values()):bad.append('treads on the spot before the ball comes: '+str(q))
m=re.search(r'ANKLES: (\d+) of',t.get('ankles',''))
if not m or int(m[1])>1:bad.append('ankles beyond what an ankle can do: '+(m[1] if m else 'no answer'))
m=[x for k in('inball','inball2') for x in re.findall(r'IN THE BALL: (\d+) of (\d+)',t.get(k,''))]
if len(m)<2 or 100*sum(int(x[0]) for x in m)/sum(int(x[1]) for x in m)>1.5:bad.append(f'shoes in the ball: {m}')
if not re.search(r'^show seed.*\nok',t.get('show',''),re.M):bad.append('the television round a match: '+(re.findall(r'^show seed.*',t.get('show',''),re.M) or ['no answer'])[0])
m=re.search(r'FRAME: (\d+) went',t.get('frame',''))
if not m or int(m[1]):bad.append('balls through the posts or the bar: '+(m[1] if m else 'no answer'))
w=[l for l in re.findall(r'^  seed .*in a tick, (.*)',t.get('jumps',''),re.M) if not re.search('gk_hurl|volley|gk_bowl',l)]
if 'JUMPS:' not in t.get('jumps','') or w:bad.append(f'the ball jumps: {w[:3] or "no answer"}')
m=re.search(r'BOOTS: (\d+) stops.*?, (\d+) without a boot.*frozen cuts (\d+) of',t.get('boots',''))
if not m or int(m[2]) or int(m[3]):bad.append('balls stopped without a boot, or cuts that freeze: '+(m[0] if m else 'no answer'))
m=re.findall(r'^LAZY .*running for it\s+(\d+) %',t.get('lazy',''),re.M)
if len(m)<3 or sum(map(int,m))/3>22: # six matches: 0.72.0 gives 18.3, two matches swung between 13 and 19 by chance
   bad.append(f'nobody runs for the ball: {m}')
m=re.search(r'PACE (\d+) m a minute, sprint (\d+) %',t.get('pace',''))
if not m or int(m[1])>205 or int(m[2])>18:bad.append('men run too much: '+(m[0] if m else 'no answer'))
m=[float(x) for k in('skate1','skate2') for x in re.findall(r'SKATE ([\d.]+) %',t.get(k,''))]
if len(m)<2 or sum(m)/2>6:bad.append(f'boots that glide: {m}')
import json
m=[json.loads(x) for k in('team1','team2','team3') for x in re.findall(r'^TEAM (\{.*?\})',t.get(k,''),re.M)];g=lambda k:sum(x[k] for x in m)
if len(m)<3 or not g('thr') or g('good')<0.55*g('passes') or g('free')>0.6*g('def'):bad.append('no team play: '+(f"passes {g('good'):.0f} of {g('passes'):.0f}, through balls {g('thr'):.0f}, free in front of goal {g('free'):.0f} of {g('def'):.0f}" if m else 'no answer'))
m=[re.search(r'REBOUND (\{.*\})',t.get(k,'')) for k in('reb','reb2')]
if not all(m):bad.append('rebounds: no answer')
else:
    q=[json.loads(x[1]) for x in m];g=lambda k:sum(x[k] for x in q);c=g('n')-g('straight')
    if g('his')+g('held')<0.33*c or g('theirs')>0.42*c:bad.append(f"after a save: his {g('his')+g('held')}, theirs {g('theirs')} of {c}")
if 'by spin: [[12.0, 0.7], [18.0, 0.7], [25.0, 0.7]]' not in t.get('spin','') or 'differ by 0.0000' not in t['spin']:bad.append('spin of the ball in the air: '+t.get('spin','no answer')[-200:])
m=re.search(r'LOBS lob (\{.*?\})',t.get('lobs',''));q=json.loads(m[1]) if m else None
if not q or q['him']+q['mate']<0.5*q['asked']:bad.append(f'high balls that reach a mate: {q}')
if 'CURTAIN all right' not in t.get('curtain',''):bad.append('loading: '+str(re.findall(r'WRONG.*',t.get('curtain','no answer'))[:4]))
m=[re.search(r'in each other ([\d.]+) s',t.get(k,'')) for k in('bodies1','bodies2')]
if not all(m) or sum(float(x[1]) for x in m)>1.6:bad.append('men stand in each other: '+str([x and x[1] for x in m]))
if 'up again from 2 m: street 0.85, futsal 0.5' not in t.get('spin',''):bad.append('bounce of the ball: '+str(re.findall(r'up again.*',t.get('spin',''))))
m=[re.search(r'RUSH .*?loose (\{.*?\}) through (\{.*?\})',t.get(k,'')) for k in('rush1','rush2','rush3')]
if not all(m):bad.append('goalkeeper off his line: no answer')
else:
    a=[json.loads(x[1])['first'] for x in m];b=[json.loads(x[2]) for x in m];w=[sum(x[0] for x in a),sum(x[1] for x in a)];g=[sum(x['goal'] for x in b),sum(x['n'] for x in b)]
    if w[0]<0.65*w[1] or g[0]>0.45*g[1]:bad.append(f'goalkeeper off his line: loose balls he can have first {w}, men through who score {g}')
m=[re.search(r'^  all .*\((\d+)/(\d+)\)',t.get(k,''),re.M) for k in('shots1','shots2')]
if not all(m) or not 0.14<=sum(int(x[1]) for x in m)/sum(int(x[2]) for x in m)<=0.34:bad.append('placed shots that go in: '+str([x and x[0] for x in m]))
if 'ROAD: 0 of' not in t.get('road',''):bad.append('the way of the ball from memory is not its way: '+t.get('road','no answer')[-200:])
for k,w in(('back1','BACK'),('back2','BACK'),('meets','MEETS'),('turnback','TURNBACK'),('switch','SWITCH'),('tricks','TRICKS')):
    if w not in t.get(k,''):bad.append(k+': no answer')
q=[re.search(r'SLOW passes (\d+) got (\d+) mate \d+ theirs \d+ nobody (\d+)',t.get(k,'')) for k in('slow1','slow2','slow3','slow4')]
if not all(q):bad.append('slow: no answer')
else:
    n,g,o=[sum(int(x[i]) for x in q) for i in(1,2,3)]
    print('passes along the ground %d, had by the man they were meant for %d, by nobody %d'%(n,g,o))
    if g<0.75*n or o>1:bad.append('slow: %d of %d passes had, %d by nobody'%(g,n,o))
if 'NET: all right' not in t.get('net',''):bad.append('the net: '+str(re.findall(r'NET.*',t.get('net','no answer'))[-3:]))
q=[re.search(r"lay still (\d+) %.*comes back by ([\d.]+) m.*touches ([\d.]+) a second.*at it (\d+), without effect (\d+)",t.get(k,'')) for k in('feel1','feel2','feel3')]
if not all(q):bad.append('the ball at his feet: no answer')
elif min(float(x[2]) for x in q[:2])<0.13 or max(float(x[3]) for x in q)>2.9 or max(int(x[1]) for x in q)>6 or sum(int(x[5]) for x in q)>2:bad.append('the ball sticks to him, or boots go through it: '+str([x.groups() for x in q]))
q=re.search(r'HEARD .*touch ([\d.]+) .*boot ([\d.]+) .*bounce ([\d.]+) ',t.get('heard',''))
if not q or float(q[1])<25 or float(q[2])<5 or 'SCRIPT' in t['heard']:bad.append('what is heard of the ball: '+t.get('heard','no answer')[:300])
for k in('ledger1','ledger2','ledger3','ledger4','ledger5','ledger6','cards','universe1','universe2','globe1','globe2'):
    if not re.search(r'^(LEDGER|UNIVERSE|GLOBE) all right',t.get(k,''),re.M):bad.append(k+': '+str(re.findall(r'^WRONG.*|^SCRIPT ERROR.*',t.get(k,''),re.M)[:3] or 'no answer'))
if subprocess.run(['python3','tools/traps.py'],capture_output=True).returncode:bad.append('an else that belongs to the wrong if: python3 tools/traps.py')
for k in('lift','final','words','world','duty','desk'):
    if not re.search(r'^[A-Z]+ all right',t.get(k,''),re.M):bad.append(k+': '+str(re.findall(r'^WRONG.*|^SCRIPT ERROR.*',t.get(k,''),re.M)[:3] or 'no answer'))
d=t.get('drawn','')
if 'ERROR' in d:bad.append('drawing: '+str(re.findall(r'.*ERROR.*',d)[:3]))
elif 'not drawn' not in d:
    m=re.findall(r'men against the ground ([\d.]+).*?(\d+) % of them',d)
    if len(m)<2 or any(float(a)<38 or int(b)>5 for a,b in m):bad.append('men do not stand out from the ground: '+str(m))
if moves<94:bad.append(f'only {moves} recordings were checked')
for k in('in the grass, cm','in the grass in play, cm','stretched, cm','joint jump, degrees','squeezed to, %'):
    if k not in top:bad.append(k+': not measured')
    else:print(f'{k:26} worst {top[k][0]:6} {top[k][1]}')
for n,x in t.items():
    if n.startswith('game'):
        m=re.search(r"GAME seed .*?\"passes\":\[(\d+),(\d+)\].*longest nobody's ([\d.]+) s, nobody's (\d+)%.*men outside (\d+)",x)
        if not m:bad.append(n+': no match played');continue
        if int(m[1])+int(m[2])<5:bad.append(n+': hardly a pass')
        if float(m[3])>15:bad.append(n+f': nobody had the ball for {m[3]} s')
        if int(m[5])>25:bad.append(n+': men left the ground')
play=[]
for n in sorted(t):
    for l in t[n].splitlines():
        if re.match(r'(AIR|DUEL|SUM|KWILD|WILD|TRAIL|DM|UPASS|PALS|STICKS?|PASS)\b',l):play.append(n+' '+re.sub(r'\|? ?(step mean .*|worst step .*)','',l))
open(O+'/play.txt','w').write('\n'.join(play)+'\n')
try:
    old=open('tools/play.txt').read().splitlines();ch=[l for l in play if l not in old];print('play:',len(play),'results,',len(ch),'changed since the last version');[print('  now',l[:230]) for l in ch[:12]]
except FileNotFoundError:print('play:',len(play),'results; copy',O+'/play.txt','to tools/play.txt to compare the next version with this one')
import subprocess
h=subprocess.run(['python3','art/heads.py'],capture_output=True,text=True).stdout;k=subprocess.run(['python3','art/skin.py'],capture_output=True,text=True).stdout;n_=re.search(r'nearest two ([\d.]+)',h);a_=re.search(r'SKIN apart ([\d.]+)',k)
print('heads: the two most alike %s mm apart; face and arms %s apart'%(n_ and n_[1],a_ and a_[1]))
if not n_ or float(n_[1])<1.5:bad.append('two men have the same head')
if not a_ or float(a_[1])>3:bad.append('arms do not belong to the face')
print('FAILS' if bad else 'ALL PASS');[print(' ',b) for b in bad[:30]]
P
