extends Node
# Instrumented local play-through. Only entered by explicit development flags.
var game
var done=0
var errors=[]
var shot=0
var mode=""
func check(cond,label,detail=""):
 done+=1
 if not cond:
  errors.append(label)
  print("FAIL ",label," ",str(detail))
 else:print("PASS ",label," ",str(detail))

func frames(n=2):
 for i in n:await get_tree().physics_frame
 if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw

func tap(k:Key):
 var event=InputEventKey.new()
 event.keycode=k
 event.physical_keycode=k
 event.pressed=true
 game._input(event)
 event.pressed=false
 game._input(event)

func mouseclick(pos:Vector2,btn:int=1):
 var ev=InputEventMouseButton.new()
 ev.position=pos
 ev.button_index=btn
 ev.pressed=true
 game._input(ev)
 ev.pressed=false
 game._input(ev)

func run(g):
 game=g
 if g.debug_args.has("--test") and g.debug_args.has("--endurance"):
  await endurance(g)
  return
 if g.debug_args.has("--capture"):
  if g.debug_args.has("--graphics"):await test_graphics(g)
  elif g.debug_args.has("--route"):await release_route(g)
  else:await shoot(g)
  return
 tap(KEY_ENTER)
 check(g.started and g.panel=="","title accept")
 await frames(4)
 g.set_physics_process(false)
 g.set_process(false)
 var c=g.cars
 var e=g.explore
 var p=g.player
 var scene=g.scenery
 var district=g.city
 check(district.is_land(p.position.x,p.position.z),"dry spawn",p.position)
 check(c.parked.size()>0 and c.people.size()>0,"nearby traffic + pedestrians",[c.parked.size(),c.moving.size(),c.people.size()])
 check(district.traffic.size()>10000 and district.stops.size()==108 and district.metro.codes.size()==98,"network")
 await check_walkbook(g)
 var distant=g.bank.mats.ground.get_shader_parameter("far_plot")
 check(distant is Texture2D and distant.get_width()==6144 and distant.get_height()==3456 and g.bank.mats.ground.get_shader_parameter("districts")==true,"far field mapped roads")
 var initial=p.position
 g.yaw=.0
 for i in 42:g.walking(1./60,Vector2(0,-1),false)
 var w=p.position.distance_to(initial)
 check(w>.45,"walk",w)
 var at=p.position
 for i in 45:g.walking(1./60,Vector2(0,-1),true)
 check(p.position.distance_to(at)>w,"sprint",p.position.distance_to(at))
 g.jump_buffer=.16
 var maxh=p.position.y
 for i in 80:
  g.walking(1./60,Vector2.ZERO,false)
  maxh=maxf(maxh,p.position.y)
 check(maxh>.92 and g.grounded and p.position.y<.2,"jump and land",maxh)
 g.warp(-841.62,1013.81,1.62)
 await frames(3)
 var return_to_car=p.position
 var near=c.near_car(p.position)
 check(near!=null,"free car at spawn",near.t if near!=null else p.position)
 if near!=null:
  g.f_key()
  await frames()
  for step in 600:
   if not g.boarding.busy:break
   g.clocked(1./60.)
  check(c.driving,"board")
  var prev=p.position
  for i in 80:c.drive(1./60,1.,.18,false)
  var s=c.speed
  check(p.position.distance_to(prev)>.8,"accelerate", [p.position.distance_to(prev),s,c.yaw])
  for i in 90:c.drive(1./60,0.,0.,true)
  check(absf(c.speed)<.05,"brake")
  g.f_key()
  for step in 600:
   if not g.boarding.busy:break
   g.clocked(1./60.)
  check(!c.driving,"leave",p.position)
  return_to_car=p.position
 else:g.warp(-830,1010,1.)
 if c.driving:c.leave(true)
 var ecount=0
 for row in district.stops:
  ecount+=int(district.is_land(row[4],row[5]))
 check(ecount==district.stops.size(),"all landings",ecount)
 for i in range(0,g.arrival.size()):
  var t=g.arrival[i]
  check(district.is_land(t[2],t[3]),"map arrival "+str(i),t[0])
 var entrances=0
 var candidates=[]
 for k in district.neighbors(initial,2):
  for item in district.buildings.get(k,{}).get("s",[]):
   if item[3]<4.:continue
   var xx=item[0]+sin(item[2])*1.96
   var zz=item[1]+cos(item[2])*1.96
   var q=district.grounded(xx,zz)
   if not district.is_land(xx,zz):continue
   e.probe(q,true)
   if e.door!=null:
    entrances+=1
    if candidates.size()<12:candidates.append([q,item])
 check(entrances>30,"accessible wall prompts in Central sample",entrances)
 if not candidates.is_empty():
  var pos=candidates[0][0]
  g.warp(pos.x,pos.z,1.)
  await frames()
  e.interact()
  await frames(2)
  check(e.current>=0,"street entrance",e.room_name)
  e.leave()
  await frames(1)
  check(p.position.distance_to(pos)<.1 and e.current<0,"same street on exit",p.position)
 for i in range(7):
  e.enter(i,"Smoke")
  await frames(1)
  check(e.current==i and e.room.get_child_count()>2 and c.can_fit(p.position,.38),"interior "+str(i),e.room.get_child_count())
  for j in range(5):g.walking(1./60,Vector2(0,-1),false)
  if i in [0,1,6]:
   tap(KEY_Q)
   e.tick(.114)
   check(e.ride_id==(4 if i==1 else 5) and not g.avatar.visible,"interior activity "+str(i))
   if i==1:
    check(g.cam.position.y>21. and g.city.visible and not g.air.indoors,"open-air terrace")
    tap(KEY_T)
    check(not g.air.indoors and g.air.water.visible,"terrace light change")
   tap(KEY_Q)
   check(e.current==i and e.ride_id<0 and g.air.indoors,"return to room "+str(i))
  e.leave()
 var s=district.stops[1]
 g.warp(s[4],s[5],.0)
 await frames(2)
 e.interact()
 await frames(2)
 g.update_camera(.016)
 check(g.cam.position.z<60.7 and g.cam.position.z>p.position.z and p.position.z>54. and g.avatar.visible,"street landing to ticket hall",g.cam.position)
 check(e.current==7,"platform",e.label())
 check(e.station_panels==22,"station-specific platform signs",e.station_panels)
 e.interact()
 check(g.panel=="rail","route board")
 e.start_rail(0)
 check(e.ride_id==0 and e.destination==0,"railcar")
 check(e.station_panels==1 and e.room.get_child_count()>=15,"railcar interior and destination")
 for person in e.room.get_children():
  if person.has_method("animate") and person.sitting:
   print("RIDER ",person.position,"   ",person.base.y)
   break
 e.tick(.1)
 await frames(2)
 e.finish_ride()
 for tick0 in 600:
  if not g.boarding.busy:break
  g.clocked(1./60.)
 check(e.current==7 and e.stop==0 and e.ride_id<0 and e.interior.at_platform(),"train arrival",p.position)
 e.metro.surface(e)
 check(e.current<0 and p.position.distance_to(e.back_position)<.15,"walk out after arrival",p.position)
 await frames()
 s=district.stops[17]
 g.warp(s[4],s[5],.0)
 e.interact()
 check(g.panel=="ferry","pier")
 e.start_ferry(16)
 e.tick(1.)
 check(e.ride_id==1 and e.vessel!=null,"ship")
 tap(KEY_V)
 e.tick(.7)
 check(e.deck_view and g.cam.position.distance_to(e.vessel.position)<16.,"on ferry deck",g.cam.position)
 tap(KEY_V)
 e.tick(.2)
 check(not e.deck_view and g.cam.position.distance_to(e.vessel.position)>30.,"boat orbit")
 e.finish_ride()
 check(p.position.z>898.,"ferry arrival",p.position)
 for i in 4:
  for j in range(i+1,4):
   var route=scene.boat_route(i,j)
   var n=0
   for m in range(100):
    var v=route.sample_baked(m*.01*route.get_baked_length(),true)
    if district.is_land(v.x,v.z):n+=1
   check(n==0,"open water "+str(i)+" > "+str(j),n)
 for i in range(20,26,2):
  s=district.stops[i]
  g.warp(s[4],s[5],s[3])
  if not c.driving:c.enter(1,p.position,s[3])
  e.interact()
  check(e.ride_id==3,"vehicle tunnel "+str(i))
  if e.ride_id>=0:e.finish_ride()
  check(p.position.z<0. and c.driving,"tunnel landing",p.position)
  c.leave(true)
 g.warp(-835,1039.,0.)
 e.interact()
 check(e.ride_id==2,"ride the wheel")
 if e.ride_id==2:e.tick(18.);e.finish_ride()
 g.warp(-822.,1010.,.0)
 g.camera_reset=true
 g.pitch=0.
 g.update_camera(.016)
 await frames()
 g.arcade.begin()
 await frames(3)
 check(g.arcade.targets.is_empty() and g.arcade.rays.is_empty() and g.arcade.flash==null and g.melee!=null,"peaceful melee ready")
 var swings=g.melee.swing_count
 g.melee.trigger(1.)
 for i in 10:g.melee.tick(.05)
 check(g.melee.swing_count==swings+1 and not g.melee.active,"peaceful swing completes",g.melee.swing_count)
 g.clear_targets()
 e.souvenirs={"z7":"九窯","a1":"海岸書屋"}
 g.save_progress()
 e.souvenirs["q2"]="ORBIT"
 var save_at=p.position
 g.visit(5)
 g.load_progression()
 check(save_at.distance_to(p.position)<.2,"save and restore")
 check(e.souvenirs.keys()==["z7","a1"],"F9 discards unsaved stamps")
 var probes="user://qa_progress_"+str(OS.get_process_id())+".json"
 var test_save=g.state_data()
 # The 0.1.1 disk format does not carry the new visual options.
 var legacy=test_save.duplicate(true)
 legacy.time=3
 legacy.erase("stamps")
 legacy.erase("mist")
 legacy.erase("golden")
 legacy.erase("paint_id")
 var reference_save=g.last_save
 check(g.write_progress(probes,legacy) and not g.read_progress(probes).has("mist") and not g.read_progress(probes).has("paint_id"),"0.1.1 disk schema accepted")
 g.last_save=g.read_progress(probes)
 g.visit(5)
 g.load_progression()
 check(e.souvenirs.is_empty(),"legacy save without album")
 check(g.air.clock_id==1,"resume old night save at dusk")
 check(save_at.distance_to(p.position)<.2 and g.visited==legacy.places and g.state_data().has("mist") and g.state_data().has("paint_id"),"legacy checkpoint upgraded on resave")
 g.last_save=reference_save
 # Write and reload the same state an outdoor walk will generate. A
 # partially corrupt file must not inject arbitrary non-booleans as a look.
 var new_setting=test_save.duplicate(true)
 new_setting.time=1
 new_setting.weather=0
 new_setting.mist=2
 new_setting.golden=true
 check(g.write_progress(probes,new_setting) and g.read_progress(probes).golden,"F4 save to disk")
 g.last_save=g.read_progress(probes)
 g.load_progression()
 check(e.souvenirs.keys()==["z7","a1"],"preserve stamp order after disk reload")
 check(g.lens_controls.golden and g.lens_controls.in_sun(g) and g.air.vapour.mist==2 and g.lens_controls.values==[-1,3,1,1],"F9 restores F4 from disk")
 new_setting.golden="yes"
 check(not g.write_progress(probes,new_setting) and g.read_progress(probes).golden==true,"reject damaged lighting setting")
 var old_020=test_save.duplicate(true)
 old_020.erase("golden")
 old_020.mist=1
 check(g.write_progress(probes,old_020) and not g.read_progress(probes).has("golden"),"0.2.0 save remains readable")
 g.last_save=g.read_progress(probes)
 g.load_progression()
 check(not g.lens_controls.golden and g.lens_controls.values==[0,0,0,0] and g.air.vapour.mist==1,"legacy light fallback")
 g.last_save=reference_save

 test_save.weather=2
 check(g.write_progress(probes,test_save) and g.read_progress(probes).get("weather",-1)==2,"save file round trip")
 var after=test_save.duplicate(true)
 after.district="中环海滨"
 after.weather=1
 check(g.write_progress(probes,after) and g.read_progress(probes).get("weather",-1)==1 and g.read_progress(probes).get("district","")=="中环海滨","save rotation with CJK")
 var fault=FileAccess.open(probes,FileAccess.WRITE)
 if fault:
  fault.store_string('{"x":')
  fault.close()
 check(g.read_progress(probes).get("weather",-1)==2,"interrupted save fallback")
 check(g.write_progress(probes,after) and g.read_progress(probes).get("weather",-1)==1,"recovery after interrupted save")
 check(not g.write_progress(probes,{"v":1,"x":0,"z":"bad"}) and g.read_progress(probes).get("weather",-1)==1,"reject malformed save")
 # Power loss between rotating the main file and promoting the staged save.
 var disk=ProjectSettings.globalize_path(probes)
 check(DirAccess.rename_absolute(disk,disk+".new")==OK,"stage interrupted promotion")
 check(not g.write_progress(probes,{"v":1,"x":0,"z":"bad"}) and g.read_progress(probes).get("weather")==1,"failed retry preserves pending checkpoint")
 check(g.write_progress(probes,test_save) and g.read_slot(probes).get("weather")==2 and g.read_slot(probes+".bak").get("weather")==1,"rotate recovered checkpoint")
 for suffix in ["",".new",".bak",".writing"]:
  if FileAccess.file_exists(probes+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(probes+suffix))
 tap(KEY_F1)
 check(g.panel=="help","help from play")
 tap(KEY_F1)
 check(g.panel=="","return to play")
 tap(KEY_ESCAPE)
 check(g.panel=="pause","pause key")
 tap(KEY_ESCAPE)
 tap(KEY_V)
 g.update_camera(.02)
 check(g.first and not g.avatar.visible and not g.shadow.visible,"first person clear")
 tap(KEY_V)
 g.update_camera(.02)
 check(not g.first and g.avatar.visible,"third person restored")
 tap(KEY_Y)
 check(g.air.weather==1 and g.air.rain.visible,"light rain")
 tap(KEY_Y)
 check(g.air.weather==2 and g.air.showers>.91,"downpour")
 c.tick(.016,p.position)
 var shelter=0
 for bystander in c.people:
  if bystander.m.cover and bystander.m.cover.visible:shelter+=1
 check(shelter==c.people.size() and shelter>0,"crowd adapts to rain",shelter)
 tap(KEY_Y)
 check(g.air.weather==0 and not g.air.rain.visible,"dry weather")
 c.tick(.016,p.position)
 shelter=0
 for bystander in c.people:
  if bystander.m.cover and bystander.m.cover.visible:shelter+=1
 check(shelter==0,"umbrellas put away")
 tap(KEY_P)
 check(g.free_cam,"photo mode")
 tap(KEY_F8)
 check(g.timing.active,"frame timings on")
 # A deterministic 10 ms interval, with one visible 51 ms interruption.
 var wall=100000000
 g.timing.sample(wall)
 for sample_i in 124:
  wall+=51000 if sample_i==2 else 10000
  g.timing.sample(wall)
 check(g.timing.count>90 and g.timing.delayed==1 and absf(g.timing.p99-10.)<.01 and absf(g.timing.worst-51.)<.01,"frame percentile and count")
 g.timing.sample(wall+8000000)
 g.timing.sample(wall+8250000)
 check(g.timing.worst<=8000. and g.timing.count==2,"frame history expiry")
 tap(KEY_F8)
 check(not g.timing.active and g.timing.filled==0,"frame timings off")
 tap(KEY_P)
 check(not g.free_cam,"leave photo mode")
 var where=p.position
 var scaler_view=g.get_viewport()
 var default_pixel_scale=scaler_view.scaling_3d_scale
 check(g.air.scaler==0 and not g.air.rayglass.enabled,"default to tier scale and standard glass")
 if DisplayServer.get_name()=="headless":
  tap(KEY_F6)
  check(not g.air.rayglass.enabled and not g.air.rayglass.preparing,"unsupported ray device safe fallback")
 tap(KEY_F7)
 check(g.air.scaler==1 and is_equal_approx(scaler_view.scaling_3d_scale,1.25),"supersampling mode")
 g.hud.opt(1,1)
 check(g.air.scaler==2 and is_equal_approx(scaler_view.scaling_3d_scale,.8),"temporal 80 percent")
 tap(KEY_F7)
 check(g.air.scaler==3 and absf(scaler_view.scaling_3d_scale-.66667)<.0001,"temporal 67 percent")
 tap(KEY_F7)
 check(g.air.scaler==0 and is_equal_approx(scaler_view.scaling_3d_scale,default_pixel_scale),"restore resolution")
 var before_clock=g.air.clock_id
 g.air.set_weather(1)
 g.change_time(3,false)
 var prev_save=g.state_data()
 tap(KEY_F2)
 check(g.free_cam and g.locations.active() and g.avatar.visible,"waterfront portrait entry")
 check(g.locations.leaning and not g.avatar.sling.pack.visible,"relaxed shoulder")
 check(g.quality==0 or g.cam.attributes!=null,"portrait depth of field")
 check(g.air.clock_id==1 and g.air.weather==0,"gold light default for first view")
 check(g.state_data()==prev_save,"autosave retains pre-tour state")
 check(g.air.vapour.mist==1, "default harbour mist")
 var harbour_wind=g.air.vapour
 var vapor_start=harbour_wind.current(.0)
 var vapor_near=harbour_wind.current(45.)
 var vapor_end=harbour_wind.current(372.)
 check(vapor_start.distance_to(vapor_end)<.00001 and vapor_start.distance_to(vapor_near)>5.,"marine flow wraps without a jump")
 var time_before_breeze=harbour_wind.drift_clock
 harbour_wind.wind(.45)
 check(harbour_wind.advection.distance_to(harbour_wind.current(time_before_breeze))>.002,"mist is in motion")
 var palette=g.lens_controls
 var ev=g.air.env.tonemap_exposure
 var amount=g.air.env.fog_density
 var glow=harbour_wind.shafts.get_shader_parameter("power")
 tap(KEY_F3)
 check(palette.shown and palette.choice==0,"lens trims open on exposure")
 tap(KEY_RIGHT)
 check(absf(g.air.env.tonemap_exposure-ev*pow(2.,1./6.))<.0001,"exposure is one sixth of a stop")
 tap(KEY_DOWN)
 tap(KEY_RIGHT)
 check(is_equal_approx(g.vignette.material.get_shader_parameter("balance"),.125),"warmer white balance")
 tap(KEY_DOWN)
 tap(KEY_RIGHT)
 check(absf(g.air.env.fog_density/amount-1.1)<.0001,"independent sea haze")
 tap(KEY_DOWN)
 tap(KEY_LEFT)
 check(absf(harbour_wind.shafts.get_shader_parameter("power")/glow-.9)<.0001,"independent shafts")
 for again in 16:tap(KEY_RIGHT)
 check(palette.values[3]==10 and absf(harbour_wind.shafts.get_shader_parameter("power")-2.*glow)<.0001,"bounded optical response")
 tap(KEY_K)
 tap(KEY_K)
 tap(KEY_K)
 check(absf(harbour_wind.shafts.get_shader_parameter("power")-2.*glow)<.0001 and absf(g.air.env.tonemap_exposure-ev*pow(2.,1./6.))<.0001,"preset changes preserve optical trims")
 check(g.state_data()==prev_save,"lens trims do not change the save")
 tap(KEY_BACKSPACE)
 check(palette.values==[0,0,0,0] and is_zero_approx(g.vignette.material.get_shader_parameter("balance")) and is_equal_approx(g.air.env.tonemap_exposure,ev) and is_equal_approx(g.air.env.fog_density,amount),"reset optical trims")
 tap(KEY_ESCAPE)
 check(g.free_cam and not palette.shown,"Esc closes the optical panel first")
 # Compare the one-touch gameplay look to its original F3 settings.
 tap(KEY_F4)
 check(palette.golden and palette.values==[-1,3,1,1],"F4 selects the warm print")
 check(g.air.vapour.mist==2 and g.air.weather==0 and g.air.clock_id==1,"F4 sun and weather")
 check(is_equal_approx(g.air.env.tonemap_exposure,.845*pow(2.,-1./6.)) and is_equal_approx(g.vignette.material.get_shader_parameter("balance"),.375),"F4 colour and exposure")
 check(absf(g.air.env.fog_density-.0001804)<.0000002 and is_equal_approx(g.air.vapour.shafts.get_shader_parameter("power"),.5291),"F4 scattering and haze")
 var warm_record=g.state_data()
 check(warm_record.golden and warm_record.mist==2 and warm_record.time==prev_save.time and warm_record.weather==prev_save.weather,"F4 saved light leaves pre-tour clock and weather intact")
 tap(KEY_F3)
 tap(KEY_RIGHT)
 check(palette.tweaked and palette.values!=palette.LATE_SUN,"temporary trim over a warm print")
 tap(KEY_BACKSPACE)
 check(not palette.tweaked and palette.values==palette.LATE_SUN,"restore the active print")
 tap(KEY_F3)
 g.change_time(2,false)
 check(g.air.clock_id==1 and palette.golden and palette.values==palette.LATE_SUN and is_equal_approx(g.air.compensation,-1./6.),"sunset lock retains warm exposure")
 g.change_time(1,false)
 check(palette.values==palette.LATE_SUN and palette.applied,"warm sun on return")
 tap(KEY_F4)
 check(not palette.golden and palette.values==palette.NORMAL and g.state_data()==prev_save,"F4 returns to natural haze")

 var rail_before=g.cam.transform
 var rail_zoom=g.photo_fov
 tap(KEY_C)
 for n in 80:g.update_camera(.05)
 check(palette.tracking and g.cam.position.distance_to(rail_before.origin)>.083 and g.photo_fov>rail_zoom,"waterfront camera travel")
 var paused_view=g.cam.transform
 var caught_drift=harbour_wind.drift_clock
 tap(KEY_SPACE)
 g._process(.06)
 g.update_camera(.05)
 check(g.cam.transform.is_equal_approx(paused_view),"hold also pauses camera travel")
 check(not g.locations.live and is_equal_approx(harbour_wind.drift_clock,caught_drift),"photo hold locks cloud travel")
 tap(KEY_SPACE)
 g._process(.06)
 check(g.locations.live and harbour_wind.drift_clock>caught_drift,"release photo hold restarts wind")
 for n in 560:g.update_camera(.05)
 check(g.cam.position.distance_to(rail_before.origin)<.001 and absf(g.photo_fov-rail_zoom)<.001,"smooth loop returns to exact framing")
 tap(KEY_C)
 check(not palette.tracking,"camera track off")
 var reflected=g.air.reflected
 g.air.update_mirror(true)
 check(reflected.physics_interpolation_mode==Node.PHYSICS_INTERPOLATION_MODE_OFF,"one sample per seawater frame")
 if g.quality>0:
  check(absf(reflected.global_position.y+g.cam.global_position.y+3.84)<.01 and reflected.global_basis.z.bounce(Vector3.UP).is_equal_approx(g.cam.global_basis.z),"waterline camera sync")
  check(reflected.environment!=null and not reflected.environment.ssr_enabled and reflected.environment.tonemap_mode==g.air.env.tonemap_mode,"single sea reflection chain")
 var light1=g.air.vapour.shafts.get_shader_parameter("power")
 var fog1=g.air.env.fog_density
 tap(KEY_K)
 check(g.air.vapour.mist==2 and g.air.vapour.shafts.get_shader_parameter("power")>light1 and g.air.env.fog_density>fog1,"sunbeams intensify")
 check(g.state_data().mist==2 and g.state_data().x==prev_save.x,"persist light preference without moving player")
 tap(KEY_K)
 check(g.air.vapour.mist==0 and g.air.vapour.shafts.get_shader_parameter("power")<light1 and g.air.env.fog_density<fog1,"clear harbour")
 tap(KEY_K)
 check(g.air.vapour.mist==1 and g.state_data()==prev_save,"restore natural mist")
 g.hud.opt(7,-1)
 check(g.air.vapour.mist==0,"settings select clear")
 g.hud.opt(7,1)
 check(g.air.vapour.mist==1,"settings select light mist")
 for stop in g.locations.STOPS.size():
  if stop>0:tap(KEY_F2)
  if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
  g.clocked(.016)
  var take=g.locations.STOPS[stop]
  var expected=g.arrival[take[0]]
  if stop==1:
   check(not g.avatar.visible and g.cam.attributes==null,"vista clears depth of field")
  if stop==2:
   check(palette.available(g,2) and palette.available(g,3)==(g.quality>=1) and palette.available(g,1),"Central sunset controls match quality")
   check(g.air.clock_id==1 and g.air.vapour.sheet.visible==(g.quality>=1),"fixed sunset at Central")
  if stop==0:expected=[0,0,g.locations.seafront.footing().x,g.locations.seafront.footing().z]
  check(g.locations.index==stop and absf(g.cam.fov-take[7])<.2 and Vector2(p.position.x,p.position.z).distance_to(Vector2(expected[2],expected[3]))<.5,"tour stop "+str(stop+1),g.cam.position)
 tap(KEY_SPACE)
 check(not g.locations.live,"still traffic")
 tap(KEY_F2)
 check(g.locations.index==0,"wrap to the golden harbour")
 tap(KEY_F3)
 tap(KEY_RIGHT)
 tap(KEY_UP)
 tap(KEY_RIGHT)
 tap(KEY_C)
 tap(KEY_P)
 check(palette.values==[0,0,0,0] and not palette.tracking and not palette.shown and is_equal_approx(harbour_wind.beam_scale,1.) and is_zero_approx(g.air.compensation),"no camera overrides left on return to play")
 check(not g.free_cam and not g.locations.active() and p.position.distance_to(where)<.36,"return to original position")
 check(g.air.weather==1 and g.air.clock_id==1,"restored rain at sunset")
 tap(KEY_F4)
 check(palette.golden and palette.values==palette.LATE_SUN and not g.free_cam and g.air.clock_id==1 and g.air.weather==0,"F4 at street level")
 tap(KEY_F2)
 tap(KEY_ENTER)
 check(not g.free_cam and palette.in_sun(g) and g.state_data().golden and palette.values==palette.LATE_SUN,"continue walking with the same grade")
 tap(KEY_P)
 tap(KEY_F3)
 tap(KEY_LEFT)
 tap(KEY_P)
 check(palette.values==palette.LATE_SUN and not palette.shown and not palette.tweaked,"end a photo without clearing gameplay warm light")
 g.air.mode_inside(true)
 palette.follow_time(g)
 check(palette.golden and not palette.applied and palette.values==palette.NORMAL,"no film correction indoors")
 g.air.mode_inside(false)
 palette.follow_time(g)
 check(palette.golden and palette.applied and palette.values==palette.LATE_SUN,"warm correction outdoors")
 tap(KEY_F4)
 g.air.set_weather(1)
 g.change_time(3,false)
 g.warp(where.x,where.z,g.yaw)
 var prior_mist=g.air.vapour.mist
 tap(KEY_K)
 check(g.air.weather==1 and g.air.clock_id==1 and g.air.vapour.mist==posmod(prior_mist+1,3),"cycle sunset atmosphere without clearing weather")
 g.change_time(3,false)
 check(g.cam.attributes==null and g.avatar.sling.pack.visible,"tour restores game lens and clothing")
 for i in 5:
  tap(KEY_F2)
  if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
 tap(KEY_ENTER)
 check(not g.free_cam and not g.locations.active() and absf(p.position.x-g.arrival[21][2])<.37,"continue walk in Mong Kok")
 g.explore.probe(p.position,true)
 tap(KEY_E)
 var panels=g.scenery.architecture.doors
 var gate=panels.closest
 check(g.explore.crossing>.0 and gate!=null,"entrance detected")
 g.clocked(.102)
 check(gate!=null and gate.t>0. and gate.t<1.,"door starts opening")
 tap(KEY_ESCAPE)
 check(g.explore.crossing<=.0 and g.explore.current<0,"cancel doorway passage")
 g.update_camera(.016)
 tap(KEY_E)
 for i in 39:
  if g.explore.crossing<=.0:break
  g.clocked(1./60.)
 check(gate!=null and gate.t>.809,"doors separated")
 if gate!=null:
  # A headless server cannot read transforms back from a GPU buffer.
  var window=DisplayServer.get_name()!="headless"
  if window:await RenderingServer.frame_post_draw
  var lt=gate.left.get_instance_transform(gate.index) if window else gate.last_left
  var rt=gate.right.get_instance_transform(gate.index) if window else gate.last_right
  var width=(rt.origin-lt.origin).length()
  check(width>1.398 and width<1.719 and gate.tf.origin.distance_to((rt.origin+lt.origin)*.5)<.001,"sliding pane readback" if window else "sliding pane commands",width)
 check(g.explore.current==0,"Southwind Cafe doors")
 tap(KEY_F2)
 check(not g.locations.active(),"tour blocks indoors")
 if g.explore.current>=0:g.explore.leave(false)
 var other=Vector3(31.,.0,1274.)
 for i in 122:panels.tick(other,Vector2i(0,22),1./60.,false)
 check(gate!=null and gate.t<.01,"closing when empty")
 g.warp(where.x,where.z,prev_save.face)
 g.change_time(before_clock,false)
 g.air.set_weather(0)
 g.melee.clear()
 var swings_before_click=g.melee.swing_count
 mouseclick(Vector2(343,249))
 g.clocked(.016)
 check(g.melee.swing_count==swings_before_click+1,"short click swings",g.melee.swing_count)
 tap(KEY_M)
 check(g.panel=="map","map hotkey")
 g.hud.queue_redraw()
 await frames(2)
 var buttons=0
 var overlaps=0
 var pier_pos=Vector2.ZERO
 for j in g.hud.boxes.size():
  var box=g.hud.boxes[j]
  if box[2] in ["pin","node"]:
   buttons+=1
   if box[1]==1016:pier_pos=box[0].get_center()
   for l in range(j):
    var peer=g.hud.boxes[l]
    if peer[0].has_point(box[0].get_center()):overlaps+=1
 var expected_buttons=0
 for node0 in g.city.stops:
  if g.hud.mp.has_point(g.hud.to_map(Vector2(node0[4],node0[5]))):expected_buttons+=1
 for pin0 in g.arrival:
  if g.hud.mp.has_point(g.hud.to_map(Vector2(pin0[2],pin0[3]))):expected_buttons+=1
 check(expected_buttons>0 and buttons==expected_buttons and overlaps==0,"all visible map icons clickable",[buttons,expected_buttons,overlaps])
 mouseclick(g.hud.mp.get_center(),2)
 check(g.point_way!=Vector2.INF and g.atlas.line.size()>2,"mark city map")
 mouseclick(g.hud.mp.get_center(),2)
 check(g.point_way==Vector2.INF and g.atlas.line.is_empty(),"clear directions")
 var homepin=g.hud.to_map(Vector2(-1100.,1200.))
 for i in range(5):mouseclick(homepin,MOUSE_BUTTON_WHEEL_UP)
 g.hud.queue_redraw()
 await frames(2)
 check(g.hud.zoom_level==5 and g.hud.from_map(homepin).distance_to(Vector2(-1100,1200))<.11,"zoom about pointer")
 mouseclick(g.hud.to_map(Vector2(-1098.,1177.)),MOUSE_BUTTON_RIGHT)
 check(g.point_way.distance_to(Vector2(-1098.,1177.))<.53,"route in detail view",g.point_way)
 g.point_way=Vector2.INF
 tap(KEY_0)
 g.hud.queue_redraw()
 await frames(2)
 check(g.hud.zoom_level==0 and g.hud.to_map(Vector2(-1100.,1200.)).distance_to(homepin)<1.,"map overview reset")
 var atlas=g.atlas
 var destination=g.arrival[9]
 atlas.set_point(Vector2(p.position.x,p.position.z),Vector2(destination[2],destination[3]),true)
 check(atlas.line.size()>50 and atlas.next_cross>=20,"drive guide crosses water",[atlas.total,atlas.next_cross])
 check(atlas.fetch(Vector2i(-2,1))!=null,"Central map detail")
 atlas.set_point(Vector2.ZERO,Vector2.INF)
 mouseclick(pier_pos)
 await frames(2)
 check(g.panel=="" and e.poi==16,"pick Central pier",[g.panel,e.poi,p.position])
 if g.panel!="":g.close_panel()
 tap(KEY_E)
 check(g.panel=="ferry" and g.hud.choice==17,"pier ticket list")
 if g.panel=="ferry":
  tap(KEY_ENTER)
  check(e.ride_id==1,"board selectable ferry")
  tap(KEY_SPACE)
  check(e.ride_id<0 and p.position.z<120.,"skip ride")
  await frames(2)
 g.warp(return_to_car.x,return_to_car.z,1.62)
 await frames(2)
 tap(KEY_F)
 for tick0 in 600:
  if not g.boarding.busy:break
  g.clocked(1./60.)
 check(c.driving,"board by keyboard")
 tap(KEY_M)
 g.hud.action("node",1020)
 check(c.driving and e.poi==20,"tunnel travel keeps car",[e.poi,c.driving])
 tap(KEY_E)
 check(e.ride_id==3,"entrance accepts car")
 if e.ride_id>=0:tap(KEY_SPACE)
 check(c.driving and p.position.z<0,"tunnel terminal")
 if c.driving:c.leave(true)
 g.visit(0)
 await frames()
 for model in range(9):
  var origin=district.grounded(-842.,1010.)
  c.enter(model,origin,.55)
  check(c.body.mesh!=null and c.body.mesh.get_surface_count()>0 and c.wheel_set.size()>=4,"drivable "+str(model))
  tap(KEY_V)
  g.update_camera(.02)
  check(g.first and not c.upper_view and c.cab.visible and c.cab.position.x>.3 and c.handwheel!=null and not c.body.visible,"cockpit "+str(model))
  if model>=7:
   tap(KEY_V)
   g.update_camera(.02)
   var upper_eye=c.player_vehicle.to_local(g.cam.global_position)
   var upper_seat=Vector3(.197,3.633,-3.426) if model==8 else Vector3(.411,3.514,-4.596)
   check(g.first and c.upper_view and not c.cab.visible and c.body.visible and upper_eye.distance_to(upper_seat)<.009,"upper deck "+str(model),upper_eye)
  tap(KEY_V)
  g.update_camera(.02)
  check(not g.first and not c.upper_view and not c.cab.visible and c.body.visible,"external "+str(model))
  c.leave(true)
  await frames(1)
 g.visit(19)
 await frames(2)
 e.probe(p.position,true)
 check(e.door!=null and e.show_door=="南風冰室" and c.can_fit(p.position,.38),"cafe map landing",e.label())
 g.visit(18)
 await frames(2)
 check(c.can_fit(p.position,.38),"sky deck map landing")
 e.probe(p.position,true)
 check(e.door!=null and e.door[5]==25589595,"IFC outside entrance",e.label())
 if e.door!=null:
  e.interact()
  tap(KEY_Q)
  e.tick(.1)
  # Block -3_1 contains the surveyed 408.2 m architectural crown and
  # a 406.25 m recessed plant floor. Check both against the actual deck.
  var actual_height=float(e.building_data[2])
  var base=Vector3(e.building_data[0],actual_height+5.36,e.building_data[1])
  var supported=e.ride_id==4 and is_instance_valid(e.terrace)
  check(supported and absf(actual_height-408.2)<.11 and e.terrace.position.distance_to(base)<.012 and absf(g.cam.position.y-415.296)<.12,"IFC sky deck",[actual_height,g.cam.position])
  if supported:
   check(e.terrace.get_aabb().position.y+base.y<406.24,"IFC roof contact")
   check(e.contour_data!=null and e.contour_data.get_width()==1024 and e.contour_data.get_height()==832 and is_instance_valid(e.skyline),"upland field")
   var sunset_consistent=true
   var original=g.air.clock_id
   for mood in 4:
    g.change_time(mood,false)
    e.tick(.0)
    sunset_consistent=sunset_consistent and e.skyline!=null and g.air.clock_id==1 and e.skyline.get_shader_parameter("night")==g.air.night and e.skyline.get_shader_parameter("sundown")==1. and e.skyline.get_shader_parameter("dusk")==0.
   g.change_time(original,false)
   e.tick(.0)
   check(sunset_consistent,"terrace retains sunset across all requested times")
   check(e.deck_slide(Vector3(0.,1.736,-3.),Vector3(0.,0.,8.)).z<=1.716,"avoid rooftop lift")
   for sign_side in [-1,1]:
    e.lookout_pos=e.deck_slide(Vector3(0.,1.736,-2.946),Vector3(sign_side*3.5,0.,0.))
    e.tick(0.)
    var old_eye=g.cam.global_position
    check(e.nearby_viewer()==sign_side and absf(e.lookout_pos.x)<=2.077,"viewer clearance "+str(sign_side))
    tap(KEY_V)
    e.tick(.0)
    check(e.viewer_side==sign_side and absf(g.cam.fov-22.)<.01,"viewer optics "+str(sign_side))
    mouseclick(Vector2(245,320),MOUSE_BUTTON_WHEEL_UP)
    e.tick(.0)
    check(absf(g.cam.fov-20.)<.01,"viewer magnification "+str(sign_side))
    tap(KEY_V)
    e.tick(.0)
    check(e.viewer_side==0 and g.cam.global_position.distance_to(old_eye)<.001 and g.cam.fov==62.,"return from viewer "+str(sign_side))
  g.save_progress()
  check(absf(g.last_save.z-1041.19)<.01,"store building entrance during rooftop visit")
  tap(KEY_Q)
  check(e.skyline==null and e.terrace==null and e.ride_id==-1 and e.current==1 and g.air.indoors,"leave deck and return to lobby")
  e.leave()
 for j in g.arrival.size():
  g.visit(j)
  await frames(2)
  var pt=g.arrival[j]
  var ok=c.can_fit(p.position,.32) and Vector2(pt[2],pt[3]).distance_to(Vector2(p.position.x,p.position.z))<.39
  check(ok,"clear walkable spawn "+str(j+1),[pt[0],p.position])
  if j in [20,21,22]:
   var str_name=["德成大廈","南風冰室","海鷗餅家"][j-20]
   var expected_id=[112685826,388818480,1022525181][j-20]
   var type_id=[1,0,6][j-20]
   e.probe(p.position,true)
   check(e.door!=null and e.door[5]==expected_id and e.show_door.begins_with(str_name),"frontage label "+str(j),e.label())
   if e.door!=null:
    e.interact()
    await frames(2)
    check(e.current==type_id,"room matches street "+str(j),e.room_name)
    if e.current>=0:e.leave(false)
 for j in range(20):
  var entry=district.stops[j]
  g.warp(entry[4],entry[5],entry[3])
  await frames(2)
  e.probe(p.position,true)
  check(e.poi==j and c.can_fit(p.position,.31),"access to service "+str(j),[e.label(),p.position])
  if j<16:
   e.interact()
   check(e.current==7 and e.stop==j and e.station_panels==22,"localised stop "+str(j),e.room_name)
   e.leave()
 await verify_airport(g,e)
 await verify_musea(g,e)
 await verify_retail(g,e,"TUC",g.city.units.SHOP_BASE,16)
 await verify_retail(g,e,"YUL",g.city.units.MARKET,14)
 await verify_street_stalls(g,e.metro)
 g.visit(0)
 g.set_physics_process(true)
 g.set_process(true)
 await frames(5)
 print("VERIFY COMPLETE  ",done," checks  ",errors.size()," failures  ",errors)

func verify_street_stalls(g,net):
 var zone=g.districts
 var old=zone.progress()
 zone.restore({})
 g.limits.build(g)
 var blocked=[]
 for gate in net.doors:
  for k in 12:
   var point=Vector2(gate.x,gate.z)+Vector2.RIGHT.rotated(k*TAU/12.)*300.
   if g.limits.gap(point)>.0:blocked.append(point)
 check(blocked.is_empty(),"station access limits at 300 m",blocked.size())
 var origin=net.where(int(net.codes.AIR))
 var end=net.where(int(net.codes.CEN))
 g.atlas.set_point(origin,end,true)
 check(g.atlas.line.is_empty() and is_equal_approx(g.atlas.total,origin.distance_to(end)),"no fictional drive from airport")
 g.atlas.set_point(Vector2.ZERO,Vector2.INF,true)
 for code in zone.Stalls.SITES:
  var idx=int(net.codes[code])
  var gate=net.gate_id(idx)
  var v=net.arrival_point(gate)
  g.warp(v.x,v.z,net.sight(gate))
  await frames(2)
  var shop=zone.stall
  check(shop!=null and zone.active==code,"stream shop "+code)
  if shop==null:continue
  if code=="LHP":
   var basis=Basis(Vector3.UP,net.doors[gate].yaw)
   var at_gate=true
   g.yaw=0.
   for pt in [Vector2(0,20.8),Vector2(3.47,20.8),Vector2(3.47,26.),Vector2(3.47,20.8),Vector2(0,20.8),Vector2(0,1.)]:
    var target=v+basis*Vector3(pt.x,0.,pt.y)
    for j in 360:
     var delta=target-g.player.position
     delta.y=0.
     if delta.length()<.13:break
     g.walking(1./60.,Vector2(delta.x,delta.z).normalized(),true)
    g.motion=Vector3.ZERO
    if target.distance_to(g.player.position)>.29:
     at_gate=false
     break
   check(at_gate,"LOHAS Park B two-way arcade",g.player.position)
  for i in 2:
   g.player.position=shop.counter*Vector3(-.54+i*1.08,.0,1.41)
   var served=zone.interact(g) and shop.choice==i and not shop.tray.visible
   shop.tick(g,1.5)
   served=served and shop.tray.visible and zone.interact(g) and not shop.tray.visible
   check(served and zone.memory.has(code+str(i)),"order and collect "+code+str(i))
 var snapshot=zone.progress()
 zone.restore({"TAP0":"false","SUN1":1})
 check(zone.memory.is_empty(),"reject malformed stamps")
 zone.restore(JSON.parse_string(JSON.stringify(snapshot)))
 check(snapshot==zone.progress() and snapshot.size()==zone.Stalls.SITES.size()*2,"street stamp round trip")
 zone.restore({"visit_FAN":"false","parcel":"bad","order":"TAP7","gift_TUM1":1})
 check(zone.memory.is_empty(),"reject invalid outing and errand")
 # Pick up a ticket at the station, restore in transit and complete it once.
 for suburb in ["TUM","TAP","SUN"]:
  var from_gate=net.gate_id(int(net.codes[suburb]))
  var start_point=net.arrival_point(from_gate)
  g.warp(start_point.x,start_point.z,net.sight(from_gate))
  await frames(2)
  var cart=zone.stall
  if not cart:
   check(false,"missing cart "+suburb)
   continue
  g.player.position=cart.counter*Vector3(0,0,1.41)
  zone.interact(g)
  var ticket=zone.memory.get("order","")
  check(ticket.left(3)==suburb,"accept errand "+suburb)
  if ticket=="":continue
  var dx=.54 if ticket.ends_with("1") else -.54
  g.player.position=cart.counter*Vector3(-dx,0,1.41)
  zone.interact(g)
  check(cart.choice<0 and zone.memory.get("order")==ticket,"retry item "+suburb)
  g.player.position=cart.counter*Vector3(dx,0,1.41)
  zone.interact(g)
  cart.tick(g,1.51)
  zone.interact(g)
  zone.restore(JSON.parse_string(JSON.stringify(zone.progress())))
  check(zone.memory.get("parcel")==ticket and not zone.memory.has("order"),"restore parcel "+suburb)
  var city_code=zone.Errands.city(suburb)
  var end_gate=net.gate_id(int(net.codes[city_code]))
  var finish=net.arrival_point(end_gate)
  g.warp(finish.x,finish.z,net.sight(end_gate))
  await frames(2)
  var ok=zone.caller!=null and zone.interact(g) and zone.caller.bag.visible
  check(ok and zone.memory.has("gift_"+ticket) and not zone.memory.has("parcel"),"hand over "+ticket)
  var signed=zone.progress()
  zone.interact(g)
  check(zone.progress()==signed,"receipt replay "+ticket)
 zone.restore(old)

# Exercise the built package, including raw data files read through FileAccess.
func verify_airport(g,e):
 check(e.suites.promenade.size()==32,"guide includes rail and air")
 for file in ["journal/t1door","borough/-1_-11","illumination/metro_air_52644","t1flows","illumination/musea","illumination/25589595","illumination/148554945","arrival","district_lines"]:
  check(FileAccess.file_exists("res://world/"+file+".hkd"),"packed "+file)
 e.suites.arrive(g,24)
 await frames(3)
 e.probe(g.player.position,true)
 tap(KEY_E)
 await frames(3)
 var hall=e.interior
 check(e.current==7 and is_instance_valid(hall) and hall.has_method("terminal_zone"),"T1 B entrance")
 if e.current==7 and is_instance_valid(hall) and hall.has_method("terminal_zone"):
  check(hall.primitives==52644,"terminal lightmap matches geometry",hall.primitives)
  check(hall.sign_font("Departures")==hall.FONT and hall.sign_font("離港",false)==hall.REGULAR,"T1 lettering after Airport Express hall")
  check(hall.flight_crowd and hall.rollers>0 and hall.attendants.size()>=62,"terminal pedestrian routes",hall.rollers)
  hall.choose(hall.schedule.find_custom(func(row):return row[1]=="CX 717"))
  for stage in [Vector2(64.,-14.),Vector2(113.,.0),hall.spot[1]]:
   g.player.position=e.ORIGIN+hall.p(stage.x,.02,stage.y)
   tap(KEY_E)
   check(hall.ticket==hall.flight_pick and (stage.x<100. or hall.screened) and (stage.x<155. or hall.passed),"airside "+hall.terminal_zone())
  check(hall.terminal_zone()=="takeoff","optional check-in reaches cabin")
  tap(KEY_Q)
  check(e.current==7 and hall.stands.cabin==null,"cabin to T1")
  hall.land(hall.spot[1],hall.h,0.)
  hall.ticket=-1
  hall.screened=false
  tap(KEY_E)
  check(hall.ticket<0 and not hall.screened and hall.terminal_zone()=="takeoff","free boarding")
  tap(KEY_Q)
  tap(KEY_Q)
  check(e.current<0,"T1 to curb")
 if e.current>=0:e.leave(false)
 await frames(3)

func verify_musea(g,e):
 e.suites.arrive(g,21)
 await frames(3)
 e.probe(g.player.position,true)
 e.request_entry()
 for j in 60:
  if e.crossing<=.0:break
  e.at_door(1./60.)
 await frames(2)
 var a=e.interior
 var valid_room=e.current==1 and is_instance_valid(a) and a.get_script()==e.Gallery and a.musea
 check(valid_room,"K11 retail entry")
 if valid_room:
  check(a.sign_font("MUSEA")==a.FONT and a.sign_font("中庭",false)==a.REGULAR,"retail typeface")
  for s in [-1.,1.]:
   g.player.position=e.ORIGIN+Vector3(s*a.STAIR,.033,6.25)
   g.grounded=true
   g.yaw=.0
   g.motion=Vector3.ZERO
   for i in 270:
    g.walking(1./60.,Vector2.UP,true)
    if a.local().z< -7.7:break
   check(absf(a.local().y-a.STEP)<.1 and a.local().z< -7.6,"K11 landing "+str(s))
   g.motion=Vector3.ZERO
   for i in 270:
    g.walking(1./60.,Vector2.DOWN,true)
    if a.local().z>6.25:break
   check(a.local().y<.1 and a.local().z>6.2,"K11 return to ground "+str(s))
  tap(KEY_F)
  await frames(2)
  check(e.exhibit and e.suites.name_key=="museashop","K11 exhibition")
  tap(KEY_E)
  await frames(2)
  check(not e.exhibit and is_instance_valid(e.interior),"K11 return to atrium")
  tap(KEY_E)
  check(e.current<0,"K11 exit")
 if e.current>=0:e.leave(false)
 await frames(2)

 await interior_checks(g)

func interior_checks(g):
 var e=g.explore
 var groups={}
 for tag in g.city.accessible:
  var kind=e.Venue.category(g.city.accessible[tag])
  if not kind.is_empty():groups[kind]=groups.get(kind,0)+1
 print("ADDRESS ROUTES ",groups)
 for pair in [[37664321,"tower"],[35973192,"security"],[98494486,"campus"]]:
  e.door=g.city.accessible[pair[0]]
  e.name_door()
  e.enter(int(e.door[3]),e.show_door)
  await frames(2)
  var a=e.interior
  check(is_instance_valid(a) and a.get_script()==e.Venue and e.venue==pair[1] and not e.room_name.contains("写字楼"),"public venue "+pair[1],e.room_name)
  g.player.position=e.ORIGIN+Vector3(0.,.033,.05)
  tap(KEY_F)
  if is_instance_valid(a) and a.get_script()==e.Venue:
   check(a.minute==1116 if pair[1]=="tower" else a.issued!="","venue interaction "+pair[1])
  e.leave(false)
  await frames(2)
 for id0 in [742070230,215650544]:
  e.door=g.city.accessible[id0]
  e.name_door()
  e.enter(int(e.door[3]),e.show_door)
  await frames(2)
  if id0==742070230:
   check(e.venue=="hotel" and e.current==2 and e.hotel.available and not e.suites.active(),"hotel overrides old record shop")
  else:
   check(e.venue=="private" and is_instance_valid(e.interior) and e.interior.get_script()==e.Venue,"mall substation stays private")
  e.leave(false)
  await frames(2)
 e.door=g.city.accessible[120833435]
 e.name_door()
 e.enter(int(e.door[3]),e.show_door)
 e.hotel.move(e,true)
 await frames(2)
 var hotel_floor=e.interior
 for ri in 3:
  g.player.position=e.ORIGIN+Vector3(hotel_floor.EDGES[ri+1]-2.433,.033,-8.46)
  tap(KEY_F)
  check(hotel_floor.service.orders[ri]==1 and not hotel_floor.service._signs[ri].visible,"breakfast "+str(ri))
  tap(KEY_F)
  check(hotel_floor.service.orders[ri]==2 and hotel_floor.reading_lights[ri] and not hotel_floor.closed[ri],"tea "+str(ri))
  tap(KEY_F)
  check(hotel_floor.service.orders[ri]==0 and hotel_floor.service._signs[ri].visible and hotel_floor.service._spots[ri].get_child_count()==0,"clear tray "+str(ri))
 e.leave(false)
 await frames(2)
 for tag in [25589595,148554945,89024395]:
  e.door=g.city.accessible[tag]
  e.name_door()
  e.enter(1,e.show_door)
  var lobby=e.interior
  if not is_instance_valid(lobby) or not lobby.has_method("travel"):
   check(false,"expected lobby "+str(tag))
   e.leave(false)
   continue
  var opt=lobby.options[0]
  e.upper_number=opt[1]
  e.suites.lift(e,lobby.OFFICES[opt[0]])
  await frames(2)
  var floor0=e.interior
  var valid=is_instance_valid(floor0) and floor0.has_method("floor_plan") and floor0.wings.size()==4
  check(valid,"four walkable suites "+str(tag))
  if valid:
   if tag==25589595:check(absf(4.*(floor0.edge*floor0.edge-floor0.ring*floor0.ring)-2140.)<15.,"IFC floor scale")
   var plans={}
   for n in 4:
    var wing=floor0.wings[n]
    var anchors=[]
    for cluster in wing.banks:
     var pt=cluster.pose.origin
     if absf(pt.x)>2.6 and pt.z< -wing.inner-3.:anchors.append(pt)
    check(anchors.size()==(4 if wing.large else 2),"desk clearance "+wing.section())
    plans[str(anchors)]=true
    var direction=wing.basis*Vector3.FORWARD
    g.player.position=e.ORIGIN+Vector3.UP*.033
    g.grounded=true
    g.yaw=.0
    g.motion=Vector3.ZERO
    for j in 390:
     g.walking(1./60.,Vector2(direction.x,direction.z),true)
     floor0.tick(1./60.)
     if floor0.local().dot(direction)>floor0.ring+4.1:break
    check(floor0.zone==n and floor0.local().dot(direction)>floor0.ring+4.,"enter tenant "+wing.section())
    g.motion=Vector3.ZERO
    for j in 390:
     g.walking(1./60.,-Vector2(direction.x,direction.z),true)
     floor0.tick(1./60.)
     if floor0.local().dot(direction)<.19:break
    check(floor0.local().length()<.41 and floor0.zone<0,"return to core "+str(n))
   check(plans.size()==4,"four distinct desk layouts "+str(tag))
   # Activate one presentation from inside the glass wall. The other screens must keep their own state.
   var w0=floor0.wings[0]
   g.player.position=e.ORIGIN+w0.basis*Vector3(-floor0.ring-1.29,.033,-floor0.ring-w0.deep*.5)
   floor0.tick(.016)
   tap(KEY_F)
   check(floor0.in_boardroom() and w0.slide_index==1 and floor0.wings[1].slide_index==0,"independent meeting display "+str(tag))
   if DisplayServer.get_name()!="headless":
    for wing in floor0.wings:
     var linked=wing.presenter_screens.size()==wing.slides.size() and wing.board_screens.size()==wing.slides.size()
     if linked:
      for i in wing.slides.size():
       linked=linked and wing.presenter_screens[i].visible==(i==wing.slide_index) and wing.board_screens[i].visible==(i==wing.slide_index)
     check(linked,"matched presentation screens "+wing.section())
   g.player.position=e.ORIGIN+Vector3.UP*.033
   floor0.tick(.016)
   tap(KEY_E)
   check(not e.suites.upper_floor and is_instance_valid(e.interior),"back to G")
  e.leave(false)
  await frames(2)

func image(g,label:String,n=2):
 if mode!="" and not (label in mode.split(",")):return
 g.fade=0.
 g.hud.queue_redraw()
 g.air.update_mirror(true)
 for i in (n+(3 if g.quality==2 else 0)):
  if i==1:g.air.update_mirror(true)
  await RenderingServer.frame_post_draw
  if i+1<n:await get_tree().process_frame
 var path="user://"+label+".png"
 var tex=g.get_viewport().get_texture()
 var im=tex.get_image()
 im.save_png(path)
 print("CAPTURE  ",label,"   ",Time.get_ticks_msec(),"   ",ProjectSettings.globalize_path(path),"  ",im.get_size())
func shoot(g):
 for flag in g.debug_args:
  if flag.begins_with("--which="):mode=flag.trim_prefix("--which=")
 g.set_physics_process(false)
 g.set_process(false)
 g.panel="title"
 g.title_camera()
 await image(g,"menu")
 g.begin(false)
 g.set_process(false)
 g.set_physics_process(false)
 g.msg_time=0.
 g.fade=0.
 g.explore.probe(g.player.position,true)
 g.update_camera(.016)
 await image(g,"start")
 g.open_panel("map")
 await image(g,"map")
 g.close_panel()
 g.open_panel("help")
 await image(g,"help")
 g.close_panel()
 g.warp(-841.85,1014.3,1.59)
 g.update_camera(.02)
 await frames()
 g.nearest=g.cars.near_car(g.player.position)
 await image(g,"car")
 g.f_key()
 for step in 600:
  if not g.boarding.busy:break
  g.clocked(1./60.)
 g.tutorial=.0
 g.msg_time=0.
 g.hud.queue_redraw()
 g.update_camera(.02)
 await image(g,"drive")
 g.point_way=Vector2(-120.77,-2670.12)
 g.atlas.set_point(Vector2(g.player.position.x,g.player.position.z),g.point_way,true)
 await image(g,"route")
 g.open_panel("map")
 await image(g,"path")
 var focus=g.hud.to_map(Vector2(-840.,1076.))
 for i in range(5):g.hud.map_zoom(focus,1)
 await image(g,"district")
 g.hud.map_reset()
 g.close_panel()
 g.point_way=Vector2.INF
 g.atlas.set_point(Vector2.ZERO,Vector2.INF)
 if g.cars.driving:
  g.first=true
  g.update_camera(.016)
  g.hide_hud=true
  await image(g,"cabin")
  g.hide_hud=false
  g.first=false
  g.cars.leave(true)
 g.warp(-1285,1403,1.11)
 g.tutorial=.0
 g.msg_time=.0
 g.pitch=-.06
 g.update_camera(.02)
 await image(g,"downtown")
 g.air.set_weather(2)
 g.air.conditions(.156,g.city,true)
 g.cars.tick(.016,g.player.position)
 g.scenery.tick(.148,g.player.position)
 await image(g,"rain")
 g.change_time(3,false)
 g.cars.street_lights(g.player.position)
 g.scenery.arrange_lamps(g.player.position)
 await image(g,"rainnight")
 if "crowd" in mode.split(",") and g.cars.people.size()>0:
  var subject=g.cars.people[0].m
  g.hide_hud=true
  g.cam.position=subject.position+subject.basis*Vector3(2.,1.462,1.319)
  g.cam.look_at(subject.position+Vector3.UP*1.15,Vector3.UP)
  await image(g,"crowd")
  g.hide_hud=false
 g.change_time(2,false)
 g.air.set_weather(0)
 g.visit(19)
 g.explore.interact()
 g.update_camera(.016)
 g.msg_time=0.
 await image(g,"cafe")
 g.explore.activity()
 g.explore.tick(3.2)
 await image(g,"tea")
 g.explore.finish_ride()
 g.explore.leave()
 g.visit(18)
 g.explore.probe(g.player.position,true)
 print("TERRACE DOOR  ",g.explore.label())
 g.explore.interact()
 g.explore.activity()
 g.explore.tick(1.1)
 await image(g,"terrace")
 g.explore.finish_ride()
 g.explore.leave()
 g.explore.stop=1
 g.explore.enter(7,"中环站")
 g.pitch=-.07
 g.update_camera(.016)
 g.msg_time=0.
 await image(g,"platform")
 g.open_panel("rail")
 g.hud.choice=0
 await image(g,"rail")
 g.explore.start_rail(0)
 g.explore.tick(1.82)
 await image(g,"railcar")
 g.explore.finish_ride()
 g.warp(136,193,2.55)
 g.pitch=.05
 g.update_camera(.016)
 g.msg_time=0.
 g.tutorial=.0
 g.nearest=null
 g.arcade.begin()
 g.msg_time=0.
 await image(g,"arcade")
 g.clear_targets()
 g.hide_hud=true
 g.first=true
 g.pitch=.085
 g.update_camera(.016)
 await image(g,"water")
 if "photo" in mode.split(","):
  g.hide_hud=false
  g.start_photo()
  g.msg_time=.0
  await image(g,"photo")
  tap(KEY_F12)
  var until=Time.get_ticks_msec()+10000
  while Time.get_ticks_msec()<until:
   await get_tree().process_frame
   if not g.recording:break
  var photo=Image.load_from_file(g.photo_out) if g.photo_out!="" else null
  check(photo!=null and photo.get_size()==g.get_window().size and g.hud.visible,"F12 PNG on disk",g.photo_out)
  g.end_photo()
  g.msg_time=0.
  g.hide_hud=true
 g.change_time(3,false)
 await image(g,"night")
 g.explore.stop=17
 g.explore.start_ferry(16)
 g.explore.tick(10.)
 await image(g,"ferry")
 g.explore.deck()
 g.explore.tick(1.79)
 await image(g,"deck")
 g.explore.finish_ride()
 g.change_time(2,false)
 g.warp(-835.,1039.,.0)
 g.explore.start_wheel()
 g.explore.tick(26.)
 await image(g,"wheel")
 g.explore.finish_ride()
 g.warp(-824.,1007.,1.895)
 g.pitch=.168
 g.update_camera(.02)
 await image(g,"evening")


# An opt-in, render-backed regression path for the shipped executable.
# These inputs use the normal title and photo walk event handlers.
func release_route(g):
 for flag in g.debug_args:
  if flag.begins_with("--which="):mode=flag.trim_prefix("--which=")
 g.set_physics_process(false)
 g.set_process(false)
 g.panel="title"
 g.title_camera()
 await image(g,"opener",3)
 tap(KEY_ENTER)
 check(g.started and g.panel=="","accept new game")
 g.set_process(false)
 g.set_physics_process(false)
 g.tutorial=0.
 g.msg_time=0.
 g.fade=0.
 g.grounded=true
 g.update_camera(.01666)
 await image(g,"pier020",3)
 var before=g.player.position
 tap(KEY_F2)
 check(g.locations.index==0 and g.locations.leaning and g.air.clock_id==1,"Victoria Harbour at golden hour")
 g.fade=0.
 g.msg_time=0.
 g.update_camera(.01666)
 await image(g,"starwalk",3)
 if "f12" in mode.split(","):
  tap(KEY_F12)
  var until=Time.get_ticks_msec()+10000
  while Time.get_ticks_msec()<until:
   await get_tree().process_frame
   if not g.recording:break
  var photo=Image.load_from_file(g.photo_out) if g.photo_out!="" else null
  check(photo!=null and photo.get_size()==g.get_window().size and g.hud.visible,"F12 PNG on disk",g.photo_out)
  if photo!=null:photo.save_png("user://f12.png")
  print("CAPTURE  f12   ",g.photo_out)
 var base=g.air.vapour.mist
 tap(KEY_K)
 check(g.air.vapour.mist==posmod(base+1,3),"K shafts")
 g.msg_time=0.
 await image(g,"gods020",3)
 if "warm021" in mode.split(","):
  tap(KEY_F4)
  check(g.lens_controls.in_sun(g) and g.lens_controls.values==[-1,3,1,1],"F4 warm cover")
  g.air.update_mirror(true)
  g.hide_hud=true
  g.msg_time=.0
  await image(g,"warm021",3)
  g.hide_hud=false
  if "guide021" in mode.split(","):
   tap(KEY_F3)
   tap(KEY_UP)
   check(g.lens_controls.shown and g.lens_controls.choice==3 and g.lens_controls.values==[-1,3,1,1],"F4 origin visible in F3")
   await image(g,"guide021",2)
   tap(KEY_DOWN)
   tap(KEY_F3)
  tap(KEY_F4)
  tap(KEY_K)
 if "light020" in mode.split(",") or "film020" in mode.split(","):
  tap(KEY_F3)
  tap(KEY_LEFT)
  tap(KEY_DOWN)
  for q in 3:tap(KEY_RIGHT)
  tap(KEY_DOWN)
  tap(KEY_RIGHT)
  tap(KEY_DOWN)
  tap(KEY_RIGHT)
  tap(KEY_C)
  for j in 80:g.update_camera(.05)
  g.msg_time=0.
  g.air.update_mirror(true)
  await image(g,"light020",3)
  tap(KEY_H)
  await image(g,"film020",2)
  tap(KEY_H)
  tap(KEY_BACKSPACE)
  tap(KEY_F3)
  for j in 560:g.update_camera(.05)
  tap(KEY_C)
  g.air.update_mirror(true)
 tap(KEY_K)
 check(g.air.vapour.mist==posmod(base+2,3),"K clear")
 g.msg_time=0.
 await image(g,"clear020",3)
 tap(KEY_K)
 check(g.air.vapour.mist==base,"K complete cycle")
 tap(KEY_ENTER)
 check(not g.locations.active() and not g.free_cam and g.player.position.distance_to(before)>100.,"walk away at Tsim Sha Tsui",g.player.position)
 g.msg_time=0.
 g.tutorial=0.
 g.grounded=true
 g.update_camera(.01666)
 await image(g,"walk020",3)
 if "timing020" in mode.split(","):
  tap(KEY_F8)
  g.timing.sample(Time.get_ticks_usec())
  for frame_n in 3:
   await RenderingServer.frame_post_draw
   g.timing.sample(Time.get_ticks_usec())
  await image(g,"timing020",1)
  tap(KEY_F8)
 var anchor=g.player.position
 tap(KEY_F2)
 tap(KEY_F2)
 check(g.locations.index==1 and not g.locations.leaning,"unobstructed view")
 g.msg_time=0.
 g.update_camera(.01666)
 await image(g,"sun020",3)
 tap(KEY_F2)
 check(g.locations.index==2 and g.air.clock_id==1,"Central transfer")
 g.msg_time=0.
 g.update_camera(.01666)
 await image(g,"central020",3)
 tap(KEY_P)
 check(not g.free_cam and g.player.position.distance_to(anchor)<.5,"P return to promenade")
 g.msg_time=0.
 g.update_camera(.01666)
 await image(g,"back020",3)
 print("ROUTE COMPLETE ",done," checks ",errors.size()," failures")


func test_graphics(g):
 for arg in g.debug_args:
  if arg.begins_with("--which="):mode=arg.trim_prefix("--which=")
 g.set_process(false)
 g.set_physics_process(false)
 tap(KEY_ENTER)
 g.visit(20)
 g.started=true
 g.panel=""
 g.hide_hud=true
 g.change_time(1,false)
 g.cam.position=Vector3(-1289.07,1.683,1406.558)
 g.cam.rotation_degrees=Vector3(31.,65.75,.0)
 g.cam.fov=48.5
 g.cam.reset_physics_interpolation()
 g.avatar.visible=false
 g.shadow.visible=false
 g.air.conditions(.42,g.city,false)
 g.scenery.arrange_lamps(g.cam.position)
 g.cars.street_lights(g.cam.position)
 g.fade=.0
 g.tutorial=.0
 var r=g.air.rayglass
 check(not r.enabled and not r.active,"standard glass on startup")
 await image(g,"glass020",3)
 print("CAPABILITY Vulkan RT ",r.capable)
 if r.capable:
  tap(KEY_F6)
  for frame in 450:
   if not r.preparing:break
   await get_tree().process_frame
  check(r.enabled and r.available and not r.preparing,"initialise city RT",r.failure)
  g.air.update_mirror(true)
  await image(g,"ray020",3)
  if r.driver and not r.driver.calls:await RenderingServer.frame_post_draw
  check(r.active and r.submissions>0 and r.driver!=null and r.driver.calls>0,"dispatch city rays",r.submissions)
  tap(KEY_F6)
  check(not r.active and not r.enabled,"turn off glass RT")
 else:
  tap(KEY_F6)
  check(not r.active and not r.enabled,"fall back on unsupported display")
 g.msg_time=.0
 await image(g,"glassback020",2)
 var only_rt=g.debug_args.has("--only-rt")
 for i in range(1,1 if only_rt else 5):
  tap(KEY_F7)
  g.msg_time=.0
  if i==1:check(not r.available and r.driver==null,"free inactive RT on resolution change")
  check(g.air.scaler==i%4,"scale "+str(i),g.air.scaled_label())
  await image(g,["native020","super020","fsr80020","fsr67020"][i%4],4)
 g.hide_hud=false
 g.open_panel("settings")
 g.hud.choice=7
 await image(g,"graphics020",2)
 tap(KEY_ESCAPE)
 g.panel=""
 g.msg_time=.0
 if r.capable:
  tap(KEY_F6)
  for n in 450:
   if not r.preparing:break
   await get_tree().process_frame
  g.air.update_mirror(true)
  check(r.enabled and r.active,"re-enable glass RT")
  if r.active and not r.driver.calls:await RenderingServer.frame_post_draw
 await image(g,"return020",2)
 print("GRAPHICS COMPLETE ",done," checks ",errors.size()," failures")

func check_walkbook(g):
 var book=g.walkbook
 var p=g.player.position
 for button in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_LEFT_STICK]:
  var joy=InputEventJoypadButton.new()
  joy.button_index=button
  joy.pressed=true
  g._input(joy)
 var deadline=Time.get_ticks_msec()+10000
 while book.working and Time.get_ticks_msec()<deadline:await get_tree().process_frame
 check(g.panel=="walkbook" and not book.working,"controller opens photo walk")
 if g.panel!="walkbook":return
 for i in range(1,6):
  tap(KEY_DOWN)
  check(book.stop_index(g)==[0,16,20,21,23,24][i],"photo stop "+str(i))
 tap(KEY_ENTER)
 check(g.panel=="" and g.point_way==book.target(g) and g.player.position==p,"photo route from street")
 g.point_way=Vector2(56.,23.)
 book.cancel(g)
 check(g.point_way==Vector2(56.,23.),"keep manual waypoint")
 g.point_way=Vector2.INF
 g.atlas.set_point(Vector2.ZERO,g.point_way)
 book.selected=0
 g.pad.reset()

func verify_retail(g,e,code,first_tag,amount):
 var c=g.city
 var u=c.units
 var v=e.metro.arrival_point(e.metro.gate_id(int(e.metro.codes[code])))
 g.warp(v.x,v.z,.0)
 g.armed=false
 await frames(3)
 check(not u.directory.is_empty(),"suburb entrance data packaged")
 var names={}
 var plans={}
 print("UNITS ",u.address.size()," active ",u.loaded.size())
 for i in amount:
  var tag=first_tag+i
  if not c.fronts.has(tag):
   check(false,"missing retail unit",tag)
   continue
  var f=c.fronts[tag]
  var n=Basis(Vector3.UP,f[3]).z
  var p=c.grounded(f[1]+n.x*1.54,f[2]+n.z*1.54)
  g.player.position=p
  g.yaw=f[3]
  e.probe(p,true)
  check(e.door!=null and int(e.door[5])==tag,"probe "+str(i),e.show_door)
  check(c.gate(p-n*.54,-n)==tag,"walk "+str(i))
  if e.door==null:continue
  names[e.show_door]=true
  g.player.position=p+n*1.45
  g.motion=Vector3.ZERO
  g.grounded=true
  e.follow_gate(Vector3.ZERO,.02)
  for step in 108:
   g.walking(1./60.,Vector2.UP,false)
   if e.crossing>0. or e.current>=0:break
  check(e.crossing_tag==tag,"approach "+str(i),[e.crossing_tag,g.player.position.distance_to(p)])
  if e.crossing<=0.:continue
  # frames() ends after drawing. Resume the simulated door motion on a
  # physics tick so the sliding leaves update their interpolated MultiMeshes.
  await get_tree().physics_frame
  for j in 45:
   if e.crossing<=.0:break
   e.at_door(.02)
  check(e.current>=0 and e.suites.tag==tag,"enter "+str(i),[e.current,e.suites.name_key])
  plans[e.suites.tenant]=true
  var slug=e.suites.name_key if e.suites.active() else e.b.PLACES[e.current]
  var styles=preload("res://scripts/shop_interior.gd")
  var branch=1 if code=="TUC" else 2
  var node=e.room.get_node_or_null("Fit_"+slug+"_"+str(branch))
  var valid=node!=null and styles.STORES.has(slug) and e.b.mats.has(slug)
  if valid:
   var swatch=styles.FITS[styles.STORES[slug][branch]]
   valid=node.primitives>0 and e.b.mats[slug].get_shader_parameter("shop_scheme")==swatch[0]
  check(valid,"location finish "+code+" "+slug)
  if i==0 and is_instance_valid(e.threshold) and e.threshold.running:
   verify_shop_window(g,e,code)
  if e.current>=0:
   e.leave()
   check(g.player.position.distance_to(p)<2.,"return "+str(i),g.player.position.distance_to(p))
  await frames(2)
 check(names.size()==amount and plans.size()==amount,"distinct",[names.size(),plans.size()])

func verify_shop_window(g,e,code):
 # Reproduce the frame between door entry and the first indoor camera tick.
 var pane=e.threshold
 var saved=g.cam.global_transform
 var facing=pane.room_axis*Basis(Vector3.UP,PI)
 var previous=pane.last_update
 g.cam.global_transform=Transform3D(facing,e.back_position+Vector3.UP*1.6)
 pane.update(true)
 var skipped=pane.last_update==previous
 g.cam.global_transform=Transform3D(facing,e.ORIGIN+Vector3.UP*1.6)
 pane.update(true)
 check(skipped and pane.last_update==pane.frames and pane.window.near<pane.window.far,"shop window rejects stale street camera and resumes "+code)
 g.cam.global_transform=saved
 g.cam.reset_physics_interpolation()

# --test --endurance uses the real render loop, never the player's save.
func endurance(g):
 g.set_process_input(false)
 g.begin(false)
 g.prefs.limit=6
 g.prefs.vsync=false
 g.prefs.apply_display()
 g.diagnostic.begin(get_viewport())
 var r=g.air.rayglass
 var m=g.explore.metro
 var start=Time.get_ticks_msec()
 var duration=3600000
 var short_legs=g.debug_args.has("--short")
 if short_legs:
  duration=60000
  if g.debug_args.has("--repeat-route"):duration=180000
 var routes=[3,0,"TUC","shop","YUL","market",9,"SHT",11,"FAN","TUM",6]
 var leg=0
 var report=FileAccess.open("user://endurance.tsv",FileAccess.WRITE)
 report.store_line("elapsed_ms  location  frames  fps  median_ms  p99_ms  peak_ms  video_MB  static_MB  nodes  rt  scale")
 while Time.get_ticks_msec()-start<duration:
  var place=routes[leg%routes.size()]
  if g.explore.current>=0:g.explore.leave()
  if g.panel!="":g.close_panel()
  if typeof(place)==TYPE_INT:
   g.visit(place)
  elif place=="shop" or place=="market":
   var tag=g.city.units.SHOP_BASE+(leg/12)%16 if place=="shop" else g.city.units.MARKET+(leg/12)%14
   var f=g.city.fronts[tag]
   var n=Basis(Vector3.UP,f[3]).z
   g.player.position=g.city.grounded(f[1]+n.x*1.43,f[2]+n.z*1.43)
   g.motion=Vector3.ZERO
   g.yaw=f[3]
   g.explore.request_entry()
   for j in 240:
    if g.explore.crossing<=.0:break
    await get_tree().physics_frame
   check(g.explore.current>=0 and g.explore.suites.tag==tag,"soak shop",tag)
  else:
   var idx=m.gate_id(int(m.codes[place]))
   var at=m.arrival_point(idx)
   g.warp(at.x,at.z,m.sight(idx))
  if leg%12==0 or leg%12==6:
   g.air.scaling(1 if (leg/6)%2==1 else 0)
   g.change_time([1,2,3,0][(leg/6)%4],false)
  if r.capable and leg%3==0:r.request((leg/3)%2==1,false)
  await frames(6)
  var times=[]
  var prev=Time.get_ticks_usec()
  var origin=prev
  var until=prev+(4000000 if short_legs else 55000000)
  while prev<until and Time.get_ticks_msec()-start<duration:
   await RenderingServer.frame_post_draw
   var now=Time.get_ticks_usec()
   times.append((now-prev)*.001)
   g.yaw=wrapf(g.yaw+.00000019*minf(50000.,now-prev),-PI,PI)
   prev=now
  if times.is_empty():break
  times.sort()
  var result=[Time.get_ticks_msec()-start,place,times.size(),snappedf(times.size()*1000000./(prev-origin),.1),times[times.size()/2],times[int(times.size()*.99)],times[-1],RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576,OS.get_static_memory_usage()/1048576,get_tree().get_node_count(),r.active,g.air.scaler]
  if g.debug_args.has("--repeat-route"):
   var draws=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
   print("ROUTE ",[leg,place,draws,Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
   check(g.player.position.is_finite() and g.cam.global_transform.is_finite() and draws>0,"rendered scene",place)
  print("SOAK ",result)
  report.store_line(str(result))
  report.flush()
  check(g.player.position.is_finite() and g.cam.global_position.is_finite(),"finite pose")
  leg+=1
 report.close()
 print("ENDURANCE COMPLETE ",Time.get_ticks_msec()-start," ms ",leg," scenes ",errors.size()," failures")
