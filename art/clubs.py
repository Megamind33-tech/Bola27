"""Builds game/data/clubs.json: real squads' facts under invented names.
    python3 art/clubs.py <folder with players, appearances, game_lineups, games and clubs .csv.gz>
Facts (age, height, foot, position, nationality, minutes, goals, assists, market value) come from the dataset
github.com/dcaribou/transfermarkt-datasets, published by its maintainer as CC0. No name, picture, crest or link from it is written out.
Every rating is worked out here from those facts; none is taken from another game."""
import csv,gzip,sys,json,math,random,hashlib,collections,unicodedata
D=sys.argv[1]
# source id: name, letters, two colours, pattern (0 stripes 1 sash 2 halves 3 chevron 4 top band 5 plain)
L={"GB1":("English League","""281|Eastbridge City|EBC|#6CB4E4|#13274F|5
11|Highmoor|HIG|#D3202E|#FFFFFF|4
631|Kingswharf|KWF|#1B45B4|#FFFFFF|5
31|Merrow Port|MRP|#C4122F|#F5C542|3
148|Whitmarsh|WHM|#F6F7F9|#14214A|5
985|Redcastle United|RCU|#D21E27|#151515|4
762|Tynegate|TYG|#17181B|#FFFFFF|0
989|Southcliffe|SCL|#C8202B|#141414|0
703|Greenhollow|GHW|#D8222E|#FFFFFF|5
1237|Seahaven Albion|SHA|#1F5FC4|#FFFFFF|0
1148|Beacon Lane|BCL|#D61F2C|#FFFFFF|0
405|Ashdown Park|ASH|#6E1F3C|#8FC6EA|2
379|Dockside Athletic|DOC|#75203A|#7CC0EC|4
29|Merrow Town|MRT|#1D43A8|#FFFFFF|5
873|Glasshill|GLH|#1F4CA8|#D32535|0
289|Wearmoor|WRM|#D4222E|#FFFFFF|0
399|Aireford|AIR|#F5F6F4|#F2C51E|1
931|Riverside Green|RSG|#F4F5F6|#161616|2
543|Black Heath Rangers|BHR|#F0A21C|#191919|5
1132|Calderbrook|CAL|#6C1D3E|#8CC7E8|4"""),
"ES1":("Spanish League","""418|Real Castellar|RCA|#F7F7F5|#C9A640|1
131|Catalana Comtal|CAT|#1E3F94|#A6203B|0
13|Atlético Manzanar|AMZ|#CE2634|#FFFFFF|0
1050|Villamar|VIL|#F6DD2B|#1C4E96|5
681|Real Costanera|RCO|#1E5CB4|#FFFFFF|0
150|Real Verdal|RVE|#12874A|#FFFFFF|0
621|Athletic Arriaga|ARR|#D8242F|#FFFFFF|0
12321|Gironda|GIR|#CF2230|#FFFFFF|3
940|Celtas de Ría|CDR|#8EC4E8|#C3202F|1
368|Sevira|SEV|#F6F6F4|#D01F2D|4
714|Barrio Blau|BBL|#1F66B8|#FFFFFF|0
1049|Valdoria|VAL|#F4F4F2|#F08A1D|3
3368|Granota|GRA|#1C4AA0|#A3203C|0
1531|Palmerar|PAL|#F5F6F4|#12834A|4
331|Navarro Rojo|NRO|#C11F30|#14224E|5
367|Vallés Rayo|VRA|#F4F4F2|#D8232F|1
3709|Getamar|GTM|#1E4DB0|#FFFFFF|5
237|Illa Roja|ILR|#D42331|#161616|2
1108|Vitoral|VIT|#1E54B8|#FFFFFF|0
2497|Real Carbayo|RCB|#1F4CB0|#FFFFFF|4"""),
"IT1":("Italian League","""46|Serpente Milanese|SER|#1A3FA6|#121316|0
506|Zebra Torinese|ZEB|#F5F5F3|#151515|0
12|Lupa Capitolina|LUP|#8C1D30|#F0A722|4
5|Diavoli Lombardi|DIA|#C81F2D|#141414|0
6195|Vesuvio Azzurro|VES|#1E93D6|#FFFFFF|5
800|Orobica|ORO|#1B4E9C|#151515|0
1047|Lario|LAR|#2065B5|#FFFFFF|3
398|Aquila Romana|AQR|#8CCBEA|#FFFFFF|5
1025|Felsina|FEL|#A72034|#1C2C5A|0
430|Giglio Viola|GVI|#5B2A86|#FFFFFF|5
6574|Emilia Verde|EMV|#149254|#141414|0
410|Friulana|FRI|#F4F4F2|#161616|1
1390|Isola Rossoblu|ISR|#A41F34|#1A2F60|2
130|Ducale|DUC|#F5F4EE|#1C3E8C|3
416|Toro Granata|TGR|#7A2231|#FFFFFF|5
252|Lanterna|LAN|#A92233|#1B2B58|2
1005|Salentina|SAL|#F2CF24|#C9202E|0
4172|Torre Pendente|TPE|#1B3F9C|#121212|0
2239|Violino|VIO|#C6242F|#A6A9AD|0
276|Scala Veronese|SCV|#1C3E90|#F3CF2A|4"""),
"L1":("German League","""27|Isarstadt|ISA|#CF2030|#FFFFFF|5
23826|Pleissenburg|PLB|#F5F6F6|#D3213A|3
16|Westfalen Gelb|WFG|#F7DE1D|#141414|4
15|Rheinwerk 04|RHW|#D8222B|#141414|0
79|Neckartal|NEC|#F6F6F5|#D3212E|3
24|Mainadler|MAD|#141518|#D9242F|0
533|Kraichfeld|KRA|#2068C0|#FFFFFF|5
60|Breisgauer SC|BRG|#C92330|#FFFFFF|5
86|Weserhafen|WES|#138A52|#FFFFFF|5
82|Autostadt Grün|AUG|#5DB53A|#FFFFFF|3
18|Niederrhein Fohlen|NRF|#F5F5F3|#138650|1
3|Domstadt Köllen|DOM|#F6F6F5|#D5232F|5
167|Fuggerstadt|FUG|#C52433|#128048|3
39|Rheinhessen 05|RHE|#CC2130|#FFFFFF|4
89|Eisern Köpenau|EIK|#D02232|#F4CB26|1
41|Hanseat Elbe|HAE|#1F56A6|#FFFFFF|3
2036|Brenztal 46|BRZ|#D22131|#1B3C80|2
35|Kiezhafen|KIE|#5A3423|#FFFFFF|4"""),
"FR1":("French League","""583|Lutèce Paris|LUT|#14264E|#D3202F|0
244|Phocée Marseille|PHO|#F5F7F8|#39A7DC|4
667|Alsace Racing|ALS|#1F80D0|#FFFFFF|5
162|Rocher Monégasque|ROC|#D22230|#FFFFFF|1
273|Armor Rouge|ARM|#C82231|#141414|2
1082|Flandre Lilloise|FLA|#C5212F|#1C2A58|3
826|Artois Sang et Or|ART|#F0C31F|#D2212D|0
1041|Confluence Lyonnaise|CLY|#F5F6F6|#1D3F9A|1
417|Baie des Anges|BDA|#C4202E|#151515|0
415|Garonne Violette|GAV|#5B2D88|#FFFFFF|5
1158|Merlu Breton|MER|#EF7A1E|#141414|5
10004|Paris Rive Gauche|PRG|#1C2F66|#7CC4EC|3
290|Bourgogne AJ|BOU|#F5F6F6|#1D57A8|3
995|Canari Atlantique|CAN|#F4DB21|#138448|0
3911|Finistère 29|FIN|#D3212F|#FFFFFF|4
1420|Anjou Noir|ANJ|#F4F4F2|#151515|0
347|Moselle Grenat|MOS|#7D2030|#FFFFFF|5
738|Port Normand|PNO|#8FC4E6|#15264C|2""")}
N={"en":("Alfie Archie Bradley Callum Connor Corey Dale Declan Elliot Finley Frankie Glenn Harvey Jamie Jude Kieran Leon Lewis Mason Miles Nathan Owen Reece Robbie Rory Scott Spencer Toby Tyler Zack",
 "Ashcombe Barrowby Birkdale Blakeney Bramhall Brindle Calloway Carrick Chadwell Copley Cranmer Dunmore Eastlake Fairley Farrow Garside Halden Harcombe Hartwell Holloway Kingsley Langton Lockwood Marlowe Millward Netherby Oakden Pemberton Penrose Radcliff Redfern Rowntree Selwyn Shelby Stanhope Thackeray Thornbury Tilney Wadsley Wainfleet Wexford Whitcombe Winslow Wycliffe Yarrow"),
"es":("Adrián Álvaro Andrés Bruno Carlos César Dani Diego Eneko Fabio Gael Gonzalo Héctor Hugo Iker Izan Javi Joel Jon Lucas Marcos Mario Mateo Nico Óscar Pablo Raúl Rubén Sergio Unai Víctor Xabi",
 "Abrantes Aldana Alcover Arnedo Barrera Belmonte Bustamante Calatrava Cárdenas Carmona Castrillo Cifuentes Escobedo Figueras Galdós Gavilán Herrán Izaguirre Lafuente Larrañaga Luján Maldonado Manzano Mendizábal Montalbán Oleaga Olmedo Ordóñez Palencia Quintero Requena Rivadavia Robledo Salcedo Sandoval Santacruz Tejada Urrutia Valcárcel Vergara Villalba Zaldívar Zubiri"),
"it":("Alessio Andrea Antonio Christian Claudio Daniele Davide Edoardo Emanuele Enrico Fabrizio Filippo Francesco Gabriele Giacomo Giorgio Jacopo Leonardo Lorenzo Luca Marco Matteo Michele Nicolò Paolo Pietro Riccardo Samuele Simone Tommaso",
 "Albanesi Bellandi Bergamini Bonfanti Brancati Calvani Carminati Casadei Castelnuovo Cavalcanti Colombari Corsetti Dallavalle Fabbri Falcone Fiorucci Galeazzi Garavaglia Grimaldi Lanzani Lombardini Malaspina Mancuso Marchesini Montanari Morandini Nardini Orlandi Pagani Pellegrino Piccinini Ravelli Rinaldini Salvatori Sartori Serafini Tarantino Trevisani Valentini Vannucci Zaccaria Zanetti"),
"de":("Alexander Anton Benedikt Christoph Dominik Elias Emil Fabian Felix Florian Henrik Jakob Jan Jannik Jonas Julian Kilian Konstantin Lars Lennart Lukas Marius Maximilian Moritz Niklas Noah Paul Philipp Simon Tobias Tom Yannick",
 "Achterberg Bachmeier Baumgarten Behrens Birkholz Brandauer Dachs Ebersbach Eichwald Falkenrath Feldkamp Gerstner Grünwald Hagedorn Hartleben Heidenreich Hellwig Hohenfels Kaltenbach Kirchner Kleinfeld Krugmann Landgraf Lindenau Lohmann Morgenroth Nussbaum Oberhauser Pfeifer Rabenstein Reinhold Rosenkranz Rotthaus Sandmann Schönfelder Steinbrück Strobel Tannhäuser Vogelsang Wegener Weidner Winterfeld Zeller"),
"fr":("Adrien Alexis Antoine Axel Baptiste Bastien Clément Corentin Damien Enzo Florent Gaël Guillaume Hugo Jérémy Jules Julien Kévin Léo Loïc Lucas Mathis Maxence Nathan Nolan Quentin Rayan Rémi Romain Théo Thibault Valentin Yanis",
 "Aubrac Beaufort Beaulieu Belcourt Bellerose Bonnaire Carpentier Chambord Charrier Clairvaux Cormier Delacourt Delaunay Desmarais Duchemin Dufresne Faucher Fontenay Garnier Gauthier Hautefeuille Jolivet Lacombe Lagrange Lamarque Langlois Larivière Lavigne Maréchal Marchand Montclair Montfort Peltier Rochefort Roussel Saintonge Sauvage Tessier Vaillancourt Valmont Verdier Villeneuve"),
"pt":("Afonso André Bernardo Caio Diogo Douglas Eduardo Fábio Felipe Gustavo Henrique Igor João Leandro Luan Marcelo Matheus Murilo Otávio Pedro Rafael Renan Rodrigo Ruben Thiago Tiago Tomás Vinícius Vítor Wesley",
 "Abreu Alencar Amaral Aragão Azevedo Barreto Bittencourt Brandão Cabral Camargo Cardim Carvalhal Coutinho Evangelista Falcão Figueira Fontoura Furtado Gouveia Guimarães Lacerda Loureiro Macedo Marinho Medeiros Moreno Noronha Paixão Peixoto Pimentel Pinheiro Quaresma Rezende Salgado Sampaio Siqueira Taveira Teles Valadares Vasques Ventura Vilela"),
"nl":("Bart Bas Daan Dirk Floris Gijs Jelle Jeroen Jesse Joost Koen Lars Luuk Maarten Matthijs Mees Pieter Ruben Sander Sem Stijn Sven Thijs Tijn Wout",
 "Baeten Bogaerts Boshuizen Claessen Coppens De Graaf De Ridder Dekkers Goossens Haverkamp Hendrickx Hoekstra Kuypers Lammers Leemans Martens Meulenbelt Oosterhuis Peeters Schuurman Steenbergen Terlouw Van Aalst Van Delden Van Loon Verbeke Verhagen Vermeer Wouters Zandstra"),
"no":("Aksel Albin Anders Anton Bjarke Casper Elias Emil Erik Filip Frederik Gustav Henrik Isak Jesper Johan Jonas Karl Kristian Magnus Mathias Mikkel Mikael Nils Oliver Oskar Rasmus Simon Sindre Victor",
 "Aagaard Almqvist Bergstrand Bjerregaard Bakke Dahlgren Ekdal Engström Falkenberg Fjeldstad Grönlund Hallberg Haugland Hedegaard Hellström Holmgaard Kjeldsen Kronborg Lindahl Lindqvist Lundgaard Mørk Nordahl Nygård Østergaard Rosvall Skoglund Solheim Stenberg Strand Sundby Thorsen Vestergaard Vinther Westergren"),
"sl":("Aleksandar Andrej Anton Bogdan Damian Danilo Darko David Dejan Dominik Filip Igor Ivan Jakub Jan Kamil Karol Luka Marek Marko Matej Mateusz Milan Miloš Nikola Oleksandr Pavel Petar Stefan Tomáš Vladan Vuk",
 "Adamić Babinski Barišić Borodin Brankov Čermák Danilović Dobrev Dragović Dudek Gajić Hudak Jankowski Jelavić Kovalenko Kowalczuk Krasniqi Kučera Lisowski Lukić Marinov Marković Mirko Novotny Obradović Pavlenko Petrenko Popović Radek Romanov Savić Shevchuk Sokolov Stankov Tomasik Urban Vidović Vlasić Wolski Zając Zelenko"),
"wa":("Abdou Adama Aliou Amadou Babacar Boubacar Cheikh Daouda Djibril Fodé Hamed Ibrahima Idrissa Ismaël Issa Kader Lamine Mahamadou Mamadou Moussa Omar Ousmane Pape Saliou Seydou Sidiki Souleymane Yacouba",
 "Bagayoko Bamba Bathily Camara Cissokho Coulibaly Dembélé Diabaté Diakhaté Diallo Diarra Dieng Diomandé Djiré Doumbia Fadiga Fofana Kanouté Keïta Konaté Koné Kourouma Niang Ouattara Sangaré Sarr Savané Sidibé Sissako Soumaré Sylla Tounkara Touré Traoré Wade Yattara"),
"ng":("Abiola Ade Bright Chidi Chinedu Collins Daniel Ebuka Emeka Emmanuel Femi Francis Godwin Joseph Kelechi Kofi Kwabena Kwame Michael Obinna Samuel Seun Taiwo Tobi Uche Victor Yaw",
 "Abubakar Acheampong Adeleke Adeyemi Afolabi Agbaje Akande Amankwah Ansah Asamoah Ayodele Balogun Boakye Chukwu Danso Ekwueme Eze Ibekwe Mensah Nkemelu Nwosu Obafemi Odukoya Ogunleye Okafor Okoye Olatunji Onyeka Osei Owusu Quaye Sarpong Tetteh Uzoma Yeboah"),
"ar":("Achraf Adel Amine Anis Ayoub Bilal Fares Hakim Hamza Hichem Ilyas Ismail Karim Khalil Mehdi Mourad Nabil Omar Rachid Rayan Sami Sofiane Tarek Walid Yassine Youssef Zakaria",
 "Abdelli Aït Amar Alaoui Belhadj Ben Amor Benkirane Bensalem Bouazza Boukhari Bouzid Cherkaoui El Fassi El Idrissi El Mansour Ghanem Haddadi Hamdaoui Jebali Khaldi Lahlou Mahjoub Mansouri Meziane Naciri Ouazzani Rahmani Saadi Slimani Tahiri Zerrouki Ziani"),
"tr":("Arda Baran Berat Burak Cem Deniz Emir Emre Enes Eren Furkan Kaan Kerem Mert Oğuz Orkun Ozan Selim Tolga Umut Yusuf",
 "Aksoy Altun Aydemir Bozkurt Çakmak Demirci Doğan Erdem Güneş Kaplan Karaca Korkmaz Özdemir Polat Şahin Tekin Tuncay Uysal Yalçın Yıldırım"),
"jp":("Daichi Daiki Haruto Hayato Hiroki Kaito Kazuki Kenta Kento Ren Riku Ryota Shota Sota Takumi Yamato Yuki Yuma Yuto",
 "Aoyama Arakawa Fujimoto Hasegawa Hoshino Ishikawa Kawahara Kitamura Kuroda Matsuda Mizuno Morikawa Nishida Okabe Sakamoto Shimizu Takeda Uchida Yamane Yokoyama"),
"kr":("Do-hyun Hyun-woo Jae-min Ji-ho Jun-seo Min-jun Seo-joon Sung-min Tae-yang Woo-jin","Ahn Bae Cha Han Jang Jeong Kwon Lim Moon Noh Ryu Shin Song Yoo"),
"gr":("Alexandros Andreas Christos Dimitris Giorgos Ilias Kostas Lefteris Manolis Nikos Panos Stavros Thanos Vasilis","Alexiou Antoniadis Christakis Dimopoulos Galanis Karras Kontos Lazaridis Makris Nikolaidis Papadakis Pavlidis Sotiriou Stathakis Vlachos Zervas")}
W={"en":"England Scotland Wales Ireland Northern_Ireland United_States Canada Australia New_Zealand Jamaica","es":"Spain Argentina Uruguay Colombia Chile Ecuador Mexico Paraguay Peru Venezuela Dominican_Republic Honduras Costa_Rica Panama","it":"Italy San_Marino","de":"Germany Austria Switzerland Luxembourg Liechtenstein","fr":"France Haiti Guadeloupe Martinique Madagascar","pt":"Portugal Brazil Angola Mozambique Cape_Verde Guinea-Bissau","nl":"Netherlands Belgium Suriname Curacao","no":"Norway Sweden Denmark Finland Iceland Estonia","tr":"Türkiye Azerbaijan","jp":"Japan","kr":"Korea,_South","gr":"Greece Cyprus","ng":"Nigeria Ghana Cameroon Kenya Zimbabwe Sierra_Leone Liberia South_Africa Zambia The_Gambia","ar":"Morocco Algeria Tunisia Egypt Libya Lebanon Iraq Jordan Saudi_Arabia Syria","wa":"Senegal Mali Cote_d'Ivoire Guinea Burkina_Faso Togo Benin Gabon DR_Congo Congo Mauritania Central_African_Republic Niger Chad Comoros"}
W["ng"]+=" Tanzania";W["wa"]+=" Ivory_Coast"
W={n.replace("_"," "):k for k,v in W.items() for n in v.split()}; W["Cote d'Ivoire"]="wa"
def last(k): # names of two words are kept together
    o=[];p=""
    for w in N[k][1].split():
        if w in("De","Van","El","Ben","Aït"): p=w+" ";continue
        o.append(p+w);p=""
    return o
plain=lambda s:unicodedata.normalize("NFKD",s).encode("ascii","ignore").decode().lower()
P=list(csv.DictReader(gzip.open(D+"/players.csv.gz","rt"))); real={plain(r["name"]) for r in P}
form=collections.defaultdict(lambda:[0]*4)
for r in csv.DictReader(gzip.open(D+"/appearances.csv.gz","rt")):
    if r["date"]>="2024-07-01":
        a=form[r["player_id"]]
        for i,k in enumerate((None,"minutes_played","goals","assists")): a[i]+=1 if k is None else int(r[k] or 0)
POS={"Goalkeeper":"GK","Centre-Back":"CB","Left-Back":"LB","Right-Back":"RB","Defensive Midfield":"DM","Central Midfield":"CM","Attacking Midfield":"AM","Left Midfield":"LM","Right Midfield":"RM","Left Winger":"LW","Right Winger":"RW","Centre-Forward":"CF","Second Striker":"CF"}
SK=["Acceleration","Top speed","Finishing","Shot power","Long shots","Short pass","Long pass","Crossing","Dribbling","Ball control","Agility","Tackling","Marking","Heading","Strength","Stamina"]
# how far each skill sits above or below the player's level, by position
B={"GK":[-30,-28,-60,-22,-55,-18,-8,-55,-45,-22,-6,-55,-50,-45,-2,-32],"CB":[-10,-6,-34,-12,-28,-6,-6,-28,-18,-10,-14,2,3,2,4,-4],"RB":[2,3,-26,-10,-20,-3,-6,0,-3,-3,1,-1,-1,-14,-6,2],"LB":[2,3,-26,-10,-20,-3,-6,0,-3,-3,1,-1,-1,-14,-6,2],
"DM":[-8,-8,-22,-5,-12,2,1,-14,-5,0,-6,2,1,-6,1,3],"CM":[-4,-5,-12,-3,-6,3,2,-8,0,2,0,-6,-6,-14,-5,2],"AM":[0,-1,-4,-2,-2,3,0,-3,3,3,3,-24,-24,-22,-14,-4],"RM":[3,3,-9,-5,-8,-1,-4,2,2,1,3,-14,-14,-22,-12,2],"LM":[3,3,-9,-5,-8,-1,-4,2,2,1,3,-14,-14,-22,-12,2],
"RW":[5,5,-3,-2,-6,-2,-8,0,4,2,5,-32,-32,-22,-14,-2],"LW":[5,5,-3,-2,-6,-2,-8,0,4,2,5,-32,-32,-22,-14,-2],"CF":[0,1,4,2,-6,-7,-18,-18,-2,0,-2,-42,-42,1,1,-5]}
num={}; plays=collections.defaultdict(collections.Counter); seats={r["club_id"]:int(r["stadium_seats"] or 0) for r in csv.DictReader(gzip.open(D+"/clubs.csv.gz","rt"))}
for r in csv.DictReader(gzip.open(D+"/game_lineups.csv.gz","rt")): # the shirt he wore last for this club
    if r["number"].isdigit() and r["date"]>=num.get((r["player_id"],r["club_id"]),("",0))[0]: num[r["player_id"],r["club_id"]]=(r["date"],int(r["number"]))
for r in csv.DictReader(gzip.open(D+"/games.csv.gz","rt")): # how the club has lined up this season and last
    if r["date"]>="2025-07-01":
        for side in("home","away"): plays[r[side+"_club_id"]][r[side+"_club_formation"]]+=1
def line_up(cid):
    for f,_ in plays[cid].most_common():
        q=f.split()[0] if f else ""
        for k,v in {"4-2-3-1":"4-2-3-1","4-3-3":"4-3-3","4-4-2":"4-4-2","4-4-1-1":"4-4-2","4-1-4-1":"4-1-4-1","4-5-1":"4-1-4-1","3-4-2-1":"3-4-2-1","3-4-3":"3-4-2-1","3-5-2":"3-5-2","3-4-1-2":"3-5-2","3-1-4-2":"3-5-2","5-3-2":"3-5-2","5-4-1":"3-4-2-1","4-3-1-2":"4-3-3"}.items():
            if q==k: return v
    return "4-3-3"
# Heads: 0..11 are the twelve scans, +12 the same man with a fade. A name's language only shifts the odds; every head turns up everywhere. Nothing is read from a real player's picture.
ODDS={"wa":[0,9,0,0,14,14,2,0,0,0,0,0],"ng":[0,9,0,0,14,14,2,0,0,0,0,0],"ar":[3,5,7,2,2,2,10,0,0,0,3,3],"pt":[5,4,6,2,3,4,6,0,2,3,4,4],"es":[6,2,5,4,1,1,6,0,3,4,5,5],"jp":[1,0,1,0,0,0,1,14,0,1,2,2],"kr":[1,0,1,0,0,0,1,14,0,1,2,2],"fr":[4,4,3,3,4,4,3,1,3,3,3,3],"en":[4,3,2,4,3,3,3,1,4,4,4,4],"nl":[4,3,2,4,3,3,3,1,5,4,3,4]}
def look(key,k):
    g=random.Random(hashlib.sha256(("look"+key).encode()).hexdigest()); h=g.choices(range(12),ODDS.get(k,[5,1,2,5,1,1,3,1,5,5,5,5]))[0]; return h+12*(g.random()<.42 and h not in (1,5)),round(g.uniform(.82,1.16),2)
used=set()
def person(r):
    g=random.Random(hashlib.sha256(("bola27"+r["player_id"]).encode()).hexdigest()); k=W.get(r["country_of_citizenship"],"sl")
    while True:
        n=g.choice(N[k][0].split())+" "+g.choice(last(k))
        if plain(n) not in real and n not in used: break
    used.add(n); pos=POS.get(r["sub_position"]) or {"Defender":"CB","Midfield":"CM","Attack":"CF"}.get(r["position"],"CM")
    age=2026-int(r["date_of_birth"][:4]) if r["date_of_birth"] else 24; v=max(float(r["market_value_in_eur"] or 2e5),1e5)/1e6
    young=min(0,(age-24)*1.3); old=max(0,(age-28)*1.6); lv=52+13.6*math.log10(v/.3)+max(young,-9)+min(old,9)+(2 if pos=="GK" else 0)
    lv=max(44,min(93,lv)); cap=max(lv,min(95,lv-young*1.15+(2 if age<22 else 0))) if age<27 else lv
    a,m,go,ass=form[r["player_id"]]; n90=max(m/90,1); trust=min(1,m/2500); gp,ap=go/n90,ass/n90; cm=int(float(r["height_in_cm"] or 0)) or (188 if pos in("GK","CB") else 181)
    s=[lv+b+g.gauss(0,3.2) for b in B[pos]]; tall=cm-182
    s[2]+=trust*max(-6,min(9,(gp-{"CF":.4,"RW":.25,"LW":.25,"AM":.22}.get(pos,.08))*22)) if pos!="GK" else 0
    for i in(5,7): s[i]+=trust*max(-4,min(7,(ap-.14)*26)) if pos!="GK" else 0
    s[13]+=tall*.55 if pos!="GK" else 0; s[14]+=tall*.4; s[10]-=tall*.35; s[0]-=tall*.25; slow=max(0,age-30); s[0]-=slow*1.5; s[1]-=slow*1.7; s[15]-=slow*1.2; s[15]+=trust*4-1
    s=[int(max(12,min(97,x))) for x in s]; can=dict(zip(SK,s))
    if pos=="GK":
        for old_,new,d in(("Finishing","Reflexes",3),("Long shots","Handling",0),("Crossing","Reach",1+tall*.3-1.5),("Tackling","Rushing out",-3),("Marking","Positioning",1)): can={(new if x==old_ else x):(int(max(20,min(97,lv+d+g.gauss(0,3)))) if x==old_ else y) for x,y in can.items()}
    mean=lambda *q:round(sum(s[i] for i in q)/len(q))
    six=dict(pace=mean(0,1,1),shooting=mean(2,2,3,4),passing=mean(5,5,6,7),dribbling=mean(8,9,10),defending=mean(11,12,12),physical=mean(14,15,13)) if pos!="GK" else dict(pace=can["Reach"],shooting=can["Reflexes"],passing=mean(5,6),dribbling=can["Handling"],defending=can["Positioning"],physical=mean(14))
    foot={"left":"Left","right":"Right","both":"Both"}.get(r["foot"],"Right")
    return dict(name=n,pos=pos,age=age,cm=cm,foot=foot,nation=r["country_of_citizenship"].replace("Korea, South","South Korea").replace("Cote d'Ivoire","Ivory Coast"),all=round(lv),cap=round(cap),value=round(v,2),games=a,goals=go,assists=ass,six=six,can=can,look=look(r['player_id'],k),until=int(r['contract_expiration_date'][:4]) if r['contract_expiration_date'] else 2027,num=num.get((r['player_id'],r['current_club_id']),('',0))[1])
# African champions and contenders: letters, colours and ground sizes under our own names. No open list of their squads exists, so their players are invented from start to finish.
AF="""Pharaon Kahira|PHK|#C8202E|#FFFFFF|5|74100|ar|Egypt|76
Nil Blanc SC|NBL|#F5F5F3|#D2222E|4|74100|ar|Egypt|73
Pyramide Azur|PYA|#1E6FC0|#F0C030|3|30000|ar|Egypt|74
Lion Vert Casa|LVC|#128048|#FFFFFF|5|45600|ar|Morocco|71
Étoile Rouge Casa|ERC|#C51F2D|#FFFFFF|4|45600|ar|Morocco|73
Royal Remparts|RRM|#1C1D20|#C8202E|0|68700|ar|Morocco|72
Oranger Berkani|OBK|#EC7A1C|#FFFFFF|5|15000|ar|Morocco|72
Sang et Or Tunis|SOT|#F0C31F|#C8202E|0|60000|ar|Tunisia|72
Mouloudia Bahdja|MBJ|#C8202E|#128048|2|40000|ar|Algeria|70
Montagne Kabyle|MKB|#F2D21F|#128048|0|50700|ar|Algeria|70
Tshwane Golden|TSG|#F5D327|#1E4FA8|4|51700|ng|South Africa|75
Soweto Bucs|SBC|#17181B|#FFFFFF|5|40000|ng|South Africa|72
Amakhosi Star|AMS|#F0A41C|#161616|4|94700|ng|South Africa|68
Corbeau Lubumbashi|CLB|#17181B|#FFFFFF|0|18000|wa|DR Congo|69
Kariakoo Lions|KRL|#D2222E|#FFFFFF|5|60000|ng|Tanzania|68
Jangwani Young|JGY|#F4D51F|#128048|5|60000|ng|Tanzania|69
Copperbelt Power|CBP|#E86F1C|#128048|5|49800|ng|Zambia|65
Kitwe Miners|KTM|#C8202E|#FFFFFF|2|10000|ng|Zambia|64
Mimosa Abidjan|MIM|#F0C31F|#161616|0|34000|wa|Ivory Coast|66
Aba Elephants|ABE|#1E4FA8|#FFFFFF|5|16000|ng|Nigeria|64"""
def invented(key,k,land,lv,pos,cm0):
    g=random.Random(hashlib.sha256(("af"+key).encode()).hexdigest()); age=int(max(17,min(36,g.gauss(25.5,4)))); up=max(0,24-age); v=.3*10**((lv-52+up*1.3)/13.6)
    r=dict(player_id="af"+key,country_of_citizenship=land,sub_position={v_:k_ for k_,v_ in POS.items()}[pos],position="Goalkeeper" if pos=="GK" else "",date_of_birth=f"{2026-age}-01-01",market_value_in_eur=str(v*1e6),height_in_cm=str(int(g.gauss(cm0,5))),foot=g.choices(["right","left","both"],[70,24,6])[0],last_season="2025",current_club_id="",contract_expiration_date=str(2027+g.randrange(3)))
    return person(r)
def ground(cid,name,lang,n):
    g=random.Random("ground"+name); a=name.split()[0]; b=name.split()[-1]
    kind=dict(en=["{} Park","{} Road","{} Lane","{} Stadium"],es=["Estadio {}","Campo de {}","Nuevo {}"],it=["Stadio {}","Arena {}","Comunale {}"],de=["{}-Arena","{}stadion","{} Park"],fr=["Stade {}","Parc {}","Arena {}"],ar=["{} International Stadium","Stade {}"],ng=["{} Stadium","{} National Stadium"],wa=["Stade {}"])[lang]
    return dict(name=g.choice(kind).format(b if a in("Real","Paris","Royal","Port","Catalana") else a),seats=n or 15000,seed=g.randrange(10**6))
DARK={"wa":7,"ng":7,"ar":2,"pt":3,"fr":4,"en":2,"nl":2,"es":1} # five faded heads also come in a dark skin
LAND={"South Korea":"Korea, South","Ivory Coast":"Cote d'Ivoire"}
def heads(men): # in one squad the same head comes back as seldom as it can: every time it is used its odds drop
    used=collections.Counter()
    for m in sorted(men,key=lambda m:-m["all"]):
        g=random.Random(hashlib.sha256(("head"+m["name"]).encode()).hexdigest()); k=W.get(LAND.get(m["nation"],m["nation"]),"ng" if m["nation"] in("Tanzania","DR Congo","South Africa","Uganda") else "sl"); w=ODDS.get(k,[5,1,2,5,1,1,3,0,5,5,5,5])
        o=[((h+12*f,0),w[h]*(.7 if f else 1)*(.45 if h in (1,5) else 1)) for h in range(12) for f in (0,1) if not (f and h in (1,5,11)) and w[h]]+[((h,1),DARK.get(k,0)) for h in (12,14,15,18,22) if k in DARK]
        (n,d)=g.choices([x for x,_ in o],[q/(1+6*used[x]+(2*used[(x[0]+12)%24,x[1]]))**2 for x,q in o])[0]; used[n,d]+=1; m["look"]=[n,round(g.uniform(.34,.60) if d else g.uniform(.80,1.16),2)]
USUAL={"GK":[1,12,13,31,32],"RB":[2,22,20,24],"LB":[3,23,33,21],"CB":[4,5,15,6,14,25,26],"DM":[6,16,28,4],"CM":[8,14,18,20,26,27],"RM":[7,17,27],"LM":[11,17,21],"AM":[10,20,21,27],"RW":[7,17,19,27],"LW":[11,21,29,24],"CF":[9,19,18,29,30]}
def shirts(men): # a number each: the real one where it is known, then the usual ones for his place, the best man choosing first
    got=set()
    for m in sorted(men,key=lambda m:-m["value"]):
        if not m["num"] or m["num"] in got: m["num"]=0
        got.add(m["num"])
    for m in sorted(men,key=lambda m:-m["all"]):
        if not m["num"]: m["num"]=next(n for n in USUAL[m["pos"]]+list(range(12,99)) if n not in got); got.add(m["num"])
out=[];by=collections.defaultdict(list)
for r in P:
    if r["last_season"]>="2025": by[r["current_club_id"]].append(r)
for code,(lg,rows) in L.items():
    for i,row in enumerate(rows.split("\n")):
        cid,name,short,a,b,pat=row.split("|"); q=sorted(by[cid],key=lambda r:-float(r["market_value_in_eur"] or 0)); gk=[r for r in q if r["position"]=="Goalkeeper"][:3]; q=gk+[r for r in q if r["position"]!="Goalkeeper"][:23]
        order="GK RB CB LB DM CM RM LM AM RW LW CF".split(); men=sorted((person(r) for r in q),key=lambda m:(order.index(m["pos"]),-m["all"]))
        out.append(dict(name=name,short=short,league=lg,a=a,b=b,pattern=int(pat),shape=(i*7+len(name))%4,plays=line_up(cid),land={'English League':'England','Spanish League':'Spain','Italian League':'Italy','German League':'Germany','French League':'France'}[lg],ground=ground(cid,name,{'GB1':'en','ES1':'es','IT1':'it','L1':'de','FR1':'fr'}[code],seats.get(cid,0)),men=men)); shirts(men)
for i,row in enumerate(AF.split("\n")):
    name,short,a,b,pat,cap,k,land,lv=row.split("|"); men=[]
    for j,(pos,off) in enumerate([("GK",0),("GK",-7),("GK",-12),("RB",0),("RB",-6),("CB",1),("CB",0),("CB",-4),("CB",-8),("LB",0),("LB",-6),("DM",1),("DM",-4),("CM",1),("CM",0),("CM",-5),("CM",-9),("AM",2),("AM",-5),("RW",2),("RW",-4),("LW",1),("LW",-5),("CF",2),("CF",-2),("CF",-7)]):
        at=random.Random(name+str(j)); home=at.random()<.8; men.append(invented(short+str(j),k,land if home else at.choice(["Nigeria","Ghana","Senegal","Mali","Cameroon","Ivory Coast","Zambia"]),int(lv)+off+at.gauss(0,1.5),pos,189 if pos=="GK" else 186 if pos=="CB" else 178))
    shirts(men); out.append(dict(name=name,short=short,league="African Clubs",a=a,b=b,pattern=int(pat),shape=(i*5+len(name))%4,plays=["4-2-3-1","4-3-3","4-4-2"][i%3],land=land,ground=ground("",name,k,int(cap)),men=men))
for c in out: heads(c["men"])
json.dump(dict(clubs=out),open("game/data/clubs.json","w"),ensure_ascii=False,separators=(",",":"))
print(len(out),"clubs",sum(len(c["men"]) for c in out),"players"); top=sorted((m["all"],m["name"],m["pos"],m["age"],c["name"]) for c in out for m in c["men"])[::-1]; print(top[:8]); import statistics as S; print("median",S.median(t[0] for t in top),"lowest",top[-1][0]); print([ (c["name"],len(c["men"]),sum(1 for m in c["men"] if m["pos"]=="GK")) for c in out if len(c["men"])<24])
