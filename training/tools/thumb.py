# python3 tools/thumb.py file... : the sums of what thumb.gd wrote
import json, re, sys
n = [0.0] * 21; k = 0; L = {"kick": [], "ball": [], "body": [], "robbed": 0, "peaks": []}
for f in sys.argv[1:]:
    for l in open(f):
        if l.startswith("LATE "):
            for a, b in json.loads(l[5:]).items(): L[a] += b
        if l.startswith("THUMB "): v = [float(x) for x in re.findall(r"\d+\.?\d*", l)]; k += 1; n = [a + b for a, b in zip(n, v[1:] + [0] * 21)]
o, t, mine, near, lon, ch, own, him, loose, under, met, pas, right, got, theirs, shots, ok, side = n[:18]
if k: print("%d matches | mark on the nearest %.0f%%, he is %.1f m from the ball, the nearest %.1f m, longest wrong %.1f s, changes %.0f | past him: own %d, to him %d, loose %d (feet over it %d), met %d | passes %d: man meant %.0f%%, he got it %.0f%%, theirs %.0f%% | shots %d, between the posts %d, side meant %d" % (k, 100*o/max(t,1), mine/k, near/k, lon/k, ch, own, him, loose, under, met, pas, 100*right/max(pas,1), 100*got/max(pas,1), 100*theirs/max(pas,1), shots, ok, side))

def q(x, p): x = sorted(x); return x[min(int(len(x) * p), len(x) - 1)] if x else -1
print("from key to kick: half within %.2f s, 9 in 10 within %.2f s, robbed first %d of %d | new way on the stick: ball turned after %.2f s (9 in 10: %.2f), body after %.2f s (%.2f), %d turns, lost it %d" % (q([x for x in L["kick"] if x < 9], .5), q([x for x in L["kick"] if x < 9], .9), sum(x >= 9 for x in L["kick"]), len(L["kick"]), q(L["ball"], .5), q(L["ball"], .9), q(L["body"], .5), q(L["body"], .9), len(L["ball"]), L["robbed"]))
for a, b, t in ((0, 2.5, "slow"), (2.5, 4.6, "at a run"), (4.6, 9, "sprinting")): x = [p for p, v in L["peaks"] if a <= v < b]; print("  farthest from him between two touches, %s: half %.2f m, 9 in 10 %.2f m (%d)" % (t, q(x, .5), q(x, .9), len(x)))
