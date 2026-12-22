extends RefCounted

# Axle centres measured in the source meshes, before the A321 station shift.
const FRONT=[4.63,5.89,6.67,5.41,5.07,5.07,7.75,6.67,4.97]
const FRONT_H=[2.99,2.78,2.43,2.29,2.04,2.04,3.05,2.89,3.21]
const TRACK=[5.30,5.485,5.34,4.90,3.795,3.795,5.50,5.34,6.23]
const STATION=[33.29,37.11,31.55,31.24,17.71,17.71,32.,32.05,33.58]
const TOP=[4.54,4.38,3.75,3.75,2.78,2.78,4.58,4.08,5.52]
const TIRE=[.671,.671,.671,.671,.56,.56,.657,.637,.657]
const PAINT=Color(.54,.575,.579,.0)
const POLISHED=Color(.75,.8,.84,1.)
const RUBBER=Color(.031,.038,.04,.0)
const HINGE=Color(.23,.26,.27,.56)
var batch=SurfaceTool.new()
var unit
var model=0

# A dished end cap over each exposed hub. Positions come from the rim
# extents in the source mesh. UV is the local rotating brake-face plane.
func hub_face(p,s,r,front):
 # Section coordinates are radius and axial relief as fractions of
 # rim radius. Build a dished web, bearing boss and returned rim lip.
 var section=[Vector2(.0,.182),Vector2(.214,.182),Vector2(.293,.048),Vector2(.78,.014),Vector2(.91,.086),Vector2(1.,.0)]
 batch.set_uv2(Vector2(.0,1. if front else 2.))
 batch.set_color(POLISHED)
 var spoke=PackedVector2Array()
 for i in 25:spoke.append(Vector2.from_angle(i*TAU/24.))
 for j in range(1,section.size()):
  var inner=section[j-1]
  var outer=section[j]
  var slope=(outer.y-inner.y)/(outer.x-inner.x)
  var order=[0,1,3,0,3,2] if s<0. else [0,3,1,0,2,3]
  for i in 24:
   for v in (3 if j==1 else 6):
    var k=order[v]
    var q=inner if k%2==0 else outer
    var dir=spoke[i+(k>>1)]
    var uv=dir*q.x
    batch.set_uv(uv)
    batch.set_normal(Vector3(s,-dir.x*slope,-dir.y*slope).normalized())
    batch.add_vertex(p+Vector3(s*q.y,uv.x,uv.y)*r)
 batch.set_uv(Vector2.ZERO)
 batch.set_uv2(Vector2.ZERO)


func rod(a,b,r,c):
 var vec=b-a
 var axis=vec.normalized()
 var right=axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.UP).normalized()
 var basis=Basis(right,axis,right.cross(axis))
 var scale0=Vector3(r,vec.length(),r)
 batch.set_color(c)
 for i in unit[Mesh.ARRAY_INDEX]:
  batch.set_normal(basis*unit[Mesh.ARRAY_NORMAL][i])
  batch.add_vertex((a+b)*.5+basis*(unit[Mesh.ARRAY_VERTEX][i]*scale0))

func leg(x,y,z,top,size0,rows):
 var hub=Vector3(x,y,z)
 var up=Vector3.UP*size0
 var aft=Vector3.BACK*size0
 var span=Vector3.RIGHT*size0
 var high=Vector3(x,top,z)
 var front=z<14.
 var half=[.516,.516,.516,.516,.403,.403,.502,.502,.502][model] if front else [.737,.737,.737,.737,.57,.57,.723,.702,.723][model]
 if not front and absf(x)<3.1:
  half=.768 if model==8 else .691 if model==7 else .723
 var offset=.784
 for i in rows:
  var axis=hub+Vector3.BACK*(2*i-rows+1)*offset
  for side in [-1.,1.]:
   var flange=axis+Vector3.RIGHT*side*(half+.003)
   var radius=y*.419
   rod(flange-Vector3.RIGHT*side*.036,flange,radius,HINGE)
   hub_face(flange+Vector3.RIGHT*side*.003,side,radius*.961,front)
 # Split drag stay with an over-centre lock and actuator. Stay in the
 # original leg's fold group, including the A380 body/wing boundary.
 var bend0=hub.lerp(high,.57)-aft*.36
 var pin=high-aft*.68
 rod(hub+up*.88,bend0,.078*size0,PAINT)
 rod(bend0,pin,.088*size0,PAINT)
 rod(bend0-span*.13,bend0+span*.13,.098*size0,HINGE)
 rod(pin,high,.092*size0,PAINT)
 rod(bend0,high.lerp(bend0,.51),.05*size0,POLISHED)
 rod(high.lerp(bend0,.51),high,.069*size0,HINGE)
 rod(hub,hub+up*.86,.139*size0,POLISHED)
 rod(hub+up*.82,high,.181*size0,PAINT)
 for t in [.22,.82,.95,1.31]:rod(hub+up*t,hub+up*(t+.074),(.254 if t>.9 else .224)*size0,HINGE)
 # Torque links, pins and twin flexible brake lines.
 var knee=hub+up*.605+aft*.514
 for s in [-1.,1.]:
  var off=span*.096*s
  rod(hub+up*.21+off,knee+off,.048*size0,PAINT)
  rod(knee+off,hub+up*1.12+off,.051*size0,PAINT)
  var anchor=high+span*.129*s-aft*.102
  var bend=hub+up*.48-aft*.312+span*.14*s
  rod(anchor,bend,.023*size0,RUBBER)
  rod(bend,hub+span*.32*s,.025*size0,RUBBER)
 rod(knee-span*.168,knee+span*.168,.077*size0,HINGE)
 # Fork bosses, exposed stub axles and line clamps stay inside each
 # truck's own hinge group and share the leg's compression transform.
 for s in [-1.,1.]:
  rod(knee+span*.143*s,knee+span*.187*s,.091*size0,POLISHED)
  var union=hub+up*.48-aft*.312+span*.14*s
  rod(union-up*.034,union+up*.034,.048*size0,HINGE)
  rod(hub+span*.075*s,hub+span*.276*s,.097*size0,POLISHED)
  if front:
   var socket=hub+span*.167*s
   rod(socket,hub+up*.716+span*.114*s,.075*size0,PAINT)
   rod(socket,hub+span*.249*s,.125*size0,HINGE)
 if rows>1:
  var reach=.785*(rows-1)
  rod(hub-Vector3.BACK*reach,hub+Vector3.BACK*reach,.174,HINGE)
  for s in [-1.,1.]:
   var toe=hub+Vector3.BACK*reach*s
   rod(toe-span*.474,toe+span*.474,.118,PAINT)
   rod(toe,hub.lerp(toe,.45)+up*.458,.061,POLISHED)
   rod(hub.lerp(toe,.45)+up*.458,hub+up*.71,.084,PAINT)

func make(jet,m):
 model=m
 var cylinder=CylinderMesh.new()
 cylinder.radial_segments=10
 cylinder.rings=0
 cylinder.height=1.
 cylinder.top_radius=1.
 cylinder.bottom_radius=1.
 unit=cylinder.get_mesh_arrays()
 batch.begin(Mesh.PRIMITIVE_TRIANGLES)
 batch.set_uv(Vector2.ZERO)
 batch.set_uv2(Vector2.ZERO)
 leg(.0,.38 if m in [4,5] else .536 if m<4 else .52,FRONT[m],FRONT_H[m],.63,1)
 for s in [-1.,1.]:
  leg(s*TRACK[m],TIRE[m],STATION[m],TOP[m],.82 if m in [4,5] else 1.,1 if m in [4,5] else 3 if m==1 else 2)
  if m==6:leg(s*1.92,.657,33.35,TOP[m],1.,2)
  if m==8:leg(s*2.63,.7,36.85,TOP[m],1.,3)
 if m==7:leg(.0,.627,33.04,TOP[m],.95,1)
 var detail=MeshInstance3D.new()
 detail.name="OleoLinks"
 detail.layers=2
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/oleo.gdshader")
 mat.set_shader_parameter("family",m)
 batch.set_material(mat)
 batch.index()
 detail.mesh=batch.commit()
 detail.extra_cull_margin=6.
 jet.add_child(detail)
 return detail
