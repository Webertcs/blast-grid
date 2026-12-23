"""Blender 5.3, run from project root. Modular kit, one mesh per assembly."""
import bpy, math, random
from pathlib import Path
from mathutils import Vector
random.seed(71)
bpy.ops.wm.read_factory_settings(use_empty=True)
palette=[]
for n,c in enumerate([(.07,.085,.095),(.22,.23,.22),(.48,.25,.045),(.88,.42,.08),(.037,.04,.044),(.13,.115,.095)]):
    m=bpy.data.materials.new('Alloy'+str(n))
    m.diffuse_color=(*c,1)
    m.metallic=.62 if n!=5 else 0
    m.roughness=.39 if n!=5 else .94
    palette.append(m)
def part(p,d,k=0,r=0,shape='cube'):
    if shape=='pipe':
        bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=.5,depth=1)
    elif shape=='rock':
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=.5)
        for v in bpy.context.object.data.vertices:
            v.co*=random.uniform(.77,1.19)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    o=bpy.context.object
    o.scale=d
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.location=p
    o.rotation_euler[1]=r
    o.data.materials.append(palette[k])
    if shape=='cube':
        b=o.modifiers.new('milled','BEVEL')
        b.width=min(.035,min(d)*.19)
        b.segments=1
        bpy.ops.object.modifier_apply(modifier=b.name)
    return o
def save(name):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.join()
    bpy.context.scene.cursor.location=(0,0,0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.export_scene.gltf(filepath=str(Path.cwd()/'assets'/'phantom'/(name+'.glb')),export_format='GLB')
    bpy.ops.object.delete()
# Ventilation service module replacing selected ducts.
part((0,0,1.69),(2.28,.25,3.22),0)
for s in [-1,1]:
    part((s*.98,-.16,1.7),(.15,.13,3.18),1)
    part((s*.81,-.18,1.7),(.095,.16,2.76),2)
    for z in [.45,2.77]:
        part((s*.48,-.19,z),(.59,.12,.16),1)
for j in range(9):
    part((0,-.215,.79+j*.206),(1.35,.22,.08),1).rotation_euler.x=.32
for x in [-.44,0,.44]:
    part((x,-.155,3.05),(.36,.13,.09),3)
save("vent73")
# Motor bonnet with lifting ribs and an amber inspection strip.
part((0,0,.07),(1.64,1.14,.14),0)
for s in [-1,1]:
    part((s*.66,0,.15),(.14,1.23,.18),2)
for j in range(7):
    part((0,-.44+j*.14,.15),(1.08,.064,.09),1)
part((0,-.59,.083),(.71,.08,.052),3)
save("bonnet73")
