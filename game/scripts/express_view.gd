extends Node3D
var a
var g
var world=[]
var platform
var terminal
var sky
var sun
var transit
var mountain
var cliff
var surface=[]
var tunnel=[]
var top=[]
var light_mix=[]
var panels=[]
var blocks=[]
var seed0=0
var art
var main_mat
var cycle=0.
var terrain=[]
var train_speed=.0

func mass():
 var n=preload("res://scripts/interior.gd").new()
 add_child(n)
 n.g=g
 n.e=a.e
 n.finishes(a.b)
 n.deck(-.1,Vector4(5.,5.,5.,.14))
 return n
func build(scene):
 a=scene
 g=a.g
 sky=mass()
 sky_mat()
 sun=a.daylight(false)
 sun.shadow_enabled=g.quality>=1
 sun.rotation=Basis.looking_at(Vector3(-.881,-.473,.432).normalized(),Vector3.UP).get_euler()
 sun.light_angular_distance=1.447
 sun.light_energy=1.52
 sun.light_specular=.317
 platform=mass()
 terminal=mass()
 for k in [0,1]:
  var n=platform if k==0 else terminal
  var home=(k==0)==a.outbound
  var destination="香港西九龍" if home else a.route[1]
  var english="West Kowloon" if home else a.route[2]
  waiting(n,destination,english,home)
  n.bake()
 terminal.visible=false
 build_corridor()
 terminal.position.z=-metres
 motion(.0,.0,.0)
func sky_mat():
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/stationlight.gdshader")
 mat.set_shader_parameter("clouds",a.b.tex("flow.png"))
 var mesh=BoxMesh.new()
 mesh.size=Vector3(335.,206.,403.)
 mesh.material=mat
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.position=Vector3(.0,73.,-3.)
 node.cast_shadow=0
 add_child(node)
 main_mat=mat
func waiting(n,label,english,home):
 for sign0 in [-1.,1.]:
  var x=sign0*5.822
  var yaw=-PI*.5*sign0
  var z=-6.
  n.box(Vector3(x,-.194,z),Vector3(8.039,.357,175.),"979898",2)
  n.box(Vector3(x,5.38,z),Vector3(13.685,.582,177.),"d5d6d1",6)
  n.box(Vector3(x*2.06,1.807,z),Vector3(.43,8.291,213.),"c1c8c7" if home else "b6b7ab",6)
  n.box(Vector3(1.934*sign0,.01,z),Vector3(.134,.041,175.),"ecbf56",8)
  n.box(Vector3(2.51*sign0,.012,z),Vector3(.237,.032,175.),"efaf57",8)
  for i in 15:
   var pos=Vector3(x,0.,-85.+11.367*i)
   n.box(pos+Vector3.UP*2.671,Vector3(.816,5.533,.851),"7e8b91" if home else "746656",5)
   n.box(pos+Vector3.UP*1.869,Vector3(.947,1.644,.984),"152c3a",6)
   n.text3(label,pos+Vector3(-.482*sign0,2.151,.0),.179,"ffffff",yaw,.833)
   n.text3(english,pos+Vector3(-.482*sign0,1.863,.0),.087,"edfbff",yaw,.814)
   n.text3("%02d"%(a.route[3] if home else 3),pos+Vector3(-.482*sign0,1.443,.0),.338,"ffd588",yaw,.66)
   n.strip(pos+Vector3.UP*3.03,Vector3(.931,.121,.976),"f2ecda",1.712)
   var sign1=pos+Vector3(5.93*sign0,2.137,4.781)
   n.panel(sign1,7.445,label,english,yaw,"eec269" if home else "64b998",1.489,"172b48")
   for j in 3:
    n.strip(pos+Vector3((j-1.)*2.472,4.73,3.196),Vector3(.16,.11,8.327),"fbfcff",1.741)
   var col=n.lamp(pos+Vector3(.0,3.419,3.12),"efeedd",3.231,10.83,false,.031)
   col.omni_attenuation=.857
   var m=pos+Vector3(sign0*1.39,.0,4.748)
   for s in [-1.,1.]:
    n.box(m+Vector3(.0,.219,s*1.61),Vector3(.444,.447,.154),"718084",5)
   for j in 6:
    var q=m+Vector3(.0,.453,(j-2.5)*.613)
    n.box(q,Vector3(.533,.154,.599),"244659",7)
    n.box(q+Vector3(.197*sign0,.327,.0),Vector3(.123,.639,.597),"244659",7)

func time_of_day(clk):
 main_mat.set_shader_parameter("exterior",a.b.tex(g.air.FILES[clk]))
 main_mat.set_shader_parameter("night",[.0,.0,.764,1.][clk])
 main_mat.set_shader_parameter("dusk",[.0,1.,.787,.0][clk])
 main_mat.set_shader_parameter("rain",g.air.showers)
 sun.light_color=Color(["fff5dc","ffcd86","efaa78","a1bede"][clk])
 sun.visible=false
 landscape.adapt(a.b,g.air)

var landscape
var metres=.0
var tube0=.0
var tube1=.0
var enclosed
var channel=[]
var pulse=[]
func build_corridor():
 var segment=a.route[4]
 metres=maxf(414.,a.length0*51.61)
 landscape=preload("res://scripts/rail_landscape.gd").new()
 add_child(landscape)
 landscape.generate(a.b,segment)
 tube0=78.168
 tube1=metres-81.285 if segment==0 else metres*[.861,.747,.44,.387,.328][segment]
 if not a.outbound:
  var temp=metres-tube1
  tube1=metres-tube0
  tube0=temp
 enclosed=mass()
 var length=tube1-tube0
 var mid=-(tube1+tube0)*.5
 for s in [-1.,1.]:
  var side=s*4.242
  var light="d6ebff" if s>0. else "ffe8c9"
  enclosed.box(Vector3(side,1.251,mid),Vector3(.317,7.376,length),"323a3f",9)
  for i in 4:
   enclosed.box(Vector3(side-.281*s,.242+i*.123,mid),Vector3(.163,.093,length),"2a2926",5)
  var count=ceili(length/8.442)
  for i in count:
   var z=-tube0-4.043-i*8.442
   var point=Vector3(side-.365*s,.0,z)
   enclosed.box(point+Vector3.UP*1.491,Vector3(.301,5.416,.362),"414345",5)
   enclosed.box(point+Vector3.UP*2.353,Vector3(.689,.126,1.312),"636962",5)
   if i%3==1:
    enclosed.strip(point+Vector3(-.34*s,2.306,.0),Vector3(.171,.083,1.264),light,2.13)
    enclosed.strip(point+Vector3(-.281*s,.823,.0),Vector3(.068,.081,.338),"e8a656",1.223)
   if i%7==0:
    enclosed.box(point+Vector3(-.224*s,1.551,1.316),Vector3(.392,.747,1.621),"536368",5)
  for z in [-tube0,-tube1]:
   for k in 7:
    var p=Vector3(side-.66*s,1.171,z+.555*k)
    enclosed.box(p,Vector3(.265,4.919,.224),"4f5964",9)
    enclosed.strip(p+Vector3(-s*.137,-.214,.0),Vector3(.069,.138,.088),"ffcc6f",1.73)
 enclosed.box(Vector3(.0,4.252,mid),Vector3(8.573,.674,length),"383d40",9)
 enclosed.box(Vector3(.0,-1.474,mid),Vector3(8.632,.641,length),"252829",9)
 enclosed.bake()
 for j in 3:
  var node=OmniLight3D.new()
  node.light_color=Color("d3ecff")
  node.omni_range=8.227
  node.light_energy=.0
  node.light_specular=.091
  node.omni_attenuation=1.423
  add_child(node)
  pulse.append(node)
func motion(v:float,speed:float,progress:float):
 # Trapezoidal speed with continuous acceleration. The whole scene shares
 # one metric offset, so the train never creeps along the platform at rest.
 cycle=progress*metres
 platform.position.z=cycle
 terminal.position.z=cycle-metres
 platform.visible=platform.position.z<132.
 terminal.visible=terminal.position.z> -138.
 enclosed.position.z=cycle
 enclosed.visible=cycle>tube0-112. and cycle<tube1+102.
 train_speed=smoothstep(tube0-29.,tube0+21.,cycle)*(1.-smoothstep(tube1-39.,tube1+17.,cycle))
 landscape.visible=train_speed<.9997
 if landscape.visible:landscape.advance(cycle,speed)
 sun.visible=g.quality>0 and train_speed<.998 and g.air.clock_id<3
 sun.light_energy=[1.261,1.608,.658,.0][g.air.clock_id]*(1.-train_speed)*(1.-.759*g.air.showers)*smoothstep(51.,132.,cycle)*smoothstep(39.,121.,metres-cycle)
 g.air.env.ambient_light_energy=a.day_level*(1.-.473*train_speed)
 for i in pulse.size():
  var p=pulse[i]
  p.visible=train_speed>.01
  if not p.visible:continue
  p.position=Vector3(2.814*(1. if i%2==0 else -1.),2.071,-53.+fposmod(cycle+25.326*i,75.978))
  p.light_energy=train_speed*3.771

