extends Node3D

# Through traffic never enters the airport movement area. The outbound and
# inbound streams use different heights and headings. Reserve the player's
# lower airspace while they are still out west, before either stream is seen.
const SPACING=2850.
const SLOTS=6
const LENGTH0=SPACING*SLOTS
const TYPES=["a359","b77w","a333","b789"]
const LINES=[0,3,4,0,2,1,10,5,0,6,3,0]
var fleet=[]
var epoch=.0
var last=-1.
var reserved=false

func setup(lib):
 for i in SLOTS*2:
  var model=i%4
  var jet=lib.instance(TYPES[model]+"_2",self,Vector3.ZERO,.0,Vector3.ONE,2)
  jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  jet.set_instance_shader_parameter("carrier",float(LINES[i]))
  jet.set_instance_shader_parameter("gear",.0)
  jet.set_instance_shader_parameter("aloft",.82)
  jet.set_instance_shader_parameter("power",.66)
  jet.set_instance_shader_parameter("registration",float(71+i))
  var lens=preload("res://scripts/hkia_t1/aircraft_lights.gd").attach(jet,model)
  lens.set_instance_shader_parameter("running",1.)
  lens.set_instance_shader_parameter("flexion",Vector2(.82,0))
  fleet.append(jet)

func update(eye,seconds,protect):
 # Forced district refreshes use zero seconds. Never rewind a visible jet.
 if seconds>0.:
  if last>=0.:epoch+=maxf(.0,seconds-last)
  last=seconds
 reserved=protect
 for i in fleet.size():
  var jet=fleet[i]
  var inbound=i>=SLOTS
  var direction=-1. if inbound else 1.
  var travel=epoch*(112. if inbound else 101.)
  var s=fposmod(travel+SPACING*(i%SLOTS)+(1340. if inbound else 0.)+LENGTH0*.5,LENGTH0)-LENGTH0*.5
  var x=direction*s-838.
  var y=(1670. if inbound else 1360.) if protect else (1110. if inbound else 825.)
  var z=(-1230. if inbound else 54.)+sin(x*.00039)*255.
  var pos=Vector3(x,y,z)
  var opacity=(1.-smoothstep(5450.,7700.,absf(s)))*(1.-smoothstep(5100.,7150.,eye.distance_to(pos)))
  jet.visible=opacity>.001
  if not jet.visible:continue
  var aim=direction*Vector3(1.,0.,.09945*cos(x*.00039)).normalized()
  var roll=-direction*.044*sin(x*.00039)
  jet.transform=Transform3D(Basis.looking_at(aim,Vector3.UP)*Basis(Vector3.RIGHT,.041)*Basis(Vector3.BACK,roll),pos)
  jet.set_instance_shader_parameter("presence",opacity)
