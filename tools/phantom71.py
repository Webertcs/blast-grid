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
for s in [-1,1]:
    part((0,0,s*.245),(2.39,.18,.09),1)
    part((s*.96,0,0),(.12,.2,.56),0)
    for j in range(2):
        part((s*(.26+j*.51),0,0),(.075,.11,.7),1,(-1)**j*s*.815)
part((0,-.105,0),(.53,.05,.105),3)
save('truss71')
for s in [-1,1]:
    for t in [-1,1]:
        part((s*.65,t*.65,1.93),(.21,.21,3.84),1)
    for j in range(2):
        for t in [-1,1]:
            part((0,s*.64,1.12+j*1.68),(.13,.16,2.08),0,t*.69)
for z in [.22,3.57]:
    part((0,0,z),(1.9,1.9,.44),0)
    part((0,0,z+.13),(1.93,1.93,.075),2)
save('pier71')
part((0,0,.73),(1.55,1.5,1.44),0)
for s in [-1,1]:
    part((s*.56,0,.74),(.15,1.62,1.49),1)
    part((0,s*.76,.75),(.86,.105,.87),4)
    for j in range(5):
        part((0,s*.82,.54+j*.11),(.68,.045,.046),1)
    for t in [-1,1]:
        part((s*.71,t*.7,.75),(.25,.25,1.5),0)
        for z in [.19,1.29]:
            part((s*.71,t*.7,z),(.27,.27,.12),2)
    part((0,s*.79,1.29),(.62,.075,.068),3)
    part((0,s*.42,1.46),(1.42,.11,.06),2)
save('cargo71')
for i in range(4):
    z=.36+i*.28
    part((0,0,z),(2.41,.195,.195),1 if i!=1 else 2,math.pi/2,'pipe')
    for x in [-.91,.91]:
        part((x,0,z),(.09,.25,.25),0)
for i in range(8):
    part((-.96+i*.27,0,1.68),(.15,.23,.54),0,.21)
part((0,.1,1.68),(2.3,.08,.47),4)
for j in range(6):
    part((0,-.16,2.25+j*.065),(2.41,.044,.044),4,math.pi/2,'pipe')
part((0,0,2.94),(1.53,.37,.26),0)
part((0,-.2,2.91),(1.28,.06,.106),3)
save('duct71')
part((0,0,4),(3.85,2.4,11),5,0,'rock')
save('basalt71')
