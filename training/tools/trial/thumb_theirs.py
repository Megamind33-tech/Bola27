import sys, os, math, random
G='/home/user/google-research/football/third_party/gfootball_engine'
os.environ['GFOOTBALL_DATA_DIR']=G+'/data'; os.environ['GFOOTBALL_FONT']=G+'/../fonts/AlegreyaSansSC-ExtraBold.ttf'
sys.path.insert(0, sys.argv[1]); import _gameplayfootball as g
seed=int(sys.argv[2]); random.seed(seed); R=g.e_PlayerRole; e=g.GameEnv(); e.game_config.render=False; e.game_config.physics_steps_per_frame=2 # 1/50 s
c=g.ScenarioConfig.make(); c.game_engine_random_seed=seed; c.deterministic=False; c.left_team_difficulty=1.0; c.right_team_difficulty=0.6; c.game_duration=1000000; c.offsides=True; c.left_agents=1; c.right_agents=0; c.real_time=False
A=[(-1,0,R.e_PlayerRole_GK),(-.422,-.19576,R.e_PlayerRole_LB),(-.5,-.06356,R.e_PlayerRole_CB),(-.5,.063559,R.e_PlayerRole_CB),(-.422,.19576,R.e_PlayerRole_RB),(-.184212,-.10568,R.e_PlayerRole_CM),(-.267574,0,R.e_PlayerRole_CM),(-.184212,.10568,R.e_PlayerRole_CM),(-.01,-.2161,R.e_PlayerRole_LM),(-.01,.0,R.e_PlayerRole_CF),(-.01,.2161,R.e_PlayerRole_RM)]
for t in (c.left_team,c.right_team):
    for x,y,r in A: t.append(g.FormationEntry(x,y,r,False,True))
e.start_game(); e.state=g.GameState.game_running; e.reset(c,False); X,Y=54.4,83.6
B=g.e_BackendAction; n=lambda s: getattr(B,s)
D=[n('left'),n('top_left'),n('top'),n('top_right'),n('right'),n('bottom_right'),n('bottom'),n('bottom_left')]; ang=[math.pi,-3*math.pi/4,-math.pi/2,-math.pi/4,0,math.pi/4,math.pi/2,3*math.pi/4]
act=lambda a: e.perform_action(a,True,0); dt=.02; kick=[]; lost=0; turns=[]; goal=[0,0]; old=None; wait=None; T=None; hold=0; reach=0; sent=0; nxt=0; dirn=4; far=[]; act(D[4]); pend=None; passto=None
def ad(a,b): return abs((a-b+math.pi)%(2*math.pi)-math.pi)
for k in range(int(int(sys.argv[3])/dt)):
    e.step(); i=e.get_info(); L=i.left_team; b=(i.ball_position[0]*X,i.ball_position[1]*Y); me=(L[i.ball_owned_player].position[0]*X,L[i.ball_owned_player].position[1]*Y) if i.ball_owned_team==0 and i.ball_owned_player>=0 else None
    bv=((b[0]-old[0])/dt,(b[1]-old[1])/dt) if old else (0,0); sp=math.hypot(*bv); old=b; t=k*dt
    if int(i.game_mode)!=0:
        wait=T=passto=None
        if k%100==0: act(n('short_pass'))
        if k%100==10: act(n('release_short_pass'))
        nxt=t+.8; continue
    if me and passto is None: hold+=dt; far.append(math.dist(b,me))
    if passto is not None and i.ball_owned_team>=0 and (i.ball_owned_team,i.ball_owned_player)!=(0,passto): sent+=1; reach+=i.ball_owned_team==0; passto=None; nxt=t+.6
    if passto is not None and t-tp>4: passto=None
    if wait is not None:
        if t-wait>.1 and rel: act(n('release_short_pass')); rel=False
        if i.ball_owned_team==1: lost+=1; wait=None
        elif sp>v0+3.5 and sp>7: kick.append(t-wait); passto=who; tp=t; wait=None
        elif t-wait>3: kick.append(3.); wait=None
        continue
    if T is not None:
        if i.ball_owned_team==1: T=None; turnl=1
        else:
            if sp>1 and ad(math.atan2(bv[1],bv[0]),ang[dirn])<.6 : turns.append(t-T); T=None
            elif t-T>3: turns.append(3.); T=None
        continue
    if me and t>nxt and passto is None:
        if random.random()<.5: who=i.ball_owned_player; v0=sp; wait=t; rel=True; act(n('short_pass'))
        else:
            q=(dirn+random.choice([-3,-2,2,3]))%8
            if b[0]>30: q=random.choice([3,4,5])
            dirn=q; act(D[q]); T=t
        nxt=t+1.2
    elif not me and k%25==0 and i.ball_owned_team!=0:
        act(n('pressure'))
q=lambda a,p: sorted(a)[min(len(a)-1,int(len(a)*p))] if a else -1
print("RAW",repr((kick,turns,far[::25],lost,reach,sent)))
print("seed %d: key to kick half %.2f, 9/10 %.2f (%d, lost first %d) | ball round %.2f, 9/10 %.2f (%d) | from ball %.2f, 9/10 %.2f | passes reach %d of %d | goals %d %d"%(seed,q(kick,.5),q(kick,.9),len(kick),lost,q(turns,.5),q(turns,.9),len(turns),q(far,.5),q(far,.9),reach,sent,i.left_goals,i.right_goals))
