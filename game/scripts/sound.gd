extends Node
const FlightAudio=preload("res://scripts/hkia_t1/flight_audio.gd")
const Announcements=preload("res://scripts/hkia_t1/announcements.gd")
var spatial=preload('res://scripts/local_sound.gd').new()
var loops={}
var terminal_quiet_rail=false
var terminal_sector=""
var sector_cd=0.
const TERMINAL_BEDS=["hkg_hall","hkg_queue","hkg_gate"]
var bank={}
var fx=[]
var flight_audio
var voice
var index=0
var last_cues=[]
var radio_on=false
var muted=false
var timer=19.5
var master=.84
var ambience_gain=1.0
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
var coast_mix=.0
var cover_mix=.0
var tram_mix=.0
var env_probe_cd=.0
var coast_target=.0
var cover_target=.0
var tram_target=.0
var tram_pace=.0
var overhead_ray=PhysicsRayQueryParameters3D.new()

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
 for k in ["turbofan","slipstream","pavement"]:
  var stream=AudioStreamWAV.new()
  stream.format=AudioStreamWAV.FORMAT_16_BITS
  stream.mix_rate=32000
  stream.data=FileAccess.get_file_as_bytes("res://world/"+k+".hkd")
  stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
  stream.loop_end=stream.data.size()/2
  var voice=AudioStreamPlayer.new()
  voice.stream=stream
  voice.volume_db=-80.
  add_child(voice)
  loops[k]=voice
 for k in TERMINAL_BEDS:
  var layer=AudioStreamPlayer.new()
  layer.name=k
  layer.volume_db=-80.
  add_child(layer)
  loops[k]=layer
 for i in 16:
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
 kerb.max_db=-.9
 kerb.unit_size=6.2
 kerb.max_distance=22.
 kerb.panning_strength=.892
 add_child(kerb)
 for name_id in ["wait","free","late","dispatch","meter","paid","cancel","airbrake","scrub","wetbrake","bump"]:
  var sample=AudioStreamWAV.new()
  sample.format=AudioStreamWAV.FORMAT_16_BITS
  sample.mix_rate=24000
  sample.data=FileAccess.get_file_as_bytes("res://audio/street_"+name_id+".hkd")
  if name_id in ["wait","free","late"]:
   sample.loop_end=sample.data.size()/2
   sample.loop_mode=AudioStreamWAV.LOOP_FORWARD
  bank[name_id]=sample
 spatial.install(self)
 build_melee_bank()
 if flight_audio==null:
  flight_audio=FlightAudio.new()
  flight_audio.name="FlightAudio"
  add_child(flight_audio)
  flight_audio.build(self)
 if voice==null:
  voice=Announcements.new()
  voice.name="Announcements"
  add_child(voice)
  voice.build(self)
 awake=true
 levels()

func _make_pcm_wav(samples:PackedInt32Array,rate:int=24000)->AudioStreamWAV:
 var raw=PackedByteArray()
 raw.resize(samples.size()*2)
 for i in samples.size():
  var v=clampi(samples[i],-32767,32767)
  raw.encode_s16(i*2,v)
 var stream=AudioStreamWAV.new()
 stream.format=AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate=rate
 stream.stereo=false
 stream.data=raw
 return stream

func build_melee_bank():
 var rate=24000
 var rng=RandomNumberGenerator.new()
 rng.seed=902147
 # 1. Air/cloth swing whoosh
 var n_swing=int(rate*.15)
 var s_swing=PackedInt32Array()
 s_swing.resize(n_swing)
 var lp=.0
 var lp2=.0
 for i in n_swing:
  var t=float(i)/rate
  var u=float(i)/maxf(1.,float(n_swing-1))
  var env=sin(u*PI)*pow(1.-u,.55)
  var noise=rng.randf_range(-1.,1.)
  var alpha=lerpf(.08,.32,sin(u*PI))
  lp=lerpf(lp,noise,alpha)
  lp2=lerpf(lp2,lp,.18)
  var band=(lp-lp2)*1.95
  var body=sin(TAU*(155.-65.*u)*t)*.14
  s_swing[i]=int(clampf((band+body)*env*.72,-1.,1.)*32767.)
 bank["melee_swing"]=_make_pcm_wav(s_swing,rate)

 # 2. Flesh / clothing muffled thud
 var n_flesh=int(rate*.19)
 var s_flesh=PackedInt32Array()
 s_flesh.resize(n_flesh)
 lp=.0
 var ph=.0
 for i in n_flesh:
  var t=float(i)/rate
  var freq=54.+88.*exp(-t*34.)
  ph+=TAU*freq/rate
  var env_low=exp(-t*22.)*(1.-exp(-t*320.))
  var slap=rng.randf_range(-1.,1.)*exp(-t*62.)
  lp=lerpf(lp,slap,.24)
  var sig=sin(ph)*env_low*.84+lp*.52
  s_flesh[i]=int(clampf(sig*.92,-1.,1.)*32767.)
 bank["melee_flesh"]=_make_pcm_wav(s_flesh,rate)

 # 3. Glass bright tap + high harmonic ring
 var n_glass=int(rate*.26)
 var s_glass=PackedInt32Array()
 s_glass.resize(n_glass)
 for i in n_glass:
  var t=float(i)/rate
  var click=rng.randf_range(-1.,1.)*exp(-t*180.)*.48
  var h1=sin(TAU*1640.*t)*exp(-t*18.)*.44
  var h2=sin(TAU*2510.*t)*exp(-t*25.)*.32
  var h3=sin(TAU*3890.*t)*exp(-t*34.)*.20
  var thump=sin(TAU*290.*t)*exp(-t*55.)*.18
  s_glass[i]=int(clampf((click+h1+h2+h3+thump)*.86,-1.,1.)*32767.)
 bank["melee_glass"]=_make_pcm_wav(s_glass,rate)

 # 4. Metal resonant clang
 var n_metal=int(rate*.32)
 var s_metal=PackedInt32Array()
 s_metal.resize(n_metal)
 for i in n_metal:
  var t=float(i)/rate
  var click=rng.randf_range(-1.,1.)*exp(-t*140.)*.42
  var m1=sin(TAU*520.*t)*exp(-t*11.)*.38
  var m2=sin(TAU*885.*t)*exp(-t*15.)*.32
  var m3=sin(TAU*1460.*t)*exp(-t*21.)*.24
  var m4=sin(TAU*2310.*t)*exp(-t*29.)*.16
  s_metal[i]=int(clampf((click+m1+m2+m3+m4)*.88,-1.,1.)*32767.)
 bank["melee_metal"]=_make_pcm_wav(s_metal,rate)

 # 5. Wood hollow knock
 var n_wood=int(rate*.20)
 var s_wood=PackedInt32Array()
 s_wood.resize(n_wood)
 lp=.0
 for i in n_wood:
  var t=float(i)/rate
  var w1=sin(TAU*(238.+42.*exp(-t*60.))*t)*exp(-t*27.)*.62
  var w2=sin(TAU*515.*t)*exp(-t*42.)*.34
  var n_raw=rng.randf_range(-1.,1.)*exp(-t*95.)
  lp=lerpf(lp,n_raw,.36)
  s_wood[i]=int(clampf((w1+w2+lp*.38)*.92,-1.,1.)*32767.)
 bank["melee_wood"]=_make_pcm_wav(s_wood,rate)

 # 6. Stone / concrete dense thud + grit
 var n_stone=int(rate*.21)
 var s_stone=PackedInt32Array()
 s_stone.resize(n_stone)
 lp=.0
 for i in n_stone:
  var t=float(i)/rate
  var low=sin(TAU*(104.+46.*exp(-t*55.))*t)*exp(-t*29.)*.72
  var grit=rng.randf_range(-1.,1.)*exp(-t*48.)
  lp=lerpf(lp,grit,.52)
  var snap=sin(TAU*1120.*t)*exp(-t*90.)*.22
  s_stone[i]=int(clampf((low+lp*.44+snap)*.92,-1.,1.)*32767.)
 bank["melee_stone"]=_make_pcm_wav(s_stone,rate)

 # 7. Soft / plastic / upholstery muted pat
 var n_soft=int(rate*.16)
 var s_soft=PackedInt32Array()
 s_soft.resize(n_soft)
 lp=.0
 for i in n_soft:
  var t=float(i)/rate
  var env=exp(-t*32.)*(1.-exp(-t*210.))
  var puff=rng.randf_range(-1.,1.)*exp(-t*38.)
  lp=lerpf(lp,puff,.16)
  var body=sin(TAU*(152.-38.*t*4.)*t)*env*.54
  s_soft[i]=int(clampf((body+lp*.56)*.88,-1.,1.)*32767.)
 bank["melee_soft"]=_make_pcm_wav(s_soft,rate)

 # 8. Peaceful startled NPC breath / rustle
 var n_react=int(rate*.18)
 var s_react=PackedInt32Array()
 s_react.resize(n_react)
 lp=.0
 lp2=.0
 for i in n_react:
  var t=float(i)/rate
  var u=float(i)/maxf(1.,float(n_react-1))
  var env=sin(u*PI)*exp(-t*8.)
  var noise=rng.randf_range(-1.,1.)
  lp=lerpf(lp,noise,.28)
  lp2=lerpf(lp2,lp,.09)
  var breath=(lp-lp2)*1.65
  var tone=sin(TAU*(310.-70.*u)*t)*.18
  s_react[i]=int(clampf((breath+tone)*env*.58,-1.,1.)*32767.)
 bank["melee_react"]=_make_pcm_wav(s_react,rate)
func levels():
 AudioServer.set_bus_mute(0,muted)
 AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.001,master)))
# --- flight stage / PA facade (used by harbour_flight.gd and tests) ----------
func flight_event(tag:String,db:float=0.,pitch:float=1.0):
 if flight_audio!=null:flight_audio.cue(tag,db,pitch)
func flight_end():
 if flight_audio!=null:flight_audio.stop()
 if voice!=null:voice.stop()
func pa_speaking()->bool:
 return voice!=null and voice.speaking()
func pa_toggle()->bool:
 if voice==null:return false
 return voice.toggle_mute()
func pa_play(id:String,hall):
 if voice!=null:voice.debug_play(id,hall)
func cue(tag:String,volume=0.,pitch=1.):
 if not awake or muted or not bank.has(tag):return
 if terminal_quiet_rail and tag in RAIL_EVENTS:return
 last_cues.append({"tag":tag,"volume":volume,"pitch":pitch,"msec":Time.get_ticks_msec()})
 if last_cues.size()>24:last_cues.pop_front()
 var p=fx[index%fx.size()]
 index+=1
 p.stream=bank[tag]
 p.stream_paused=false
 p.set_meta("event",tag)
 p.pitch_scale=pitch
 p.volume_db=volume+{"step0":-16,"step1":-16,"step2":-16,"step3":-16,"step4":-16,"pulse":-9,"ping":-15,"chime":-13,"rail":-13,"rollin":-10,"takeoff":-11,"screenopen":-12,"screenclose":-14,"fastclose":-14,"bendrail":-6,"bough":-5,"crumple":-4,"kerb":-6,"click":-16,"door":-11,"bonk":-7,"ticket":-11,"hornship":-12,"horn":-14,"melee_swing":-11,"melee_flesh":-6,"melee_glass":-7,"melee_metal":-7,"melee_wood":-6,"melee_stone":-6,"melee_soft":-8,"melee_react":-12}.get(tag,-12)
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

func hush_rail():
 # A flight must not later resume an in-car announcement or railway cue.
 for p in fx:
  if p.get_meta("event","") in RAIL_EVENTS:
   p.stop()
   p.stream_paused=false
   p.set_meta("event","")
 if pa!=null:
  pa.stop()
  pa.stream=null
 last_stop=-2

func leave_station():
 terminal_quiet_rail=false
 terminal_sector=""
 sector_cd=0.
 rail_pause(false)
 if pa!=null:
  pa.stop()
  pa.stream=null
 if voice!=null:voice.stop()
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
 if power>.0001 and not p.playing:
  if p.stream==null and key in TERMINAL_BEDS:
   var ogg=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://audio/"+key+".hkd"))
   if ogg==null:return
   ogg.loop=true
   p.stream=ogg
  if key in TERMINAL_BEDS:p.play(fposmod(Time.get_ticks_msec()*.001,p.stream.get_length()))
  else:p.play()
 p.pitch_scale=speed
 p.volume_linear=lerpf(p.volume_linear,power,1.-exp(-dt*3.8))
 if power<.0001 and p.volume_linear<.001 and p.playing:p.stop()
func probe_environment(g,p:Vector3,body_pos:Vector3,indoor:bool,showers:float):
 if indoor or g.city==null:
  coast_target=.0
  cover_target=.0
  tram_target=.0
  return
 var city=g.city
 var shore=.0
 if not city.is_land(p.x,p.z):shore=1.
 else:
  var dirs=[Vector2(1.,0.),Vector2(-1.,0.),Vector2(0.,1.),Vector2(0.,-1.),Vector2(.7071,.7071),Vector2(-.7071,.7071),Vector2(.7071,-.7071),Vector2(-.7071,-.7071)]
  for r_idx in 4:
   var rad=[10.,26.,55.,108.][r_idx]
   var hit_sea=false
   for d in dirs:
    if not city.is_land(p.x+d.x*rad,p.z+d.y*rad):
     hit_sea=true
     break
   if hit_sea:
    shore=[.92,.72,.45,.22][r_idx]
    break
 var fallback_water=clampf(1.-absf(p.z-512.)/953.,0.,1.)
 if p.x>1900.:fallback_water=clampf(1.-absf(p.z-36.)/715.,0.,1.)
 var alt_wave=clampf(1.-maxf(.0,p.y-8.)/125.,.12,1.)
 coast_target=maxf(shore,fallback_water*.32)*alt_wave
 var sheltered=.0
 if showers>.01:
  var deck=city.region.upper(body_pos.x,body_pos.z)
  if deck>body_pos.y+2.1:sheltered=1.
  elif g.get_world_3d()!=null:
   overhead_ray.from=body_pos+Vector3.UP*1.65
   overhead_ray.to=body_pos+Vector3.UP*11.5
   overhead_ray.collision_mask=1
   overhead_ray.hit_from_inside=false
   if not g.get_world_3d().direct_space_state.intersect_ray(overhead_ray).is_empty():
    sheltered=1.
 cover_target=sheltered
 var best_tram_ds=58.*58.
 var best_tram_v=.0
 if g.cars!=null:
  for mv in g.cars.moving:
   if mv.t==8 and is_instance_valid(mv.node):
    var ds=mv.node.position.distance_squared_to(body_pos)
    if ds<best_tram_ds:
     best_tram_ds=ds
     best_tram_v=absf(mv.get("speed",.0))
 if best_tram_ds<58.*58.:
  tram_target=1.-sqrt(best_tram_ds)/58.
  tram_pace=clampf(best_tram_v/7.5,.15,1.)
 elif body_pos.z>580. and body_pos.z<1760. and body_pos.x>-3200. and body_pos.x<5200. and absf(body_pos.y-city.ground(body_pos.x,body_pos.z))<3.5:
  tram_target=.16
  tram_pace=.25
 else:
  tram_target=.0

func terminal_mix(g,dt,level):
 var t=g.explore.interior if g.explore.current==7 and g.explore.ride_id<0 else null
 if not is_instance_valid(t) or not t.has_method("terminal_zone"):
  sector_cd=0.
  terminal_sector=""
 elif g.flying_hkg() or t.public_hall.riding or t.public_hall.remote or t.apm.active:
  sector_cd=0.
  terminal_sector="outside"
 else:
  sector_cd-=dt
  if sector_cd<=0. or terminal_sector=="outside":
   sector_cd=.12
   var z=t.terminal_zone()
   if z=="station" and not t.t2_here():terminal_sector=""
   elif z in ["takeoff","jetway","bus_seat","remote_return","remote_door","remote_cabin","apm"]:terminal_sector="outside"
   elif z in ["lounge","wc","sky","sky_entry","bridge"]:terminal_sector="quiet"
   elif z in ["check","bag","control","t2guard"]:terminal_sector="check"
   elif t.below():terminal_sector="arrival"
   else:terminal_sector="gate"
 var isolate=terminal_sector!=""
 if isolate and not terminal_quiet_rail:hush_rail()
 terminal_quiet_rail=isolate
 if g.flying_hkg():return
 var gains=Vector3.ZERO
 match terminal_sector:
  "check":gains=Vector3(.31,.36,0.)
  "arrival":gains=Vector3(.27,.24,.16)
  "quiet":gains=Vector3(.115,0.,.065)
  "gate":gains=Vector3(.14,0.,.27)
 if pa_speaking():level*=.65
 for i in 3:blend(TERMINAL_BEDS[i],level*gains[i],dt)

func tick(g,dt):
 if not awake:return
 var driving=g.cars.driving
 var indoor=g.explore.current>=0 and g.explore.ride_id!=4
 var ride=g.explore.ride_id
 var speed=absf(g.cars.speed)
 var p=g.cam.position
 var body_pos=g.player.position if g.player!=null else p
 var showers=g.air.showers
 env_probe_cd-=dt
 if env_probe_cd<=.0:
  env_probe_cd=.18
  probe_environment(g,p,body_pos,indoor,showers)
 coast_mix=lerpf(coast_mix,coast_target,1.-exp(-dt*2.8))
 cover_mix=lerpf(cover_mix,cover_target,1.-exp(-dt*5.4))
 tram_mix=lerpf(tram_mix,tram_target,1.-exp(-dt*3.4))
 var water=coast_mix
 var elev=maxf(.0,p.y)
 var altitude_calm=1.-.76*smoothstep(38.,245.,elev)
 var peak_breeze=smoothstep(95.,320.,elev)*.115
 var amb=clampf(ambience_gain,.0,1.5)
 var free=g.panel==""
 var factor=1. if free else .53
 if voice!=null and voice.speaking():factor*=.72
 terminal_mix(g,dt,factor*amb)
 spatial.tick(self,g,dt,factor*amb)
 if g.flying_hkg():
  var tr=g.explore.interior.trip
  for key in loops:
   if key not in ["turbofan","slipstream","pavement"]:blend(key,.0,dt)
  rail_pause(true)
  hush_rail()
  # Layered flight stage: fan/core spool, slipstream, runway rumble, cabin bed,
  # reverse wash and brake squeal are driven by the telemetry of harbour_flight.
  if flight_audio!=null:flight_audio.tick(g,tr,dt)
  if voice!=null:voice.tick(g,dt)
  return
 for key in ["turbofan","slipstream","pavement"]:blend(key,.0,dt)
 if flight_audio!=null:flight_audio.tick(g,null,dt)
 if voice!=null:voice.tick(g,dt)
 foot_signal(g,dt,body_pos+Vector3.UP*1.34,free and not indoor and ride<0,driving)
 var hsr=indoor and not terminal_quiet_rail and g.explore.wek_zone=="cabin"
 rail_pause((ride==0 or g.explore.current==7 or hsr) and not free)
 var speed_on_rail=clampf(g.explore.rail.speed,.0,1.) if ride==0 and g.explore.rail!=null else .0
 if hsr:speed_on_rail=g.explore.wek_speed
 var speaking=pa.playing and not pa.stream_paused and ride==0
 speech_gain=lerpf(speech_gain,.389 if speaking else 1.,1.-exp(-dt*(17.7 if speaking else 2.991)))
 var bed_gain=speech_gain*factor*amb
 var room=g.explore.suites.name_key if indoor else ""
 var hall=room in ["xiquopera","planetarium"]
 var scene_level=factor*amb*(.0 if radio_on else 1.)
 blend("orbit",scene_level*(.32 if ride==5 else .232) if room=="planetarium" else .0,dt)
 blend("salon",scene_level*.157 if room=="hotelcourt" else .0,dt)
 blend("strings",scene_level*(.337 if ride==5 else .218) if room=="xiquopera" else .0,dt)
 blend("street",(.0 if hall or terminal_quiet_rail else .013 if indoor and g.explore.current==7 else .076 if indoor else .108 if ride==1 else .318*altitude_calm)*factor*amb,dt)
 var rain_muffle=lerpf(1.,.46,cover_mix) if not indoor and not driving else 1.
 var rain_pitch=lerpf(.991-showers*.049,.845,cover_mix if not indoor else .0)
 blend("rain",showers*factor*amb*(.0 if hall else .067 if indoor else (.18 if driving and g.first else .346*rain_muffle)),dt,rain_pitch)
 blend("indoor",.169*factor*amb if indoor and not hall and g.explore.current in [0,1,2,3,4,6] else .0,dt)
 blend("liner",(.035+.353*sqrt(speed_on_rail))*bed_gain if ride==0 or hsr else .0,dt,.696+.564*speed_on_rail)
 var wave_gain=.427 if ride==1 else ((.305*water+peak_breeze) if not indoor else 0.)
 blend("wave",wave_gain*factor*amb,dt,.78 if water<.15 and peak_breeze>.02 else 1.)
 blend("tunnel",(.128+.327*speed_on_rail)*bed_gain if ride==0 or hsr else .0 if g.explore.current==7 else .269*amb if ride==3 else 0.,dt,.897+.114*speed_on_rail if ride==0 or hsr else 1.)
 var electric=driving and g.cars.type_id==8
 var car_rail=clampf(speed/6.21,.0,1.728)
 var corridor_rail=.052*tram_mix*factor*amb if not indoor and not electric and ride<0 else .0
 blend("steelrail",factor*(.028+.347*sqrt(minf(1.,car_rail))) if electric else corridor_rail,dt,clampf(car_rail,.475,1.728) if electric else (.58+.28*tram_pace))
 blend("engine",((.234+.16*minf(1.,speed/24.))*factor if driving and not electric else .098 if ride==1 else 0.),dt,g.cars.gears.pitch if driving else .791)
 blend("radio",.284*speech_gain if radio_on else .121 if g.panel=="title" else 0.,dt)
 timer-=dt
 if timer<0.:
  if not indoor and water>.38 and free:cue("hornship",-15.,randf_range(.87,1.04))
  timer=randf_range(34.,54.)

func foot_signal(g,dt:float,eye:Vector3,active_now:bool,driving:bool):
 if not active_now or muted or ambience_gain<=.001:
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
 kerb.volume_db=linear_to_db(clampf(ambience_gain,.001,1.5))+(-9. if driving else -2.8)+(1.7 if clip=="wait" else .0)+clampf(g.cars.moving.size()*.062,.0,1.6)
 if clip!=kerb_track or not kerb.playing:
  kerb_track=clip
  kerb.stream=bank[clip]
  kerb.play(fposmod(state-26.67,kerb.stream.get_length()) if clip=="late" else .0)

func quiet():
 if is_instance_valid(spatial.motor):spatial.shutdown()
 awake=false
 if flight_audio!=null:
  flight_audio.shutdown()
  flight_audio=null
 if voice!=null:
  voice.shutdown()
  voice=null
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
