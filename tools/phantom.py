"""Blender background build. Keep all developer originals untouched."""
import bpy
from pathlib import Path
from mathutils import Vector
root=Path.cwd()
out=root/'assets/phantom'
out.mkdir(exist_ok=True)
for key,height in [('shield_guard',1.94),('phantom_prime',2.95),('phantom_elite',1.18),('recon_drone',.56),('phantom_chamber',2.85)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    src='environments/phantom_complex' if key=='phantom_chamber' else 'enemies/'+key
    bpy.ops.import_scene.gltf(filepath=str(root/'assets'/src/(key+'.glb')))
    obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    corners=[Vector(v) for v in obj.bound_box]
    base=(corners[0]+corners[6])/2
    base.z=min(v.z for v in corners)
    print('AUDIT',key,tuple(round(n,3) for n in obj.dimensions),len(obj.data.polygons),flush=True)
    scale=min(height/obj.dimensions.z, (3.25 if key=='phantom_chamber' else 2.48 if key=='phantom_prime' else 1.72)/max(obj.dimensions.xy))
    for v in obj.data.vertices:
        v.co=(v.co-base)*scale
    obj.data.update()
    for im in bpy.data.images:
        if im.size[0]>1024:
            im.scale(1024,1024)
            im.pack()
    if key in ('phantom_prime','shield_guard'):
        bpy.context.view_layer.update()
        w,d,h=obj.dimensions
        bpy.ops.object.armature_add(enter_editmode=True)
        rig=bpy.context.object
        bones=rig.data.edit_bones
        body=bones[0]
        body.name='Frame'
        body.tail.z=h*.75
        for s,side in [(-1,'L'),(1,'R')]:
            for name,x,z in [('Arm',.30,.72),('Leg',.15,.42)]:
                b=bones.new(name+side)
                b.head=(s*w*x,0,h*z)
                b.tail=b.head+Vector((0,0,-.3*h))
                b.parent=body
        bpy.ops.object.mode_set(mode='OBJECT')
        obj.parent=rig
        obj.modifiers.new('Drive','ARMATURE').object=rig
        groups={b.name:obj.vertex_groups.new(name=b.name) for b in rig.pose.bones}
        for v in obj.data.vertices:
            x,y,z=v.co
            side='L' if x<0 else 'R'
            weight=min(1,max(0,(abs(x)/w-.21)*10))*min(1,max(0,(.92-z/h)*8))
            leg=min(1,max(0,(.44-z/h)*10))*(1-weight)
            for name,value in [('Frame',1-weight-leg),('Arm'+side,weight),('Leg'+side,leg)]:
                if value>0: groups[name].add([v.index],value,'REPLACE')
        for bone in rig.pose.bones:
            bone.rotation_mode='XYZ'
            for frame,u in [(1,0),(7,1),(13,0),(19,-1),(25,0)]:
                bone.rotation_euler.x=(.14 if 'Leg' in bone.name else -.08 if 'Arm' in bone.name else 0)*u*(1 if bone.name.endswith('L') else -1)
                bone.keyframe_insert('rotation_euler',frame=frame)
        rig.animation_data.action.name='March'
    bpy.ops.export_scene.gltf(filepath=str(out/(key+'.glb')),export_format='GLB')
# Chamfered reusable truss beam
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.mesh.primitive_cube_add(size=1)
beam=bpy.context.object
mod=beam.modifiers.new('Edge','BEVEL')
mod.width=.042
mod.segments=2
bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.ops.export_scene.gltf(filepath=str(out/'beam.glb'),export_format='GLB')
