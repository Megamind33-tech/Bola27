# adds up the FIVES lines of tools/fives.gd: python3 fives.py files
import sys, json
R = [json.loads(l[6:]) for f in sys.argv[1:] for l in open(f) if l.startswith("FIVES ")]
m = sum(r["play"] for r in R) / 3600; tot = lambda k, i: sum(r[k][i] for r in R); st = lambda k, i: sum(r["stats"][k][i] for r in R)
print("%d games, %.0f min of play, ball ours %.0f%%, near their goal with it %.0f s, ball nobody's at most %.1f s, a goalkeeper holds it at most %.1f s, stuck %d" % (len(R), m, 100 * sum(r["mine"] for r in R) / max(1, sum(r["play"] for r in R)), sum(r["box"] for r in R) / 60, max(r["longest"] for r in R) / 60, max(r["kept"] for r in R) / 60, sum(r["stuck"] for r in R)))
for k in ("side", "lob"):
    n = max(1, sum(tot(k, i) for i in range(4))); print("  %-5s %3d: to a mate %d%%, theirs %d%%, nobody %d%%, lost before the kick %d%%" % (k, n, *[100 * tot(k, i) // n for i in range(4)]))
w = sorted(x for r in R for x in r["waits"]); print("  key to kick, middle one %.2f s" % (w[len(w) // 2] if w else 0))
fi = sorted(x for r in R for x in r["fired"]); print("  shots asked %d, struck %d after %s s, robbed first %d" % (sum(r["asked"] for r in R), len(fi), [round(fi[min(len(fi) - 1, int(len(fi) * q))], 2) for q in (0.5, 0.8, 0.99)] if fi else "-", sum(r["lost"] for r in R)))
print("  waits for passes 80%% %.2f, worst %.2f s" % (w[int(len(w) * 0.8)], w[-1]) if w else "")
print("  passes %s good %s shots %s tackles %s saves %s GOALS %d : %d" % ([st("passes", i) for i in (0, 1)], [st("good", i) for i in (0, 1)], [st("shots", i) for i in (0, 1)], [st("won", i) for i in (0, 1)], [tot("saves", i) for i in (0, 1)], tot("score", 0), tot("score", 1)))
