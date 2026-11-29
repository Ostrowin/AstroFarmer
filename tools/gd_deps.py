"""Graf zależności kompilacji GDScript: które skrypty kompilują się przy wczytaniu sceny i skąd się biorą.

Krawędź = odwołanie do class_name w kodzie (poza komentarzami i napisami) albo preload skryptu / sceny.
Odwołanie do klasy kompiluje ją razem z jej zależnościami (i jej preload), więc jedno `x is BossBagna`
we wspólnym skrypcie wciąga do łąki pół bagna. Wypisuje skrypty lasu i bagna z łańcuchem, który je wciąga.

    python tools/gd_deps.py .                      # łąka i baza
    python tools/gd_deps.py . scenes/levels/expedition_meadow.tscn scripts/expedition/pickup.gd
"""
import re, os, sys, collections

sys.stdout.reconfigure(encoding="utf-8")

ROOT = sys.argv[1]
os.chdir(ROOT)
cls = {}
files = []
for d, _, fs in os.walk('scripts'):
    for f in fs:
        if f.endswith('.gd'):
            p = os.path.join(d, f).replace(os.sep, '/')
            files.append(p)
            m = re.search(r'^class_name\s+(\w+)', open(p, encoding='utf-8').read(), re.M)
            if m:
                cls[m.group(1)] = p

STR = re.compile(r'"(?:[^"\\]|\\.)*"')


def strip(src):
    out = []
    for line in src.split('\n'):
        s = STR.sub(lambda m: '"' + ' ' * (len(m.group(0)) - 2) + '"', line)
        i = s.find('#')
        out.append(s[:i] if i >= 0 else s)
    return '\n'.join(out)


def scene_scripts(path, seen=None):
    seen = seen or set()
    if path in seen:
        return []
    seen.add(path)
    try:
        src = open(path, encoding='utf-8').read()
    except Exception:
        return []
    res = re.findall(r'path="res://([^"]+\.gd)"', src)
    for t in re.findall(r'path="res://([^"]+\.tscn)"', src):
        res += scene_scripts(t, seen)
    return res


edges = collections.defaultdict(set)
for p in files:
    src = open(p, encoding='utf-8').read()
    code = strip(src)
    for c, f in cls.items():
        if f != p and re.search(r'\b%s\b' % c, code):
            edges[p].add(f)
    for t in re.findall(r'preload\("res://([^"]+)"\)', src):
        if t.endswith('.gd'):
            edges[p].add(t)
        elif t.endswith('.tscn'):
            edges[p].update(scene_scripts(t))


def closure(starts):
    par = {s: None for s in starts}
    q = collections.deque(starts)
    while q:
        u = q.popleft()
        for v in sorted(edges[u]):
            if v not in par:
                par[v] = u
                q.append(v)
    return par


BIOME = re.compile(r'(forest|marsh|mushroom|sporekin|spore|rot_|rotling|bogmaw|bog_|razorwing|sporebat|shoebill|puffer|hammer_cap|deep_spot|hallucination|basilisk|titan|cocoon|detail_gen|glade|shelf|cave)')
scenes = [('łąka', 'scenes/levels/expedition_meadow.tscn'), ('baza', 'scenes/main.tscn')]
if len(sys.argv) > 2:
    scenes = [(a, a) for a in sys.argv[2:]]
for name, scene in scenes:
    starts = sorted(set(scene_scripts(scene))) if scene.endswith('.tscn') else [scene]
    par = closure(starts)
    bio = [f for f in par if BIOME.search(os.path.basename(f))]
    print('== %s: %d skryptów w kompilacji, z lasu/bagna: %d' % (name, len(par), len(bio)))
    for f in sorted(bio):
        chain = [f]
        u = par[f]
        while u:
            chain.append(u)
            u = par[u]
        print('   ' + ' <- '.join(os.path.basename(x).replace('.gd', '') for x in chain))
