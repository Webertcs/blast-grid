"""Run Blender in background from the project root, then tools/pack_gate.gd."""
import bpy
from math import radians
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
parts = {}
materials = {}
for name, rgb in [('Armor',(.32,.44,.52)),('Carbon',(.028,.045,.061)),
                  ('Chrome',(.52,.64,.71)),('Signal',(.9,.03,.01)),
                  ('Hazard',(.97,.44,.025)),('Void',(.002,.004,.007))]:
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb,1)
    materials[name] = mat


def part(group, mat, x, z, depth, w, h, d, angle=0, rod=False):
    if rod:
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=h/2, depth=w,
                                            rotation=(0,radians(90),0))
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.location = (x,-depth,z)
    if not rod:
        o.dimensions = (w,d,h)
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        o.rotation_euler.y = radians(angle)
    o.data.materials.append(materials[mat])
    mod = o.modifiers.new("Machined edge",'BEVEL')
    mod.width = min(.035, min(w,h,d)*.16)
    mod.segments = 2
    bpy.ops.object.modifier_apply(modifier=mod.name)
    parts.setdefault(group,[]).append(o)


part('Frame','Void',0,1.28,-.13,2.7,2.65,.09)
part('Frame','Carbon',0,2.87,.02,3.87,.61,.58)
part('Frame','Armor',0,3.16,.08,4,.15,.66)
part('Frame','Signal',0,2.74,.33,2.32,.068,.05)
part('Frame','Chrome',0,.045,.23,3.4,.09,.82)
for side, leaf in [(-1,'Left'),(1,'Right')]:
    x = side*1.56
    part('Frame','Carbon',x,1.4,0,.62,2.8,.52)
    part('Frame','Armor',x,1.32,.31,.45,2.53,.16)
    part('Frame','Signal',x,1.5,.405,.087,1.68,.06)
    for y in [.28,2.46,2.94]:
        part('Frame','Chrome',x,y,.37,.59,.14,.18)
    part(leaf,'Carbon',side*.63,1.32,0,1.26,2.62,.15)
    for y in [.68,1.94]:
        part(leaf,'Armor',side*.66,y,.11,1.07,1.13,.10)
        for i in range(4):
            part(leaf,'Carbon',side*.85,y-.17+i*.095,.168,.4,.044,.025)
    part(leaf,'Chrome',side*.077,1.3,.165,.1,2.54,.09)
    part(leaf,'Carbon',side*.65,1.27,.17,1.18,.25,.08)
    for i in range(5):
        part(leaf,'Hazard',side*(.23+.19*i),1.27,.22,.088,.21,.025,side*30)
    part('Frame','Carbon',side*1.29,2.94,.41,.96,.2,.2,rod=True)
    part(leaf,'Chrome',side*.47,2.94,.41,.98,.096,.096,rod=True)
    part(leaf,'Hazard',side*.12,2.94,.41,.13,.19,.17)

for name, objects in parts.items():
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    objects[0].name = name
bpy.ops.export_scene.gltf(filepath=str(Path('.godot/gate.glb').resolve()),export_format='GLB')
