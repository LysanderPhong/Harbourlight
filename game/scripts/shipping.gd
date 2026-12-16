extends RefCounted
# Local working vessels keep separate, closed courses. Pairs at either end
# are joined by a turning arc, so the bow never flips in a single frame.
const SERVICES=[
 ["dawn",2.13,1.,[Vector2(210.5,292.87),Vector2(44.,283.8),Vector2(-16.,325.),Vector2(57.,393.),Vector2(447.,380.),Vector2(610.,306.),Vector2(547.,251.),Vector2(363.,285.)]],
 ["sunset",4.12,1.172,[Vector2(-64.6,611.4),Vector2(87.,638.),Vector2(628.,474.),Vector2(734.,447.),Vector2(644.,538.),Vector2(144.,739.),Vector2(-253.,807.),Vector2(-564.,798.),Vector2(-612.,738.),Vector2(-414.,706.)]],
 ["egret",7.815,1.12,[Vector2(-168.4,532.7),Vector2(-337.,580.),Vector2(-531.,665.),Vector2(-590.,630.),Vector2(-425.,517.),Vector2(-11.,427.),Vector2(282.,463.),Vector2(409.,517.),Vector2(110.,506.)]]
]
var vessels=[]
var water:ShaderMaterial
var wakes=PackedVector4Array()
var rough=.0
var elapsed=.0
func setup(parent,bank):
 water=bank.mats.sea
 wakes.resize(SERVICES.size())
 for service in SERVICES:
  var lane:Curve3D=route(service[3])
  var length=lane.get_baked_length()
  var ship=bank.instance(service[0],parent,Vector3.ZERO,0.,Vector3.ONE*service[2],10)
  ship.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var v={"node":ship,"path":lane,"d":.0,"speed":service[1],"pace":service[1],"length":length}
  vessels.append(v)
 stage(0.)
static func route(steps):
 var lane=Curve3D.new()
 lane.bake_interval=1.47
 for i in (steps.size()+1):
  var here:Vector2=steps[i%steps.size()]
  var prev:Vector2=steps[posmod(i-1,steps.size())]
  var after:Vector2=steps[posmod(i+1,steps.size())]
  var tang=(after-prev).normalized()*.352*minf(after.distance_to(here),prev.distance_to(here))
  lane.add_point(Vector3(here.x,-1.91,here.y),Vector3(-tang.x,0.,-tang.y),Vector3(tang.x,0.,tang.y))
 return lane
func stage(t:float):
 elapsed=t
 for v in vessels:
  v.d=fposmod(t*v.speed,v.length)
  v.pace=v.speed
 tick(.0,[])
func tick(dt:float,ferries:Array):
 elapsed+=dt
 for j in vessels.size():
  var v=vessels[j]
  var path:Curve3D=v.path
  var node=v.node
  var future=path.sample_baked(fposmod(v.d+v.speed*4.,v.length))
  var clear=1.
  for obj in ferries:
   var gap:float=obj.node.position.distance_to(future)
   if gap<76.:
    var toward=path.sample_baked(fposmod(v.d+v.speed*5.4,v.length))
    if toward.distance_squared_to(obj.node.position)<gap*gap:
     clear=minf(clear,smoothstep(23.,67.,gap))
  v.pace=move_toward(v.pace,v.speed*clear,dt*1.93)
  v.d=fposmod(v.d+dt*v.pace,v.length)
  var p=path.sample_baked(v.d)
  var q=path.sample_baked(fposmod(v.d+7.,v.length))
  var yaw=atan2(p.x-q.x,p.z-q.z)
  var t=elapsed*.858+float(j)*3.669
  node.position=p+Vector3.UP*(.109*sin(t*.749)+.051*sin(t*.939+2.04))
  node.rotation=Vector3(.013*cos(t*.912),yaw,.021*sin(t*.744))
  wakes[j]=Vector4(p.x,p.z,sin(yaw),cos(yaw))
 water.set_shader_parameter("launches",wakes)

