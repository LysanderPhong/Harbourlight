extends Node
var loops={}
var bank={}
var fx=[]
var index=0
var radio_on=false
var muted=false
var timer=19.5
var master=.84
var awake=false
const RAIL_EVENTS=["rail","rollin","screenopen","screenclose","fastclose","takeoff"]
var pa:AudioStreamPlayer
var speech_gain=1.
var rail_clock=false
var kerb:AudioStreamPlayer3D
var phase_at=-1.
var survey=.0
var kerb_track=""
var last_stop=-2
var spoken_count=0

func build():
 for k in ["step0","step1","step2","step3","step4","chime","ticket","click","door","bonk","pulse","ping","horn","hornship","bendrail","bough","crumple","kerb","sweep0","sweep1","trambell"]+RAIL_EVENTS:
  bank[k]=load("res://audio/"+k+".ogg")
 for k in ["street","wave","engine","radio","tunnel","rain","indoor","liner","orbit","salon","strings","steelrail"]:
  var p=AudioStreamPlayer.new()
  var clip=load("res://audio/"+k+".ogg")
  clip.loop=true
  p.stream=clip
  p.volume_db=-80.
  add_child(p)
  loops[k]=p
  if k=="steelrail":bank[k]=clip
 for i in 12:
  var p=AudioStreamPlayer.new()
  add_child(p)
  fx.append(p)
 pa=AudioStreamPlayer.new()
 pa.name="CabinPA"
 pa.volume_db=-5.4
 add_child(pa)
 kerb=AudioStreamPlayer3D.new()
 kerb.name="Crosswalk"
 kerb.volume_db=-9.7
 kerb.max_db=-3.8
 kerb.unit_size=3.85
 kerb.max_distance=22.
 kerb.panning_strength=.892
 add_child(kerb)
 for name_id in ["wait","free","late"]:
  var sample=load("res://audio/kerb_"+name_id+".ogg")
  sample.loop=true
  bank[name_id]=sample
 awake=true
 levels()
func levels():
 AudioServer.set_bus_mute(0,muted)
 AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.001,master)))
func cue(tag:String,volume=0.,pitch=1.):
 if not awake or muted or not bank.has(tag):return
 var p=fx[index%fx.size()]
 index+=1
 p.stream=bank[tag]
 p.stream_paused=false
 p.set_meta("event",tag)
 p.pitch_scale=pitch
 p.volume_db=volume+{"step0":-16,"step1":-16,"step2":-16,"step3":-16,"step4":-16,"pulse":-9,"ping":-15,"chime":-13,"rail":-13,"rollin":-10,"takeoff":-11,"screenopen":-12,"screenclose":-14,"fastclose":-14,"bendrail":-6,"bough":-5,"crumple":-4,"kerb":-6,"click":-16,"door":-11,"bonk":-7,"ticket":-11,"hornship":-12,"horn":-14}.get(tag,-12)
 p.play()
func prepare_station(id:int):
 if id<0 or id>16:return
 var key="next%02d"%id if id<16 else "mindgap"
 if bank.has(key):return
 var path="res://audio/"+key+".ogg"
 if ResourceLoader.exists(path):
  var a=load(path)
  a.loop=false
  bank[key]=a

func announce(id:int):
 if id>16:
  cue("chime",-8.)
  return
 var key="next%02d"%id if id<16 else "mindgap"
 if not awake or not bank.has(key):return
 pa.stream=bank[key]
 pa.stream_paused=false
 pa.play()
 last_stop=id
 spoken_count+=1

func rail_pause(frozen:bool):
 if frozen==rail_clock:return
 rail_clock=frozen
 if pa.stream!=null:pa.stream_paused=frozen
 for p in fx:
  if p.get_meta("event","") in RAIL_EVENTS:p.stream_paused=frozen

func leave_station():
 rail_pause(false)
 if pa!=null:
  pa.stop()
  pa.stream=null
 last_stop=-2
 for p in fx:
  if p.playing and p.get_meta("event","") in RAIL_EVENTS:p.stop()

func step(q:float):
 cue("step"+str(randi_range(0,4)),q*3.,randf_range(.92,1.1))
func radio():
 radio_on=!radio_on
 cue("click")
func blend(key,power,dt,speed=1.):
 var p=loops[key]
 if power>.0001 and not p.playing:p.play()
 p.pitch_scale=speed
 p.volume_linear=lerpf(p.volume_linear,power,1.-exp(-dt*3.8))
 if power<.0001 and p.volume_linear<.001 and p.playing:p.stop()
func tick(g,dt):
 if not awake:return
 var driving=g.cars.driving
 var indoor=g.explore.current>=0 and g.explore.ride_id!=4
 var ride=g.explore.ride_id
 var speed=absf(g.cars.speed)
 var p=g.cam.position
 var water=clampf(1.-absf(p.z-512.)/953.,0.,1.)
 if p.x>1900.:water=clampf(1.-absf(p.z-36.)/715.,0.,1.)
 var free=g.panel==""
 var factor=1. if free else .53
 foot_signal(g,dt,g.player.position+Vector3.UP*1.34,free and not indoor and ride<0,driving)
 var hsr=indoor and g.explore.wek_zone=="cabin"
 rail_pause((ride==0 or g.explore.current==7 or hsr) and not free)
 var speed_on_rail=clampf(g.explore.rail.speed,.0,1.) if ride==0 and g.explore.rail!=null else .0
 if hsr:speed_on_rail=g.explore.wek_speed
 var speaking=pa.playing and not pa.stream_paused and ride==0
 speech_gain=lerpf(speech_gain,.389 if speaking else 1.,1.-exp(-dt*(17.7 if speaking else 2.991)))
 var bed_gain=speech_gain*factor
 var room=g.explore.suites.name_key if indoor else ""
 var hall=room in ["xiquopera","planetarium"]
 var scene_level=factor*(.0 if radio_on else 1.)
 blend("orbit",scene_level*(.32 if ride==5 else .232) if room=="planetarium" else .0,dt)
 blend("salon",scene_level*.157 if room=="hotelcourt" else .0,dt)
 blend("strings",scene_level*(.337 if ride==5 else .218) if room=="xiquopera" else .0,dt)
 blend("street",(.0 if hall else .013 if indoor and g.explore.current==7 else .076 if indoor else .108 if ride==1 else .318)*factor,dt)
 var showers=g.air.showers
 blend("rain",showers*factor*(.0 if hall else .067 if indoor else .18 if driving and g.first else .346),dt,.991-showers*.049)
 blend("indoor",.169*factor if indoor and not hall and g.explore.current in [0,1,2,3,4,6] else .0,dt)
 blend("liner",(.035+.353*sqrt(speed_on_rail))*bed_gain if ride==0 or hsr else .0,dt,.696+.564*speed_on_rail)
 blend("wave",(.427 if ride==1 else .281*water if not indoor else 0.)*factor,dt)
 blend("tunnel",(.128+.327*speed_on_rail)*bed_gain if ride==0 or hsr else .13*factor if g.explore.current==7 else .269 if ride==3 else 0.,dt,.897+.114*speed_on_rail if ride==0 or hsr else 1.)
 var electric=driving and g.cars.type_id==8
 var car_rail=clampf(speed/6.21,.0,1.728)
 blend("steelrail",factor*(.028+.347*sqrt(minf(1.,car_rail))) if electric else .0,dt,clampf(car_rail,.475,1.728))
 blend("engine",((.234+.16*minf(1.,speed/24.))*factor if driving and not electric else .098 if ride==1 else 0.),dt,g.cars.gears.pitch if driving else .791)
 blend("radio",.284*speech_gain if radio_on else .121 if g.panel=="title" else 0.,dt)
 timer-=dt
 if timer<0.:
  if not indoor and water>.4 and free:cue("hornship",-15.,randf_range(.87,1.04))
  timer=randf_range(34.,54.)

func foot_signal(g,dt:float,eye:Vector3,active_now:bool,driving:bool):
 if not active_now or muted:
  if kerb.playing:kerb.stop()
  survey=.0
  phase_at=-1.
  return
 survey-=dt
 if survey<=.0:
  survey=.093
  var here=g.city.crossings.closest(eye)
  phase_at=-1.
  if here!=null:
   var point=here[0]
   var source=g.city.grounded(point.x,point.y)+Vector3.UP*1.186
   if absf(eye.y-source.y)<5.83:
    kerb.global_position=source
    phase_at=here[1]
 if phase_at<.0:
  if kerb.playing:kerb.stop()
  return
 var state=g.city.crossings.phase(phase_at)
 var clip="wait" if state<16.82 or state>=31.4 else "free" if state<26.67 else "late"
 kerb.volume_db=(-12.6 if driving else -4.3)+(1.85 if clip=="wait" else .0)
 if clip!=kerb_track or not kerb.playing:
  kerb_track=clip
  kerb.stream=bank[clip]
  kerb.play()

func quiet():
 awake=false
 if kerb:
  kerb.stop()
  kerb.stream=null
 if pa!=null:
  pa.stop()
  pa.stream=null
 for p in loops.values()+fx:
  p.stop()
  p.stream=null
 loops.clear()
 fx.clear()
 bank.clear()
