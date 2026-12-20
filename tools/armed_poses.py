"""Blender 5.3 background bake. Source GLB is read-only. Run from project root."""
import bpy
import json
from math import sin, cos, tau, radians, sqrt
from mathutils import Matrix, Quaternion, Vector
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(Path("assets/characters/ash/ash.glb").resolve()), bone_heuristic='BLENDER')
rig = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
scene = bpy.context.scene
scene.render.fps = 24
rig.animation_data_clear()
bones = rig.pose.bones
C = Matrix.Rotation(-tau/4, 3, 'X')  # Blender to Godot
def bone(name):
    return bones["mixamorig:"+name]

def rest(name):
    return C @ bone(name).bone.head_local

def pack(q):
    return [round(v,6) for v in (q.x,q.y,q.z,q.w)]

def ease(t):
    t = max(0,min(1,t))
    return t*t*(3-2*t)

def attitude(roll, pitch, yaw):
    return (Quaternion((0,1,0),radians(yaw)) @ Quaternion((1,0,0),radians(pitch))
            @ Quaternion((0,0,1),radians(roll)))

# Weapon frame, +Z down barrel. Positions relative to upper chest.
# Turn the barrel away from the torso before bringing the stock forward.
draw = [
    (0, (-.035,-.015,-.266), (90,52,90)),
    (.25, (-.035,-.015,-.266), (90,52,90)),
    (.45, (-.345,.12,-.215), (70,72,68)),
    (.64, (-.442,.14,.055), (32,58,14)),
    (.84, (-.232,.075,.303), (12,24,3)),
    (1, (-.065,-.018,.324), (6,12,0))]
def pose(clip,t):
    if clip in ('draw','store'):
        u = t if clip=='draw' else 1-t
        for (a,p,r),(b,q,s) in zip(draw,draw[1:]):
            if u <= b:
                f = ease((u-a)/(b-a))
                return Vector(p).lerp(Vector(q),f),attitude(*r).slerp(attitude(*s),f),ease(u/.30),ease((u-.57)/.4)
    wave = sin(t*tau)
    pos = Vector(draw[-1][1])
    rot = attitude(*draw[-1][2])
    if clip=='combat':
        pos.y += .009*wave
        rot = attitude(6+wave,12+1.2*wave,0)
    if clip in ('walk','run'):
        run = clip=='run'
        pos += Vector((.022*wave,-(.042 if run else .01)+.014*cos(t*tau*2),-.023 if run else 0))
        rot = attitude(7+4*wave,(21 if run else 14)+2*cos(2*t*tau),-3*wave)
    if clip in ('aim','fire'):
        recoil = 0 if clip=='aim' else ease(t/.16)*(1-ease((t-.16)/.84))
        pos = Vector((-.054,.067+.005*wave+.019*recoil,.327-.062*recoil))
        rot = attitude(0,-6*recoil,0)
    return pos,rot,1,1

def arm(side, pos, rot):
    sign = 1 if side=='Left' else -1
    arm, fore, hand, tip = [side+s for s in ('Arm','ForeArm','Hand','HandMiddle4')]
    a,b,c,d = map(rest,[arm,fore,hand,tip])
    # Wrist sits below the handguard or behind the trigger.
    local = Vector((.059,-.077,.121) if sign==1 else (-.037,-.112,-.15))
    wrist = rest('Spine2')+pos+rot@local
    axis = (wrist-a).normalized()
    l1,l2 = (b-a).length,(c-b).length
    distance = min((wrist-a).length,l1+l2-.002)
    pole = Vector((sign*.64,-1,-.28))
    x = (l1*l1-l2*l2+distance*distance)/(2*distance)
    elbow = a+axis*x+(pole-axis*axis.dot(pole)).normalized()*sqrt(max(0,l1*l1-x*x))
    palm = rot @ Vector((-.48,.24,.75) if sign==1 else (.27,-.55,1))
    result = []
    for name,src,dst in [(arm,b-a,elbow-a),(fore,c-b,wrist-elbow),(hand,d-c,palm)]:
        delta = src.rotation_difference(dst)
        pb = bone(name)
        m = pb.bone.matrix_local.copy()
        m.translation = Vector()
        world = (C.transposed() @ delta.to_matrix() @ C).to_4x4() @ m
        world.translation = pb.head
        pb.matrix = world
        bpy.context.view_layer.update()
        baked = C @ (pb.matrix.to_3x3() @ m.to_3x3().inverted()) @ C.transposed()
        result.append(pack(baked.to_quaternion()))
    return result

output = {}
for clip,frames in dict(draw=21,store=19,combat=60,walk=28,run=15,aim=40,fire=7).items():
    samples = []
    for i in range(frames+1):
        pos,rot,right,left = pose(clip,i/frames)
        samples.append([list(pos),pack(rot),right,left]+arm('Right',pos,rot)+arm('Left',pos,rot))
    output[clip] = samples
Path('.godot/ash_armed.json').write_text(json.dumps(output))
print("ARMED BAKE",list(output),len(bones))
