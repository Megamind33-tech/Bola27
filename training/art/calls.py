# What the players shout to each other. Written for this game, spoken by the open voices of Kokoro-82M (Apache-2.0), nobody's recording, and made into shouts by shout.py.
# python calls.py <folder with m.onnx and vo/> <work> <part> <of>     python calls.py pack <work> <assets/call>
# calls.ogg holds them all one after the other; calls.json says where each one is.
import sys,os,json,subprocess
EN={
"call":["Here!","Over here!","Pass it!","Give me the ball!","I'm free!","Yes! Yes!","To me!","Play it!","I'm open!","Look up!"],
"run":["Through!","Play me in!","Long! Long!","Send it!","In front of me!","Now! Now!"],
"wide":["Wide! Wide!","Out here!","Use the side!","On the line!"],
"back":["Behind you!","Back to me!","I'm behind you!","Lay it off!"],
"man":["Man on!","Watch your back!","Careful!","Behind you, behind you!"],
"time":["Time! Time!","You have time!","Turn! Turn!","Take him on!"],
"shoot":["Shoot!","Hit it!","Have a go!","Go on, shoot!"],
"press":["Close him down!","Press him!","Go to him!","Don't let him turn!","Get tight!","Stay on him!"],
"mark":["I've got him!","Watch the run!","Get back!","Who has him?","Stay with him!","Cover! Cover!"],
"keep":["Mine! Mine!","Get it away!","Push out!","Stay on your man!","Keeper's ball!","Close him, close him!"],
"foul":["Hey! Ref!","Come on, ref!","That's a foul!","What was that?","Hey! Hey!","Every time, ref!"],
"not":["What? No way!","I got the ball!","I didn't touch him!","Come on, ref!","That was nothing!","No, no, no!"],
"goal":["Yes! Yes! Yes!","Get in!","Come on!","What a goal!","Let's go!","Yeah! Come on!"],
"miss":["Unlucky!","So close!","Next one goes in!","Good idea!","Ah, no!","Keep going!"],
"good":["Good ball!","Well played!","Nice! Nice!","That's it!","Lovely!","Good work!"],
"save":["Great save!","Good hands!","Well done, keeper!","Top save!"],
"down":["Heads up!","Wake up!","Come on, boys!","We go again!","Forget it, go again!"],
"start":["Let's go, boys!","Stay awake!","Together now!","Right from the start!"]}
ES={"call":["¡Aquí!","¡Pásala!","¡Estoy solo!","¡A mí!","¡Dámela!"],"run":["¡Al espacio!","¡Larga!","¡Ahora!"],"wide":["¡Abre! ¡Abre!","¡Por la banda!"],"back":["¡Atrás!","¡Devuélvela!"],"man":["¡Cuidado!","¡Te viene uno!"],"time":["¡Tranquilo!","¡Gira! ¡Gira!"],"shoot":["¡Tira!","¡Pégale!"],"press":["¡Presiona!","¡Ve a por él!"],"mark":["¡Lo tengo!","¡Vuelve! ¡Vuelve!"],"keep":["¡Mía! ¡Mía!","¡Sácala!"],"foul":["¡Árbitro!","¡Falta!"],"not":["¡No lo toqué!","¡Qué dices!"],"goal":["¡Vamos! ¡Vamos!","¡Golazo!"],"miss":["¡Casi!","¡Otra vez!"],"good":["¡Bien! ¡Bien!","¡Muy buena!"],"save":["¡Paradón!","¡Grande!"],"down":["¡Arriba! ¡Arriba!","¡Vamos, chicos!"],"start":["¡Vamos, equipo!","¡Juntos!"]}
PT={"call":["Aqui!","Passa a bola!","Estou livre!","Toca! Toca!","Dá pra mim!"],"run":["Lança!","Na frente!","Agora!"],"wide":["Abre! Abre!","Na ponta!"],"back":["Atrás!","Devolve!"],"man":["Ladrão!","Cuidado!"],"time":["Calma!","Vira! Vira!"],"shoot":["Chuta!","Bate!"],"press":["Aperta!","Vai nele!"],"mark":["É meu!","Volta! Volta!"],"keep":["Minha! Minha!","Tira daí!"],"foul":["Juiz!","Foi falta!"],"not":["Não toquei nele!","Que isso!"],"goal":["Vamos! Vamos!","Golaço!"],"miss":["Quase!","De novo!"],"good":["Boa! Boa!","Isso!"],"save":["Que defesa!","Boa, goleiro!"],"down":["Cabeça erguida!","Vamos, gente!"],"start":["Vamos, time!","Juntos!"]}
IT={"call":["Qui!","Passala!","Sono solo!","A me!","Dammela!"],"run":["Lancia!","Davanti!","Adesso!"],"wide":["Apri! Apri!","Sulla fascia!"],"back":["Dietro!","Ridammela!"],"man":["Uomo!","Attento!"],"time":["Solo! Solo!","Girati!"],"shoot":["Tira!","Calcia!"],"press":["Pressa!","Vai su di lui!"],"mark":["È mio!","Torna! Torna!"],"keep":["Mia! Mia!","Mandala via!"],"foul":["Arbitro!","È fallo!"],"not":["Non l'ho toccato!","Ma dai!"],"goal":["Andiamo! Andiamo!","Che gol!"],"miss":["Peccato!","Ancora!"],"good":["Bravo! Bravo!","Così!"],"save":["Che parata!","Grande!"],"down":["Su la testa!","Forza, ragazzi!"],"start":["Forza, ragazzi!","Insieme!"]}
MEN=["am_puck","am_fenrir","bm_daniel","am_liam","am_eric","am_adam","bm_lewis","am_echo"]
def every():
    o=[]
    for c,(k,ls) in enumerate(EN.items()):
        for j,v in enumerate(MEN):
            for i,t in enumerate(ls):
                if (i+j+c)%2==0:o.append((v,k,i,t))
    for v,L in(("em_alex",ES),("pm_alex",PT),("im_nicola",IT)):
        for k,ls in L.items():
            for i,t in enumerate(ls):o.append((v,k,i,t))
    return o
if __name__=='__main__':
    if sys.argv[1]=='pack':
        from pack import pack
        W,OUT=sys.argv[2:4];at=pack([f'{W}/{v}_{k}{i}.f32' for v,k,i,t in every()],OUT+'/calls.ogg');o={}
        for (v,k,i,t),q in zip(every(),at):o.setdefault(v,{}).setdefault(k,[]).append([t,*q])
        json.dump(o,open(OUT+'/calls.json','w'),ensure_ascii=False,separators=(',',':'));print(len(every()),'shouts',len(o),'voices');sys.exit()
    OUT=sys.argv[2];os.makedirs(OUT,exist_ok=True)
    sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));from shout import *
    V=Voice(sys.argv[1]);part,of=int(sys.argv[3]),int(sys.argv[4])
    for n,(v,k,i,t) in enumerate(every()):
        f=f'{OUT}/{v}_{k}{i}.f32'
        if n%of!=part or os.path.exists(f):continue
        g=np.random.default_rng(n);x=V.say(t,v,1.08);p=pw.harvest(x,R)[0];p=np.median(p[p>0]);calm=k in('time','good','miss','save');y=shout(x,min((235 if calm else 268)*g.uniform(.94,1.06)/p,2.05),1.12 if calm else 1.22,g.uniform(1.0,1.07),1.25 if calm else 1.5);y=yard(y,1.,g);y=y/np.sqrt((y**2).mean())*.13;y=np.tanh(y/.9)*.9
        y.astype('<f4').tofile(f)
    print('done',part)
