extends RefCounted
# The webbing and jacket have the same bone palette and bind transform.
# The case has finite weight and a separate, stiffer attachment.
const LABELS=["root","Spine","Chest","Head","ThighL","ShinL","FootL","ArmL","ElbowL","HandL","ThighR","ShinR","FootR","ArmR","ElbowR","HandR"]
var ribbon:MeshInstance3D
var pack:MeshInstance3D
var shoulder:Vector3
var lower:Vector3
var offset=Vector3.ZERO
var velocity=Vector3.ZERO
var acceleration=.0
var sway=.0
func fit(h,lib):
 var plain:ArrayMesh=lib.model("sling")
 var raw=FileAccess.get_file_as_bytes("res://world/sling.hkd")
 var buf=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var p=0
 var belt=ArrayMesh.new()
 var palette=PackedInt32Array()
 for name_id in LABELS:palette.append(h.bones[name_id])
 for s in plain.get_surface_count():
  var a=plain.surface_get_arrays(s)
  var count=buf.decode_u32(p)
  p+=4
  assert(count==a[Mesh.ARRAY_VERTEX].size())
  var bones=PackedInt32Array()
  var weights=PackedFloat32Array()
  bones.resize(count*4)
  weights.resize(count*4)
  for i in count*4:
   bones[i]=palette[buf[p+i]]
   weights[i]=float(buf.decode_u16(p+count*4+i*2))*(1./65535.)
  p+=count*12
  a[Mesh.ARRAY_BONES]=bones
  a[Mesh.ARRAY_WEIGHTS]=weights
  belt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  belt.surface_set_material(s,plain.surface_get_material(s))
 assert(p==buf.size())
 ribbon=MeshInstance3D.new()
 ribbon.mesh=belt
 ribbon.name="Sling"
 ribbon.layers=17
 ribbon.skin=h.rig.create_skin_from_rest_transforms()
 ribbon.skeleton=NodePath("..")
 h.rig.add_child(ribbon)
 var anchor=Vector3(-.0337,1.181,-.153)
 shoulder=anchor-h.rig.get_bone_global_rest(h.bones.Chest).origin
 lower=anchor-h.rig.get_bone_global_rest(h.bones.Spine).origin
 pack=lib.instance("satchel",h.rig,anchor,.0,Vector3.ONE,17)
 pack.name="WaxedCanvas"
 update(h,.0)
func update(h,dt:float):
 if not is_instance_valid(pack):return
 var step=h.phase*2.
 var energy=h.cycle*(.188+h.quick*.812)
 var lag=h.phase-.226
 var target=Vector3(.0087*sin(lag),.0091*cos(step-.849),-.0043+.0037*sin(step-.31))*energy
 target+=Vector3(.043*h.lean,.006*h.airtime,-.037*maxf(h.steps.drive,.0))
 # The exact damped spring solution is stable for long or paused frames.
 var w=23.4
 var p=offset-target
 var c=(velocity+p*w)*dt
 var g=exp(-w*dt)
 offset=target+(p+c)*g
 velocity=(velocity-c*w)*g
 var c0:Transform3D=h.rig.get_bone_global_pose(h.bones.Chest)
 var s0:Transform3D=h.rig.get_bone_global_pose(h.bones.Spine)
 var aim=c0.basis.slerp(s0.basis,.429)
 var pivot=(c0*shoulder).lerp(s0*lower,.419)
 var wiggle=Vector3(.064-.019*energy+.022*velocity.y,.008-.134*velocity.x,.017*energy*sin(lag-.881)-.116*velocity.x)
 pack.transform=Transform3D(aim*Basis.from_euler(wiggle),pivot+aim*offset)
func show(value:bool):
 if pack:pack.visible=value
 if ribbon:ribbon.visible=value
