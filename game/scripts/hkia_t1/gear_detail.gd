extends RefCounted

# Axle centres measured in the source meshes, before the A321 station shift.
const FRONT=[4.63,5.89,6.67,5.41,5.07,5.07,7.75,6.67,4.97]
const FRONT_H=[2.99,2.78,2.43,2.29,2.04,2.04,3.05,2.89,3.21]
const TRACK=[5.30,5.49,5.34,4.90,3.795,3.795,5.50,5.34,6.23]
const STATION=[33.29,37.11,31.55,31.24,17.71,17.71,32.,32.05,33.58]
const TOP=[4.54,4.38,3.75,3.75,2.78,2.78,4.58,4.08,5.52]
const TIRE=[.67,.67,.67,.67,.56,.56,.66,.64,.66]
const PAINT=Color(.54,.575,.579,.0)
const POLISHED=Color(.75,.8,.84,1.)
const RUBBER=Color(.031,.038,.04,.0)
const HINGE=Color(.23,.26,.27,.56)
var batch=SurfaceTool.new()
var unit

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
 rod(hub,hub+up*.86,.139*size0,POLISHED)
 rod(hub+up*.82,high,.181*size0,PAINT)
 for t in [.22,.82,.95,1.31]:rod(hub+up*t,hub+up*(t+.074),.207*size0,HINGE)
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
 if rows>1:
  var reach=.785*(rows-1)
  rod(hub-Vector3.BACK*reach,hub+Vector3.BACK*reach,.174,HINGE)
  for s in [-1.,1.]:
   var toe=hub+Vector3.BACK*reach*s
   rod(toe-span*.474,toe+span*.474,.118,PAINT)
   rod(toe,hub.lerp(toe,.45)+up*.458,.061,POLISHED)
   rod(hub.lerp(toe,.45)+up*.458,hub+up*.71,.084,PAINT)

func make(jet,m):
 var cylinder=CylinderMesh.new()
 cylinder.radial_segments=10
 cylinder.rings=0
 cylinder.height=1.
 cylinder.top_radius=1.
 cylinder.bottom_radius=1.
 unit=cylinder.get_mesh_arrays()
 batch.begin(Mesh.PRIMITIVE_TRIANGLES)
 leg(.0,.38 if m in [4,5] else .54 if m<4 else .52,FRONT[m],FRONT_H[m],.63,1)
 for s in [-1.,1.]:
  leg(s*TRACK[m],TIRE[m],STATION[m],TOP[m],.82 if m in [4,5] else 1.,1 if m in [4,5] else 3 if m==1 else 2)
  if m==6:leg(s*1.92,.66,33.35,TOP[m],1.,2)
  if m==8:leg(s*2.63,.7,36.85,TOP[m],1.,3)
 if m==7:leg(.0,.63,33.04,TOP[m],.95,1)
 var detail=MeshInstance3D.new()
 detail.name="OleoLinks"
 detail.layers=2
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/oleo.gdshader")
 mat.set_shader_parameter("family",m)
 batch.set_material(mat)
 detail.mesh=batch.commit()
 detail.extra_cull_margin=6.
 jet.add_child(detail)
 return detail
