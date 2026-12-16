extends Node3D
# Use the lighting preset for the canonical departure time. These three
# dials show the corresponding local times on a summer business day.
var hands=[]
var zone=0
var tick=.0
var last_hour=-1
var base_minute=0

func setup(p:Vector3,data:Dictionary):
 position=p
 rotation.y=float(data.angle)
 zone=int(data.zone)
 for j in 3:
  var pivot=Node3D.new()
  add_child(pivot)
  var length=[.137,.191,.217][j]
  var pointer=MeshInstance3D.new()
  pointer.layers=2
  var shape=BoxMesh.new()
  shape.size=Vector3([.017,.011,.004][j],length+.028,.004)
  pointer.mesh=shape
  var shade=StandardMaterial3D.new()
  shade.albedo_color=Color("db5034" if j==2 else "efe8d0")
  shade.roughness=.69
  shade.emission_enabled=true
  shade.emission=shade.albedo_color*.238
  pointer.material_override=shade
  pointer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  pivot.add_child(pointer)
  pointer.position=Vector3(.0,(length-.028)*.5,.009*j)
  hands.append(pivot)
func advance(period:int,elapsed:float):
 if last_hour!=period:
  last_hour=period
  base_minute=[870,1101,1134,1270][posmod(period,4)]+zone*60
 tick=elapsed
 var minutes=base_minute+floori(elapsed/60.)
 hands[0].rotation.z=-TAU*float(posmod(minutes,720))/720.
 hands[1].rotation.z=-TAU*float(posmod(minutes,60))/60.
 hands[2].rotation.z=-TAU*fmod(elapsed,60.)/60.
