extends Node3D
# Moving exterior in saloon space. Doorways line up on 4.8 m centres in both
# scenes. The two platforms have the right station tile, signs and local characters.
const LENGTH=148.8
const LENGTH_OF_CAR=23.44
const MAP=[[7,14,6,1,2,3,4,5,12,15],[11,9,0,13,8,10]]
const DISTANCE=5.991
const PITCH=4.8
var duration=12.4
var starts=1.642
var stops=10.685
var shut_begin=.365
var shut_end=1.423
var unseal=10.871
var alighting=11.798
var announced=false
var platform_call=false
var caption=""
var subtitle_end=.0
var full_trip=false
var chime=.0
var platforms=[]
var lining:Node3D
var leaves=[]
var screen=[]
var staff=[]
var names=[]
var lit=[]
var lights=[]
var tracking=.0
var opened=.0
var on_approach=false
var off_platform=false
var phase=-1
var source_id=-1
var destination=-1
var destination_name=""
var stop_lamp=.0
var crossed=[]
var sound
var b
var time=.0

var route_ids=[]
func map_at(id:int)->Vector2:
 var i=route_ids.find(id)
 if i<0:return Vector2(-216.,-216.)
 return Vector2(305.+1678.*i/maxf(1.,route_ids.size()-1.),85.)

func set_signs(state:int,id:int):
 if phase==state:return
 phase=state
 for m in lit:
  m.set_shader_parameter("page",id)
  m.set_shader_parameter("phase",state)

func start(e,rail):
 b=e.b
 sound=e.g.sound
 full_trip=e.rail_scenic
 duration=e.ride_total
 if full_trip:
  starts=3.176
  stops=28.061
  shut_begin=1.241
  shut_end=2.489
  unseal=28.447
  alighting=29.526
 route_ids=e.metro.lines[e.metro.service].items
 source_id=e.stop
 destination=e.destination
 destination_name=e.STOP_NAMES[destination]
 sound.prepare_station(destination)
 if full_trip:sound.prepare_station(16)
 var placed=[]
 for j in range(-2,3):placed.append(Transform3D(Basis.IDENTITY,Vector3(.0,.0,j*PITCH)))
 for side in 2:
  var item=rail.repeat_item("slide0"+str(side),self,placed)
  item.visibility_range_end=31.
  leaves.append(rail.repeat_item("slide1"+str(side),self,placed))
 for key in ["railpulse","diagramlive","trainflash"]:
  var m=b.mats[key]
  m.set_shader_parameter("track",e.metro.service)
  m.set_shader_parameter("here",map_at(source_id))
  m.set_shader_parameter("there",map_at(destination))
  m.set_shader_parameter("seconds",.0)
  lit.append(m)
 set_signs(0,source_id)
 for j in 2:make_platform(e,rail,j,source_id if j==0 else destination)
 lining=Node3D.new()
 add_child(lining)
 for orientation in 2:
  var rings=[]
  for j in range(9):
   var z=-44.2+(orientation+j*2)*5.2
   rings.append(Transform3D(Basis.IDENTITY,Vector3(.0,.0,z)))
  rail.repeat_item("liner"+str(orientation),lining,rings)
 update(.0)

func make_platform(e,rail,side:int,id:int):
 var root=Node3D.new()
 root.rotation.y=PI*.5
 add_child(root)
 platforms.append(root)
 var island=preload("res://scripts/island.gd").new()
 root.add_child(island)
 island.through_window(e,id)

 for i in [-2,-1,0,1,2]:
  var lamp=OmniLight3D.new()
  lamp.position=Vector3(i*8.,2.971,-1.676)
  lamp.light_color=Color("e3f3f9")
  lamp.light_energy=1.816
  lamp.omni_attenuation=1.312
  lamp.omni_range=6.45
  lamp.light_specular=.105
  root.add_child(lamp)
  lights.append(lamp)
  var cutoff=OmniLight3D.new()
  cutoff.position=Vector3(i*8.,3.29,3.19)
  cutoff.light_color=Color("cde1eb")
  cutoff.omni_range=7.3
  cutoff.light_energy=1.492
  cutoff.light_specular=.054
  root.add_child(cutoff)
 var placed=[]
 for j in range(-5,6):placed.append(Transform3D(Basis.IDENTITY,Vector3(j*PITCH,.0,.0)))
 for k in 2:screen.append(rail.repeat_item("gateleaf"+str(k),root,placed))
 # An illuminated arrival board and actual people behind the glazed edge.
 if island.aloft:
  for j in 2:screen[-1-j].scale.y=.647
 var order=["wing","chi","lei","wan","kwan","cho","yan","ho","lin","wai","yat"]
 var positions=[[.987,-2.037,.213],[-1.251,-2.226,-.252],[2.732,-2.042,.061],[-4.03,-1.972,.178],[6.332,-1.641,-.323],[-6.064,-2.014,-.228],[-8.615,-1.061,.309],[10.791,-2.208,.203],[-.84,.671,-.273],[4.531,.429,.213],[-3.943,2.114,.044]]
 for k in positions.size():
  var data=positions[k]
  var skin=order[(k+id)%order.size()]
  var p=e.add_passenger(skin,Vector3(data[0],.018,data[1]),PI+data[2],false,false,root)
  p.set_deck(.003)
  if k in [0,2,5,7,10]:p.journey_read(b,"chat" if k%2==0 else "wait",.0,fract_value(id,k))
  else:p.work("browse" if k%3==0 else "",-1,fract_value(id,k))
  staff.append([p,side])


func fract_value(id:int,k:int)->float:return fposmod(id*.332+k*.819,.99)

func update(t:float)->float:
 var dt=maxf(.0,t-time)
 var previous=time
 time=t
 var u=clampf((t-starts)/(stops-starts),.0,1.)
 tracking=LENGTH*(.5-.5*cos(u*PI))
 var speed=sin(PI*u)
 for j in 2:
  var z=tracking-float(j)*LENGTH
  platforms[j].position=Vector3(DISTANCE,.0,z)
  platforms[j].visible=absf(z)<65.5
 lining.position.z=tracking-LENGTH*.5
 opened=(1.-smoothstep(shut_begin,shut_end,t))+smoothstep(unseal,alighting,t)
 for i in 2:
  var direction=1. if i>0 else -1.
  leaves[i].position=Vector3(.061*smoothstep(.0,.28,opened),.0,direction*.789*opened)
  screen[i].position.x=direction*.773*opened if t<starts else .0
  screen[2+i].position.x=direction*.773*opened if t>stops else .0
 var k=0 if t<starts+.117 else 1 if t<stops-(4.271 if full_trip else 1.945) else 2 if t<unseal else 3
 set_signs(k,source_id if k==0 else destination)
 for m in lit:m.set_shader_parameter("seconds",t)
 for row in staff:
  if platforms[row[1]].visible and absf(platforms[row[1]].position.z)<36.:
   row[0].animate(dt,.0,false,false,.0)
 stop_lamp=1.-smoothstep(22.,33.,minf(tracking,LENGTH-tracking))
 b.mats.glide.set_shader_parameter("distance_metres",tracking)
 b.mats.glide.set_shader_parameter("progress",t/duration)
 b.mats.glide.set_shader_parameter("platform_light",stop_lamp)
 b.mats.railfinish.set_shader_parameter("platform_light",stop_lamp)
 b.mats.liners.set_shader_parameter("distance_metres",tracking)
 if previous==.0 and t>.0:sound.cue("screenclose" if full_trip else "fastclose",-7.4,1.)
 if previous<starts and t>=starts:sound.cue("takeoff",-12.6,1.078)
 var end_bell=stops-(4.882 if full_trip else 2.245)
 if previous<end_bell and t>=end_bell:sound.cue("rail",-4.3,.97)
 var talk_at=starts+(.964 if not full_trip else 1.941)
 if not announced and previous<talk_at and t>=talk_at:
  announced=true
  sound.announce(destination)
  caption="下一站，"+destination_name+"。"
  subtitle_end=t+3.171
 if full_trip and not platform_call and previous<stops-4.229 and t>=stops-4.229:
  platform_call=true
  sound.announce(16)
  caption="请小心月台空隙。"
  subtitle_end=t+3.265
 if t>subtitle_end:caption=""
 if previous<unseal-.539 and t>=unseal-.539:sound.cue("screenopen",-5.8,1.021)
 return maxf(.0,speed)
