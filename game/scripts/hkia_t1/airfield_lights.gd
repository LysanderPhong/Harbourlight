extends RefCounted

# The three pairs of threshold stations are measured in the airside mesh.
# Each row starts at the approach end used by the simulation.
const STRIPS=[[4045.,-144.,806.31],[324.,4100.,-729.69],[4882.,988.,2451.31]]
const WHITE=Color(1.,.912,.754)
const RED=Color(1.,.014,.006)
const GREEN=Color(.015,1.,.245)
const BLUE=Color(.034,.21,1.)
const AMBER=Color(1.,.43,.023)
const TOWERS=[Vector3(1320,0,-10),Vector3(1460,0,1539)]
var st=SurfaceTool.new()

func lens(p,c,beacon=.0):
 st.set_color(c)
 st.set_uv2(Vector2(beacon,0))
 for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
  st.set_uv(corner)
  st.add_vertex(p)

func batch(parent,lib):
 if not lib.mats.has("field_lenses"):
  lib.create("field_lenses",preload("res://shaders/airfield_lights.gdshader"),{"night":lib.day_mix})
 st.set_material(lib.mats.field_lenses)
 var m=MeshInstance3D.new()
 m.mesh=st.commit()
 m.layers=2
 m.extra_cull_margin=12.
 m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(m)

func guidance(parent,lib,taxi,inv):
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for d in range(6,int(taxi.get_baked_length())-4,15):
  var p=inv*taxi.sample_baked(d,true)
  if p.z>767.:break
  lens(p+Vector3.UP*.083,GREEN)
 batch(parent,lib)

func build(parent,lib,indoor):
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row in STRIPS:
  var length0=absf(row[0]-row[1])
  var direction=signf(row[1]-row[0])
  for d in range(0,int(length0),15):
   var remain=length0-d
   var color=RED if remain<300. or (remain<900. and d%30==0) else WHITE
   lens(Vector3(row[0]+direction*d,.071,row[2]),color)
  for side in [-1,1]:
   for d in range(0,int(length0)+1,59):
    lens(Vector3(row[0]+direction*d,.443,row[2]+side*31.36),AMBER if length0-d<600. else WHITE)
   for d in range(150,901,30):
    for j in 3:lens(Vector3(row[0]+direction*d,.07,row[2]+side*(9.+j*1.6)),WHITE)
  for j in range(-4,5):
   lens(Vector3(row[0],.23,row[2]+j*7.),GREEN)
   lens(Vector3(row[1],.23,row[2]+j*7.),RED)
  for i in range(1,10):
   for j in range(-3 if i==5 else -1,4 if i==5 else 2):
    lens(Vector3(row[0]-direction*i*30.,.38,row[2]+j*3.),WHITE)
 if not indoor:
  for centre in TOWERS:
   for x in [-3.,3.]:lens(centre+Vector3(x,83.4,0),RED,1.)
 batch(parent,lib)
 if not indoor:deck(parent)

# One opaque batch behind the existing slanted transparent glazing.
func deck(parent,centres=TOWERS):
 var box=BoxMesh.new().get_mesh_arrays()
 st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for centre in centres:
  for i in 24:
   var basis=Basis(Vector3.UP,TAU*(i+.5)/24.)
   for piece in [
    [Vector3(0,67.67,9.24),Vector3(2.39,1.32,1.38),Color(.055,.076,.09)],
    [Vector3(0,68.67,9.71),Vector3(1.54,.73,.104),Color(.019,.034,.05)],
    [Vector3(0,68.67,9.77),Vector3(1.39,.61,.02),Color(.11,.53,.67) if i%3 else Color(.39,.67,.47)],
    [Vector3(0,71.85,9.4),Vector3(2.36,.092,.31),Color(1.,.78,.49)],
    [Vector3(0,69.38,6.12),Vector3(1.63,4.82,.18),Color(.115,.138,.154)],
    [Vector3(0,71.19,6.24),Vector3(1.56,.19,.12),Color(.83,.61,.39)]]:
    st.set_color(piece[2])
    for idx in box[Mesh.ARRAY_INDEX]:
     st.set_normal(basis*box[Mesh.ARRAY_NORMAL][idx])
     st.add_vertex(centre+basis*(piece[0]+piece[1]*box[Mesh.ARRAY_VERTEX][idx]))
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 st.set_material(mat)
 var deck_mesh=MeshInstance3D.new()
 deck_mesh.mesh=st.commit()
 deck_mesh.layers=2
 deck_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(deck_mesh)
