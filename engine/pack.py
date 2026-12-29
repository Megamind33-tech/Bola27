"""Bundles the match engine's data files into one file for the game: python3 pack.py <engine data folder> <out>. Pictures and the old stadium stay out."""
import os, re, struct, sys
def nearer(m): # the goals stand at 55 m in the original data; our pitch ends at 52.5 m
    x = float(m[2]); return b"%s%.4f" % (m[1], x - 2.5 if x > 0 else x + 2.5)
root, out = sys.argv[1:]
with open(out, "wb") as f:
    for folder, _, names in sorted(os.walk(root)):
        for name in sorted(names):
            path = os.path.join(folder, name); key = os.path.relpath(path, root)
            if not key.startswith("media/") or not key.endswith((".anim", ".util", ".ase", ".object")) or "test.ase" in key or "/menu/" in key: continue
            data = open(path, "rb").read(); key = key.encode()
            if name == "goals.ase": data = re.sub(rb"(\*MESH_VERTEX\s+\d+\s+)(-?[\d.]+)", nearer, data)
            f.write(struct.pack("<II", len(key), len(data)) + key + data)
