# Builds the shop pieces: instruments, studio gear, toys, umbrella, security camera, coin, trophy, bench, plant.
#   Blender --background --factory-startup --python build_shop.py            (all, with pictures)
#   ... -- guitar camera                                                    (only pictures of these)
# All pieces go in ONE file, Export/Shop pieces.glb, next to each other. "Parts.luau" says where each part belongs.
# 1 unit = 1 stud, front = -y, up = z. "Main" is the colour that differs from piece to piece in the game.
import sys, os, math, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
import kit, bpy, bmesh
from kit import box, lathe, tube, ball, add
from mathutils import Vector, Matrix
from math import sin, cos, pi, radians
# name: colour in Roblox, roughness, metal, glow
PALETTE = {
    "Main": ((235, 70, 150), 0.35, 0, 0), "Dark": ((30, 27, 46), 0.45, 0, 0), "Black": ((14, 12, 22), 0.6, 0, 0), "Grey": ((112, 108, 140), 0.4, 0.3, 0),
    "White": ((240, 236, 248), 0.4, 0, 0), "Gold": ((249, 203, 111), 0.28, 1, 0), "Silver": ((205, 208, 224), 0.25, 1, 0), "Wood": ((126, 78, 48), 0.55, 0, 0),
    "Cream": ((226, 200, 172), 0.6, 0, 0), "Leaf": ((58, 150, 84), 0.55, 0, 0), "Cyanlight": ((80, 230, 255), 0.4, 0, 3), "Pinklight": ((255, 85, 205), 0.4, 0, 3), "Warmlight": ((255, 244, 226), 0.4, 0, 3), "Redlight": ((255, 60, 70), 0.4, 0, 3),
}
M = {}
def lin(c): return tuple((v/255/12.92 if v/255 <= 0.04045 else ((v/255+0.055)/1.055)**2.4) for v in c)
def mats():
    for n, (c, r, m, g) in PALETTE.items(): M[n] = kit.material(n, lin(c), r, m, g)
def slab(outline, thick, mat, y=0, bevel=0.05, seg=2):
    """A flat shape in the x-z plane with round edges, thick along y."""
    bm = bmesh.new(); vs = [bm.verts.new((x, y-thick/2, z)) for x, z in outline]; f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, vec=(0, thick, 0), verts=[e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)])
    bm.normal_update()
    if bevel: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > 1.2], offset=bevel, segments=seg, profile=0.5, affect="EDGES")
    me = bpy.data.meshes.new("slab"); bm.to_mesh(me); bm.free(); me.materials.append(M[mat])
    for p in me.polygons: p.use_smooth = True
    o = bpy.data.objects.new("slab", me); bpy.context.scene.collection.objects.link(o); return o
def curve(points, n=5, closed=True):
    """Smooth line through the points."""
    out, N = [], len(points)
    for i in range(N if closed else N-1):
        p = [points[(i+k) % N] if closed else points[min(max(i+k, 0), N-1)] for k in (-1, 0, 1, 2)]
        for s in range(n):
            t = s/n; out.append(tuple(0.5*((2*p[1][d]) + (-p[0][d]+p[2][d])*t + (2*p[0][d]-5*p[1][d]+4*p[2][d]-p[3][d])*t*t + (-p[0][d]+3*p[1][d]-3*p[2][d]+p[3][d])*t**3) for d in range(len(points[0]))))
    if not closed: out.append(tuple(points[-1]))
    return out
def disc(at, r, thick, mat, n=16, rot=(90, 0, 0), edge=0.03):
    """A round plate. Without a turn it lies flat; the usual rot makes it face the front."""
    e = min(edge, thick/2.01, r/3)
    return lathe([(0, -thick/2), (r-e, -thick/2), (r, -thick/2+e), (r, thick/2-e), (r-e, thick/2), (0, thick/2)], M[mat], n, at, rot)
def rod(a, b, r, mat, sides=8, taper=None): return tube([a, b], r, M[mat], sides, False, taper)
def cbox(at, size, mat, bevel=0.05, seg=2, rot=(0, 0, 0)): return box(at, size, M[mat], bevel, seg, rot)
def turned(objects, at=(0, 0, 0), rot=(0, 0, 0), size=1.0):
    bpy.context.view_layer.update()
    m = Matrix.Translation(at) @ Matrix.Rotation(radians(rot[2]), 4, "Z") @ Matrix.Rotation(radians(rot[1]), 4, "Y") @ Matrix.Rotation(radians(rot[0]), 4, "X") @ Matrix.Scale(size, 4)
    for o in objects: o.matrix_world = m @ o.matrix_world
    return objects
def grin(at, w, mat, y=0.0, r=0.03, eyes=True):
    """The Copycat's sly eyes and wide grin, as a flat sign. w is the width of the face."""
    x, _, z = at; out = [slab(curve([(x-0.36*w, z-0.05*w), (x-0.2*w, z-0.17*w), (x, z-0.21*w), (x+0.2*w, z-0.17*w), (x+0.36*w, z-0.05*w), (x+0.22*w, z-0.30*w), (x, z-0.38*w), (x-0.22*w, z-0.30*w)], 2), r*2, mat, y, 0)]
    if eyes:
        for k in (-1, 1): out.append(slab([(x+k*0.08*w, z+0.06*w), (x+k*0.16*w, z+0.02*w), (x+k*0.32*w, z+0.08*w), (x+k*0.40*w, z+0.25*w), (x+k*0.22*w, z+0.17*w)][::k], r*2, mat, y, 0))
    return out
def thick(o, t):
    """Gives a thin surface real thickness, because Roblox hides the back of a surface."""
    m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = t; bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = me; return o
def open_edges(o):
    """How many edges have only one face."""
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002); n = sum(e.is_boundary for e in bm.edges); bm.free(); return n
def ringxz(at, r, thick, mat, n=20, sides=6): return tube([(at[0]+r*cos(2*pi*i/n), at[1], at[2]+r*sin(2*pi*i/n)) for i in range(n)], thick, M[mat], sides, True)

# ---- Music store. Zero point of the guitars: middle of the body, back side at y = 0.18
def guitar():
    half = [(0, -0.86), (-0.45, -0.80), (-0.80, -0.48), (-0.80, -0.05), (-0.58, 0.28), (-0.60, 0.62), (-0.80, 1.02), (-0.66, 1.16), (-0.36, 0.86), (0, 0.72), (0.34, 0.80), (0.60, 1.06), (0.74, 0.92), (0.60, 0.52), (0.58, 0.24), (0.84, -0.10), (0.78, -0.55), (0.42, -0.82)]
    p = [slab(curve(half[::-1], 3), 0.26, "Main", 0, 0.06)]
    p.append(slab(curve([(-0.40, -0.10), (-0.34, 0.62), (-0.12, 0.70), (0.16, 0.66), (0.40, 0.72), (0.40, 0.36), (0.30, 0.02), (0.52, -0.34), (0.30, -0.44), (0.02, -0.16)][::-1], 2), 0.04, "White", -0.14, 0))
    p.append(cbox((0, -0.16, 1.95), (0.22, 0.10, 2.75), "Wood", 0.03, 1))
    p.append(cbox((0, -0.215, 1.85), (0.19, 0.03, 2.6), "Black", 0, 1))
    p += [cbox((0, -0.235, 0.85+i*0.24*(1-i*0.018)), (0.19, 0.02, 0.025), "Silver", 0) for i in range(10)]
    p.append(slab([(-0.11, 3.2), (0.11, 3.2), (0.20, 3.42), (0.12, 3.80), (0.19, 4.02), (-0.06, 3.98), (-0.20, 3.60)], 0.10, "Main", -0.12, 0.03, 1))
    for i in range(3):
        for k in (-1, 1): p.append(ball((k*0.24, -0.12, 3.45+i*0.17), (0.12, 0.08, 0.10), M["Silver"], 1))
    for z in (0.42, 0.02): p += [cbox((0, -0.18, z), (0.46, 0.07, 0.15), "Black", 0.03, 1)] + [disc((-0.17+0.068*i, -0.225, z), 0.022, 0.02, "Silver", 6) for i in range(6)]
    p.append(cbox((0, -0.18, -0.34), (0.46, 0.08, 0.14), "Silver", 0.03, 1))
    for x, z in ((0.44, -0.50), (0.30, -0.62)): p.append(disc((x, -0.17, z), 0.065, 0.09, "Gold", 10))
    p += [rod((x, -0.255, -0.34), (x*0.8, -0.255, 3.35), 0.008, "Silver", 3) for x in (-0.07, -0.023, 0.023, 0.07)]
    return p
def acoustic():
    half = [(0, -0.92), (-0.5, -0.88), (-0.82, -0.55), (-0.82, -0.12), (-0.60, 0.22), (-0.56, 0.45), (-0.62, 0.80), (-0.36, 1.06), (0, 1.10)]
    out = half + [(-x, z) for x, z in half[-2:0:-1]]
    p = [slab(curve(out[::-1], 3), 0.36, "Main", 0, 0.04), slab([(x*0.93, z*0.95+0.005) for x, z in curve(out[::-1], 3)], 0.03, "Cream", -0.185, 0)]
    p += [disc((0, -0.195, 0.42), 0.25, 0.03, "Black", 20), ringxz((0, -0.205, 0.42), 0.27, 0.022, "Gold", 20, 4)]
    p += [cbox((0, -0.20, 2.02), (0.22, 0.10, 2.45), "Wood", 0.03, 1), cbox((0, -0.255, 1.9), (0.19, 0.02, 2.7), "Black", 0)]
    p += [cbox((0, -0.27, 0.95+i*0.24*(1-i*0.018)), (0.19, 0.02, 0.025), "Silver", 0) for i in range(9)]
    p.append(slab([(-0.12, 3.18), (0.12, 3.18), (0.2, 3.3), (0.2, 3.88), (0.08, 3.98), (-0.08, 3.98), (-0.2, 3.88), (-0.2, 3.3)], 0.10, "Wood", -0.16, 0.03, 1))
    for i in range(3):
        for k in (-1, 1): p.append(ball((k*0.25, -0.16, 3.42+i*0.17), (0.12, 0.08, 0.10), M["Gold"], 1))
    p.append(cbox((0, -0.215, -0.36), (0.56, 0.06, 0.12), "Wood", 0.02, 1))
    p.append(slab(curve([(0.24, 0.46), (0.42, 0.40), (0.46, 0.05), (0.22, -0.06), (0.16, 0.18)][::-1], 2), 0.02, "Black", -0.205, 0))
    p += [rod((x, -0.285, -0.36), (x*0.8, -0.285, 3.3), 0.008, "Silver", 3) for x in (-0.07, -0.023, 0.023, 0.07)]
    return p
# Zero point: on the stage floor in the middle. The drummer sits at the back.
def drums():
    def drum(at, r, deep, rot, n=20, shell="Main"):
        o = [lathe([(r, -deep/2), (r, deep/2)], M[shell], n), lathe([(0, deep/2+0.01), (r*0.96, deep/2+0.01), (r*0.96, deep/2-0.03)], M["White"], n), lathe([(r*0.96, -deep/2+0.03), (r*0.96, -deep/2-0.01), (0, -deep/2-0.01)], M["White"], n)]
        o += [tube([(r*1.02*cos(2*pi*i/n), r*1.02*sin(2*pi*i/n), z) for i in range(n)], 0.05, M["Silver"], 5, True) for z in (deep/2, -deep/2)]
        for i in range(6): a = 2*pi*i/6+0.3; o.append(cbox((r*1.03*cos(a), r*1.03*sin(a), 0), (0.07, 0.07, deep*0.55), "Silver", 0))
        return turned(o, at, rot)
    p = drum((0, -0.2, 1.38), 1.32, 1.7, (90, 0, 0), 28)
    p += turned([slab([(x, z) for x, z in curve([(0, -0.62), (-0.42, -0.30), (-0.60, 0.20), (-0.62, 0.72), (-0.28, 0.52), (0, 0.48), (0.28, 0.52), (0.62, 0.72), (0.60, 0.20), (0.42, -0.30)][::-1], 2)], 0.03, "Dark")] + grin((0, 0, 0.06), 1.0, "Pinklight", -0.03, 0.02), (0, -1.09, 1.38), size=1.15)
    p += drum((-0.75, 0.0, 3.18), 0.68, 0.9, (22, 6, 0)) + drum((0.75, 0.0, 3.18), 0.74, 0.95, (22, -6, 0))
    p += drum((-1.95, 1.15, 1.45), 0.9, 1.3, (0, 0, 0)) + drum((1.55, 1.35, 1.95), 0.74, 0.5, (6, 0, 0))
    for x, y in ((-0.35, 0), (0.35, 0)): p.append(rod((x, y, 2.5), (x*1.3, y+0.1, 3.0), 0.05, "Silver", 6))
    for k in range(3): a = 2*pi*k/3; p += [rod((-1.95+0.92*cos(a), 1.15+0.92*sin(a), 1.2), (-1.95+0.98*cos(a), 1.15+0.98*sin(a), 0), 0.04, "Silver", 5), rod((1.55, 1.35, 0.9), (1.55+0.6*cos(a), 1.35+0.6*sin(a), 0), 0.04, "Silver", 5)]
    p.append(rod((1.55, 1.35, 0.7), (1.55, 1.35, 1.7), 0.05, "Silver", 6))
    def stand(x, y, h):
        o = [rod((x, y, 0.6), (x, y, h), 0.045, "Silver", 6)]
        for k in range(3): a = 2*pi*k/3+0.5; o.append(rod((x, y, 0.9), (x+0.62*cos(a), y+0.62*sin(a), 0), 0.035, "Silver", 5))
        return o
    def cymbal(x, y, h, r, tilt): return [lathe([(0, 0.14), (0.10, 0.13), (0.18, 0.05), (r*0.6, 0.0), (r, -0.09), (r*0.6, -0.03), (0, 0.02)], M["Gold"], 24, (x, y, h), tilt)]
    p += stand(-2.15, -0.45, 4.6) + cymbal(-2.15, -0.45, 4.65, 1.0, (14, 10, 0)) + stand(2.25, -0.35, 4.75) + cymbal(2.25, -0.35, 4.8, 1.12, (14, -10, 0))
    p += stand(2.55, 1.35, 2.9) + cymbal(2.55, 1.35, 2.85, 0.72, (0, 0, 0)) + cymbal(2.55, 1.35, 2.98, 0.72, (180, 0, 0))
    p += [lathe([(0, 1.42), (0.62, 1.42), (0.74, 1.52), (0.74, 1.66), (0.6, 1.76), (0, 1.78)], M["Dark"], 20, (0, 2.3, 0)), rod((0, 2.3, 0.3), (0, 2.3, 1.45), 0.07, "Silver", 6)]
    for k in range(3): a = 2*pi*k/3; p.append(rod((0, 2.3, 0.6), (0.6*cos(a), 2.3+0.6*sin(a), 0), 0.045, "Silver", 5))
    return p
# Zero point: on the floor in the middle. As big as the old speaker, 2.4 wide and 4.8 high.
def amp():
    p = [cbox((0, 0, 1.75), (2.4, 1.9, 3.4), "Dark", 0.12, 3), cbox((0, 0, 4.15), (2.4, 1.7, 1.22), "Dark", 0.12, 3)]
    p += [cbox((0, -0.93, 1.75), (2.08, 0.08, 3.08), "Grey", 0.03, 1)]
    for z in (0.98, 2.52):
        p += [lathe([(0, -0.2), (0.70, -0.2), (0.70, 0.0), (0.74, 0.07), (0.68, 0.10), (0.60, 0.04), (0.26, -0.12), (0.22, -0.06), (0, 0.0)], M["Black"], 24, (0, -1.0, z), (90, 0, 0)), ringxz((0, -1.03, z), 0.74, 0.035, "Main", 24, 5), ball((0, -0.96, z), (0.42, 0.18, 0.42), M["Silver"], 2)]
    p += [cbox((0, -0.87, 4.32), (2.08, 0.06, 0.58), "Main", 0.03, 1), cbox((0, -0.88, 3.80), (2.08, 0.06, 0.26), "Gold", 0.02, 1)]
    p += turned(grin((0, 0, 0), 0.62, "White", 0, 0.02), (0, -0.92, 4.35))
    p += [disc((-0.85+0.24*i, -0.95, 3.80), 0.07, 0.10, "Black", 10) for i in range(6)] + [ball((0.82, -0.93, 3.80), (0.11, 0.08, 0.11), M["Cyanlight"], 1)]
    for k in (-1, 1):
        for y in (-0.62, 0.62): p.append(disc((k*0.85, y, 0.04), 0.13, 0.08, "Black", 8, (0, 0, 0)))
    p.append(tube([(-0.5, 0, 4.74), (-0.45, 0, 4.9), (0.45, 0, 4.9), (0.5, 0, 4.74)], 0.06, M["Black"], 6))
    for z in (0.12, 3.38):
        for k in (-1, 1): p.append(ball((k*1.12, -0.86, z), (0.26, 0.26, 0.26), M["Gold"], 1))
    return p
def keyboard():
    p = [cbox((0, 0, 3.0), (4.6, 1.35, 0.34), "Dark", 0.08, 2), cbox((0, 0.34, 3.2), (4.4, 0.52, 0.10), "Main", 0.03, 1)]
    whites = 21; w = 4.1/whites
    p += [cbox((-2.05+w*(i+0.5), -0.33, 3.2), (w-0.025, 0.66, 0.10), "White", 0.0) for i in range(whites)]
    p += [cbox((-2.05+w*(i+1), -0.20, 3.27), (w*0.55, 0.40, 0.12), "Black", 0.0) for i in range(whites-1) if i % 7 not in (2, 6)]
    p += [cbox((0, 0.36, 3.26), (0.95, 0.34, 0.03), "Cyanlight", 0)] + [disc((x, 0.36, 3.28), 0.07, 0.09, "Silver", 10, (0, 0, 0)) for x in (-1.9, -1.65, -1.4, -1.15, 0.9, 1.15)] + [cbox((1.5+0.22*i, 0.36, 3.26), (0.15, 0.24, 0.04), "Pinklight", 0) for i in range(3)]
    for y in (-0.45, 0.45): p += [rod((-1.35, y, 0.08), (1.35, y, 2.84), 0.06, "Silver", 6), rod((1.35, y, 0.08), (-1.35, y, 2.84), 0.06, "Silver", 6)]
    for x in (-1.35, 1.35): p += [rod((x, -0.65, 0.08), (x, 0.65, 0.08), 0.08, "Black", 6), rod((x, -0.6, 2.82), (x, 0.6, 2.82), 0.06, "Silver", 6)]
    return p
def microphone():
    p = [lathe([(0, 0), (0.62, 0), (0.66, 0.05), (0.60, 0.12), (0.12, 0.20), (0.06, 0.32), (0, 0.32)], M["Dark"], 20), rod((0, 0, 0.2), (0, 0, 3.55), 0.045, "Silver", 8), rod((0, 0, 1.7), (0, 0, 2.05), 0.075, "Gold", 8)]
    body = curve([(-0.25, 0), (-0.27, 0.45), (-0.18, 0.68), (0.0, 0.75), (0.18, 0.68), (0.27, 0.45), (0.25, 0), (0.12, -0.08), (-0.12, -0.08)][::-1], 3)
    head = [slab(body, 0.40, "Silver", 0, 0.10, 3)] + [cbox((0, 0, 0.06+0.105*i), (0.57 if i < 5 else 0.44, 0.43, 0.035), "Black", 0) for i in range(6)] + [cbox((0, 0, 0.34), (0.10, 0.45, 0.72), "Main", 0.03, 1)]
    return p + turned(head, (0, -0.03, 3.65), (-14, 0, 0)) + [ball((0, 0, 3.56), (0.18, 0.18, 0.18), M["Gold"], 1)]

# ---- Photo studio. Zero point: on the floor under the middle.
def camera():
    p = []
    for k in range(3):
        a = 2*pi*k/3+pi/2; x, y = cos(a), sin(a)
        p += [rod((0.14*x, 0.14*y, 3.72), (0.78*x, 0.78*y, 1.72), 0.075, "Dark", 6), rod((0.74*x, 0.74*y, 1.85), (1.26*x, 1.26*y, 0.08), 0.05, "Silver", 6), ball((1.27*x, 1.27*y, 0.08), (0.18, 0.18, 0.16), M["Black"], 1), ball((0.77*x, 0.77*y, 1.78), (0.19, 0.19, 0.22), M["Main"], 1), rod((0, 0, 2.3), (0.56*x, 0.56*y, 2.42), 0.03, "Silver", 5)]
    p += [rod((0, 0, 2.2), (0, 0, 4.0), 0.07, "Silver", 8), lathe([(0, 3.62), (0.24, 3.62), (0.28, 3.72), (0.24, 3.86), (0, 3.86)], M["Dark"], 14), cbox((0, 0, 4.06), (0.62, 0.5, 0.10), "Main", 0.03, 1), rod((0.1, 0.1, 3.9), (0.5, 0.95, 3.5), 0.045, "Dark", 6)]
    p += [cbox((0, 0.03, 4.62), (1.56, 0.62, 1.0), "Dark", 0.13, 3), cbox((0, 0.02, 5.14), (0.62, 0.56, 0.36), "Dark", 0.12, 2), cbox((-0.60, -0.20, 4.58), (0.40, 0.42, 0.98), "Black", 0.14, 3), cbox((0, 0.02, 4.98), (1.40, 0.655, 0.09), "Main", 0.02, 1)]
    p += [lathe([(0.44, 0), (0.44, 0.16), (0.39, 0.20), (0.39, 0.44), (0.45, 0.48), (0.45, 0.72), (0.41, 0.76), (0.35, 0.74), (0.31, 0.60), (0, 0.60)], M["Black"], 24, (0, -0.26, 4.60), (90, 0, 0)), ringxz((0, -0.50, 4.60), 0.40, 0.028, "Gold", 24, 5), lathe([(0, -0.02), (0.32, -0.02), (0.32, 0), (0.24, 0.07), (0.12, 0.10), (0, 0.11)], M["Cyanlight"], 20, (0, -0.86, 4.60), (90, 0, 0))]
    p += [disc((-0.56, 0.02, 5.17), 0.13, 0.12, "Silver", 12, (0, 0, 0)), disc((0.50, 0.02, 5.17), 0.16, 0.12, "Silver", 14, (0, 0, 0)), ball((0.60, -0.29, 4.80), (0.09, 0.06, 0.09), M["Redlight"], 1), cbox((0, 0.36, 4.60), (1.05, 0.04, 0.66), "Cyanlight", 0)]
    p += [cbox((0, 0.02, 5.36), (0.34, 0.30, 0.10), "Silver", 0.02, 1), cbox((0, -0.02, 5.66), (0.82, 0.46, 0.52), "Black", 0.08, 2), cbox((0, -0.26, 5.68), (0.68, 0.04, 0.36), "Warmlight", 0)]
    return p
def softbox():
    p = [rod((0, 0, 0.75), (0, 0, 4.2), 0.075, "Dark", 8), rod((0, 0, 4.0), (0, 0, 6.6), 0.05, "Silver", 8), lathe([(0.1, 4.0), (0.13, 4.05), (0.13, 4.3), (0.1, 4.35)], M["Main"], 10)]
    for k in range(3): a = 2*pi*k/3+pi/2; p += [rod((0, 0, 1.5), (1.05*cos(a), 1.05*sin(a), 0.06), 0.05, "Dark", 6), ball((1.06*cos(a), 1.06*sin(a), 0.07), (0.16, 0.16, 0.14), M["Black"], 1)]
    n = 8; rings = [(0.34, 0.55), (0.9, 0.22), (1.22, -0.10), (1.34, -0.42)]; v, f = [], []
    for r, y in rings: v += [(r*1.08*cos(2*pi*(i+0.5)/n), y, r*1.08*sin(2*pi*(i+0.5)/n)) for i in range(n)]
    for a in range(3): f += [(a*n+i, a*n+(i+1) % n, (a+1)*n+(i+1) % n, (a+1)*n+i) for i in range(n)]
    f.append(tuple(range(n)))
    head = [thick(add("shade", v, f, M["Black"], False), 0.03), thick(add("cloth", [(x*0.965, -0.38, z*0.965) for x, y, z in v[-n:]], [tuple(range(n))], M["Warmlight"], False), 0.04)]
    head += [tube([(x, y, z) for x, y, z in v[-n:]], 0.05, M["Main"], 5, True)] + [tube([v[a*n+i] for a in range(4)], 0.03, M["Grey"], 4) for i in range(n)]
    head += [lathe([(0, 0.0), (0.34, 0.0), (0.36, 0.08), (0.36, 0.55), (0.28, 0.66), (0, 0.66)], M["Dark"], 14, (0, 0.50, 0), (-90, 0, 0)), cbox((0, 0.75, -0.42), (0.20, 0.36, 0.24), "Grey", 0.04, 1)]
    return p + turned(head, (0, -0.1, 7.15), (16, 0, 0))
# Zero point: at the rail it hangs from. It shines down and forward.
def spotlight():
    p = [cbox((0, 0, -0.06), (0.36, 0.36, 0.16), "Grey", 0.04, 1), rod((0, 0, -0.1), (0, 0, -0.42), 0.06, "Silver", 6)]
    p += [tube([(-0.60, 0, -1.02), (-0.60, 0, -0.52), (-0.45, 0, -0.42), (0.45, 0, -0.42), (0.60, 0, -0.52), (0.60, 0, -1.02)], 0.05, M["Grey"], 6)]
    can = [lathe([(0, -0.62), (0.24, -0.60), (0.40, -0.44), (0.44, -0.2), (0.44, 0.50), (0.52, 0.56), (0.52, 0.72), (0.46, 0.72), (0.42, 0.56), (0, 0.56)], M["Dark"], 18), lathe([(0, 0.55), (0.42, 0.55), (0.42, 0.58), (0.25, 0.64), (0, 0.66)], M["Main"], 18)]
    can += [tube([(0.455*cos(2*pi*i/18), 0.455*sin(2*pi*i/18), z) for i in range(18)], 0.03, M["Black"], 4, True) for z in (-0.12, 0.02, 0.16)]
    for k in range(4): can += turned([cbox((0, 0, 0.24), (0.78, 0.035, 0.52), "Black", 0.01, 1)], (0.53*cos(pi/2*k), 0.53*sin(pi/2*k), 0.68), (-24, 0, 90*k-90))
    can += [disc((k*0.50, 0, 0), 0.12, 0.12, "Gold", 10, (0, 90, 0)) for k in (-1, 1)]
    return p + turned(can, (0, 0, -1.02), (141, 0, 0))

# ---- Toy shop. Zero point: standing on the shelf, in the middle.
def teddy():
    p = [ball((0, 0, 0.45), (0.86, 0.74, 0.90), M["Main"]), ball((0, 0, 1.13), (0.78, 0.70, 0.72), M["Main"]), ball((0, -0.25, 0.46), (0.56, 0.34, 0.60), M["Cream"]), ball((0, -0.32, 1.04), (0.34, 0.22, 0.26), M["Cream"], 2)]
    for k in (-1, 1): p += [ball((k*0.31, 0.02, 1.43), (0.28, 0.18, 0.28), M["Main"], 1), ball((k*0.31, -0.055, 1.43), (0.16, 0.08, 0.16), M["Cream"], 1), ball((k*0.42, -0.14, 0.62), (0.26, 0.30, 0.46), M["Main"], 1, (30, k*-30, 0)), ball((k*0.29, -0.30, 0.17), (0.32, 0.44, 0.32), M["Main"], 1), ball((k*0.29, -0.49, 0.18), (0.20, 0.08, 0.20), M["Cream"], 1), ball((k*0.16, -0.325, 1.21), (0.085, 0.06, 0.10), M["Black"], 1)]
    p.append(ball((0, -0.425, 1.10), (0.12, 0.07, 0.085), M["Black"], 1))
    for k in (-1, 1): p.append(ball((k*0.12, -0.36, 0.80), (0.24, 0.10, 0.17), M["Pinklight"], 1, (0, k*18, 0)))
    p.append(ball((0, -0.39, 0.80), (0.09, 0.09, 0.09), M["Pinklight"], 1)); return p
def robot():
    p = [cbox((0, 0, 0.72), (0.70, 0.48, 0.60), "Main", 0.09, 2), cbox((0, 0, 1.28), (0.62, 0.48, 0.44), "Main", 0.10, 2), cbox((0, -0.225, 1.29), (0.48, 0.06, 0.28), "Black", 0.03, 1), cbox((0, -0.235, 0.74), (0.42, 0.05, 0.30), "White", 0.03, 1), rod((0, 0, 1.0), (0, 0, 1.1), 0.12, "Silver", 8)]
    for k in (-1, 1):
        p += [disc((k*0.12, -0.265, 1.31), 0.065, 0.03, "Cyanlight", 10), disc((k*0.34, 0, 1.28), 0.10, 0.10, "Gold", 10, (0, 90, 0)), disc((k*0.39, 0, 0.88), 0.12, 0.12, "Silver", 10, (0, 90, 0)), tube([(k*0.46, 0, 0.88), (k*0.53, -0.03, 0.68), (k*0.50, -0.14, 0.50)], 0.065, M["Silver"], 6), ball((k*0.50, -0.17, 0.44), (0.20, 0.20, 0.20), M["Gold"], 1), rod((k*0.18, 0, 0.45), (k*0.18, 0, 0.15), 0.08, "Silver", 6), cbox((k*0.19, -0.06, 0.09), (0.28, 0.42, 0.18), "Main", 0.05, 1)]
    p += [cbox((-0.10+0.10*i, -0.265, 0.78), (0.06, 0.03, 0.08), c, 0) for i, c in enumerate(("Redlight", "Cyanlight", "Pinklight"))] + [rod((0, 0, 1.5), (0, 0, 1.72), 0.02, "Silver", 5), ball((0, 0, 1.75), (0.11, 0.11, 0.11), M["Redlight"], 1), disc((0, 0.27, 0.74), 0.13, 0.08, "Gold", 8)]
    return p
# The train drives along x. Zero point: middle of the old body, 1 stud over the shelf.
def wheels(xs, r=0.27, side="Gold"): return [w for x in xs for k in (-1, 1) for w in (disc((x, k*0.62, -0.62+r), r, 0.12, "Dark", 14), disc((x, k*0.68, -0.62+r), r*0.6, 0.06, side, 10))]
def loco():
    p = [cbox((0, 0, -0.26), (2.5, 1.05, 0.24), "Dark", 0.05, 1), lathe([(0, -0.95), (0.42, -0.95), (0.46, -0.90), (0.46, 0.62), (0.40, 0.72), (0.2, 0.78), (0, 0.80)], M["Main"], 20, (0.45, 0, 0.24), (0, 90, 0))]
    p += [tube([(x, 0.47*cos(2*pi*i/18), 0.24+0.47*sin(2*pi*i/18)) for i in range(18)], 0.03, M["Gold"], 4, True) for x in (-0.05, 0.5, 1.0)]
    p += [cbox((-0.78, 0, 0.42), (0.86, 1.12, 1.16), "Main", 0.07, 2), cbox((-0.78, 0, 1.08), (1.12, 1.34, 0.14), "Dark", 0.05, 2), cbox((-0.78, 0, 0.66), (0.50, 1.16, 0.42), "Warmlight", 0.02, 1)]
    p += [lathe([(0.13, 0), (0.13, 0.36), (0.24, 0.52), (0.24, 0.60), (0.16, 0.60), (0.12, 0.45), (0, 0.45)], M["Dark"], 14, (0.88, 0, 0.62)), lathe([(0.19, 0), (0.19, 0.08), (0.12, 0.20), (0, 0.24)], M["Gold"], 12, (0.32, 0, 0.66)), disc((1.28, 0, 0.30), 0.15, 0.12, "Warmlight", 12, (0, 90, 0))]
    p += [slab([(-0.55, -0.60), (0.55, -0.60), (0.45, -0.22), (-0.45, -0.22)], 0.10, "Gold", 0, 0.02, 1)]; turned(p[-1:], (1.32, 0, 0), (0, 0, 90))
    return p + wheels((-0.85, 0.0, 0.75)) + [rod((-0.85, k*0.74, -0.35), (0.75, k*0.74, -0.35), 0.035, "Silver", 5) for k in (-1, 1)]
def wagon():
    p = [cbox((0, 0, -0.26), (2.3, 1.05, 0.20), "Dark", 0.05, 1), cbox((0, 0, 0.10), (2.2, 1.18, 0.56), "Main", 0.07, 2), cbox((0, 0, 0.36), (2.28, 1.26, 0.09), "Gold", 0.03, 1), cbox((0, 0, 0.40), (1.98, 0.96, 0.05), "Black", 0)]
    p += [cbox((-0.55, 0.05, 0.62), (0.62, 0.62, 0.55), "Cyanlight", 0.07, 2, (0, 0, 14)), ball((0.10, -0.05, 0.66), (0.62, 0.62, 0.62), M["White"]), cbox((0.68, 0.04, 0.60), (0.50, 0.55, 0.48), "Pinklight", 0.06, 2, (0, 0, -18)), ball((0.40, 0.25, 0.85), (0.36, 0.36, 0.36), M["Gold"], 1)]
    p += grin((0, 0, 0), 0.46, "White", 0, 0.02); turned(p[-3:], (0, -0.60, 0.12)); p += turned(grin((0, 0, 0), 0.46, "White", 0, 0.02), (0, 0.60, 0.12), (0, 0, 180))
    return p + wheels((-0.72, 0.72)) + [rod((k*1.15, 0, -0.26), (k*1.4, 0, -0.26), 0.05, "Silver", 5) for k in (-1, 1)]

# ---- Umbrella for Lost and found. Zero point: middle of the canopy, like the old "Cover". 1.53 wide.
def umbrella():
    n, steps = 8, 3; v, f = [], []
    for s in range(steps+1):
        t = s/steps; r = 0.86*sin(t*pi/2*0.98); z = 0.40*cos(t*pi/2)-0.02
        for i in range(n*2): a = pi*i/n; k = 1 if i % 2 == 0 else 1-0.10*t; v.append((r*k*cos(a), r*k*sin(a), z+(0.05*t if i % 2 else -0.03*t)))
    N = n*2
    for s in range(steps): f += [(s*N+i, s*N+(i+1) % N, (s+1)*N+(i+1) % N, (s+1)*N+i) for i in range(N)]
    top = thick(add("canopy", v, f, M["Main"], False), 0.025)
    p = [top, rod((0, 0, 0.50), (0, 0, -1.25), 0.03, "Silver", 6), ball((0, 0, 0.44), (0.11, 0.11, 0.16), M["Gold"], 1)]
    p += [rod((0, 0, 0.05), (0.62*cos(2*pi*i/n), 0.62*sin(2*pi*i/n), 0.20), 0.012, "Silver", 3) for i in range(n)] + [ball(v[steps*N+i*2], (0.06, 0.06, 0.06), M["Gold"], 1) for i in range(n)]
    p.append(tube(curve([(0, 0, -1.10), (0, 0, -1.42), (0.09, 0, -1.55), (0.22, 0, -1.50), (0.25, 0, -1.36)], 3, False), 0.055, M["Wood"], 6)); return p
# Round studio umbrella: silver inside, with the lamp. Zero point: middle of the canopy.
def reflector():
    N = 16; v, f = [], []
    for s in range(5): t = s/4; v += [(2.15*sin(t*1.25)/sin(1.25)*(1 if i % 2 == 0 else 1-0.06*t)*cos(2*pi*i/N), 2.15*sin(t*1.25)/sin(1.25)*(1 if i % 2 == 0 else 1-0.06*t)*sin(2*pi*i/N), 0.75*cos(t*1.25)-0.2) for i in range(N)]
    for s in range(4): f += [(s*N+i, s*N+(i+1) % N, (s+1)*N+(i+1) % N, (s+1)*N+i) for i in range(N)]
    inner = thick(add("in", [(x*0.97, y*0.97, z-0.07) for x, y, z in v], f, M["Silver"], True), 0.02); outer = thick(add("out", v, f, M["Main"], True), 0.02)
    p = [outer, inner, tube(v[-N:], 0.045, M["Dark"], 5, True), rod((0, 0, 0.75), (0, 0, -1.3), 0.04, "Silver", 6)] + [tube([Vector(v[s*N+i*2])+Vector((0, 0, -0.07)) for s in range(1, 5)], 0.022, M["Dark"], 3) for i in range(8)]
    return p + [lathe([(0, -1.55), (0.30, -1.50), (0.34, -1.35), (0.30, -1.0), (0, -1.0)], M["Dark"], 14), lathe([(0.24, -1.0), (0.24, -0.80), (0.14, -0.62), (0, -0.58)], M["Warmlight"], 14)]

# ---- The mall and the Copycat's own things
def watcher():   # a security camera with the Copycat's eye. Zero point: on the wall, looks down and forward.
    p = [disc((0, -0.05, 0), 0.34, 0.12, "Dark", 16), tube([(0, -0.08, 0), (0, -0.5, 0.05), (0, -0.72, -0.1)], 0.075, M["Silver"], 8)]
    head = [cbox((0, -0.15, 0), (0.62, 1.30, 0.58), "White", 0.12, 3), cbox((0, -0.22, 0.34), (0.74, 1.50, 0.08), "Dark", 0.03, 1), disc((0, -0.82, 0), 0.25, 0.10, "Black", 18), ringxz((0, -0.88, 0), 0.20, 0.03, "Redlight", 18, 5), disc((0, -0.885, 0), 0.07, 0.04, "Redlight", 10)]
    head += [slab([(-0.28, 0.46), (-0.22, 0.86), (-0.06, 0.46)], 0.14, "Dark", -0.45, 0.02, 1), slab([(0.06, 0.46), (0.22, 0.86), (0.28, 0.46)], 0.14, "Dark", -0.45, 0.02, 1)]
    for o in head[-2:]: o.location.z -= 0.12
    return p + turned(head, (0, -0.85, -0.18), (24, 0, 0))
def coin():
    p = [lathe([(0, -0.09), (0.82, -0.09), (0.86, -0.15), (0.98, -0.15), (1.0, -0.12), (1.0, 0.12), (0.98, 0.15), (0.86, 0.15), (0.82, 0.09), (0, 0.09)], M["Gold"], 32, (0, 0, 0), (90, 0, 0))]
    face = curve([(0, -0.62), (-0.42, -0.30), (-0.60, 0.20), (-0.62, 0.72), (-0.28, 0.52), (0, 0.48), (0.28, 0.52), (0.62, 0.72), (0.60, 0.20), (0.42, -0.30)][::-1], 2)
    for turn in (0, 180): p += turned([slab(face, 0.05, "White", -0.11, 0.015, 1)] + grin((0, 0, 0.06), 1.0, "Dark", -0.14, 0.015), rot=(0, 0, turn), size=0.92)
    return p
def trophy():
    p = [lathe([(0, 0), (0.80, 0), (0.80, 0.28), (0.72, 0.34), (0.64, 0.34), (0.64, 0.60), (0.56, 0.66), (0, 0.66)], M["Dark"], 8), tube([(0.81*cos(2*pi*i/8), 0.81*sin(2*pi*i/8), 0.14) for i in range(8)], 0.03, M["Pinklight"], 4, True)]
    p.append(lathe([(0.42, 0.66), (0.30, 0.78), (0.14, 0.92), (0.11, 1.15), (0.20, 1.25), (0.11, 1.35), (0.16, 1.50), (0.52, 1.72), (0.74, 2.10), (0.82, 2.55), (0.84, 2.95), (0.90, 3.02), (0.84, 3.08), (0.76, 3.02), (0.72, 2.55), (0.4, 1.85), (0, 1.75)], M["Gold"], 28))
    for k in (-1, 1): p.append(tube(curve([(k*0.78, 0, 2.75), (k*1.12, 0, 2.88), (k*1.28, 0, 2.52), (k*1.02, 0, 2.12), (k*0.62, 0, 1.92)], 4, False), 0.07, M["Gold"], 6))
    face = curve([(0, -0.62), (-0.42, -0.30), (-0.60, 0.20), (-0.62, 0.72), (-0.28, 0.52), (0, 0.48), (0.28, 0.52), (0.62, 0.72), (0.60, 0.20), (0.42, -0.30)][::-1], 2)
    p += turned([slab(face, 0.08, "White", 0, 0.02, 1)] + grin((0, 0, 0.06), 1.0, "Dark", -0.05, 0.015), (0, -0.86, 2.45), (-10, 0, 0), 0.72); return p
# As long as the old bench: 15 wide, 1.6 deep, 1.35 high
def bench():
    p = []
    for i, y in enumerate((-0.62, -0.21, 0.20, 0.61)): p.append(cbox((0, y, 1.24), (15, 0.35, 0.17), "Wood", 0.05, 2))
    for x in (-6.8, 0, 6.8):
        p += [tube(curve([(x, -0.78, 0.05), (x, -0.55, 0.30), (x, -0.42, 0.85), (x, -0.62, 1.12)], 4, False), 0.10, M["Dark"], 6), tube(curve([(x, 0.78, 0.05), (x, 0.55, 0.30), (x, 0.42, 0.85), (x, 0.62, 1.12)], 4, False), 0.10, M["Dark"], 6), cbox((x, 0, 1.10), (0.24, 1.5, 0.10), "Dark", 0.03, 1), rod((x, -0.48, 0.5), (x, 0.48, 0.5), 0.05, "Gold", 6)]
    for x in (-7.42, 7.42): p.append(cbox((x, 0, 1.24), (0.16, 1.62, 0.22), "Gold", 0.05, 2))
    return p
# Potted plant with cut leaves. The pot is as big as the old one: 2.3 wide, 2.1 high
def plant():
    p = [lathe([(0, 0), (0.78, 0), (0.86, 0.08), (1.12, 1.75), (1.20, 1.80), (1.20, 2.08), (1.08, 2.10), (1.02, 1.85), (0, 1.85)], M["Main"], 20), tube([(1.0*cos(2*pi*i/20), 1.0*sin(2*pi*i/20), 0.95) for i in range(20)], 0.05, M["Gold"], 5, True), lathe([(0, 1.80), (1.03, 1.80), (1.03, 1.86), (0.5, 1.98), (0, 2.0)], M["Black"], 14)]
    leaf = [(0, 0), (0.42, -0.10), (0.78, 0.30), (0.50, 0.50), (0.92, 0.72), (0.52, 0.86), (0.80, 1.18), (0.40, 1.16), (0, 1.72)]; side = leaf+[(-x, y) for x, y in leaf[-2:0:-1]]
    import random; random.seed(4)
    for i in range(13):
        a = i*2.4; high = 2.0+0.17*i; out = 1.55-0.085*i; size = 0.95-0.028*i; tip = Vector((out*cos(a), out*sin(a), high+0.75))
        p.append(tube(curve([(0.15*cos(a), 0.15*sin(a), 1.9), (0.6*out*cos(a), 0.6*out*sin(a), high+0.55), tuple(tip)], 3, False), 0.035, M["Leaf"], 4))
        droop = -18-random.random()*22; ln = len(side); v = [Vector((x*size, y*size, -0.22*abs(x)*size-0.10*(y*size)**2)) for x, y in side]+[Vector((0, 0.8*size, 0.03))]
        m = Matrix.Translation(tip) @ Matrix.Rotation(a-pi/2, 4, "Z") @ Matrix.Rotation(radians(droop), 4, "X")
        v = [m @ q for q in v]; low = [q-Vector((0, 0, 0.03)) for q in v]
        p.append(add("leaf", v+low, [(j, (j+1) % ln, ln) for j in range(ln)]+[(ln+1+(j+1) % ln, ln+1+j, 2*ln+1) for j in range(ln)]+[(j, ln+1+j, ln+1+(j+1) % ln, (j+1) % ln) for j in range(ln)], M["Leaf"], False))
    return p

PIECES = dict(Guitar=guitar, Acoustic=acoustic, Drums=drums, Amp=amp, Keyboard=keyboard, Microphone=microphone, Camera=camera, Softbox=softbox, Spotlight=spotlight, Reflector=reflector, Teddy=teddy, Robot=robot, Loco=loco, Wagon=wagon, Umbrella=umbrella, Watcher=watcher, Coin=coin, Trophy=trophy, Bench=bench, Plant=plant)

def extent(objects):
    pts = [o.matrix_world @ v.co for o in objects for v in o.data.vertices]
    return Vector(min(p[i] for p in pts) for i in range(3)), Vector(max(p[i] for p in pts) for i in range(3))

def main(PIECES, out, table_name):
    only = [a.lower() for a in sys.argv[sys.argv.index("--")+1:]] if "--" in sys.argv else []
    os.makedirs(HERE+"/Pictures", exist_ok=True)
    for name, make in PIECES.items():                          # pictures, one piece at a time
        if only and name.lower() not in only: continue
        kit.reset(); M.clear(); mats(); done = kit.merge(make(), name); lo, hi = extent(done); mid = (lo+hi)/2; size = (hi-lo).length
        kit.studio(size/2.6)
        for l in [o for o in bpy.data.objects if o.type == "LIGHT"]: l.location = l.location+mid
        for n, t, up in (("a", 32, 0.30), ("b", 205, 0.42)):
            a = radians(t); d = size*1.95; bpy.context.scene.render.resolution_x = bpy.context.scene.render.resolution_y = 520; bpy.context.scene.cycles.samples = 24
            kit.shot(HERE+"/Pictures", f"{name} {n}", mid+Vector((-sin(a)*d, -cos(a)*d, d*up)), mid)
    if only: sys.exit()
    kit.reset(); M.clear(); mats(); every, table = [], {}
    for i, (name, make) in enumerate(PIECES.items()):          # all together in one file
        done = kit.merge(make(), name)
        for o in done:
            lo, hi = extent([o]); c = (lo+hi)/2; s = hi-lo     # Roblox: x = -x, y = z, z = y
            table[o.name] = ([round(-c.x, 4), round(c.z, 4), round(c.y, 4)], [round(s.x, 4), round(s.z, 4), round(s.y, 4)], kit.triangles(o)); o.location = (i*20, 0, 0)
        print("OPEN", name, {o.name: open_edges(o) for o in done if open_edges(o)})
        print("PIECE", name, "parts", len(done), "triangles", sum(map(kit.triangles, done)))
        every += done
    bpy.context.view_layer.update(); kit.finish(every, HERE, out)
    with open(HERE+"/"+table_name, "w") as f:
        f.write("-- Made by Blender: for every part its middle, seen from the zero point of its piece, and its size.\nreturn {\n")
        for n, (c, s, t) in table.items(): f.write(f"\t{n} = {{ Vector3.new({c[0]}, {c[1]}, {c[2]}), Vector3.new({s[0]}, {s[1]}, {s[2]}) }},\n")
        f.write("}\n")

if __name__ == "__main__":
    main(PIECES, "Shop pieces", "Parts.luau")
