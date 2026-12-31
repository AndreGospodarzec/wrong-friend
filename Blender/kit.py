# Shared helpers for the models of Wrong Friend: shapes, materials, previews and export.
# 1 unit = 1 stud. x = to the side, z = up, -y = to the front.
# One finished object = one colour = one MeshPart in Roblox.
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector, Matrix

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def material(name, color, rough=0.5, metal=0.0, glow=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    if rough >= 0.9: b.inputs["Specular IOR Level"].default_value = 0
    if glow: b.inputs["Emission Color"].default_value = (*color, 1); b.inputs["Emission Strength"].default_value = glow
    return m

def add(name, verts, faces, mat, smooth=True):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], faces); me.update(); me.validate()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.materials.append(mat)
    for p in me.polygons: p.use_smooth = smooth
    return o

def box(at, size, mat, bevel=0.05, seg=2, rot=(0, 0, 0)):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=seg, profile=0.5, affect="EDGES")
    me = bpy.data.meshes.new("box"); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    for p in me.polygons: p.use_smooth = True
    o = bpy.data.objects.new("box", me); bpy.context.scene.collection.objects.link(o)
    o.location = at; o.rotation_euler = [math.radians(r) for r in rot]; return o

def lathe(profile, mat, n=32, at=(0, 0, 0), rot=(0, 0, 0), squash=1.0):
    """Turns a profile of (radius, height) points around the upright axis. Points with radius 0 close the ends."""
    verts, faces, rings = [], [], []
    for r, z in profile:
        if r < 1e-6: rings.append([len(verts)]); verts.append((0, 0, z))
        else:
            rings.append(list(range(len(verts), len(verts)+n)))
            verts += [(r*math.cos(2*math.pi*i/n), r*squash*math.sin(2*math.pi*i/n), z) for i in range(n)]
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i+1) % n
            if len(a) == 1 and len(b) == 1: continue
            if len(a) == 1: faces.append((a[0], b[j], b[i]))
            elif len(b) == 1: faces.append((a[i], a[j], b[0]))
            else: faces.append((a[i], a[j], b[j], b[i]))
    o = add("lathe", verts, faces, mat); o.location = at; o.rotation_euler = [math.radians(r) for r in rot]; return o

def tube(points, radius, mat, sides=6, closed=False, taper=None):
    """A round line through the points. taper(t) scales the radius, t runs from 0 to 1."""
    P = [Vector(p) for p in points]; N = len(P); verts, faces = [], []; up = None
    for i, p in enumerate(P):
        a = P[i-1] if i or closed else p; b = P[(i+1) % N] if i < N-1 or closed else p
        t = (b-a).normalized()
        if up is None: up = t.orthogonal().normalized()
        up = (up - t*up.dot(t)); up = up.normalized() if up.length > 1e-4 else t.orthogonal().normalized()
        side = t.cross(up); r = radius*(taper(i/max(N-1, 1)) if taper else 1)
        verts += [p + (up*math.cos(2*math.pi*k/sides) + side*math.sin(2*math.pi*k/sides))*r for k in range(sides)]
    for i in range(N if closed else N-1):
        j = (i+1) % N
        for k in range(sides):
            l = (k+1) % sides; faces.append((i*sides+k, i*sides+l, j*sides+l, j*sides+k))
    if not closed: faces += [tuple(range(sides))[::-1], tuple(range((N-1)*sides, N*sides))]
    return add("tube", verts, faces, mat)

def ball(at, size, mat, sub=2, rot=(0, 0, 0)):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=0.5); bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    me = bpy.data.meshes.new("ball"); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    for p in me.polygons: p.use_smooth = True
    o = bpy.data.objects.new("ball", me); bpy.context.scene.collection.objects.link(o)
    o.location = at; o.rotation_euler = [math.radians(r) for r in rot]; return o

def merge(objects, prefix):
    """Joins objects by colour. Returns the finished objects, named prefix_Colour."""
    groups = {}
    for o in objects: groups.setdefault(o.data.materials[0].name.split(".")[0], []).append(o)
    done = []
    for name, group in groups.items():
        for o in group: first = group[0].data.materials[0]; o.data.materials.clear(); o.data.materials.append(first)
        bpy.context.view_layer.update(); bpy.ops.object.select_all(action="DESELECT")
        for o in group: o.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        if len(group) > 1: bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
        o.name = f"{prefix}_{name.replace(' ', '')}"; o.data.name = o.name; done.append(o)
    return done

def triangles(o):
    o.data.calc_loop_triangles(); return len(o.data.loop_triangles)

def finish(objects, folder, name):
    """Saves the .blend, exports the .glb and reads it back to be sure that it is right."""
    os.makedirs(folder+"/Export", exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=f"{folder}/{name}.blend")
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects: o.select_set(True)
    path = f"{folder}/Export/{name}.glb"
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_apply=True, export_yup=True)
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path); new = [o for o in bpy.data.objects if o not in old]
    ok = sorted(triangles(o) for o in new if o.type == "MESH") == sorted(triangles(o) for o in objects)
    for o in new: bpy.data.objects.remove(o)
    lo = [min((o.matrix_world @ Vector(c))[i] for o in objects for c in o.bound_box) for i in range(3)]
    hi = [max((o.matrix_world @ Vector(c))[i] for o in objects for c in o.bound_box) for i in range(3)]
    print("RESULT", name, {o.name: triangles(o) for o in objects}, "total", sum(map(triangles, objects)), "size", [round(b-a, 2) for a, b in zip(lo, hi)], "export reads back right:", ok, "kB", os.path.getsize(path)//1024)

def figure(at=(0, 0, 0), skin=(0.62, 0.42, 0.28), shirt=(0.03, 0.3, 0.38), head=True):
    """A Roblox-sized person, 5.2 studs high, to compare sizes. at is between the feet."""
    x, y, z = at; s, t, l = material("skin", skin), material("shirt", shirt), material("legs", (0.03, 0.035, 0.12))
    out = [box((x, y, z+3), (2, 1, 2), t, 0.1)]
    if head: out.append(box((x, y, z+4.6), (1.16, 1.16, 1.2), s, 0.36, 5))
    for k in (-1, 1): out += [box((x+k*1.52, y, z+3), (1, 1, 2), s, 0.1), box((x+k*0.51, y, z+1), (1, 1, 2), l, 0.1)]
    return out

def studio(scale=1.0, exposure=0.0):
    s = bpy.context.scene; w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; bg = w.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.03, 0.022, 0.08, 1); bg.inputs[1].default_value = 1.3
    for loc, color, power, size in (((-2.2, -3.2, 2.6), (1, 0.97, 1), 190, 1.8), ((3.2, -1.2, 0.6), (0.25, 0.5, 1), 170, 1.6), ((-3, 1.8, 0.8), (1, 0.25, 0.75), 230, 1.5), ((1, 3.5, 2.5), (0.6, 0.45, 1), 220, 2)):
        l = bpy.data.lights.new("l", "AREA"); l.energy = power*scale*scale; l.color = color; l.size = size*scale
        o = bpy.data.objects.new("l", l); s.collection.objects.link(o); o.location = Vector(loc)*scale
        o.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.lens = 60; cam.data.clip_end = 500
    s.render.engine = "CYCLES"; s.cycles.samples = 40; s.cycles.use_denoising = True; s.view_settings.view_transform = "AgX"; s.view_settings.exposure = exposure
    s.render.resolution_x = s.render.resolution_y = 700; return cam

def shot(folder, name, loc, at=(0, 0, 0)):
    s = bpy.context.scene; s.camera.location = loc
    s.camera.rotation_euler = (Vector(at)-Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    s.render.filepath = f"{folder}/{name}.png"; bpy.ops.render.render(write_still=True)

def sheet(folder, names, out="All angles"):
    """Puts six pictures of 700 by 700 on one page."""
    ims = []
    for n in names:
        i = bpy.data.images.load(f"{folder}/{n}.png"); a = np.empty(700*700*4, dtype=np.float32); i.pixels.foreach_get(a); ims.append(a.reshape(700, 700, 4))
    page = np.concatenate([np.concatenate(ims[3:], 1), np.concatenate(ims[:3], 1)], 0)
    o = bpy.data.images.new("s", 2100, 1400); o.pixels.foreach_set(page.ravel()); o.filepath_raw = f"{folder}/{out}.png"; o.file_format = "PNG"; o.save()
