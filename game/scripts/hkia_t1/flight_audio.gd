extends Node
# Harbourlight flight sound stage.
# Eight recorded and procedural loops (fan / core / bypass / wind / rumble / cabin /
# reverse wash / brake squeal) are mixed every frame from the flight telemetry that
# harbour_flight publishes. Discrete events (spool, gear, spoilers, touchdown,
# reverser, nose gear, brake chirp) are windowed against the flight clock so a
# skipped phase never fires a backlog of queued sounds.
# Owned by sound.gd; all legacy sound APIs stay untouched.
const RATE=32000
const MIX=.80
const RECORDED=["departure","flyover","fan","core","bypass","reverse"]
const LOOP_NAMES=["departure","flyover","fan","core","bypass","wind","rumble","cabin","reverse","brake"]
const STEREO={"wind":true,"cabin":true,"fan":true,"bypass":true,"reverse":true}
const EVENT_DB={"spool":-3.0,"gear_up":-7.5,"gear_down":-7.5,"spoiler":-13.0,"flap":-9.0,
 "touchdown":-2.0,"nosegear":-19.0,"reverser":-14.0,"chirp":-28.0,"stow":-8.0}
const FX_COUNT=10
# Fan pitch, hot-section pitch and spool-up time by the flight model index.
const FAN=[.84,.76,.91,.87,1.02,.99,.88,.96,.79]
const CORE=[.93,.87,.98,.94,1.04,1.02,.94,1.01,.89]
const SPOOL=[1.74,1.97,1.52,1.61,1.16,1.24,1.87,1.62,2.12]
var core_speed=.0
var shaft=.0
var filter:AudioEffectLowPassFilter
var sound
var loops={}
var cur={}
var bank={}
var fx=[]
var fx_next=0
var active=false
var built=false
var last_clock=-1e9
var duck=1.0
var done={}
var gain_log={}
var event_log=[]
var clock_jumps=0
var layers_started=0

func build(owner):
 sound=owner
 _ensure_mix_bus()
 built=true
 for name in LOOP_NAMES:
  var p=AudioStreamPlayer.new()
  p.name="FlightLoop_"+name
  p.bus="HarbourFlight"
  p.stream=_raw(("turbine17/" if name in RECORDED else "flight_")+name+".hkd",STEREO.get(name,false),true)
  p.volume_db=-80.
  add_child(p)
  loops[name]=p
  cur[name]=.0
  gain_log[name]=.0
 for tag in EVENT_DB:
  bank[tag]=_raw("turbine17/touchdown.hkd" if tag=="touchdown" else "flight_"+tag+".hkd",false,false)
 bank["runway"]=_raw("turbine17/runway.hkd",false,false)
 for i in FX_COUNT:
  var p=AudioStreamPlayer.new()
  p.name="FlightFx_"+str(i)
  p.bus="HarbourFlight"
  add_child(p)
  fx.append(p)

func _ensure_mix_bus():
 var idx=AudioServer.get_bus_index("HarbourFlight")
 filter=AudioEffectLowPassFilter.new()
 filter.cutoff_hz=19000.
 filter.resonance=.12
 if idx>=0:
  for slot in AudioServer.get_bus_effect_count(idx):
   var existing=AudioServer.get_bus_effect(idx,slot)
   if existing is AudioEffectLowPassFilter:
    filter=existing
    return
  AudioServer.add_bus_effect(idx,filter,0)
  return
 AudioServer.add_bus()
 idx=AudioServer.bus_count-1
 AudioServer.set_bus_name(idx,"HarbourFlight")
 AudioServer.set_bus_send(idx,"Master")
 AudioServer.set_bus_volume_db(idx,0.)
 AudioServer.add_bus_effect(idx,filter)
 if ClassDB.class_exists("AudioEffectHardLimiter"):
  var lim=AudioEffectHardLimiter.new()
  lim.ceiling_db=-1.5
  lim.release=.08
  AudioServer.add_bus_effect(idx,lim)
 else:
  var lim2=AudioEffectLimiter.new()
  lim2.ceiling_db=-1.5
  lim2.threshold_db=-3.
  lim2.soft_clip_db=3.
  lim2.soft_clip_ratio=12.
  AudioServer.add_bus_effect(idx,lim2)

func _raw(file:String,stereo:bool,loop:bool)->AudioStreamWAV:
 var w=AudioStreamWAV.new()
 w.format=AudioStreamWAV.FORMAT_16_BITS
 w.mix_rate=RATE
 w.stereo=stereo
 var data=FileAccess.get_file_as_bytes("res://audio/"+file)
 w.data=data
 if loop:
  w.loop_mode=AudioStreamWAV.LOOP_FORWARD
  w.loop_begin=0
  w.loop_end=int(data.size()/(2*(2 if stereo else 1)))
 return w

var cabin_mix=0.
const CONTACT_GAIN=.32
const RUNWAY_GAIN=.64
func cue(tag:String,db:float=0.,pitch:float=1.0):
 if not built or not bank.has(tag):return
 var p=fx[fx_next%FX_COUNT]
 fx_next+=1
 p.stop()
 p.stream=bank[tag]
 if tag=="touchdown":
  # Both recordings start on the same frame. Changing view never retriggers contact.
  var outside=fx[fx_next%FX_COUNT]
  fx_next+=1
  outside.stop()
  outside.stream=bank.runway
  outside.pitch_scale=pitch
  outside.volume_linear=RUNWAY_GAIN*(1.-cabin_mix)
  outside.play()
 p.pitch_scale=pitch
 p.volume_db=EVENT_DB.get(tag,-6.)+db
 if tag=="touchdown":p.volume_linear=CONTACT_GAIN*cabin_mix
 p.play()
 event_log.append({"tag":tag,"clock":last_clock,"at":Time.get_ticks_msec()})
 if event_log.size()>32:event_log.pop_front()

func _ev(tag:String,at:float):
 if done.has(tag):return
 done[tag]=true
 cue(tag)

func _reset_events():
 done.clear()

func stop(fade:float=.0):
 active=false
 for name in loops:
  var p=loops[name]
  if is_instance_valid(p):p.stop()
  cur[name]=.0
  gain_log[name]=.0
 for p in fx:
  if is_instance_valid(p):p.stop()
 last_clock=-1e9
 duck=1.0
 _reset_events()

func shutdown():
 stop()
 built=false
 loops.clear();cur.clear();bank.clear();fx.clear()

func _targets(tr):
 var gs=maxf(0.,float(tr.get("gs")))
 var agl=maxf(0.,float(tr.get("height")))
 var thrust=shaft
 var rev=clampf(float(tr.get("rev")),0.,1.)
 var brk=clampf(float(tr.get("brk")),0.,1.)
 var st=str(tr.get("stage"))
 var ground=bool(tr.get("on_ground"))
 var mass=SPOOL[tr.model]*.5
 # Keep the low pass of the jet audible through flare. Let tyre noise
 # build as the main bogies load, then hand over to reverse thrust.
 var td=tr.clock-tr.approach
 var settle=smoothstep(0.,2.35,td)
 var load_mix=settle if st=="rollout" else (1. if ground else 0.)
 var t={}
 # Intake harmonics project forward, the bypass roar peaks behind the wing.
 var aft=.5
 if inside(tr):
  if tr.seats!=null and tr.seats.seated:aft=smoothstep(6.,tr.LEVER[tr.model]+4.,tr.seats.selected.z)
 elif is_instance_valid(tr.jet):
  var center=tr.jet.global_position+tr.jet.global_basis.z*tr.LEVER[tr.model]
  aft=.5+.5*tr.jet.global_basis.z.dot((tr.g.cam.global_position-center).normalized())
 t.fan=(.089+.305*thrust)*lerpf(1.22,.64,aft)
 t.core=.061+.355*pow(core_speed,1.24)
 t.bypass=(.022+.49*pow(thrust,2.17))*lerpf(.61,1.1,aft)*(1.-.42*rev)
 t.wind=.34*pow(clampf(gs/135.,0.,1.),1.55)+.018*load_mix
 t.rumble=(.42*pow(clampf(gs/72.,0.,1.),.82)+.022)*load_mix
 t.cabin=.072+.024*smoothstep(150.,5000.,maxf(agl,gs))
 # Reverse noise follows fan speed after the sleeves open. Avoid
 # restarting the takeoff whine when the roll slows to taxi speed.
 var wash=smoothstep(.19,.66,shaft)*rev
 t.reverse=(.055*rev+.37*wash)*lerpf(.86,1.12,aft)
 t.fan*=1.-.38*rev
 t.core*=1.-.33*rev
 t.brake=.058*brk*clampf(gs/42.,0.,1.)
 if st=="takeoff":
  t.fan+=.06
  t.rumble*=1.06
 elif st=="rollout":
  var taxi=smoothstep(tr.land-4.,tr.land,tr.clock)
  t.cabin+=.02*settle*(1.-taxi)
  t.brake*=.18*settle
  t.rumble*=lerpf(.52,1.,taxi)
  t.reverse*=.67*smoothstep(.78,3.75,td)
 t.rumble*=.73+mass*.48
 t.core*=.96-.19*mass
 t.fan*=.93+.16*mass
 if inside(tr):
  t.cabin*=1.66
  t.wind*=.57
  t.core*=.85
  t.fan*=.43
  t.bypass*=.45+.31*aft
  t.reverse*=.74
 var launch=smoothstep(.55,.96,thrust)*(1.-smoothstep(12.,170.,agl))*(1.-rev)
 var air=smoothstep(8.,135.,agl)*smoothstep(35.,84.,gs)
 if st in ["flare","rollout"] or (td<0. and tr.clock>tr.gear_down_at):
  air=maxf(air,.57*smoothstep(-16.,-4.,td)*(1.-smoothstep(-.12,3.65,td)))
 if st=="rollout":launch=0.
 t.cabin*=cabin_mix
 t.wind*=1.-air*.3
 t.bypass*=1.-.29*launch
 return {"departure":.63*launch*(1.-.77*cabin_mix),"flyover":.44*air*(1.-.85*cabin_mix),"bypass":t.bypass*MIX,"fan":t.fan*MIX,"core":t.core*MIX,"wind":t.wind*MIX,"rumble":t.rumble*MIX,"cabin":t.cabin*MIX,"reverse":t.reverse*MIX,"brake":t.brake*MIX}

func inside(tr):
 return tr.view!=0 or (tr.seats!=null and tr.seats.seated)

func _pitch(tr):
 var gs=maxf(0.,float(tr.get("gs")))
 var thrust=shaft
 var rev=clampf(float(tr.get("rev")),0.,1.)
 var th=clampf((thrust-.18)/.82,0.,1.)
 return {"departure":CORE[tr.model]*(.84+.18*th),"flyover":.94+.075*th,"bypass":.78+.235*th+.071*rev,"fan":FAN[tr.model]*(.49+.66*th+.034*rev),"core":CORE[tr.model]*(.77+.37*th+.043*rev),"wind":.62+.55*clampf(gs/140.,0.,1.2),
  "rumble":.46+.74*clampf(gs/80.,0.,1.2),"cabin":.97+.03*smoothstep(40.,120.,gs),
  "reverse":FAN[tr.model]*(.81+.205*th),"brake":.78+.45*clampf(gs/70.,0.,1.)}

func tick(g,tr,dt):
 if not built:return
 if tr==null or not bool(tr.get("active")):
  if active:
   for name in loops:
    var p=loops[name]
    cur[name]=lerpf(cur[name],.0,1.-exp(-maxf(0.,dt)*7.))
    p.volume_linear=cur[name]
    gain_log[name]=cur[name]
    if cur[name]<.0008 and p.playing:p.stop()
   if dt<=0.:
    for name in loops:
     cur[name]=.0
     loops[name].volume_linear=.0
     gain_log[name]=.0
     loops[name].stop()
   if playing_layers()==0:stop()
  return
 var c=float(tr.clock)
 var jump=last_clock<-1e8 or c<last_clock-0.5 or c-last_clock>maxf(1.2,dt*tr.time_scale+.35)
 if jump:
  for voice in fx:
   if voice.playing:voice.stop()
  last_clock=c
  _reset_events()
  active=false
  clock_jumps+=1
 var demand=maxf(tr.thrust,.69*tr.rev)
 var tau=SPOOL[tr.model]*(1. if demand>shaft else 1.48)
 shaft=demand if jump else lerpf(shaft,demand,1.-exp(-maxf(.0,c-last_clock)/tau))
 # The smaller high pressure spool reacts before the bypass fan. Keep
 # reverse wash separate, and reset both shafts together when seeking.
 core_speed=demand if jump else lerpf(core_speed,demand,1.-exp(-maxf(.0,c-last_clock)/(.53*tau)))
 var target_mix=1. if inside(tr) else .0
 cabin_mix=target_mix if jump else lerpf(cabin_mix,target_mix,1.-exp(-dt*14.))
 for player in fx:
  if not player.playing:continue
  if player.stream==bank.touchdown:player.volume_linear=CONTACT_GAIN*cabin_mix
  elif player.stream==bank.runway:player.volume_linear=RUNWAY_GAIN*(1.-cabin_mix)
 var hz=1890. if inside(tr) else 18500.
 filter.cutoff_hz=hz if jump else lerpf(filter.cutoff_hz,hz,1.-exp(-dt*6.))
 var tg=_targets(tr)
 var pt=_pitch(tr)
 pt.core=CORE[tr.model]*(.77+.37*clampf((core_speed-.18)/.82,.0,1.)+.043*tr.rev)
 # A slightly asynchronous second engine group, strongest on the wing.
 var quad=tr.model>=6
 var beat=sin(c*(2.87 if quad else 1.86)+tr.model)*shaft
 tg.fan*=1.+(.061 if quad else .042)*beat
 pt.bypass*=1.-.003*beat
 if tr.on_ground and is_instance_valid(tr.jet):
  # Runway joints pass faster with ground speed, including on rollout.
  var joints=tr.jet.position.x/7.5
  tg.rumble*=.92+.32*pow(.5+.5*cos(TAU*joints),6.)*smoothstep(4.,42.,tr.gs)
 var dtc=clampf(dt,0.,.25)
 var sp=1.-exp(-dtc*1.55)
 var pitch_blend=1.-exp(-dtc*4.)
 var duck_now=.60 if (jump==false and sound!=null and sound.has_method("pa_speaking") and sound.pa_speaking()) else 1.0
 duck=1.0 if jump else lerpf(duck,duck_now,1.-exp(-dtc*5.))
 for name in LOOP_NAMES:
  var p=loops[name]
  var target=float(tg[name])
  if name in ["rumble","wind","brake"]:
   cur[name]=target if jump else lerpf(cur[name],target,1.-exp(-dtc*5.5))
  elif name in ["reverse","departure","flyover"]:
   cur[name]=target if jump else lerpf(cur[name],target,1.-exp(-dtc*3.2))
  else:
   cur[name]=target if jump else lerpf(cur[name],target,sp)
  if name=="cabin":
   cur[name]=target if jump else lerpf(cur[name],target,1.-exp(-dtc*.9))
  var out=cur[name]*duck
  gain_log[name]=out
  if out>.0006 or (not jump and p.playing and out>.00012):
   if not p.playing:p.play()
   p.volume_linear=out
   p.pitch_scale=pt[name] if jump else lerpf(p.pitch_scale,pt[name],pitch_blend)
  elif p.playing:
   p.volume_linear=out
   if out<=.00012 or jump:p.stop()
 if jump:
  # snap pitch on skips so the new phase sounds right immediately
  for name in LOOP_NAMES:
   loops[name].pitch_scale=pt[name]
 active=true
 _events(tr,c,jump)
 last_clock=c

func _events(tr,c:float,jump:bool):
 var lift=float(tr.get("liftoff_at"))
 var gd=float(tr.get("gear_down_at"))
 var fl=float(tr.get("flap_at"))
 var td=float(tr.approach)
 var land=float(tr.land)
 var wins=[
  # Spool now comes from the continuous fan and bypass layers.
  ["flap",fl-0.1,fl+5.0,1.0],
  ["gear_up",lift+2.0,lift+6.0,1.0],
  ["gear_down",gd-0.1,gd+6.0,1.0],
  ["touchdown",td+.02,td+1.2,1.0],
  ["spoiler",td+.22,td+1.6,1.0],
  ["chirp",td+.05,td+1.3,1.0],
  ["reverser",td+1.0,td+2.8,1.0],
  ["nosegear",td+tr.DEROT[tr.model],td+5.1,1.0],
  ["stow",float(tr.get("stow_at"))-.05,float(tr.get("stow_at"))+2.2,1.0],
 ]
 for w in wins:
  var tag=w[0]
  if done.has(tag):continue
  if c>float(w[2]):
   done[tag]=true
   continue
  if c>=float(w[1]):
   done[tag]=true
   cue(tag,-9. if tag=="reverser" else .0,CORE[tr.model] if tag in ["spool","reverser","touchdown","gear_up","gear_down"] else 1.)
func levels()->Dictionary:
 return gain_log.duplicate()

func playing_layers()->int:
 var n=0
 for name in loops:
  if loops[name].playing and gain_log.get(name,.0)>.004:n+=1
 return n

func last_event()->String:
 return str(event_log.back().tag) if not event_log.is_empty() else ""
