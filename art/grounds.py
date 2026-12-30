# What each club's ground is like, after the real ground of the club it stands for: outline, tiers, roof and landmarks, never its name, crest or sponsors.
# python3 art/grounds.py   writes game/data/grounds.json
# club | outline: box (four stands), or a number: the corner's radius | touchline to front row, goal line to front row | rows, tier by tier: main / right / far / left | roof (and which sides have one: m r f l) | landmarks | the rest
import json,re
T='''
Eastbridge City|14|8.6 11.5|26 8 22/26 10 20/26 8 22/26 8 18|cable|masts|seat=#5fb4e6 seat2=#16305f pattern=edge roofing=#c9ced2
Highmoor|20|10 14|26 8 25/26 8 25/26 8 25/26 8 25|dish||seat=#c8202e roofing=#d8dcdf rim=#e8eaec wall=#9aa0a4
Kingswharf|4|7.5 10|22 10 18/20 18/20 9 16/20 18|flat||town=flats wall=#b3a48c
Merrow Port|box|7.5 9|24 12 22/26 20/24 16/60|posts||town=houses wall=#8f3a2e rim=#b01c26 seat2=#b01c26 mast=#b01c26
Whitmarsh|12|8 9|26 8 22/26 8 20/26 8 22/68|cable||seat=#1b2a52 seat2=#e8eaee pattern=edge roofing=#cfd3d6 wall=#9ea3a8 town=houses
Redcastle United|3|8 11|28 13 26/28 20/34/28 20|posts||seat2=#f0f0f0 steel=#eceef0 rim=#eceef0 roofing=#b8bdc0
Tynegate|5|7.5 9|28 9 26/28 13/26/28 9 26|flat||seat=#26282d seat2=#e6e6e6 pattern=edge roofing=#aab4ba steel=#f2f4f5 town=flats
Southcliffe|box|6.5 8|17/14/14/17|flat||town=trees pattern=stripes gate=0.96
Greenhollow|box|7 8.5|24/22 13/22 18/18 14|flat|pylons|town=houses wall=#8f4334
Seahaven Albion|6|8 10|24 6 14/28/24 12/28|barrel||roofing=#dfe3e6 seat2=#f0f0f0 pattern=stripes town=trees
Beacon Lane|2|6.5 8|20 11/22/18/24|flat||pattern=mixed seat=#c0202c seat2=#e8b923 town=flats wall=#55585c
Ashdown Park|box|7.5 9|24 20/20 14/22 18/28 25|posts||rim=#6e1f3c steel=#8fb9d6 wall=#8c3b2b town=houses seat2=#8fc6ea pattern=edge
Dockside Athletic|42|19 25|28 28/28 28/28 28/28 28|cable||seat=#f1f1ee seat2=#75203a pattern=stripes track=#6b2a3f roofing=#e6e8ea steel=#f2f2f2 boxes=0
Merrow Town|4|7.5 9|26 8 18/26 16/26 8 18/62|barrel||roofing=#44505c wall=#7c4534 seat2=#f0f0f0 town=flats
Glasshill|box|6.5 8|26/15/28/20 15|flat|pylons|town=houses seat2=#c8202e pattern=halves wall=#a4553f
Wearmoor|5|8 10|28 8 14/28 14/36/36|flat||steel=#f4f4f4 roofing=#c0c4c7 seat2=#f0f0f0 pattern=edge
Aireford|box|8 10|30/32/26 6 22/34|flat|pylons|seat=#23479a seat2=#f0c419 pattern=edge wall=#c7c5bd town=houses
Riverside Green|box|6.5 8.5|18 14/30/20/30|flat|cottage|town=trees seat=#1a1a1c seat2=#e6e6e6 pattern=checks wall=#9c4a37 steel=#d8dadb
Black Heath Rangers|box|8 11|26/28/18 6 14/20 18|flat||wall=#8a4534 seat2=#26231c rim=#f0a21c steel=#f0a21c town=houses
Calderbrook|box|6.5 8|24/20/20 14/20 14|flat|pylons|town=houses wall=#99836a seat2=#8cc7e8 pattern=halves
Real Castellar|6|8 10|28 12 14 18/28 12 14 18/28 12 14 18/28 12 14 18|ring||seat=#1f3f8f seat2=#f2f2f2 pattern=edge glow=#cfd6dc wall=#c5cbd0 roofing=#dfe4e8 town=flats
Catalana Comtal|28|10.5 14|36 28 18/36 28 18/36 28 18/36 28 18|flat m||seat=#1e3f94 seat2=#a6203b pattern=stripes wall=#c0b8a8 boxes=0 town=flats
Atlético Manzanar|22|9.5 13|28 8 25/28 8 22/28 8 25/28 8 22|ring||roofing=#f3f5f6 seat2=#f0f0f0 pattern=stripes wall=#a8a49c
Villamar|2|6.5 8|22 15/22 15/22 15/22 15|flat||seat=#f1cf1c seat2=#f1cf1c rim=#f1cf1c wall=#e0c22a town=flats
Real Costanera|8|8 9|28 16/28 14/28 16/28 14|wave||roofing=#5b9ad6 glow=#3f86cf pattern=stripes town=flats
Real Verdal|8|8 10|28 14 18/28 14/28 14 18/28 14 18|flat m||seat2=#f0f0f0 pattern=stripes town=flats
Athletic Arriaga|12|7.5 9.5|30 8 22/30 8 22/30 8 22/30 8 22|ring||roofing=#eef0f1 seat=#c81f2a seat2=#f0f0f0 glow=#e9e4e0 town=flats
Gironda|box|7 9|20/16/20/16|flat m||seat2=#f0f0f0 pattern=stripes town=trees
Celtas de Ría|box|8 10|20 13/20/20 13/20|flat m f|pylons|seat2=#e8eef2 town=flats
Sevira|12|7.5 9|26 22/26 20/26 22/26 20|flat m||seat=#c81f2a seat2=#c81f2a wall=#d9d3c8 town=flats boxes=0
Barrio Blau|5|7.5 9|22 20/22 20/22 20/22 20|flat||seat2=#f0f0f0 pattern=stripes roofing=#5f88b8 town=flats
Valdoria|4|7 8.5|24 14 25/24 14 25/24 14 25/24 14 25|flat m||seat=#e98a1f seat2=#1b1b1d pattern=bands wall=#cfc6b4 town=flats boxes=0
Granota|4|7 9|20 14/20 14/20 14/20 14|cable||seat2=#a3203c pattern=halves roofing=#e9ecee town=flats
Palmerar|box|7.5 9.5|22 16/22 12/22 16/22 12|flat m|pylons|seat=#12834a seat2=#f0f0f0 pattern=checks town=trees
Navarro Rojo|3|6.5 8|22 20/22 20/22 20/22 20|flat||roofing=#8d1a26 rim=#a51d2a steel=#a51d2a seat2=#c11f30 glow=#7d141f town=flats
Vallés Rayo|box|6.5 8|18 10/0/18 10/20|flat m|pylons|seat=#e8e8e4 seat2=#d8232f pattern=stripes town=flats
Getamar|3|7.5 9|28/28/28/28|flat m||seat2=#1e4db0 town=flats wall=#aab6c8
Illa Roja|8|9 11|26 8/28/26 8/28|flat m f||seat2=#26262a pattern=edge town=trees
Vitoral|box|6.5 8|18 10/18 8/18 10/18 8|flat|pylons|seat2=#f0f0f0 pattern=stripes town=trees
Real Carbayo|12|8 10|22 20/22 18/22 20/22 18|ring||roofing=#6f97c8 seat2=#f0f0f0 town=trees
Serpente Milanese|5|8 10|28 26 22/28 26 22/28 28/28 26 22|flat|towers|seat=#2a4fa8 seat2=#c9342e pattern=halves roofing=#c7cdd0 boxes=0 wall=#c3beb2
Zebra Torinese|8|7.5 9|28 6 24/28 6 24/28 6 24/28 6 24|cable|giants|seat=#e9e9e7 seat2=#1a1a1c pattern=stripes roofing=#e2e5e7 wall=#b9bdc0
Lupa Capitolina|46|20 28|44 14/44 14/44 14/44 14|ring||roofing=#f2f4f5 seat=#2b5fa8 seat2=#2b5fa8 track=#a34a35 steel=#f0f0f0 town=trees boxes=0
Diavoli Lombardi|5|8 10|28 26 22/28 26 22/28 28/28 26 22|flat|towers|seat=#c9342e seat2=#2a2b30 pattern=halves roofing=#c7cdd0 boxes=0 wall=#c3beb2
Vesuvio Azzurro|40|16 23|26 24/26 24/26 24/26 24|flat||seat=#3f9fd8 seat2=#e9eef1 pattern=mixed steel=#8f969b track=#4b7fb0 town=flats boxes=0 wall=#b5ada0
Orobica|box|6.5 8|20 8/36/22 12/36|flat||seat2=#24262b pattern=halves town=houses wall=#c9bfa8
Lario|box|6.5 8|20/18/18/20|flat m|pylons|town=trees seat2=#f0f0f0 wall=#d5cfc0
Aquila Romana|46|20 28|44 14/44 14/44 14/44 14|ring||roofing=#f2f4f5 seat=#7fbfe0 seat2=#2b5fa8 pattern=edge track=#a34a35 steel=#f0f0f0 town=trees boxes=0
Felsina|34|11 16|38/38/38/38|flat m|spire|seat2=#1c2c5a pattern=halves wall=#a85a40 mast=#a8553c town=trees
Giglio Viola|36|10 15|38/38/38/38|flat m|spire|seat2=#5b2a86 wall=#cfc7b8 mast=#d8d2c4 town=houses
Emilia Verde|box|8 11|22 12/22/22 12/22|flat m f|pylons|seat2=#1c1c1e pattern=stripes town=trees
Friulana|10|8 10|30/30/30/30|ring|giants|pattern=mixed seat=#e9c83a seat2=#3a6fb0 roofing=#c4cacd glow=#a9b1b6
Isola Rossoblu|box|7 9|20/18/20/18|flat m|pylons|seat2=#1a2f60 pattern=halves town=flats steel=#4a78b0
Ducale|6|7 9|22 10/26/22 10/26|flat m f||seat=#f0c92e seat2=#1c3e8c pattern=halves town=houses wall=#d8b36a
Toro Granata|34|10 15|22 6 14/22 6 12/22 6 14/22 6 12|ring||seat2=#d8d8d6 pattern=edge roofing=#d5d9dc town=flats
Lanterna|box|6.5 8|24 20/22 18/24 20/22 18|posts|keeps|mast=#a8402f wall=#a8402f rim=#a92233 seat2=#1b2b58 pattern=halves town=flats keep=5
Salentina|32|11 16|22 18/22 18/22 18/22 18|flat m|pylons|seat=#e8c61f seat2=#c9202e pattern=stripes town=trees boxes=0 wall=#e0d3b8
Torre Pendente|24|8 12|20/20/20/22|flat m|pylons|seat2=#1b1b1d town=houses wall=#d9c9a8
Violino|box|6.5 8|20 8/22/20/22|flat m|pylons|seat2=#a6a9ad town=houses wall=#b8654a
Scala Veronese|38|15 22|20 10 16/20 10 16/20 10 16/20 10 16|ring||seat2=#f3cf2a pattern=halves track=#b0573f roofing=#c9ced1 town=trees wall=#c2bcae boxes=0
Isarstadt|16|8.5 11|26 14 24/26 14 24/26 14 24/26 14 24|shut||glow=#d8202c seat=#a9adb2 seat2=#c81f2a pattern=edge roofing=#eceff1
Pleissenburg|14|9 12|28 22/28 22/28 22/28 22|ring||seat=#e6e7e8 seat2=#d3213a pattern=edge roofing=#dfe3e5 town=trees
Westfalen Gelb|3|7.5 8.5|30 34/30 30/30 34/80|flat|masts|mast=#f2d315 seat=#f2d315 seat2=#1b1b1c pattern=edge rim=#1b1b1c roofing=#a3a8ab town=trees
Rheinwerk 04|14|8 10|24 13/24 13/24 13/24 13|shut||roofing=#e4e7e9 seat2=#26262a town=trees
Neckartal|16|8.5 11|30 24/30 22/30 24/30 22|ring||roofing=#f4f5f5 seat=#d3212e seat2=#f0f0f0 pattern=stripes glow=#d9dde0
Mainadler|14|8.5 11|28 24/28 22/28 24/28 22|cable||roofing=#eef0f1 seat=#2a2b2f seat2=#d9242f pattern=edge town=trees
Kraichfeld|8|8 10|24 8/30/24 8/30|cable||roofing=#eceeef seat2=#f0f0f0 pattern=stripes town=trees
Breisgauer SC|3|7.5 9|30/30/30/30|flat||seat=#3a3c40 seat2=#c92330 pattern=stripes town=trees steel=#54585c
Weserhafen|12|9 12|22 20/22 18/22 20/22 18|flat|pylons|seat2=#f0f0f0 pattern=checks roofing=#5f7b8c town=trees
Autostadt Grün|8|8 10|22 14/22 14/22 14/22 14|ring||roofing=#dfe5e0 seat2=#f0f0f0 pattern=stripes town=trees
Niederrhein Fohlen|5|8 10|26 22/26 20/26 22/26 20|flat||seat=#1c1d1f seat2=#138650 pattern=halves steel=#138650
Domstadt Köllen|box|7.5 9|28 20/28 18/28 20/28 18|posts|keeps|lantern=1 seat=#d5232f seat2=#e8e8e8 pattern=edge rim=#c9ced2 town=trees
Fuggerstadt|5|7.5 9|32/32/32/32|flat||seat=#4a4d50 seat2=#c52433 pattern=mixed glow=#2f7a52 town=trees
Rheinhessen 05|box|7.5 9.5|32/30/32/30|posts||rim=#cc2130 steel=#cc2130 seat2=#f0f0f0 town=trees
Eisern Köpenau|box|6.5 8|20 7/24/24/24|flat|pylons|wall=#8f4030 seat2=#3c3e42 pattern=halves town=trees
Hanseat Elbe|12|8.5 11|26 22/26 22/26 22/26 22|cable|masts|seat=#c9ccd0 seat2=#1f56a6 pattern=stripes roofing=#eceeef town=trees
Brenztal 46|box|6.5 8|18/16/16/18|flat m f|pylons|town=trees seat2=#1b3c80
Kiezhafen|box|7 8.5|22 9/22/24/22|flat|pylons|town=flats seat2=#e8e4dc pattern=checks wall=#8f4a36
Lutèce Paris|20|9 12|26 8 20/26 8 18/26 8 20/26 8 18|dish||seat=#1b2c5c seat2=#c8202e pattern=bands wall=#bdb8ac rim=#c9c4b8 roofing=#a9adb0 town=flats
Phocée Marseille|14|9 12|32 20/28 24/32 20/28 24|wave||seat=#e6ebee seat2=#39a7dc pattern=stripes roofing=#f2f4f5 glow=#dfe7ec town=flats
Alsace Racing|box|7.5 9|24 9/26/24 9/26|flat||seat2=#f0f0f0 pattern=stripes town=trees
Rocher Monégasque|32|14 20|26/24/26/22|barrel m f|arches|seat=#e9c234 seat2=#d22230 pattern=halves track=#b1553f roofing=#e6ded0 town=flats wall=#d9c7ae
Armor Rouge|6|7.5 9|24 13/24 13/24 13/24 13|flat||seat2=#26262a pattern=stripes town=trees
Flandre Lilloise|14|8.5 11|26 8 20/26 8 20/26 8 20/26 8 20|shut||seat=#c5212f seat2=#8f98a0 pattern=mixed glow=#b9c4cc roofing=#d9dee1
Artois Sang et Or|box|7 8.5|22 19/22 17/22 19/22 17|flat||seat2=#d2212d pattern=halves rim=#d2212d town=houses wall=#9b4634
Confluence Lyonnaise|16|8.5 11|28 7 22/28 7 20/28 7 22/28 7 20|ring|masts|roofing=#f1f3f4 seat=#e6e8ea seat2=#1d3f9a pattern=checks
Baie des Anges|12|8.5 11|28 18/28 16/28 18/28 16|wave||roofing=#e9edef glow=#dde6e6 seat2=#c4202e pattern=checks town=trees
Garonne Violette|18|9 12|30 8/30 6/30 8/30 6|ring||roofing=#eceef0 seat2=#d9d9de pattern=stripes town=trees
Merlu Breton|box|7 9|20 8/16/20 8/20|flat|pylons|seat2=#26262a town=houses
Paris Rive Gauche|5|7 9|26/24/22/24|wave||glow=#c9d3da roofing=#dde2e6 town=flats
Bourgogne AJ|box|6.5 8|22/18/22/18|flat|pylons|seat=#1d57a8 seat2=#f0f0f0 town=trees
Canari Atlantique|18|9 12|30 10/28 6/30 10/28 6|dish||rim=#f0f0ee roofing=#e6e4dc seat2=#138448 pattern=edge town=trees
Finistère 29|box|6.5 8|18/18/16/18|flat|pylons|town=houses seat2=#f0f0f0
Anjou Noir|box|6.5 8|18 8/18/18/18|flat|pylons|seat=#2a2b2e seat2=#e8e8e8 pattern=halves town=houses
Moselle Grenat|box|7 8.5|26 13/22/24/22|flat|pylons|seat2=#e8e8e8 pattern=edge town=houses
Port Normand|10|8 10|28 7/28 7/28 7/28 7|ring||glow=#2f79c4 roofing=#6fa4d4 seat=#2f5f9f seat2=#8fc4e6 pattern=stripes
Pharaon Kahira|50|24 32|46 14/46/46/46|flat m|pylons|seat2=#f0f0f0 pattern=halves track=#b24a34 wall=#d8c8a4 boxes=0 gate=0.95
Nil Blanc SC|50|24 32|46 14/46/46/46|flat m|pylons|seat=#e6e2d6 seat2=#d2222e pattern=stripes track=#b24a34 wall=#d8c8a4 boxes=0
Pyramide Azur|44|20 28|34/28/34/28|flat m|pylons|seat2=#f0c030 pattern=halves track=#3f6fae wall=#dccda8 gate=0.8
Lion Vert Casa|42|17 25|44/42/44/42|flat m|pylons|seat2=#f0f0f0 pattern=halves track=#b0513a wall=#e6e0d2 town=flats gate=0.97
Étoile Rouge Casa|42|17 25|44/42/44/42|flat m|pylons|seat2=#f0f0f0 pattern=halves track=#b0513a wall=#e6e0d2 town=flats gate=0.97
Royal Remparts|20|10 14|30 8 26/30 8 26/30 8 26/30 8 26|ring||seat=#a8202c seat2=#1f7a48 pattern=mixed glow=#e0c890 roofing=#ece8de
Oranger Berkani|box|7 9|20/16/20/16|flat m|pylons|seat2=#f0f0f0 town=trees wall=#dcc9a4
Sang et Or Tunis|40|18 26|28 22/28 20/28 22/28 20|barrel m f|pylons|seat2=#c8202e pattern=halves track=#a84632 roofing=#e6e8ea town=trees
Mouloudia Bahdja|14|9 12|28 14/28 14/28 14/28 14|ring||seat2=#128048 pattern=stripes roofing=#e9ebec wall=#e0dccf
Montagne Kabyle|14|9 12|30 18/30 18/30 18/30 18|ring||seat2=#128048 pattern=stripes roofing=#eef0f0 wall=#dcd6c6 glow=#d9e0d0
Tshwane Golden|box|7 9|24 8 22/26 18/24 8 22/26 18|flat||seat=#2f5fb0 seat2=#f5d327 pattern=bands town=flats
Soweto Bucs|14|9 12|30 8/30/30 8/30|ring||seat=#2a2b2e seat2=#d8d8d6 pattern=stripes roofing=#d9dcde town=houses
Amakhosi Star|24|12 16|36 10 28/36 10 28/36 10 28/36 10 28|ring||seat=#e2801f seat2=#e2801f glow=#a8632c wall=#a8632c roofing=#cfc6b6
Corbeau Lubumbashi|box|7 9|20/14/20/14|flat m f|pylons|seat2=#e8e8e8 pattern=checks town=trees wall=#b87a55
Kariakoo Lions|40|18 26|26 18/26 16/26 18/26 16|ring||seat2=#f0f0f0 pattern=stripes track=#3d6cab roofing=#dfe3e4 town=trees boxes=0
Jangwani Young|40|18 26|26 18/26 16/26 18/26 16|ring||seat2=#128048 pattern=stripes track=#3d6cab roofing=#dfe3e4 town=trees boxes=0
Copperbelt Power|40|17 25|28 16/28 14/28 16/28 14|barrel m f|pylons|seat2=#128048 pattern=halves track=#b5563c roofing=#4f8a5c town=trees
Kitwe Miners|box|7 9|16/10/14/10|flat m|pylons|seat2=#f0f0f0 town=trees wall=#c98a60
Mimosa Abidjan|38|16 24|34/30/34/30|flat m|pylons|seat2=#1c1c1e pattern=halves track=#b0523a town=flats wall=#d9d0ba
Aba Elephants|box|7.5 9.5|18/14/18/14|flat m|pylons|seat2=#f0f0f0 town=trees wall=#c79f76
'''
clubs=[c['name'] for c in json.load(open('game/data/clubs.json'))['clubs']];out={}
for l in T.strip().split('\n'):
    name,shape,back,rows,roof,extra,rest=l.split('|');r=roof.split();q=dict(shape='box' if shape=='box' else 'round',bend=0 if shape=='box' else float(shape),back=[float(x) for x in back.split()],rows=[[int(x) for x in s.split()] for s in rows.split('/')],roof=r[0],extra=extra.split())
    if r[1:]:q['only']=['mrfl'.index(x) for x in r[1:]]
    if shape=='box':q['long']=[106 if q['rows'][0][0]>16 else 92,74 if q['rows'][1][0]>16 else 64,106 if q['rows'][2][0]>16 else 84,74 if q['rows'][3][0]>16 else 64]
    for k,v in re.findall(r'(\w+)=(\S+)',rest):q[k]=float(v) if re.fullmatch(r'[\d.]+',v) else v
    assert len(q['rows'])==4 and name in clubs,name
    out[name]=q
assert set(out)==set(clubs),set(clubs)-set(out)
json.dump(out,open('game/data/grounds.json','w'),ensure_ascii=False,separators=(',',':'));print(len(out),'grounds,',len({json.dumps([v[k] for k in('shape','bend','back','rows','roof','extra')]) for v in out.values()}),'different builds')
