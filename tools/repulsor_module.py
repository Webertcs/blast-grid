"""Blender 5.3 background, from project root. Follow with pack_repulsor.gd."""
import bpy, bmesh
from math import cos, sin, pi, tau
from pathlib import Path
import numpy as np

bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path.cwd()/'.godot'
# Millimetres. Build both faces on the same machined carrier.
groups = {}
def solid(mat, bevel, points, polygons):
    verts, faces = groups.setdefault((mat,bevel), ([],[]))
    base = len(verts)
    verts.extend(points)
    faces.extend(tuple(base+i for i in f) for f in polygons)

def prism(mat, bevel, x,y,z, outline, height):
    n = len(outline)
    solid(mat,bevel, [(u+x,v+y,z+h) for h in (-height/2,height/2) for u,v in outline],
          [tuple(reversed(range(n))),tuple(range(n,2*n))]+
          [(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)])

def block(mat,r,a,z,w,l,h,b=1,offset=0):
    c,s = cos(a),sin(a)
    prism(mat,b,r*c-offset*s,r*s+offset*c,z,
          [(u*c-v*s,u*s+v*c) for u,v in [(-w/2,-l/2),(w/2,-l/2),(w/2,l/2),(-w/2,l/2)]],h)

def disc(mat,r,a,z,size,h,b=1,n=48):
    prism(mat,b,r*cos(a),r*sin(a),z,[(size*cos(tau*i/n),size*sin(tau*i/n)) for i in range(n)],h)

def arc(mat,r,z,width,h,start=0,end=tau,b=0,n=48):
    full = end-start==tau
    m = n if full else n+1
    pts,faces = [],[]
    for i in range(m):
        a = start+(end-start)*i/n
        for u,v in [(-1,-1),(1,-1),(1,1),(-1,1)]:
            d = r+u*width/2
            pts.append((d*cos(a),d*sin(a),z+v*h/2))
        if i<n:
            j = (i+1)%m
            for k in range(4):
                q = (k+1)%4
                faces.append((4*i+k,4*j+k,4*j+q,4*i+q))
    if not full:
        faces.extend([(0,1,2,3),tuple(reversed(range(4*n,4*n+4)))])
    solid(mat,b,pts,faces)

disc('Carbon',0,0,0,162,44,3,16)
arc('Titanium',161,0,6,8,b=1)
for side in (-1,1):
    def face(mat,r,z,w,h,b=0):
        arc(mat,r,z*side,w,h,b=b)
    face('Graphite',91,27,127,12,2)
    face('Carbon',91,34,44,6,1)
    face('Titanium',66,39,9,15,2)
    face('Carbon',55,40,14,14,2)
    face('Azure',55,48,3,2)
    face('Titanium',43,44,6,9,1)
    disc('Azure',0,0,41*side,41,9)
    face('Ice',26,46,2,2)
    disc('Ice',0,0,46*side,16,3,1,12)
    for i in range(8):
        a = i*pi/4
        z = side
        # Exposed copper winding around a recessed curved magnetic rail.
        arc('Bronze',91,39*z,29,9,a-.34,a+.34,1,12)
        for j in range(12):
            block('Copper',91,a-.30+j*.055,43*z,28,3.5,8,.9)
        block('Titanium',91,a+pi/8,41*z,40,8,14,1.5)
        block('Carbon',54,a,49*z,12,8,4,.7)
        block('Graphite',144,a,36*z,65,91,33,6)
        block('Titanium',171,a,31*z,15,66,24,3)
        block('Carbon',141,a,52*z,42,56,4,1)
        block('Graphite',142,a,55*z,35,49,5,2)
        block('Carbon',140,a,58*z,14,41,3,1)
        block('Azure',140,a,60*z,6,34,2,.6)
        for k in (-1,1):
            t = a+k*.23
            disc('Carbon',148,t,53*z,8,3,.6,16)
            disc('Titanium',148,t,55*z,5.8,4,.7,12)
            disc('Carbon',148,t,57*z,3,1,0,6)
            block('Copper',126,a,53*z,21,1.8,2,.3,k*32)
            block('Copper',116,a,53*z,2,10,2,.3,k*28)
            block('Titanium',119,a,54*z,6,5,3,.5,k*21)
        for j in range(3):
            block('Carbon',170,a,44*z,7,3,2,.4,(j-1)*8)
        block('Amber',161,a,54*z,3,12,2,.3)

for (name,b), (verts,faces) in groups.items():
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    bm=bmesh.new()
    bm.from_mesh(mesh)
    if b>=.8:
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=b,segments=2 if b>=2 else 1,affect='EDGES',clamp_overlap=True)
    bm.to_mesh(mesh)
    bm.free()
    uv=mesh.uv_layers.new()
    for poly in mesh.polygons:
        axis=max(range(3),key=lambda i:abs(poly.normal[i]))
        for idx in poly.loop_indices:
            v=mesh.vertices[mesh.loops[idx].vertex_index].co
            uv.data[idx].uv=(.5+v[(axis+1)%3]/390,.5+v[(axis+2)%3]/390)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.scale=(.001,)*3
    obj.rotation_euler.x=pi/2
    mat=bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mesh.materials.append(mat)

# Brushed grain, scuffs and fine scratches for the roughness channel.
rng=np.random.default_rng(642)
grain=rng.normal(.39,.065,(512,512))+rng.normal(0,.045,(512,1))
for _ in range(540):
    x,y=rng.integers(0,512,2)
    t=np.arange(rng.integers(3,55))
    grain[(y+(t*rng.normal(0,.27)).astype(int))%512,(x+t)%512]=rng.uniform(.12,.76)
(root/'wear642.raw').write_bytes((grain.clip(.1,.85)*255).astype('uint8').tobytes())
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=bpy.context.scene.objects[0]
bpy.ops.object.join()
bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
bpy.context.object.name='Repulsor'
bpy.ops.wm.save_as_mainfile(filepath=str(root/'repulsor642.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'repulsor642.glb'),export_format='GLB')
