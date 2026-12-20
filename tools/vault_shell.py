"""Blender 5.3. Generate static architectural batches in Godot world units."""
import bpy,bmesh,math
from pathlib import Path
from mathutils import Matrix,Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
S=1.55
H=1.65
B=5.5*S
W=9.5*S
batches={}
colors={'alloy':(.16,.205,.235),'graphite':(.047,.066,.082),'rim':(.34,.38,.39),'ochre':(.77,.39,.053),'strip':(.75,.88,.94),'black':(.012,.021,.032)}
def box(c,d,mat='alloy',rot=0,axis='Z'):
    bm=batches.setdefault(mat,bmesh.new())
    transform=Matrix.Translation((c[0],-c[2],c[1]))@Matrix.Rotation(rot,4,axis)@Matrix.Diagonal((d[0],d[2],d[1],1))
    bmesh.ops.create_cube(bm,size=1,matrix=transform)

# Each side uses local coordinates along its edge and outwards.
for side,mid in [('N',-3),('S',2),('E',-2),('W',2)]:
    sign=1 if side in ('S','E') else -1
    swap=side in ('E','W')
    def line(u,y,v,a,h,b,m='alloy',slope=0):
        c=(sign*v,y,u) if swap else (u,y,sign*v)
        d=(b,h,a) if swap else (a,h,b)
        box(c,d,m,slope*sign* (-1 if swap else -1),'Y' if swap else 'X')
    def rail(start,end,v):
        length=end-start
        n=math.ceil(length/1.33)
        for i in range(n+1):
            u=start+length*i/n
            line(u,H+.435,v,.067,.87,.067,'graphite')
            line(u,H+.09,v,.125,.18,.12,'rim')
        for y in (.41,.84):
            line((start+end)/2,H+y,v,length+.04,.062,.065,'rim' if y>.5 else 'graphite')
    m=mid*S
    for l,r in [(-B,m-1.5*S),(m+1.5*S,B)]:
        rail(l,r,B)
        width=r-l
        line((l+r)/2,H*.5,B+.035,width,H,.09,'graphite')
        line((l+r)/2,H-.075,B-.03,width,.15,.18,'rim')
        n=round(width/S)
        for i in range(n):
            u=l+(i+.5)*S
            line(u,.79,B-.024,S-.11,1.21,.088)
            line(u,1.28,B-.079,S-.32,.09,.046,'black')
            for j in range(4):
                line(u+(j-1.5)*.32,H+.015,B+.15,.19,.023,.11,'ochre')
    # Ten treads with machined nosings and dark anti-slip inserts.
    for i in range(10):
        h=H*(i+1)/10
        v=B-2*S+(i+.5)*S/5
        line(m,h/2,v,3*S,h,S/5,'alloy')
        line(m,h-.016,v-.13,3*S,.045,.059,'rim')
        for k in (-1,0,1):
            line(m+k*S,h+.006,v+.025,S-.06,.012,.157,'graphite')
        for k in (-1,1):
            line(m+k*2.06,h+.017,v-.125,.31,.018,.058,'ochre')
    for s in (-1,1):
        u=m+s*1.5*S
        for i in range(5):
            line(u,H*i/4+.44,B-2*S+2*S*i/4,.072,.89,.072,'graphite')
        for y in (.42,.86):
            line(u,H/2+y,B-S,.07,.062,math.hypot(H,2*S),'graphite',math.atan2(H,2*S))
        for k in range(10):
            line(m+s*2.18,H*(k+1)/10+.01,B-2*S+(k+.5)*S/5,.12,.022,.19,"black")
    for i in range(10):
        for k in (-1,1):
            line(m,H*(i+1)/10+.015,B-2*S+(i+.5)*S/5+.025+k*.044,4.14,.013,.012,"rim")
    # Segmented wall panels, buttresses, cable channels and recessed fixtures.
    height=4.5 if side=='N' else (1.65 if side!='S' else .46)
    line(0,H+height/2,W+.34,W*2+.7,height,.64,'graphite')
    for j in range(-9,10):
        u=j*S
        line(u,H+height*.5,W+.016,S-.07,height-.12,.15)
        line(u-.74,H+height*.5,W-.085,.105,height,.20,'graphite')
        if height>1:
            line(u,H+.82,W-.081,1.17,.69,.105,'graphite')
            for k in range(5):
                line(u,H+.60+k*.106,W-.15,.97,.041,.075,'alloy')
        if side=='N':
            for k in range(3):
                line(u,H+2.5+k*.48,W-.082,1.48,.24,.18,'graphite')
            if j%3==0:
                line(u,H+2.04,W-.23,1.22,.21,.25,'black')
                line(u,H+2.03,W-.37,.98,.09,.04,'strip')
                line(u-.74,H+2.22,W-.23,.24,4.5,.48,'graphite')
    line(0,H+height,W+.23,2*W,.12,.87,'rim')
    if height>1:
        for j in range(-9,10,3):
            line(j*S,H+height-.28,W-.19,2.8,.17,.22,"black")
            line(j*S,H+height-.29,W-.32,2.42,.064,.06,"strip")
            for k in (-1,1):
                line(j*S+k*1.33,H+height-.28,W-.315,.12,.17,.06,"ochre")
    # Airlock door panels.
    if side=='N':
        for x in (-7,6,9):
            for k in (-1,1):
                line(x*S+.49*k,H+1.32,W-.27,.95,2.64,.19,'alloy')
                line(x*S+.55*k,H+1.22,W-.38,.62,1.71,.06,'graphite')
                line(x*S+k*1.1,H+1.45,W-.28,.19,2.9,.42,'rim')
            line(x*S,H+2.85,W-.28,2.4,.2,.44)
            line(x*S,H+2.74,W-.49,.91,.07,.045,'strip')
# Recessed service grilles and lane stripes on the walkways
for x,z in [(-7,-5),(-7,6),(7,5),(6,-7),(-3,7),(3,8),(-2,-2),(2,1),(-3,3)]:
    box((x*S,.012+(H if max(abs(x),abs(z))>5 else 0),z*S),(2.82,.026,1.28),'black')
    for i in range(28):
        box((x*S+(i-13.5)*.10,.03+(H if max(abs(x),abs(z))>5 else 0),z*S),(.042,.025,1.28),'alloy')
for m,bm in batches.items():
    mesh=bpy.data.meshes.new(m)
    if m not in ('strip','ochre'):
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=.009,segments=1,affect='EDGES')
    bm.to_mesh(mesh)
    bm.free()
    mat=bpy.data.materials.new(m)
    mat.use_nodes=True
    shader=mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=(*colors[m],1)
    shader.inputs["Metallic"].default_value=.52
    shader.inputs["Roughness"].default_value=.58
    mat.diffuse_color=(*colors[m],1)
    mat.metallic=.52
    mat.roughness=.58
    mesh.materials.append(mat)
    o=bpy.data.objects.new(m,mesh)
    bpy.context.collection.objects.link(o)
    print(m,len(mesh.polygons))
bpy.ops.export_scene.gltf(filepath=str(Path('.godot/vault_shell.glb').resolve()),export_format='GLB',export_yup=True)
