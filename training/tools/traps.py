# traps.py : "if a: x; if b: y" on one line and "else:" under it. GDScript gives that else to the INNER if, not to the one it stands under. Prints every such place; ends with 1 if there is one.
import glob, os, re, sys
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
def bare(l):
    out = ''; q = None; i = 0
    while i < len(l):
        c = l[i]
        if q:
            if c == '\\': i += 2; continue
            if c == q: q = None
        elif c in '"\'': q = c
        elif c == '#': break
        else: out += c
        i += 1
    return out
bad = 0
for fn in sorted(glob.glob('scripts/*.gd') + glob.glob('tools/*.gd')):
    L = open(fn).read().split('\n')
    for i, l in enumerate(L):
        m = re.match(r'^(\t*)(else|elif)\b', l)
        if not m: continue
        j = i - 1
        while j >= 0 and (not L[j].strip() or L[j].lstrip().startswith('#')): j -= 1
        if not re.match('^' + m[1] + r'(if|elif)\b', L[j]): continue
        deep = 0
        for t in re.finditer(r'[(\[{)\]}]|(?<=[;:])\s*if\b', bare(L[j])):
            if t[0] in '([{': deep += 1
            elif t[0] in ')]}': deep -= 1
            elif deep == 0: bad += 1; print(f'{fn}:{i + 1}: this {m[2]} belongs to the inner if of the line above'); break
print('TRAPS', bad); sys.exit(bad > 0)
