"""Experimental biped walk for COLOSSUS. Blender background or UI.
Writes only a temporary preview .blend, leaving the original GLB intact.
"""
import bpy
import math
import tempfile
from pathlib import Path
from mathutils import Vector, Quaternion

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets" / "enemies" / "colossus" / "colossus.glb"
OUTPUT = Path(tempfile.gettempdir()) / "blast_grid_colossus" / "colossus_walk_preview.blend"

if not SOURCE.is_file():
    raise RuntimeError(f"Source not found: {SOURCE}")

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(SOURCE))
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
if not meshes:
    raise RuntimeError("No meshes found in Colossus GLB")
bpy.ops.object.select_all(action="DESELECT")
for obj in meshes:
    if obj.parent:
        transform = obj.matrix_world.copy()
        obj.parent = None
        obj.matrix_world = transform
    obj.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
if len(meshes) > 1:
    bpy.ops.object.join()
mesh = bpy.context.object
mesh.name = "Colossus_Surface"

points = [v.co.copy() for v in mesh.data.vertices]
z0 = min(p.z for p in points)
height = max(p.z for p in points) - z0
if height < 1e-6:
    raise RuntimeError("Degenerate Colossus mesh height")
feet = sorted({(round(p.x,6), round(p.y,6)) for p in points
               if p.z <= z0 + height*0.12})
if len(feet) < 12:
    raise RuntimeError("Not enough foot vertices")
mid = sum((Vector(p) for p in feet), Vector((0,0))) / len(feet)
xx = sum((p[0]-mid.x)**2 for p in feet)
yy = sum((p[1]-mid.y)**2 for p in feet)
xy = sum((p[0]-mid.x)*(p[1]-mid.y) for p in feet)
angle = 0.5 * math.atan2(2*xy, xx-yy)
side = Vector((math.cos(angle), math.sin(angle)))
# Foot separation is usually the principal horizontal axis for this wide model.
# Keep its sign deterministic.
if side.x < 0:
    side = -side
forward = Vector((side.y, -side.x))
def local(p):
    d = Vector((p.x,p.y))-mid
    return d.dot(side), d.dot(forward), (p.z-z0)/height
def world(x,y,h):
    p = mid + side*x + forward*y
    return Vector((p.x,p.y,z0+height*h))

foot_groups = [[Vector(p)-mid for p in feet if (Vector(p)-mid).dot(side)*sign > 0]
               for sign in (-1,1)]
if min(map(len,foot_groups)) < 6:
    raise RuntimeError("Could not distinguish two feet")
foot_centers = [sum(g,Vector((0,0)))/len(g) for g in foot_groups]
spacing = (foot_centers[1]-foot_centers[0]).dot(side)
if spacing < height*0.12:
    raise RuntimeError("Ambiguous foot separation; inspect model orientation")
half_width = max(abs(local(p)[0]) for p in points)
if half_width < height*0.14:
    raise RuntimeError("Unexpected Colossus body proportions")

# Fit approximate hips, knees, shoulders and elbows to the humanoid silhouette.
# Conservative rotations are intentional for rigid armor.
arm = bpy.data.armatures.new("Colossus_Rig")
rig = bpy.data.objects.new("Colossus_Rig",arm)
bpy.context.collection.objects.link(rig)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
rig.show_in_front = True
bpy.ops.object.mode_set(mode="EDIT")
def add_bone(name, head, tail, parent=None):
    b = arm.edit_bones.new(name)
    b.head = head
    b.tail = tail
    if parent:
        b.parent = parent
        b.use_connect = False
    return b
root = add_bone("Body",world(0,0,0.46),world(0,0,0.80))
for i, (sign, suffix) in enumerate([(-1,"L"),(1,"R")]):
    foot = foot_centers[i]
    fx, fy = foot.dot(side), foot.dot(forward)
    hip = world(fx*0.72, fy*0.3, 0.45)
    knee = world(fx*0.90, fy*0.55, 0.24)
    ankle = world(fx, fy, 0.07)
    thigh = add_bone("Thigh_"+suffix, hip,knee,root)
    add_bone("Shin_"+suffix,knee,ankle,thigh)
    shoulder = world(sign*half_width*0.64,0,0.76)
    elbow = world(sign*half_width*0.79,0,0.58)
    wrist = world(sign*half_width*0.83,0,0.41)
    upper = add_bone("UpperArm_"+suffix,shoulder,elbow,root)
    add_bone("Forearm_"+suffix,elbow,wrist,upper)
bpy.ops.object.mode_set(mode="OBJECT")

def smooth(a,b,x):
    t = max(0.0,min(1.0,(x-a)/(b-a)))
    return t*t*(3-2*t)
groups = {b.name:mesh.vertex_groups.new(name=b.name) for b in arm.bones}
for v in mesh.data.vertices:
    x,y,h = local(v.co)
    suffix = "L" if x<0 else "R"
    # Arms occupy the outer silhouette, above the knees.
    arm_weight = smooth(half_width*0.51,half_width*0.75,abs(x)) * smooth(0.28,0.40,h) * (1-smooth(0.76,0.88,h))
    leg_weight = (1-smooth(0.39,0.50,h)) * (1-arm_weight)
    shin = 1-smooth(0.20,0.29,h)
    fore = 1-smooth(0.53,0.62,h)
    weights = {
        "Body":1-arm_weight-leg_weight,
        "Thigh_"+suffix:leg_weight*(1-shin),
        "Shin_"+suffix:leg_weight*shin,
        "UpperArm_"+suffix:arm_weight*(1-fore),
        "Forearm_"+suffix:arm_weight*fore
    }
    for name,w in weights.items():
        if w > 0.000001:
            groups[name].add([v.index],w,"REPLACE")
mesh.parent = rig
modifier = mesh.modifiers.new("Colossus automatic rig","ARMATURE")
modifier.object = rig
modifier.use_deform_preserve_volume = True

scene = bpy.context.scene
scene.render.fps = 24
scene.frame_start = 1
scene.frame_end = 36
axis_world = Vector((side.x,side.y,0))
for suffix, phase in [("L",0),("R",math.pi)]:
    for limb, amplitude in [("Thigh",9),("Shin",5),("UpperArm",-6),("Forearm",-3)]:
        pb = rig.pose.bones[limb+"_"+suffix]
        axis = pb.bone.matrix_local.to_3x3().inverted() @ axis_world
        axis.normalize()
        pb.rotation_mode = "QUATERNION"
        for frame in range(1,38,3):
            t = 2*math.pi*(frame-1)/36 + phase
            theta = math.radians(amplitude)*math.sin(t)
            pb.rotation_quaternion = Quaternion(axis,theta)
            pb.keyframe_insert(data_path="rotation_quaternion",frame=frame,group=pb.name)
if rig.animation_data and rig.animation_data.action:
    rig.animation_data.action.name = "Colossus_Walk_Prototype"
scene.frame_set(1)
bpy.ops.object.select_all(action="DESELECT")
mesh.select_set(True)
bpy.context.view_layer.objects.active = mesh
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.shading.type = "MATERIAL"
            space.overlay.show_overlays = False
            space.region_3d.view_location = world(0,0,0.50)
            space.region_3d.view_distance = height*3
bpy.ops.file.pack_all()
OUTPUT.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT))
print("COLOSSUS WALK PREVIEW READY:",OUTPUT)
print("Experimental biped weights: inspect both legs, arms and armor before export.")

# The original file is never overwritten. Export only after preview approval.
import sys
if "--" in sys.argv and "--export" in sys.argv[sys.argv.index("--")+1:]:
    target = SOURCE.with_name("colossus_animated.glb")
    scene.frame_end = 37
    scene.frame_set(1)
    bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB", export_animations=True)
    print("COLOSSUS ANIMADO EXPORTADO:", target)
