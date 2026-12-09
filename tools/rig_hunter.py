"""Experimental Hunter walk rig. Run with Blender in background.
Creates a preview .blend in the OS temp directory; never overwrites game assets.
"""
import bpy
import math
import tempfile
from pathlib import Path
from mathutils import Vector, Quaternion

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets" / "enemies" / "hunter" / "hunter.glb"
OUTPUT = Path(tempfile.gettempdir()) / "blast_grid_hunter" / "hunter_walk_preview.blend"

if not SOURCE.is_file():
    raise RuntimeError(f"Source not found: {SOURCE}")

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(SOURCE))
meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
if len(meshes) != 1:
    raise RuntimeError(f"Expected one mesh, got {len(meshes)}")

mesh = meshes[0]
bpy.ops.object.select_all(action="DESELECT")
mesh.select_set(True)
bpy.context.view_layer.objects.active = mesh
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
mesh.name = "Hunter_Surface"

points = [v.co.copy() for v in mesh.data.vertices]
z0 = min(p.z for p in points)
z1 = max(p.z for p in points)
height = z1 - z0
if height < 1e-6:
    raise RuntimeError("Degenerate mesh height")

# Locate the four feet using the lowest part of the mesh.
# Deduplicate positions for the fitting step (glTF may split UV seams).
samples = list({(round(p.x, 6), round(p.y, 6), round(p.z, 6))
                for p in points if p.z <= z0 + 0.15 * height})
if len(samples) < 12:
    raise RuntimeError("Not enough foot samples for automatic rigging")
samples.sort()
cx = sum(p[0] for p in samples) / len(samples)
cy = sum(p[1] for p in samples) / len(samples)
# Estimate the longitudinal axis of the elongated Hunter from the feet.
xx = sum((p[0]-cx)**2 for p in samples)
yy = sum((p[1]-cy)**2 for p in samples)
xy = sum((p[0]-cx)*(p[1]-cy) for p in samples)
heading = 0.5 * math.atan2(2*xy, xx-yy)
forward = Vector((math.cos(heading), math.sin(heading)))
side = Vector((-forward.y, forward.x))
sample_center = Vector((cx, cy))
centers = []
for sx, sy in [(-1, -1), (-1, 1), (1, -1), (1, 1)]:
    candidates = [p for p in samples
                  if (Vector(p[:2])-sample_center).dot(forward)*sx >= 0
                  and (Vector(p[:2])-sample_center).dot(side)*sy >= 0]
    if not candidates:
        raise RuntimeError("Could not find four foot regions")
    centers.append(Vector((sum(p[0] for p in candidates)/len(candidates),
                           sum(p[1] for p in candidates)/len(candidates))))
for _ in range(25):
    clusters = [[] for _ in centers]
    for x, y, _z in samples:
        p = Vector((x,y))
        i = min(range(4), key=lambda j: (p-centers[j]).length_squared)
        clusters[i].append(p)
    if any(not c for c in clusters):
        raise RuntimeError("Foot clustering failed")
    centers = [sum(c, Vector((0,0))) / len(c) for c in clusters]

center = sum(centers, Vector((0,0))) / 4
radii = [(c-center).length for c in centers]
if min(radii) < height*0.06 or min((a-b).length for i,a in enumerate(centers)
                                   for b in centers[i+1:]) < height*0.09:
    raise RuntimeError("Ambiguous foot positions; manual rig needed")

# One bone per leg, with a stationary body bone. Pivots are estimates.
arm = bpy.data.armatures.new("Hunter_Rig")
rig = bpy.data.objects.new("Hunter_Rig", arm)
bpy.context.collection.objects.link(rig)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
rig.show_in_front = True
bpy.ops.object.mode_set(mode="EDIT")
root = arm.edit_bones.new("Body")
root.head = (center.x, center.y, z0 + height*0.44)
root.tail = (center.x, center.y, z0 + height*0.76)
names = []
for i, foot in enumerate(centers):
    name = f"Leg_{i+1}"
    names.append(name)
    offset = foot - center
    hip = center + forward * offset.dot(forward) * 0.72 + side * offset.dot(side) * 0.58
    bone = arm.edit_bones.new(name)
    bone.head = (hip.x, hip.y, z0 + height*0.43)
    bone.tail = (foot.x, foot.y, z0 + height*0.07)
    bone.parent = root
    bone.use_connect = False
bpy.ops.object.mode_set(mode="OBJECT")

groups = {n: mesh.vertex_groups.new(name=n) for n in ["Body"]+names}
def smoothstep(a, b, x):
    t = max(0.0, min(1.0, (x-a)/(b-a)))
    return t*t*(3-2*t)

# Position-based weights: keep upper body rigid and blend near estimated hips.
# Equal positions get equal weights, including duplicated UV-seam vertices.
for v in mesh.data.vertices:
    p = v.co
    xy = Vector((p.x, p.y))
    radial = xy - center
    i = min(range(4), key=lambda j: (xy-centers[j]).length_squared)
    h = (p.z-z0)/height
    w = (1-smoothstep(0.32, 0.49, h)) * smoothstep(0.15, 0.43, radial.length/radii[i])
    if w > 0:
        groups[names[i]].add([v.index], w, "REPLACE")
    if w < 1:
        groups["Body"].add([v.index], 1-w, "REPLACE")

mesh.parent = rig
modifier = mesh.modifiers.new("Hunter automatic rig", "ARMATURE")
modifier.object = rig
modifier.use_deform_preserve_volume = True

# A restrained first walking cycle. Diagonally opposite feet move together.
scene = bpy.context.scene
scene.render.fps = 24
scene.frame_start = 1
scene.frame_end = 24
for i, name in enumerate(names):
    pb = rig.pose.bones[name]
    foot = centers[i] - center
    phase = 0 if foot.dot(forward)*foot.dot(side) >= 0 else math.pi
    axis = pb.bone.matrix_local.to_3x3().inverted() @ Vector((side.x, side.y, 0.0))
    axis.normalize()
    pb.rotation_mode = "QUATERNION"
    for frame in range(1, 26, 3):
        angle = 2*math.pi*(frame-1)/24 + phase
        pb.rotation_quaternion = Quaternion(axis, math.radians(9)*math.sin(angle))
        pb.keyframe_insert(data_path="rotation_quaternion", frame=frame, group=name)
if rig.animation_data and rig.animation_data.action:
    rig.animation_data.action.name = "Hunter_Walk_Prototype"
scene.frame_set(1)

# Keep the preview centered and textured, without changing the original model.
bpy.ops.object.select_all(action="DESELECT")
mesh.select_set(True)
bpy.context.view_layer.objects.active = mesh
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.shading.type = "MATERIAL"
            space.overlay.show_overlays = False
            space.region_3d.view_location = (center.x, center.y, z0+height*0.5)
            space.region_3d.view_distance = height*3.0
bpy.ops.file.pack_all()
OUTPUT.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT))
print("HUNTER WALK PREVIEW READY:", OUTPUT)
print("Experimental automatic weights: inspect playback before exporting to Godot.")
