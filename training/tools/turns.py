# python3 tools/turns.py file... : the middle of what turns.gd wrote, for turns with the ball at his feet (never more than 1.7 m from a boot); passes and shots on the turn apart
import re, sys, statistics as st
rows = {"dribble": [], "kick": []}; far = 0
for f in sys.argv[1:]:
    for l in open(f):
        if not l.startswith("T "): continue
        g = re.search(r"turn (N) in (N) s \(fastest (N) deg/s\) speed (N) > (N) > (N) hip (N) lean (N) wide (N) arms (N) ball (N) touches (N) (\w+)".replace("N", r"-?[\d.]+"), l)
        if not g: print('unread:', l); continue
        v = [float(x) for x in g.groups()[:12]] + [g.group(13) == "kept"]
        if v[10] > 1.7 or v[0] < 60: far += 1; continue
        rows["kick" if "kick" in l else "dribble"].append(v)
for k, r in rows.items():
    if not r: continue
    m = [st.median(x[i] for x in r) for i in range(11)]
    print("%-7s %3d turns | %.0f deg in %.2f s, fastest %.0f deg/s | speed %.1f > %.1f > %.1f | hip %.2f lean %.0f feet %.2f hands %.2f | with a touch in it %.0f%% | kept %.0f%% | over 0.7 s %.0f%%" % (k, len(r), *m[:10], 100*st.mean(x[11] > 0 for x in r), 100*st.mean(x[12] for x in r), 100*st.mean(x[1] > 0.7 for x in r)))
print("ball away or small turn:", far)
