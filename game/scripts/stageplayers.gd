extends RefCounted
# Two principals on a shallow apron stage, with independent foot plants,
# hand targets, glances, fan work, and draped white sleeves.
const LEVEL=.914
const CENTRE=-7.343
const ROLES=["dan","sang"]
const PARTS=["robe","tunic","head","arm","cuff"]
var cast=[]
var dressing=[]
var elapsed=.0
var clock=.0
var scene=-1
var material:ShaderMaterial
var downlights=[]
var reflections=[]
func part(b,name:String,parent):
 var p=b.instance("opera_"+name,parent,Vector3.ZERO,.0,Vector3.ONE,2)
 p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
 return p
func model(b,parent,i):
 var actor=Node3D.new()
 parent.add_child(actor)
 var role=ROLES[i]
 var r=part(b,role+"_robe",actor)
 var torso=part(b,role+"_tunic",actor)
 var head=part(b,role+"_head",torso)
 head.position=Vector3(.0,.493,.0)
 var sides=[]
 for s in [-1,1]:
  var arm=part(b,role+"_arm",torso)
  var cuff=part(b,role+"_cuff",torso)
  var hand=part(b,"handl" if s==-1 else "handr",torso)
  var silk=part(b,"water",actor)
  silk.extra_cull_margin=1.4
  var fan=null
  if s==-1 and i==0:fan=part(b,"fan",torso)
  var shoe=part(b,"clog",actor)
  sides.append({"arm":arm,"cuff":cuff,"hand":hand,"fan":fan,"shoe":shoe,"silk":silk,"sign":s,"trail":Vector3.ZERO,"tail":Vector3.ZERO,"last":Vector3.ZERO})
 var ref=MeshInstance3D.new()
 var f=QuadMesh.new()
 f.size=Vector2(1.146,.941)
 f.orientation=PlaneMesh.FACE_Y
 f.material=b.mats.xiqucontact
 ref.mesh=f
 ref.layers=2
 ref.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 actor.add_child(ref)
 ref.position=Vector3(0,.007,0)
 var item={"root":actor,"torso":torso,"robe":r,"head":head,"sides":sides}
 cast.append(item)
func setup(e,b):
 if not b.mats.has("xiqusilk"):
  b.create("xiqusilk",preload("res://shaders/xiqusilk.gdshader"),{})
  b.create("xiquwater",preload("res://shaders/xiquwater.gdshader"),{})
  b.create("xiqucontact",preload("res://shaders/xiqucontact.gdshader"),{})
  b.create("xiqueyes",preload("res://shaders/iris.gdshader"),{"eye_atlas":preload("res://people/yan_yan_Eyes.jpg"),"hazel":1.})
 if not b.mats.has("xiquveil"):b.create("xiquveil",preload("res://shaders/xiquveil.gdshader"),{"silhouette":b.tex("inkcoast.png"),"mist":b.tex("flow.png")})
 material=b.mats.xiquveil
 for i in 2:model(b,e.room,i)
 # A soft key and rim pair. The shared key also receives character shadows.
 for i in 3:
  var key=SpotLight3D.new()
  key.position=[Vector3(-1.893,5.389,-3.221),Vector3(3.413,4.841,-4.535),Vector3(.817,4.934,-10.54)][i]
  key.spot_range=[8.23,7.36,7.32][i]
  key.spot_attenuation=1.134
  key.spot_angle=[34.2,33.1,46.7][i]
  key.spot_angle_attenuation=1.41
  key.light_energy=[6.783,4.459,5.42][i]
  key.light_size=.371 if i==0 else .182
  key.light_specular=.74
  key.shadow_enabled=i==0 and e.g.quality>0
  key.shadow_bias=.023
  key.shadow_normal_bias=.267
  key.shadow_opacity=.782
  key.light_cull_mask=19
  e.room.add_child(key)
  key.look_at(e.ORIGIN+Vector3(.0,2.04,CENTRE))
  downlights.append(key)
 e.g.air.env.glow_intensity=.418
 e.g.air.env.ambient_light_color=Color("dcc4c8")
 e.g.air.env.ambient_light_energy=.362
 advance(.0,0)
func set_lights():
 var c=[["ffebc2","ffb494","79c5ff"],["f4ebff","aacbff","fdbc78"],["ffd9ac","ffb794","f6cf9c"],["ffeaca","c9dfff","908cff"]][scene]
 for i in 3:downlights[i].light_color=Color(c[i])
 material.set_shader_parameter("act",scene)
func align_y(v:Vector3,guide:Vector3,unit:float)->Basis:
 var direction=v.normalized()
 var cross=direction.cross(guide)
 if cross.length_squared()<.00002:cross=direction.cross(Vector3.RIGHT)
 cross=cross.normalized()
 return Basis(cross,direction*(v.length()/unit),cross.cross(direction).normalized())
func drape(side,tip:Vector3,dt:float,t:float):
 var silk=side.silk
 var velocity=Vector3.ZERO
 if dt>.0001 and side.last!=Vector3.ZERO:
  velocity=((tip-side.last)/dt).limit_length(3.1)
 side.last=tip
 side.trail=side.trail.lerp(-velocity*.49,1.-exp(-dt*6.874))
 side.tail=side.tail.lerp(side.trail,1.-exp(-dt*3.591))
 var trail=side.trail
 var tail=side.tail
 silk.position=tip
 silk.set_instance_shader_parameter("trail",Vector4(trail.x,trail.y,trail.z,t*3.417))
 silk.set_instance_shader_parameter("drag_tail",Vector4(tail.x,tail.y,tail.z,t*2.791))
func pose_arm(player,k,dt,t,phrase):
 var hand=player.sides[k]
 var s=float(hand.sign)
 var r=t*.936+s*PI*.47+phrase*.724
 var lift=(.5+.5*sin(r-.87))
 var crossing=.5+.5*cos(.533*r)
 var shoulder=Vector3(.169*s,.402,.0)
 var target=Vector3(s*(.371+.231*sin(r*.796))-.132*cos(phrase),.087+.561*lift,.216+.163*crossing)
 if hand.fan:
  target+=Vector3(-.151,-.023,.042)
  target.x=minf(-.332,target.x)
 target.z=maxf(target.z,.136+(1.-smoothstep(.12,.48,absf(target.x)))*.184)
 var diff=(target-shoulder).limit_length(.552)
 var wrist=shoulder+diff
 var axis=diff.normalized()
 var l=diff.length()
 var along=(.296*.296-.266*.266+l*l)/(2.*l)
 var knee=Vector3(s*.549,-.816,-.316)
 var out=(knee-axis*knee.dot(axis)).normalized()
 var elbow=shoulder+axis*along+out*sqrt(maxf(.0,.296*.296-along*along))
 hand.arm.transform=Transform3D(align_y(elbow-shoulder,Vector3.BACK,.296),shoulder)
 hand.cuff.transform=Transform3D(align_y(wrist-elbow,Vector3.UP,.266),elbow)
 var gesture=(wrist-elbow).normalized()
 var bent=gesture.lerp(Vector3(.379*s,.819,.43),.487+.131*sin(3.*r)).normalized()
 hand.hand.transform=Transform3D(align_y(bent,Vector3.BACK,1.),wrist)
 if hand.fan:
  var angle=Vector3(-.135+.291*cos(r),.269*cos(1.741*r),.863+.433*sin(1.33*r))
  var b=Basis.from_euler(angle)
  hand.fan.transform=Transform3D(b,wrist+bent*.071-b.y*.077+b.z*.012)
 var edge=wrist-gesture*.036+Vector3(.028*s,-.071,.0)
 drape(hand,player.torso.transform*edge,dt,t+s*1.661)
func perform(i,t,dt):
 var player=cast[i]
 var s=-1. if i==0 else 1.
 var root=player.root
 var stance=t*TAU/42.
 var swing=stance*2.37+(.0 if i==0 else .84)
 var walk=stance*17.
 var phrase=stance*4.0+.233*i
 var lateral=s*(1.034+.27*sin(phrase))+.271*sin(swing)
 var depth=.337*cos(stance*2.)-.327*sin(phrase)*s
 var turning=sin(stance*3.+.317)
 var travel=Vector3(lateral+.019*sin(walk),LEVEL,CENTRE+depth)
 root.position=travel
 root.rotation.y=-s*(.687+.373*sin(phrase*.5))+.219*turning+.078*sin(3.*swing)
 var heel=.5-.5*cos(walk*2.)
 var bow=pow(maxf(.0,sin(phrase+.449)),6.)
 var hip=.901+.016*heel-.03*bow
 player.torso.position=Vector3(.016*sin(walk),hip,.024*bow)
 player.torso.rotation=Vector3(.029+.181*bow,s*.091*sin(phrase)+.078*cos(walk*.67),.034*sin(walk)+.078*cos(swing))
 player.head.rotation=Vector3(.013+.094*sin(t*1.723)-.064*bow,-.197*s+.321*sin(phrase+.54),.116*sin(phrase)+s*.069)
 player.robe.scale.y=hip/.9
 player.robe.rotation.y=.114*sin(walk-.527)+.116*sin(phrase)
 for k in 2:
  var side=player.sides[k]
  var u=walk+k*PI
  var step=pow(maxf(.0,sin(u)),2.)
  side.shoe.position=Vector3(side.sign*.095+.034*sin(stance),.003+.047*step,.067+.102*sin(u-.938))
  side.shoe.rotation=Vector3(.11*step,.244*side.sign+.083*sin(u),.0)
  pose_arm(player,k,dt,t+.735*i,phrase)
func advance(dt:float,index:int):
 if scene!=index:
  scene=index
  clock=.0
  set_lights()
 clock+=dt
 elapsed=fmod(elapsed+dt,1260.)
 for i in 2:perform(i,elapsed,dt)
 material.set_shader_parameter("phase",elapsed)

