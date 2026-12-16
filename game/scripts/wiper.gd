extends RefCounted
# Use physical blade length and the windscreen's slant for the animation
# and the two wipe envelopes. Distances match the mesh in squeegee.py.
const CAR=[Vector4(.610,.029,.176,.777),Vector4(-.142,.019,.134,.659)]
const BUS=[Vector4(.902,.031,.204,.992),Vector4(-.146,.018,.199,.941)]
const SALOON=[Vector2(.056,1.704),Vector2(.054,1.416)]
const BLUELINE=[Vector2(.052,1.733),Vector2(.051,1.439)]
var glass:MeshInstance3D
var arms=[]
var points=[]
var angles=[]
var surface:ShaderMaterial
var plane=Basis.IDENTITY
var elapsed=.0
var interval=1.029
var period=1.112
var clock=.0
var slip=.0
var showers=-1.
var active=false
var strokes=0

func install(host,large:bool):
 var bank=host.b
 var origin=Vector3(-.471 if large else -.328,-.376,-1.133)
 var up=Vector3(.0,.775+.376 if large else .283+.376,1.133-.858 if large else 1.133-.442).normalized()
 plane=Basis(Vector3.RIGHT,up,Vector3.RIGHT.cross(up))
 points=BUS if large else CAR
 angles=BLUELINE if large else SALOON
 glass=bank.instance("rainvan" if large else "raincar",host.cab)
 glass.layers=4
 glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 surface=bank.mats.wetshield
 surface.set_shader_parameter("radial",PackedVector4Array(points))
 surface.set_shader_parameter("arc",PackedVector2Array(angles))
 for i in 2:
  var blade=bank.instance(("bladevan" if large else "bladecar")+str(i),host.cab)
  blade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  blade.layers=4
  blade.position=origin+Vector3.RIGHT*points[i].x+up*points[i].y
  arms.append(blade)
 reset(host.b.rainfall)
 return self

func reset(rain:float):
 var before=interval
 showers=rain
 glass.visible=rain>.001
 interval=1.042 if rain>.62 else 1.289
 period=interval+(.076 if rain>.62 else .903)
 elapsed=minf(interval,elapsed*interval/before) if active else .0
 active=glass.visible
 surface.set_shader_parameter("interval",interval)
 surface.set_shader_parameter("period",period)
 surface.set_shader_parameter("rain",rain)
 if not active:elapsed=.0
 pose()

func phase(t:float)->float:
 return .5-.5*cos(TAU*clampf(t/interval,.0,1.))

func pose():
 var f=phase(elapsed)
 for j in 2:
  var angle=lerpf(angles[j].x,angles[j].y,f)
  arms[j].basis=plane*Basis(Vector3.BACK,-angle)
 surface.set_shader_parameter("age",elapsed)
 surface.set_shader_parameter("clock",clock)
 surface.set_shader_parameter("slip",slip)

func tick(dt:float,rain:float,speed:float,sound):
 if showers!=rain:reset(rain)
 if not active:return
 var old=elapsed
 elapsed=fposmod(elapsed+dt,period)
 clock=fposmod(clock+dt,2000.)
 slip=fposmod(slip+maxf(speed,.0)*dt*.00189,220.)
 if elapsed<old or old==.0:
  strokes+=1
  if sound:sound.cue("sweep0",-8.3,1.064/interval)
 elif old<interval*.5 and elapsed>=interval*.5:
  strokes+=1
  if sound:sound.cue("sweep1",-9.1,1.08/interval)
 pose()
