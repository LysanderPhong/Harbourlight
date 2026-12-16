extends RefCounted
# Soft contact darkening at the foot of fixtures. Widths in metres, followed
# by darkness, roundness and the size of the darkest central region.
const WEIGHTS={
 "gardenHK":[3.14,1.69,.848,.9,.467],"pottedHK":[1.24,1.24,.773,.0,.179],
 "meterHK":[1.924,1.002,.558,.6,.337],"hydrant":[.925,.896,.796,.0,.179],
 "litter":[1.22,1.25,.759,.0,.162],"bollard":[.922,.937,.691,.0,.144],
 "granitepost":[1.04,1.04,.735,.8,.23],"shrub":[1.779,1.653,.596,.0,.37],
 "bench":[2.91,1.52,.633,.946,.281],"cratesHK":[1.29,1.081,.801,.883,.303],
 "fruitHK":[2.17,1.47,.87,.916,.388],"menuHK0":[1.382,1.324,.573,.784,.181],
 "menuHK1":[1.382,1.324,.573,.784,.181],"menuHK2":[1.382,1.324,.573,.784,.181],
 "lamp":[1.28,1.29,.615,.0,.106],"lantern":[1.143,1.183,.679,.0,.104],
 "pole":[.801,.878,.659,.0,.081],"treewell":[2.915,2.853,.694,.0,.328],
 "hkshelter":[5.547,2.506,.491,.837,.283],"railing":[2.837,.442,.371,.6,.116]
}
var mesh:PlaneMesh
func _init():
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/grounding.gdshader")
 mesh=PlaneMesh.new()
 mesh.size=Vector2.ONE
 mesh.material=mat

func create(holder:Node3D,city,batches:Dictionary,entrances:Array,q:int):
 if q==0:return
 var data=[]
 for name in batches:
  var model=name.get_slice("#",0)
  if model.begins_with("blade") or model.begins_with("signal") or model=="hkhead":model="pole"
  if not WEIGHTS.has(model):continue
  var spec=WEIGHTS[model]
  var shape=Color(spec[2],spec[3],spec[4],1.)
  var rf=Vector3(spec[0],1.,spec[1])
  for t in batches[name]:
   var origin=t.origin
   var visible_pos=origin+Vector3.UP*.008
   var transform=Transform3D(t.basis.scaled_local(rf),visible_pos)
   data.append([transform,shape])
 # A separate thin strip beneath the masonry prevents the canopy from appearing
 # to rest on top of a glowing piece of ground.
 for r in entrances:
  if r.size()<11 or int(r[7])<=0:continue
  var basis=Basis(Vector3.UP,r[2])
  var p=Vector3(r[0],0.,r[1])+basis.z*.13
  var position=city.grounded(p.x,p.z)+Vector3.UP*.009
  var wide=r[8]*.72
  for s in [-1.,1.]:
   var tf=Transform3D(basis.scaled_local(Vector3(wide,1.,1.725)),position+basis.x*wide*s*.355)
   data.append([tf,Color(.593,.92,.249,1.)])
 if data.is_empty():return
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true
 mm.mesh=mesh
 mm.instance_count=data.size()
 for i in data.size():
  mm.set_instance_transform(i,data[i][0])
  mm.set_instance_custom_data(i,data[i][1])
 var node=MultiMeshInstance3D.new()
 node.multimesh=mm
 node.name="Contact"
 node.layers=2
 node.visibility_range_end=177.
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 holder.add_child(node)
