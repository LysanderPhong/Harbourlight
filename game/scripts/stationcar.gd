extends RefCounted
# The full central car appears from both sides of the doors. Its lower-cost
# neighbours share the door centre line and the same platform-side strip.
var slides=[]
var outline=[]
var cast=[]
var controls=[]
var body
var b
var last_phase=-1
var time=.0

func travelled(mesh:MultiMeshInstance3D):
 var source=mesh.multimesh.mesh
 var exterior=source.duplicate()
 for j in source.get_surface_count():
  var channel=source.surface_get_name(j)
  if channel=="glide":exterior.surface_set_material(j,b.mats.through)
  if channel=="railfinish":exterior.surface_set_material(j,b.mats.stockmetal)
 mesh.multimesh.mesh=exterior

func start(rail,e,cab,id):
 b=e.b
 var host=Node3D.new()
 host.rotation.y=-PI*.5
 cab.add_child(host)
 body=b.instance("railcar",host)
 body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var key=body.mesh.surface_find_by_name("carriage")
 if key>=0:
  var fit=b.mats.carriage.duplicate()
  fit.set_shader_parameter("local_room",true)
  fit.set_shader_parameter("lamp_gain",.682)
  fit.set_shader_parameter("key_gain",.936)
  body.set_surface_override_material(key,fit)
 key=body.mesh.surface_find_by_name("glide")
 if key>=0:body.set_surface_override_material(key,b.mats.through)
 b.instance("transport",host)
 var placements=[]
 for k in range(-2,3):
  placements.append(Transform3D(Basis.IDENTITY,Vector3(.0,.0,float(k)*4.8)))
 for side in 2:
  var reverse=rail.repeat_item("slide0"+str(side),host,placements)
  travelled(reverse)
  var moving=rail.repeat_item("slide1"+str(side),host,placements)
  travelled(moving)
  slides.append(moving)
  outline.append(rail.repeat_item("outside"+str(side),host,placements))
 var straps=[]
 for s in [-1.,1.]:
  for j in range(-17,18):
   var pos=Vector3(s*.858,2.106,.591*j)
   straps.append(Transform3D(Basis(Vector3.UP,.19*sin(float(j)*11.+s*1.89)),pos))
 rail.repeat_item("shuttlegrip0",host,straps)
 # The display is local to this train. Both platform approaches and
 # alighting trains show the name of the station at the player's feet.
 var mapview=preload("res://scripts/transit.gd").new()
 var coords=mapview.map_at(id)
 for name in ["railpulse","diagramlive","trainflash"]:
  var m=b.mats[name]
  m.set_shader_parameter("page",id)
  m.set_shader_parameter("here",coords)
  m.set_shader_parameter("there",coords)
  controls.append(m)
 mapview.free()
 change(2)
func change(value:int):
 if last_phase==value:return
 last_phase=value
 for m in controls:m.set_shader_parameter("phase",value)
func tick(t:float,open:float):
 time=t
 change(2 if t<4.783 or t>26.32 else 3 if t<16.92 else 0)
 for m in controls:m.set_shader_parameter("seconds",t)
 for i in 2:
  var travel=.789*open*(1. if i>0 else -1.)
  slides[i].position=Vector3(.047*smoothstep(.0,.28,open),.0,travel)
  outline[i].position=slides[i].position

