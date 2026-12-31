import sys, os, math, time, collections
G='/home/user/google-research/football/third_party/gfootball_engine'
os.environ['GFOOTBALL_DATA_DIR']=G+'/data'; os.environ['GFOOTBALL_FONT']=G+'/../fonts/AlegreyaSansSC-ExtraBold.ttf'
sys.path.insert(0, sys.argv[1]); import _gameplayfootball as g
seed=int(sys.argv[2]); secs=int(sys.argv[3]); R=g.e_PlayerRole; e=g.GameEnv(); e.game_config.render=False; e.game_config.physics_steps_per_frame=10
c=g.ScenarioConfig.make(); c.game_engine_random_seed=seed; c.deterministic=False; c.left_team_difficulty=c.right_team_difficulty=1.0; c.game_duration=100000; c.offsides=True; c.left_agents=c.right_agents=0; c.real_time=False; c.reverse_team_processing=bool(seed%2)
A=[(-1,0,R.e_PlayerRole_GK),(-.422,-.19576,R.e_PlayerRole_LB),(-.5,-.06356,R.e_PlayerRole_CB),(-.5,.063559,R.e_PlayerRole_CB),(-.422,.19576,R.e_PlayerRole_RB),(-.184212,-.10568,R.e_PlayerRole_CM),(-.267574,0,R.e_PlayerRole_CM),(-.184212,.10568,R.e_PlayerRole_CM),(-.01,-.2161,R.e_PlayerRole_LM),(-.01,.0,R.e_PlayerRole_CF),(-.01,.2161,R.e_PlayerRole_RM)]
for t in (c.left_team,c.right_team):
    for x,y,r in A: t.append(g.FormationEntry(x,y,r,False,True))
e.start_game(); e.state=g.GameState.game_running; e.reset(c,False)
X,Y=54.4,83.6; h=[0]*5; n=hn=ahead=runs=near=0; press=top=0.; turn=0; last=-1; old=None; modes=collections.Counter(); pm=0; passes=[0,0]; ls=None; shots=0; cpu=0.; own=0; tops=[0.]*22; spells=[]; start=None
for k in range(secs*10):
    a=time.perf_counter(); e.step(); cpu+=time.perf_counter()-a; i=e.get_info(); P=[[(p.position[0]*X,p.position[1]*Y) for p in t] for t in (i.left_team,i.right_team)]
    m=int(i.game_mode)
    if m!=pm:
        if m: modes[str(i.game_mode).split('_')[-1]]+=1
        pm=m
    if m or not i.is_in_play: old=None; continue
    if old:
        V=[[((q[0]-o[0])*10,(q[1]-o[1])*10) for q,o in zip(a,b)] for a,b in zip(P,old)]
        for t in (0,1):
            for j,v in enumerate(V[t]):
                if j==0: continue
                p=math.hypot(*v)
                if p>12: continue
                n+=1; top=max(top,p); tops[t*11+j]=max(tops[t*11+j],p); h[0 if p<.3 else 1 if p<2 else 2 if p<4 else 3 if p<5.5 else 4]+=1
        T,q=i.ball_owned_team,i.ball_owned_player
        if T>=0 and q>=0:
            d=1 if T==0 else -1; me=P[T][q]; hn+=1; a=0
            for j in range(1,len(P[T])):
                if j==q: continue
                s=V[T][j]; sp=math.hypot(*s)
                a+= (P[T][j][0]-me[0])*d>2 and sp>4 and s[0]*d>.5*sp; near+=math.dist(P[T][j],me)<15
            ahead+=a; runs+=a>0; press+=min(math.dist(f,me) for f in P[1-T][1:])
            if ls and ls!=(T,q): passes[0 if ls[0]==T else 1]+=1
            ls=(T,q)
            if last>=0 and last!=T: turn+=1
            last=T
    old=P
print("seed %d %ds | stand %.0f walk %.0f jog %.0f run %.0f sprint %.0f %% | top %.1f | runners ahead %.2f, any %.0f%%, mates in 15 m %.1f, nearest foe %.1f m | turnovers %.0f/150 s, ball to a mate %.0f/150 s | goals %d %d | %s | %.2f ms per 1/60 s"%((seed,secs)+tuple(100*x/n for x in h)+(top,ahead/hn,100*runs/hn,near/hn,press/hn,turn*150/secs,passes[0]*150/secs,i.left_goals,i.right_goals,dict(modes),cpu/secs/60*1000)))
