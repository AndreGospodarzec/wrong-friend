# Builds the fountain, the arcade machine and the statue for the mall. Run:
#   Blender --background --factory-startup --python build_pieces.py -- fountain arcade statue
# The old simple parts stay in the game as invisible walls, so nothing changes for walking.
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
import kit, bpy
from kit import box, lathe, tube, ball
from mathutils import Vector
GOLD = ((0.95, 0.60, 0.16), 0.28, 1)

def small_mask(mat, share):
    """The Copycat mask with fewer triangles, joined with its dark plates."""
    with bpy.data.libraries.load(os.path.join(HERE, "../Copycat mask/Copycat mask.blend")) as (src, dst): dst.objects = ["CopycatMask_Shell", "CopycatMask_Face"]
    out = []
    for o, keep in zip(dst.objects, (share, 0.5)):
        bpy.context.scene.collection.objects.link(o); m = o.modifiers.new("d", "DECIMATE"); m.ratio = keep
        bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        o.modifiers.clear(); o.data = me; out.append(o)
    out[0].data.materials.clear(); out[0].data.materials.append(mat); return out
def place(objects, at, turn=0, size=1.0, tilt=0, lean=0):
    for o in objects: o.location = at; o.rotation_euler = (math.radians(tilt), math.radians(lean), math.radians(turn)); o.scale = (size,)*3
    return objects
def flower(profile, mat, n, waves, deep):
    """A lathe with a wavy edge. deep(z share) says how much the edge waves at that point of the profile."""
    o = lathe(profile, mat, n)
    k = 0
    for i, (r, z) in enumerate(profile):
        for j in range(1 if r < 1e-6 else n):
            v = o.data.vertices[k]; k += 1; f = 1 - deep(i/(len(profile)-1))*(0.5-0.5*math.cos(2*math.pi*j*waves/n)); v.co.x *= f; v.co.y *= f
    return o
def ring(r, z, thick, mat, n=48, sides=6): return tube([(r*math.cos(2*math.pi*i/n), r*math.sin(2*math.pi*i/n), z) for i in range(n)], thick, mat, sides, True)
def show(objects, name, size, middle, far, near, person_at):
    folder = os.path.join(HERE, name); os.makedirs(folder, exist_ok=True); done = kit.merge(objects, name.replace(" ", "")); kit.finish(done, folder, name)
    kit.studio(size); m = Vector(middle); d = Vector((0, -far, far*0.22))
    def at(turn): a = math.radians(turn); return m + Vector((d.y*-math.sin(a), d.y*math.cos(a), d.z))
    for n, t in (("1 front", 0), ("2 three quarter", 38), ("3 side", 90), ("4 back", 205)): kit.shot(folder, n, at(t), m)
    kit.shot(folder, "5 close-up", *near); kit.figure(person_at); kit.shot(folder, "6 next to a player", at(-28), m)
    kit.sheet(folder, ["1 front", "2 three quarter", "3 side", "4 back", "5 close-up", "6 next to a player"])

def fountain():
    kit.reset(); stone, light, gold, glow = kit.material("Dark marble", (0.045, 0.035, 0.10), 0.22), kit.material("Light marble", (0.62, 0.58, 0.72), 0.25), kit.material("Gold", *GOLD), kit.material("Cyan light", (0.05, 0.8, 1), 0.4, 0, 3)
    p = []
    p.append(lathe([(11.4, 0), (12.8, 0), (12.8, 0.42), (12.6, 0.62), (12.25, 0.75)], stone, 48))
    p.append(lathe([(12.25, 0.75), (12.05, 1.0), (11.95, 1.5), (12.0, 2.0), (12.15, 2.28)], stone, 48))
    p.append(lathe([(12.15, 2.62), (12.55, 2.72), (12.78, 2.95), (12.72, 3.22), (12.45, 3.36), (11.75, 3.36), (11.48, 3.2), (11.42, 2.5)], light, 48))
    p.append(lathe([(12.15, 2.28), (12.02, 2.34), (12.02, 2.56), (12.15, 2.62)], glow, 48))
    p.append(ring(12.55, 0.66, 0.09, gold))
    for i in range(16):                                        # pillars and shells around the wall
        a = 2*math.pi*i/16; c, s = math.cos(a), math.sin(a); t = math.degrees(a)+90
        p += [box((12.12*c, 12.12*s, 1.5), (0.62, 0.42, 1.5), light, 0.07, 2, (0, 0, t)), box((12.3*c, 12.3*s, 1.5), (0.30, 0.20, 1.1), gold, 0.04, 1, (0, 0, t))]
    wave = lambda deep: (lambda t: deep*max(0, 1-abs(t-0.62)/0.42))
    p.append(lathe([(3.05, 2.9), (3.05, 3.5), (2.85, 3.75), (2.35, 3.95), (2.0, 4.35), (1.85, 4.9), (2.0, 5.3), (2.35, 5.5)], stone, 24))
    p.append(ring(2.4, 3.95, 0.09, gold, 24)); p.append(ring(2.3, 5.42, 0.10, gold, 24))
    p.append(flower([(2.1, 5.35), (3.4, 5.65), (4.7, 6.05), (5.8, 6.55), (6.5, 7.0), (6.75, 7.28), (6.6, 7.42), (6.25, 7.30), (6.0, 7.0), (5.0, 6.75)], light, 80, 20, wave(0.05)))
    p.append(flower([(2.1, 7.0), (1.72, 7.35), (1.5, 7.9), (1.42, 8.7), (1.5, 9.4), (1.75, 9.75), (2.1, 9.9)], stone, 48, 12, lambda t: 0.10*math.sin(math.pi*t)))
    p.append(ring(1.78, 7.3, 0.08, gold, 24)); p.append(ring(1.8, 9.76, 0.08, gold, 24))
    p.append(flower([(1.8, 9.85), (2.7, 10.1), (3.6, 10.5), (4.3, 10.95), (4.68, 11.3), (4.72, 11.48), (4.55, 11.58), (4.25, 11.45), (4.0, 11.2), (3.2, 11.0)], light, 64, 16, wave(0.055)))
    p.append(lathe([(1.5, 11.0), (1.5, 11.5), (1.25, 11.7), (0.95, 11.85), (0.95, 12.1), (1.15, 12.3), (1.0, 12.45), (0, 12.45)], gold, 24))
    p.append(ring(5.35, 6.18, 0.085, glow)); p.append(ring(3.35, 10.25, 0.075, glow))
    for i in range(8):                                         # curled gold arms under the big bowl
        a = 2*math.pi*(i+0.5)/8; c, s = math.cos(a), math.sin(a); line = []
        for k in range(12):
            t = k/11; r = 1.95+3.15*t; line.append((r*c, r*s, 4.45+1.42*t**1.7-0.25*math.sin(math.pi*t)))
        for k in range(1, 8): b = -0.6+k*0.75; r = 5.1+0.24*math.sin(b)-0.05*k*0.3; line.append((r*c, r*s, 5.66+0.24*math.cos(b)-0.02*k))
        p.append(tube(line, 0.11, gold, 6, taper=lambda t: 1.25-0.7*t))
    white = kit.material("Mask marble", (0.86, 0.85, 0.92), 0.2)
    for i in range(4):                                         # mask spouts
        a = math.radians(90*i+45); p += place(small_mask(white, 0.16), (1.95*math.sin(a), -1.95*math.cos(a), 8.55), math.degrees(a), 1.05, 4)
    show(p, "Fountain", 9, (0, 0, 5.4), 52, ((7, -19, 11), (0, 0, 7.2)), (15.5, -4, 0))

def arcade():
    kit.reset(); body, trim, glow, black, gold = kit.material("Cabinet", (0.045, 0.03, 0.13), 0.35), kit.material("Edge light", (1, 0.10, 0.62), 0.4, 0, 3), kit.material("Screen light", (0.05, 0.8, 1), 0.4, 0, 2.5), kit.material("Black", (0.012, 0.012, 0.022), 0.25), kit.material("Buttons", (1, 0.62, 0.08), 0.35, 0, 0.6)
    p = []                                                     # the back is at y = 0, the front looks to -y. 4 wide, 10 high.
    side = [(0, 0), (-1.75, 0), (-1.95, 0.25), (-1.95, 2.9), (-2.75, 3.75), (-2.75, 4.15), (-1.75, 4.75), (-1.35, 7.35), (-2.15, 8.1), (-2.25, 9.5), (-1.95, 9.95), (-0.1, 9.95)]
    for k in (1, -1):
        v = [(k*1.96, y, z) for y, z in side] + [(k*1.74, y, z) for y, z in side]; n = len(side)
        p.append(kit.add("side", v, [tuple(range(n)), tuple(range(2*n-1, n-1, -1))] + [(i, (i+1) % n, (i+1) % n+n, i+n) for i in range(n)], body, False))
        p.append(tube([(k*1.85, y-0.02, z) for y, z in side[1:]], 0.075, trim, 6))
    def plate(a, b, mat, thick=0.12, w=3.5, bevel=0.03):
        """A panel across the front between two points of the side line."""
        a, b = Vector((0, *a)), Vector((0, *b)); d = b-a
        return box((a+b)/2, (w, thick, d.length), mat, bevel, 1, (math.degrees(math.atan2(-d.y, d.z)), 0, 0))
    p += [plate((-1.6, 0.05), (-1.6, 3.0), body), plate((-1.62, 3.0), (-2.45, 3.62), body), plate((-1.2, 7.3), (-1.95, 8.05), black), box((0, -1.0, 9.86), (3.5, 1.9, 0.12), body, 0.03, 1)]
    p += [box((0, -1.78, 8.82), (3.42, 0.5, 1.45), black, 0.05, 1), box((0, -2.04, 8.82), (3.2, 0.08, 1.22), trim, 0.03, 1)]     # lit sign
    deck0, deck1 = Vector((0, -2.62, 4.0)), Vector((0, -1.62, 4.62)); p.append(plate((-2.66, 3.92), (-1.55, 4.6), black, 0.16))
    up = Vector((0, -(deck1-deck0).z, (deck1-deck0).y)).normalized(); up = up if up.z > 0 else -up; tilt = math.degrees(math.atan2(-up.y, up.z))
    mid = (deck0+deck1)/2 + up*0.12
    j = mid + Vector((-0.95, 0, 0)); p += [lathe([(0.30, 0), (0.28, 0.06), (0.10, 0.10), (0, 0.10)], body, 16, j, (tilt, 0, 0)), tube([j, j+up*0.55], 0.05, black, 6), ball(j+up*0.62, (0.30, 0.30, 0.30), gold, 2)]
    for i in range(6):
        q = mid + Vector((0.12+(i % 3)*0.46, 0, 0)) + (deck1-deck0).normalized()*(0.19 if i > 2 else -0.19)
        p.append(lathe([(0.17, 0), (0.17, 0.07), (0.13, 0.11), (0, 0.12)], gold if i % 2 else glow, 12, q, (tilt, 0, 0)))
    p.append(plate((-1.5, 4.5), (-1.42, 5.2), body))
    s0, s1 = Vector((0, -1.55, 4.85)), Vector((0, -1.18, 7.25)); d = (s1-s0); n = Vector((0, -d.z, d.y)).normalized(); lean = math.degrees(math.atan2(-d.y, d.z)); c = (s0+s1)/2
    p.append(box(c, (3.5, 0.12, d.length), black, 0.02, 1, (lean, 0, 0)))
    for sx, sz, w, h in ((0, 1.12, 3.3, 0.16), (0, -1.12, 3.3, 0.16), (1.57, 0, 0.16, 2.4), (-1.57, 0, 0.16, 2.4)): p.append(box(c+Vector((sx, 0, 0))+d.normalized()*sz+n*0.10, (w, 0.14, h), body, 0.04, 1, (lean, 0, 0)))
    face = ["X........X", "XX......XX", "XXX....XXX", "..........", "X........X", "XX......XX", ".XXXXXXXX.", "..XXXXXX.."]          # the mask in big pixels
    for r, row in enumerate(face):
        k = 0
        while k < 10:
            if row[k] == "X":
                e = k
                while e < 10 and row[e] == "X": e += 1
                p.append(box(c + Vector((((k+e)/2-5)*0.235, 0, 0)) + d.normalized()*((3.5-r)*0.235) + n*0.075, ((e-k)*0.235-0.02, 0.05, 0.215), glow, 0, 1, (lean, 0, 0))); k = e
            else: k += 1
    p += [box((0, -1.70, 1.55), (1.5, 0.12, 1.7), black, 0.05, 1), box((0.33, -1.78, 2.0), (0.13, 0.08, 0.36), gold, 0.02, 1), box((-0.33, -1.78, 2.0), (0.13, 0.08, 0.36), gold, 0.02, 1), box((0, -1.78, 1.2), (0.75, 0.08, 0.32), body, 0.03, 1)]
    show(p, "Arcade machine", 5, (0, -1.1, 5), 25, ((-3.4, -9.5, 7.6), (0, -1.6, 5.7)), (4.4, -1.4, 0))

def statue():
    kit.reset(); bronze, white, gold, stone = kit.material("Bronze", (0.16, 0.10, 0.30), 0.3, 0.75), kit.material("Mask marble", (0.86, 0.85, 0.92), 0.2), kit.material("Gold", *GOLD), kit.material("Dark marble", (0.045, 0.035, 0.10), 0.22)
    p = [lathe([(0, 0), (3.6, 0), (3.6, 0.35), (3.4, 0.5), (3.15, 0.6), (3.0, 0.9), (3.0, 1.7), (3.15, 1.95), (3.35, 2.05), (3.35, 2.3), (3.2, 2.4), (0, 2.4)], stone, 40), ring(3.2, 0.56, 0.07, gold, 40), ring(3.2, 1.98, 0.07, gold, 40)]
    p += [box((0, -3.02, 1.3), (2.0, 0.16, 0.66), gold, 0.05, 2), box((0, -3.09, 1.3), (1.8, 0.08, 0.48), stone, 0.03, 1)]
    def limb(a, b, w):
        a, b = Vector(a), Vector(b); d = b-a; o = box((a+b)/2, (w, w, d.length+w*0.35), bronze, w*0.22, 3); o.rotation_mode = "QUATERNION"; o.rotation_quaternion = d.to_track_quat("Z", "Y"); return o
    z = 2.4
    for k in (1, -1):                                          # two friends who look exactly the same
        x = k*1.75
        p += [limb((x+k*0.10, -0.42, z+0.35), (x, -0.40, z+2.3), 0.80), limb((x+k*0.10, 0.42, z+0.35), (x, 0.40, z+2.3), 0.80)]
        p += [box((x-k*0.12, s*0.42, z+0.2), (1.15, 0.80, 0.4), bronze, 0.12, 3) for s in (1, -1)]
        p += [box((x-k*0.02, 0, z+3.2), (1.0, 1.95, 1.95), bronze, 0.2, 4, (0, -k*3, 0)), box((x-k*0.12, 0, z+4.85), (1.2, 1.2, 1.24), bronze, 0.36, 6)]
        for s in (1, -1): p.append(ball((x-k*0.72, s*0.22, z+4.95), (0.07, 0.15, 0.24), gold, 2))
        p.append(tube([(x-k*0.725, y, z+4.62+0.45*y*y) for y in (-0.28, -0.19, -0.09, 0, 0.09, 0.19, 0.28)], 0.032, gold, 5))
        near = -k                                              # each gives the right hand
        p += [limb((x-k*0.1, near*1.28, z+3.75), (x-k*0.65, near*0.95, z+3.0), 0.72), limb((x-k*0.65, near*0.95, z+3.0), (k*0.20, near*0.10, z+3.12), 0.62)]
    p.append(box((0, 0, z+3.12), (0.72, 0.62, 0.62), bronze, 0.16, 3))
    p += [limb((-1.65, -1.28, z+3.75), (-1.75, -1.42, z+2.75), 0.72), limb((-1.75, -1.42, z+2.75), (-1.78, -1.40, z+1.95), 0.62)]                      # the real friend: an open arm
    p += [limb((1.65, 1.28, z+3.75), (2.05, 1.38, z+2.85), 0.72), limb((2.05, 1.38, z+2.85), (2.62, 0.55, z+2.65), 0.62)]                                  # the other one hides the mask
    p += place(small_mask(white, 0.4), (3.02, 0.25, z+2.95), 90, 1.0, 0)
    show(p, "Statue", 6, (0, 0, 4.2), 30, ((10.5, 6.5, 8.6), (1.2, 0, 5.6)), (6, -1.5, 0))

wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
for maker in (fountain, arcade, statue):
    if not wanted or maker.__name__ in wanted: maker()
