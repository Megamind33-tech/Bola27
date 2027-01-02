"""The names of training/assets/names.txt: made-up men, by language.
    python3 art/names.py <players.csv.gz of transfermarkt-datasets>
First names and surnames are put together by chance in the game (Universe._named). Which pairs would give the name of a real player is worked out here
and written down as numbers (place of the first name . place of the surname): those the game never makes. No real name is stored."""
import ast,csv,gzip,os,sys,unicodedata
HERE=os.path.dirname(os.path.abspath(__file__))
tree=ast.parse(open(HERE+"/clubs.py").read())
N=[ast.literal_eval(n.value) for n in tree.body if isinstance(n,ast.Assign) and getattr(n.targets[0],"id","")=="N"][0]
def words(s): # "El Fassi" is one surname
    o=[]
    for w in s.split():
        w=w.replace("_"," ")
        if o and o[-1] in("El","De","Van","Ben","Den","Aït","Da","Di"): o[-1]+=" "+w
        else: o.append(w)
    return o
out={k:(words(f),words(l)) for k,(f,l) in N.items()}
g="Kofi Kwabena Kwame Yaw Kojo Kwaku Ebo Fiifi Nii Kobina".split(); gl="Acheampong Amankwah Ansah Asamoah Boakye Danso Mensah Owusu Quaye Sarpong Tetteh Yeboah Addo Ofori Agyei".split()
out["ng"]=([x for x in out["ng"][0] if x not in g],[x for x in out["ng"][1] if x not in gl]); out["gh"]=(g+["Daniel","Samuel","Emmanuel","Francis","Joseph"],gl)
OWN={"cm":("Serge Alain Blaise Yves Thierry Martial Fabrice Cedric Landry Gaetan Rodrigue Arsene","Mbarga Ndongo Ekambi Tchamba Fotso Ngando Kameni Essomba Biyong Atangana Nkolo Manga Ebogo Tabe"),
"ke":("Brian Kevin Dennis Otieno Kamau Juma Hassan Salim Baraka Elias Collins Musa Rashid Amani","Odhiambo Wanjala Kiptoo Barasa Mwangi Njoroge Kimani Ochieng Wafula Mutua Mushi Mfinanga Kessy Mwakyembe Lyimo"),
"zm":("Chanda Mwape Bwalya Mulenga Kelvin Mutale Lubinda Evans Gift Chola Moses Kondwani Lameck Emmanuel","Phiri Banda Tembo Zulu Mwila Sakala Kunda Musonda Chileshe Lungu Kabwe Sichone Mumba Ngosa Nyirenda"),
"za":("Sipho Thabo Lunga Kagiso Themba Bongani Sibusiso Teboho Lebo Katlego Ayanda Mandla Siyanda Tumelo","Dlamini Nkosi Mokoena Khumalo Mahlangu Ndlovu Molefe Sithole Radebe Zwane Maluleke Mthembu Mabena Motaung"),
"cd":("Chancel Yannick Cedric Merveille Gedeon Christian Dieu Glody Trésor Hervé Jonathan Héritier Rodrigue Fiston","Kabongo Mukendi Ilunga Tshibola Kasongo Mbayo Lubala Ngoy Kalala Mutonga Kitenge Mwamba Nsimba Bolingi"),
"ro":("Andrei Ionuț Florin Cristian Mihai Radu Vlad Bogdan Alin Denis Răzvan Ștefan","Popa Marin Dumitru Stoica Lazăr Munteanu Rusu Neagu Ciobanu Moldovan Oprea Dragomir Tudose"),
"hu":("Ádám Bence Dániel Gergő Márk Zoltán Tamás Péter Balázs Attila Krisztián Levente","Kovács Szabó Tóth Varga Kiss Molnár Németh Farkas Balogh Takács Juhász Lakatos Mészáros"),
"he":("Eran Yonatan Omri Dor Shai Gil Tal Noam Eyal Gavriel Nir Oren","Levi Cohen Biton Peretz Mizrahi Avraham Dahan Golan Azulay Shahar Harel Barak"),
"ir":("Reza Ali Hossein Mehdi Saeid Milad Omid Amir Kaveh Farhad Behnam Shahin","Karimian Rostami Hosseini Jafari Sadeghi Moradi Kazemi Ahmadpour Rahimi Shirazi Bagheri Tehrani Noori"),
"kz":("Dauren Arman Nurlan Aibek Yerlan Askhat Timur Serik Baktiyar Marat Ruslan Azamat","Zhumabek Akhmetov Suleimen Ospanov Tulegen Abilov Kenzhebek Sadykov Iskakov Nurgali Bekov Omarov"),
"th":("Somchai Anan Krit Niran Thanawat Phakin Supachai Chanon Ekanit Worachit Pansa Kittisak","Srisai Chaiyong Boonmee Saetang Wongsa Kaewprom Promsri Rattana Thongkam Sukjit Panya Inthanon")}
for k,(f,l) in OWN.items(): out[k]=(f.split(),l.split())
plain=lambda s:"".join(c for c in unicodedata.normalize("NFKD",s.replace("ı","i").replace("ø","o").replace("Ø","O").replace("ł","l").replace("đ","d")).lower() if c.isalpha())
real={plain(r["name"]) for r in csv.DictReader(gzip.open(sys.argv[1],"rt"))}
# a real "Firstname Middle Surname" is as well known by the first and the last
for r in csv.DictReader(gzip.open(sys.argv[1],"rt")):
    w=r["name"].split()
    if len(w)>2: real.add(plain(w[0]+w[-1]))
rows=[]; every=0; hit=0
for k,(f,l) in out.items():
    f=list(dict.fromkeys(f)); l=list(dict.fromkeys(l)); bad=["%d.%d"%(i,j) for i,a in enumerate(f) for j,b in enumerate(l) if plain(a+b) in real or plain(b+a) in real]
    every+=len(f)*len(l); hit+=len(bad); rows.append("%s|%s|%s|%s"%(k,",".join(f),",".join(l),",".join(bad)))
open(HERE+"/../training/assets/names.txt","w").write("\n".join(rows)+"\n"); print(len(real),"real names;",every,"pairs,",hit,"never made")
