# Builds the premium outfit "Shop mannequin": a glossy shop dummy with gold joints and a wind-up key.
# Every limb is its own piece, so it moves with the body. Run:
#   Blender --background --factory-startup --python build_outfit.py
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
import kit, bpy
from mathutils import Vector
# Middle and size of each limb in the game, with the feet on the ground. Left is +x here, because we look at the front.
LIMBS = {"Head": ((0, 4.586), (1.159, 1.161, 1.182)), "UpperTorso": ((0, 3.2), (1.943, 1.004, 1.698)), "LowerTorso": ((0, 2.2), (1.991, 1.004, 0.401)),
    "UpperArm": ((1.5, 3.369), (1.001, 1.002, 1.242)), "LowerArm": ((1.5, 2.776), (1.001, 1.002, 1.118)), "Hand": ((1.5, 2.15), (0.984, 1.028, 0.316)),
    "UpperLeg": ((0.5, 1.579), (0.993, 0.973, 1.363)), "LowerLeg": ((0.5, 0.799), (0.993, 0.973, 1.301)), "Foot": ((0.5, 0.15), (1.009, 1.001, 0.312))}
kit.reset()
W, G = kit.material("Plastic", (0.80, 0.81, 0.88), 0.16), kit.material("Gold", (0.95, 0.60, 0.16), 0.25, 1)
BOW = kit.material("Bow", (0.62, 0.02, 0.28), 0.55)
TAG = kit.material("Tag", (0.95, 0.72, 0.42), 0.7)
done = []
def ring(x, z, w, d, r, thick):
    """A gold band around a limb with rounded corners."""
    pts = []
    for cx, cy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        pts += [(x+cx*(w/2-r)+r*math.cos(math.radians(a0+a)), cy*(d/2-r)+r*math.sin(math.radians(a0+a)), z) for a in (0, 30, 60, 90)]
    return kit.tube(pts, thick, G, 6, True)
def disc(x, y, z, r, axis):
    rot = (0, 90 if x > 0 else -90, 0) if axis == "x" else (90, 0, 0)
    return kit.lathe([(0, 0.05), (r*0.45, 0.05), (r*0.55, 0.03), (r*0.85, 0.045), (r, 0.0), (r, -0.05)], G, 16, (x, y, z), rot)

for side, k in (("Left", 1), ("Right", -1)):
    (x, z), (w, d, h) = LIMBS["UpperArm"]; x *= k
    done += kit.merge([kit.box((x, 0, z), (w+.07, d+.07, h+.05), W, .17, 4), ring(x, z+.36, w+.09, d+.09, .19, .035), disc(x+k*.545, 0, z+.36, .25, "x")], side+"UpperArm")
    (x, z), (w, d, h) = LIMBS["LowerArm"]; x *= k
    done += kit.merge([kit.box((x, 0, z-.03), (w+.05, d+.05, h-.02), W, .16, 4), kit.box((x, -.50, z-.12), (.62, .10, .60), W, .045, 2), ring(x, z+.24, w+.09, d+.09, .18, .03), ring(x, z-.42, w+.09, d+.09, .18, .042), disc(x+k*.53, 0, z+.36, .23, "x")], side+"LowerArm")
    (x, z), (w, d, h) = LIMBS["Hand"]; x *= k
    done += kit.merge([kit.box((x, 0, z), (w+.05, d+.05, h+.04), W, .14, 4)], side+"Hand")
    (x, z), (w, d, h) = LIMBS["UpperLeg"]; x *= k
    done += kit.merge([kit.box((x, 0, z), (w+.03, d+.06, h+.02), W, .15, 4), ring(x, z+.16, w+.05, d+.08, .17, .03)], side+"UpperLeg")
    (x, z), (w, d, h) = LIMBS["LowerLeg"]; x *= k
    knee = kit.lathe([(0, .09), (.16, .08), (.24, .045), (.27, 0), (.27, -.05)], W, 18, (x, -.50, z+.34), (90, 0, 0))
    rim = kit.tube([(x+.275*math.cos(a), -.515, z+.34+.275*math.sin(a)) for a in [i*math.pi/10 for i in range(20)]], .026, G, 6, True)
    done += kit.merge([kit.box((x, 0, z), (w+.05, d+.08, h+.02), W, .16, 4), kit.box((x, -.49, z-.20), (.50, .12, .62), W, .05, 2), knee, rim, ring(x, z-.50, w+.07, d+.10, .17, .042)], side+"LowerLeg")
    (x, z), (w, d, h) = LIMBS["Foot"]; x *= k
    done += kit.merge([kit.box((x, 0, z+.005), (w+.05, d+.05, h), W, .11, 3)], side+"Foot")

(x, z), (w, d, h) = LIMBS["LowerTorso"]
tag = [kit.box((.80, -.60, z-.36), (.34, .035, .46), TAG, .04, 2, (6, 0, -12)), kit.tube([(.80, -.56, z+.10), (.74, -.60, z), (.76, -.60, z-.17)], .014, G, 5), kit.tube([(.765+.045*math.cos(a), -.605, z-.215+.045*math.sin(a)) for a in [i*math.pi/5 for i in range(10)]], .012, G, 5, True)]
done += kit.merge([kit.box((0, 0, z), (w+.05, d+.09, h+.10), W, .15, 4), ring(0, z+.19, w+.07, d+.11, .17, .05)] + tag, "LowerTorso")

(x, z), (w, d, h) = LIMBS["UpperTorso"]; f = -d/2-.045
parts = [kit.box((0, 0, z), (w+.06, d+.08, h+.03), W, .18, 4)]
parts.append(kit.box((0, f+.005, z+.20), (1.52, .15, .84), W, .07, 4))                       # chest plate
parts.append(kit.box((0, f+.02, z-.46), (1.10, .10, .36), W, .045, 3))
parts.append(kit.tube([(0, f-.072, z+.52), (0, f-.072, z-.16)], .018, G, 6))
for dz in (.16, -.02): parts.append(kit.ball((0, f-.08, z+dz), (.13, .08, .13), G, 2))        # buttons
for k in (1, -1):                                             # bow tie
    wing = [(k*x, f-.11-dy, z+.55+dz) for x, dz, dy in [(.05, .07, .04), (.36, .19, .05), (.40, 0, .07), (.36, -.19, .05), (.05, -.07, .04)]]
    back = [(p[0], p[1]+.10, p[2]) for p in wing]
    parts.append(kit.add("wing", wing+back, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, i+5, (i+1) % 5+5, (i+1) % 5) for i in range(5)], BOW, False))
parts.append(kit.box((0, f-.12, z+.55), (.15, .17, .19), BOW, .035, 2))
parts.append(kit.lathe([(.60, .0), (.64, .04), (.62, .10), (.50, .14), (.42, .12), (.42, 0)], G, 28, (0, 0, z+h/2), squash=.80))
b = d/2+.04                                                    # the wind-up key on the back
parts += [kit.lathe([(0, .07), (.17, .07), (.25, .03), (.27, -.04)], G, 20, (0, b, z+.10), (-90, 0, 0)), kit.tube([(0, b, z+.10), (0, b+.52, z+.10)], .065, G, 10)]
for k in (1, -1):
    parts.append(kit.tube([(k*(.36+.30*math.cos(a)), b+.52, z+.10+.30*math.sin(a)) for a in [i*math.pi/9 for i in range(18)]], .075, G, 8, True))
parts.append(kit.ball((0, b+.52, z+.10), (.22, .17, .22), G, 2))
done += kit.merge(parts, "UpperTorso")

(x, z), (w, d, h) = LIMBS["Head"]
parts = [kit.box((0, 0, z), (w+.07, d+.07, h+.07), W, .40, 7), kit.ball((0, -.585, z-.06), (.13, .15, .30), W, 3, (-8, 0, 0))]
for k in (1, -1): parts.append(kit.tube([(k*x, -.622+.03*(x-.10), z+dz) for x, dz in [(.12, .02), (.19, -.025), (.27, -.04), (.35, -.02), (.41, .03)]], .017, G, 5))
parts.append(kit.tube([(x, -.622, z-.315+.55*x*x) for x in (-.17, -.10, -.03, .03, .10, .17)], .017, G, 5))
arc = [(0, -.625, z+.25)] + [(0, -.23-.40*math.cos(a), z+.225+.40*math.sin(a)) for a in [i*math.pi/16 for i in range(1, 8)]] + [(0, y, z+.632) for y in (-.2, 0, .2)] + [(0, .23+.40*math.sin(a), z+.225+.40*math.cos(a)) for a in [i*math.pi/16 for i in range(1, 8)]] + [(0, .628, z-.2)]
parts.append(kit.tube(arc, .02, G, 6))
done += kit.merge(parts, "Head")

kit.finish(done, HERE, "Shop mannequin")
cam = kit.studio(2.6); a = (0, 0, 2.6)
kit.shot(HERE, "1 front", (0, -15, 3.4), a); kit.shot(HERE, "2 three quarter", (9, -12, 4.4), a); kit.shot(HERE, "3 side", (15, 0, 3.2), a); kit.shot(HERE, "4 back", (-7.5, 13, 4.4), a)
kit.shot(HERE, "5 close-up", (-2.6, -6.4, 4.6), (0, 0, 3.95)); person = kit.figure((-3.1, 0, 0)); kit.shot(HERE, "6 next to a player", (3.5, -18, 3.6), (-1.5, 0, 2.6))
kit.sheet(HERE, ["1 front", "2 three quarter", "3 side", "4 back", "5 close-up", "6 next to a player"])
