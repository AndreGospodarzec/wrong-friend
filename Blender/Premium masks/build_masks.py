# Builds the three premium masks with the same method as the Copycat mask. Run:
#   Blender --background --factory-startup --python build_masks.py
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
import kit, bpy
from mathutils import Vector
MAKER = open(os.path.join(HERE, "../Copycat mask/build_mask.py")).read().split("mask, face = shell()")[0]

def start(outline, holes, plate=None, crop=None):
    """The mask maker with another outline and other holes."""
    g = {"__file__": os.path.join(HERE, "x.py")}; exec(MAKER, g); s = g["smooth"]
    g["outline"] = s(outline, n=8)
    if crop: g["outline"] = crop(g["outline"])
    g["eyes_mouth"] = g["holes"] = [s(h, n=k) for h, k in holes]; g["crack_plate"] = [Vector(p) for p in plate] if plate else None
    return g
def mirror(points): return [(-p[0], *p[1:]) for p in reversed(points)]
def both(top, half, bottom): return [top] + half + [bottom] + mirror(half)
def on(g, points, off=0.0): return [Vector((x, g["depth"](x, z)-off, z)) for x, z in points]
def curve(g, points, n=5): return [(p.x, p.y) for p in g["smooth"]([(*p,) for p in points] , n=n)][:(len(points)-1)*n+1]
def make(g, shell_mat, plate_mat, extra, name):
    g["WHITE"], g["DARK"] = shell_mat, plate_mat
    parts = [g["shell"](), g["backing"]()] + extra
    parts = kit.merge(parts, name.replace(" ", ""))
    folder = os.path.join(HERE, name); os.makedirs(folder, exist_ok=True); kit.finish(parts, folder, name)
    cam = kit.studio(); cam.data.lens = 62
    skin = kit.material("Test head", (0.05, 0.05, 0.08), 0.6)
    show = [kit.box((0, 0.72, 0), (1.16, 1.16, 1.22), skin, 0.38, 6), kit.box((0, 0.72, -1.55), (2, 1, 1.7), skin, 0.12, 3)]
    kit.shot(folder, "1 front", (0, -5.4, 0.15), (0, 0.25, 0.05)); kit.shot(folder, "2 three quarter", (3.3, -4.1, 0.8), (0, 0.25, 0.05)); kit.shot(folder, "3 side", (5.4, 0.2, 0.2), (0, 0.25, 0.05))
    for o in show: o.hide_render = True
    kit.shot(folder, "4 back", (-2.4, 4.9, 0.8), (0, 0.25, 0.05))
    show[0].hide_render = False; kit.shot(folder, "5 close-up", (-1.3, -2.7, 0.35), (0, 0, 0.05))
    kit.figure((0, 0.72, -4.6), head=True); kit.shot(folder, "6 on a body", (3.4, -15, -0.9), (0, 0.72, -1.9))
    kit.sheet(folder, ["1 front", "2 three quarter", "3 side", "4 back", "5 close-up", "6 on a body"])

def golden():
    eye = [(0.11, 0.07, True), (0.30, 0.255), (0.51, 0.07, True), (0.30, 0.15)]
    mouth = [(-0.43, -0.12, True), (-0.22, -0.31), (0, -0.36), (0.22, -0.31), (0.43, -0.12, True), (0.30, -0.42), (0, -0.565), (-0.30, -0.42)]
    g = start(both((0, 0.64), [(0.34, 0.58), (0.60, 0.33), (0.655, -0.02), (0.53, -0.42), (0.27, -0.68)], (0, -0.76)), [(eye, 7), (mirror(eye), 7), (mouth, 8)])
    gold, dark, gem = kit.material("Gold", (0.95, 0.60, 0.16), 0.24, 1), kit.material("Dark", (0.02, 0.008, 0.02), 0.9), kit.material("Gem", (1, 0.05, 0.45), 0.1, 0, 0.6)
    extra = []
    for i in range(13):                                       # sun rays, long and short in turn
        a = math.radians(-18 + i*18); long = i % 2 == 0; out = Vector((math.cos(a), 0, math.sin(a))); side = Vector((-math.sin(a), 0, math.cos(a)))
        edge = 0.60 if abs(math.cos(a)) > 0.7 else 0.585; base = out*edge*0.93 + Vector((0, 0.30 - 0.05*abs(math.sin(a)), 0.02)); w, l = (0.105, 0.50) if long else (0.075, 0.33)
        v = [base-side*w, base+side*w, base+out*l*0.45+side*w*0.8, base+out*l*0.45-side*w*0.8, base+out*l+Vector((0, 0.03, 0)), base+Vector((0, -0.07, 0)), base+out*l*0.45+Vector((0, -0.055, 0)), base+Vector((0, 0.05, 0)), base+out*l*0.45+Vector((0, 0.045, 0))]
        extra.append(kit.add("ray", v, [(0, 5, 6, 3), (5, 1, 2, 6), (3, 6, 4), (6, 2, 4), (1, 7, 8, 2), (7, 0, 3, 8), (2, 8, 4), (8, 3, 4), (0, 7, 1, 5)], gold, False))
    for k in (1, -1):
        extra.append(kit.tube(on(g, [(k*x, z) for x, z in curve(g, [(0.07, 0.24), (0.20, 0.37), (0.36, 0.385), (0.53, 0.25)])], 0.012), 0.026, gold, 6, taper=lambda t: 1.15-0.85*t))
        swirl = [(k*(0.475+0.085*(1-t)*math.cos(1.1+t*8.5)), -0.045+0.085*(1-t)*math.sin(1.1+t*8.5)) for t in [i/22 for i in range(22)]]
        extra.append(kit.tube(on(g, swirl, 0.008), 0.015, gold, 5))
    y = g["depth"](0, 0.44); extra += [kit.ball((0, y-0.02, 0.44), (0.17, 0.12, 0.21), gem, 2), kit.tube([Vector((0.105*math.cos(t), y-0.005, 0.44+0.128*math.sin(t))) for t in [i*math.pi/10 for i in range(20)]], 0.022, gold, 6, True)]
    make(g, gold, dark, extra, "Golden smile")

def neon():
    eye = [(0.09, 0.03, True), (0.55, 0.30, True), (0.53, 0.10, True), (0.17, -0.045, True)]
    up, low = [], []
    for i in range(13):                                       # a zigzag grin
        x = -0.48 + i*0.08; mid = -0.39 + 1.05*x*x; gap = 0.075*(1-(abs(x)/0.52)**3)
        up.append((x, mid+gap+(0.028 if i % 2 else -0.028), True)); low.append((x, mid-gap+(0.028 if i % 2 else -0.028), True))
    mouth = up + low[::-1]
    g = start(both((0, 0.50, True), [(0.22, 0.66, True), (0.60, 0.56, True), (0.68, 0.08, True), (0.55, -0.36, True), (0.24, -0.74, True)], (0, -0.70, True)), [(eye, 4), (mirror(eye), 4), (mouth, 2)])
    shell, pink, cyan = kit.material("Shell", (0.028, 0.02, 0.06), 0.28, 0.35), kit.material("Pink light", (1, 0.06, 0.55), 0.4, 0, 3), kit.material("Cyan light", (0.05, 0.75, 1), 0.4, 0, 2.5)
    rim = [(0.94*x, 0.94*z) for x, z in [(0, 0.50), (0.22, 0.66), (0.60, 0.56), (0.68, 0.08), (0.55, -0.36), (0.24, -0.74), (0, -0.70), (-0.24, -0.74), (-0.55, -0.36), (-0.68, 0.08), (-0.60, 0.56), (-0.22, 0.66)]]
    def straight(points, n=5, closed=False):
        P = points + [points[0]] if closed else points; out = []
        for a, b in zip(P, P[1:]): out += [(a[0]+(b[0]-a[0])*i/n, a[1]+(b[1]-a[1])*i/n) for i in range(n)]
        return out if closed else out + [points[-1]]
    extra = [kit.tube(on(g, straight(rim, 5, True), 0.004), 0.017, cyan, 6, True)]
    for k in (1, -1):
        extra.append(kit.tube(on(g, straight([(k*0.05, 0.16), (k*0.30, 0.38), (k*0.50, 0.43)]), 0.006), 0.014, cyan, 5))
        extra.append(kit.tube(on(g, straight([(k*0.60, -0.04), (k*0.42, -0.10), (k*0.36, -0.17)], 3), 0.006), 0.012, cyan, 5))
        fin = [Vector((k*x, y, z)) for x, y, z in [(0.64, 0.34, 0.42), (0.64, 0.62, 0.42), (0.67, 0.36, -0.08), (0.67, 0.62, -0.08), (0.86, 0.62, 0.86), (0.80, 0.56, 0.86)]]
        solid = fin + [p + Vector((k*0.055, 0, 0)) for p in fin]
        f = [(0, 1, 3, 2), (0, 5, 4, 1)]; f = f + [tuple(i+6 for i in q[::-1]) for q in f] + [(1, 4, 10, 7), (4, 5, 11, 10), (5, 0, 6, 11), (0, 2, 8, 6), (2, 3, 9, 8), (3, 1, 7, 9)]
        extra.append(kit.add("fin", solid, f, shell, False)); extra.append(kit.tube([solid[2], solid[0], solid[5]], 0.018, pink, 5))
    make(g, shell, pink, extra, "Neon grin")

def porcelain():
    eye = [(0.12, 0.095, True), (0.30, -0.005), (0.49, 0.095, True), (0.30, -0.065)]
    mouth = [(-0.15, -0.375, True), (-0.05, -0.335), (0, -0.35), (0.05, -0.335), (0.15, -0.375, True), (0, -0.435)]
    notch = [Vector(p) for p in [(0.10, 0.70), (0.155, 0.575), (0.115, 0.485), (0.24, 0.43), (0.27, 0.32), (0.385, 0.335), (0.44, 0.235), (0.60, 0.27)]]
    def crop(line):
        gone = [i for i, p in enumerate(line) if p.x > 0.09 and p.y > 0.26]
        return line[:gone[0]] + notch + line[gone[-1]+1:]
    plate = [(0.08, 0.69), (0.13, 0.575), (0.085, 0.475), (0.22, 0.405), (0.25, 0.29), (0.375, 0.305), (0.425, 0.205), (0.585, 0.25), (0.555, 0.38), (0.45, 0.52), (0.30, 0.63)]
    g = start(both((0, 0.73), [(0.34, 0.63), (0.585, 0.30), (0.60, -0.10), (0.43, -0.52), (0.19, -0.75)], (0, -0.80)), [(eye, 7), (mirror(eye), 7), (mouth, 5)], plate, crop)
    white, dark, gold, tear = kit.material("Porcelain", (0.80, 0.83, 0.90), 0.12), kit.material("Dark", (0.012, 0.01, 0.03), 0.9), kit.material("Gold seam", (0.95, 0.60, 0.16), 0.25, 1), kit.material("Tear", (0.1, 0.65, 1), 0.1, 0, 0.8)
    seams = [[(0.115, 0.485), (0.03, 0.40), (0.05, 0.29), (-0.05, 0.21), (-0.02, 0.10), (-0.07, 0.02)], [(0.05, 0.29), (-0.14, 0.33), (-0.22, 0.42), (-0.36, 0.40), (-0.47, 0.47)],
             [(0.385, 0.335), (0.37, 0.24), (0.43, 0.17)], [(0.52, -0.05), (0.42, -0.14), (0.44, -0.25), (0.33, -0.33), (0.34, -0.46), (0.24, -0.55), (0.25, -0.68)], [(0.44, -0.25), (0.54, -0.27)]]
    extra = [kit.tube(on(g, s, 0.002), 0.016, gold, 5) for s in seams]
    extra.append(kit.tube([p + Vector((0, 0.03, 0)) for p in on(g, [(p.x-0.004, p.y-0.004) for p in notch[:-1]])], 0.019, gold, 5))
    for k in (1, -1):
        extra.append(kit.tube(on(g, [(k*x, z+0.15) for x, z in curve(g, [(0.14, 0.12), (0.30, 0.075), (0.47, 0.115)])], 0.004), 0.011, dark, 5, taper=lambda t: 0.4+1.2*math.sin(math.pi*t)))
    x, z = -0.31, -0.155; extra.append(kit.lathe([(0, 0.105), (0.018, 0.05), (0.042, -0.01), (0.036, -0.04), (0, -0.058)], tear, 12, (x, g["depth"](x, z)-0.004, z)))
    make(g, white, dark, extra, "Cracked porcelain")

wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
for maker in (golden, neon, porcelain):
    if not wanted or maker.__name__ in wanted: maker()
