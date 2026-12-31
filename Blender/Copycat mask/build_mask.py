# Builds the Copycat mask from scratch and renders it. Run:
#   Blender --background --factory-startup --python build_mask.py
# 1 unit = 1 stud. x = to the side, z = up, -y = to the front.
import bpy, math, os, sys
from mathutils import Vector, geometry
OUT = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def smooth(points, closed=True, n=6):
    """Curve through the points. A point with a third value True stays a sharp corner."""
    out = []; N = len(points)
    P = [Vector(p[:2]) for p in points]; sharp = [len(p) > 2 for p in points]
    for i in range(N):
        a, b, c, d = P[i-1], P[i], P[(i+1) % N], P[(i+2) % N]
        m1 = (c-b)*0.6 if sharp[i] else (c-a)*0.5
        m2 = (c-b)*0.6 if sharp[(i+1) % N] else (d-b)*0.5
        for k in range(n):
            t = k/n; t2 = t*t; t3 = t2*t
            out.append(b*(2*t3-3*t2+1) + m1*(t3-2*t2+t) + c*(-2*t3+3*t2) + m2*(t3-t2))
    return out

half = [(0.30, 0.565), (0.575, 0.80, True), (0.655, 0.40), (0.635, 0.02), (0.53, -0.36), (0.30, -0.66)]
outline = smooth([(0, 0.50)] + half + [(0, -0.80)] + [(-x, *r) for x, *r in reversed(half)], n=8)
eye = [(0.105, 0.075, True), (0.29, 0.205), (0.515, 0.345, True), (0.455, 0.12), (0.29, 0.02)]
squint = [(-0.105, 0.075, True), (-0.29, 0.02), (-0.455, 0.10), (-0.515, 0.315, True), (-0.29, 0.165)]
mouth = [(-0.43, -0.185, True), (-0.22, -0.33), (0.03, -0.385), (0.27, -0.30), (0.475, -0.10, True), (0.33, -0.41), (0.06, -0.575), (-0.22, -0.47)]
# The crack: our mark. In the game "the mask cracks" is how the Copycat is found out.
# It is a notch in the upper rim. Down along its left side, up along its right side.
crack = [Vector(p) for p in [(-0.318, 0.470), (-0.238, 0.392), (-0.292, 0.262), (-0.186, 0.398), (-0.262, 0.474)]]
at = max(i for i, p in enumerate(outline) if p.x < -0.268 and p.y > 0.4)
outline = [p for i, p in enumerate(outline) if i <= at] + crack + [p for i, p in enumerate(outline) if i > at and p.x > -0.205]
crack_plate = [Vector(p) for p in [(-0.268, 0.512), (-0.335, 0.470), (-0.258, 0.390), (-0.310, 0.240), (-0.270, 0.240), (-0.160, 0.400), (-0.232, 0.474), (-0.205, 0.500)]]
eyes_mouth = [smooth(eye, n=7), smooth(squint, n=7), smooth(mouth, n=8)]
holes = eyes_mouth

def seg_dist(p, a, b):
    ab = b-a; t = max(0, min(1, (p-a).dot(ab)/max(ab.length_squared, 1e-9)))
    return (p-a-ab*t).length
def dist(p, loops):
    return min(seg_dist(p, l[i-1], l[i]) for l in loops for i in range(len(l)))
def inside(p, loop):
    r = False
    for i in range(len(loop)):
        a, b = loop[i-1], loop[i]
        if (a.y > p.y) != (b.y > p.y) and p.x < (b.x-a.x)*(p.y-a.y)/(b.y-a.y)+a.x: r = not r
    return r
def grow(loop, by):
    """The same shape, a bit bigger on every side."""
    out = []
    for i, p in enumerate(loop):
        t = (loop[(i+1) % len(loop)]-loop[i-1]).normalized(); n = Vector((t.y, -t.x))
        out.append(p + n*by*(-1 if inside(p + n*0.004, loop) else 1))
    return out
def bump(x, z, cx, cz, sx, sz): return math.exp(-((x-cx)/sx)**2-((z-cz)/sz)**2)

def depth(x, z):
    """How far back the surface lies. It wraps around the head."""
    R = 0.77
    y = R - math.sqrt(max(R*R - x*x, 0.01)) + 0.10*(abs(z)/0.8)**2.2
    y -= 0.085*bump(x, z, 0, -0.10, 0.075, 0.16) + 0.035*bump(x, z, 0, 0.12, 0.05, 0.16)      # nose
    for s in (1, -1):
        y -= 0.055*bump(x, z, s*0.33, 0.33 + 0.35*(abs(x)-0.33), 0.24, 0.065)                  # brows
        y -= 0.055*bump(x, z, s*0.42, -0.07, 0.15, 0.10)                                      # cheeks
    y -= 0.045*bump(x, z, 0.02, -0.69, 0.17, 0.09)                                            # chin
    return y

def mesh_object(name, verts, faces, material):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update(); me.validate()
    ob = bpy.data.objects.new(name, me); scene.collection.objects.link(ob); me.materials.append(material)
    for p in me.polygons: p.use_smooth = True
    return ob
def material(name, color, rough, glow=0):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough
    if rough == 1: b.inputs["Specular IOR Level"].default_value = 0
    if glow: b.inputs["Emission Color"].default_value = (*color, 1); b.inputs["Emission Strength"].default_value = glow
    return m
WHITE = material("Mask white", (0.86, 0.85, 0.90), 0.28)
DARK = material("Mask dark", (0.004, 0.003, 0.008), 1.0)
RED = material("Mask red glow", (1, 0.02, 0.035), 0.5, 1.5)
SKIN = material("Test head", (0.05, 0.05, 0.08), 0.6)

BEVEL, THICK = 0.030, 0.075
def shell():
    loops = [outline] + holes
    pts, edges = [], []
    for loop in loops:
        s = len(pts); pts += loop; edges += [(s+i, s+(i+1) % len(loop)) for i in range(len(loop))]
    border = len(pts)
    def ok(p, gap): return inside(p, outline) and not any(inside(p, h) for h in holes) and dist(p, loops) > gap
    for far, apart in ((0.5, 0.030), (1, 0.034), (2.1, 0.048)):      # rows that follow every edge and make the rounded rim
        for loop in loops:
            for i in range(len(loop)):
                a, b = (loop[i-1]-loop[i]).normalized(), (loop[(i+1) % len(loop)]-loop[i]).normalized()
                t = (b-a).normalized(); n = Vector((t.y, -t.x))
                ways = [n, -n]
                if a.dot(b) > -0.6: ways.append(-(a+b).normalized())
                for w in ways:
                    q = loop[i] + w*BEVEL*far
                    if ok(q, BEVEL*far*0.9) and all((q-o).length > apart*0.8 for o in pts[border:]): pts.append(q)
    z = -0.36                                            # an even line over the nose and the forehead
    while z < 0.47:
        q = Vector((0, z))
        if ok(q, BEVEL*1.2) and all((q-o).length > 0.03 for o in pts[border:]): pts.append(q)
        z += 0.045
    rows = len(pts)
    row, step = 0, 0.068
    z = -0.85
    while z < 0.85:
        x = -9*step + (step/2 if row % 2 else 0)
        while x < 0.7:
            q = Vector((x, z))
            if ok(q, BEVEL*1.5) and all((q-o).length > step*0.72 for o in pts[border:rows]): pts.append(q)
            x += step
        z += step*0.87; row += 1
    v2, _, tris, *_ = geometry.delaunay_2d_cdt(pts, edges, [], 0, 1e-6)
    tris = [t for t in tris if ok(sum((v2[i] for i in t), Vector((0, 0)))/3, 0)]
    n = len(v2); verts = []
    for p in v2:
        d = min(dist(p, loops)/BEVEL, 1)
        verts.append((p.x, depth(p.x, p.y) + 0.030*(1-math.sqrt(max(0, 1-(1-d)**2))), p.y))
    verts += [(p.x*0.985, depth(p.x, p.y)+THICK, p.y*0.985) for p in v2]
    faces = []; count = {}
    for a, b, c in tris:
        if (v2[b]-v2[a]).cross(v2[c]-v2[a]) < 0: b, c = c, b
        faces += [(a, b, c), (c+n, b+n, a+n)]
        for e in ((a, b), (b, c), (c, a)): count[e] = 1
    for a, b in count:
        if (b, a) not in count: faces.append((b, a, a+n, b+n))
    ob = mesh_object("CopycatMask_Shell", verts, faces, WHITE)
    return ob
def backing():
    """Dark plates behind the eyes and the mouth, so nobody's own face shows through."""
    verts, faces = [], []
    for loop in holes + ([crack_plate] if crack_plate else []):
        c = sum(loop, Vector((0, 0)))/len(loop); s = len(verts)
        big = loop if loop is crack_plate else grow(loop, 0.03)
        inner = [] if loop is crack_plate else [q for q in (Vector((-0.7+0.09*i, -0.7+0.08*j)) for i in range(17) for j in range(17)) if inside(q, big) and dist(q, [big]) > 0.03]
        v2, _, tris, *_ = geometry.delaunay_2d_cdt(big+inner, [(i, (i+1) % len(big)) for i in range(len(big))], [], 1, 1e-6)
        verts += [(p.x, depth(p.x, p.y)+THICK*0.72, p.y) for p in v2]
        for a, b, d in tris:
            if (v2[b]-v2[a]).cross(v2[d]-v2[a]) < 0: b, d = d, b
            faces.append((a+s, b+s, d+s))
    return mesh_object("CopycatMask_Face", verts, faces, DARK)
mask, face = shell(), backing()
bpy.context.view_layer.objects.active = mask; mask.select_set(True)
bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50)); mask.select_set(False)
tris = {o.name: sum(len(p.vertices)-2 for p in o.data.polygons) for o in (mask, face)}
import bmesh
bm = bmesh.new(); bm.from_mesh(mask.data)
print("RESULT", tris, "size", [round(v, 3) for v in mask.dimensions], "open edges", sum(not e.is_manifold for e in bm.edges)); bm.free()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "Copycat mask.blend"))

# ---- Test pictures: the mask on a simple head, in the light of the mall
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0.72, 0.0)); head = bpy.context.object; head.scale = (1.16, 1.16, 1.22)
bpy.ops.object.transform_apply(scale=True)
b = head.modifiers.new("b", "BEVEL"); b.width = 0.40; b.segments = 10; head.data.materials.append(SKIN); bpy.ops.object.shade_smooth()
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0.72, -1.55)); body = bpy.context.object; body.scale = (2, 1, 1.7)
bpy.ops.object.transform_apply(scale=True)
b = body.modifiers.new("b", "BEVEL"); b.width = 0.12; b.segments = 4; body.data.materials.append(SKIN)
w = bpy.data.worlds.new("w"); scene.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.018, 0.012, 0.05, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.2
def light(loc, color, power, size):
    l = bpy.data.lights.new("l", "AREA"); l.energy = power; l.color = color; l.size = size
    o = bpy.data.objects.new("l", l); scene.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector((0, 0.2, 0))-Vector(loc)).to_track_quat("-Z", "Y").to_euler()
light((-2.2, -3.2, 2.6), (1, 0.97, 1), 170, 1.6); light((3.2, -1.2, 0.4), (0.25, 0.45, 1), 190, 1.5); light((-3, 1.8, 0.8), (1, 0.25, 0.75), 230, 1.5); light((1, 3.5, 2.5), (0.5, 0.3, 1), 200, 2)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); scene.collection.objects.link(cam); scene.camera = cam; cam.data.lens = 70
scene.render.engine = "CYCLES"; scene.cycles.samples = 48; scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 700; scene.view_settings.view_transform = "AgX"
def shot(name, loc, hide=False):
    head.hide_render = body.hide_render = hide
    cam.location = loc; cam.rotation_euler = (Vector((0, 0.25, 0))-Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(OUT, name+".png"); bpy.ops.render.render(write_still=True)
shot("1 front", (0, -4.9, 0.15)); shot("2 three quarter", (3.0, -3.7, 0.7)); shot("3 side", (4.9, 0.2, 0.2)); shot("4 back", (-2.2, 4.4, 0.8), True)
RED.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.05, 0, 0, 1); scene.view_settings.view_transform = "Standard"
face.data.materials[0] = RED
shot("5 red, while catching", (-2.3, -4.2, -0.3))
