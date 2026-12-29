extends Node3D

const RegionGrid=preload("res://scripts/territory.gd")
const Library=preload("res://scripts/library.gd")
const District=preload("res://scripts/district.gd")
const Air=preload("res://scripts/atmosphere.gd")
const Scenery=preload("res://scripts/scenery.gd")
const Human=preload("res://scripts/human.gd")
const Mobility=preload("res://scripts/mobility.gd")
const Explore=preload("res://scripts/explore.gd")
const Arcade=preload("res://scripts/arcade.gd")
const Melee=preload("res://scripts/melee.gd")
const Sound=preload("res://scripts/sound.gd")
const Interface=preload("res://scripts/interface.gd")
# Keep the original 0.2 save and its recovery files readable by the older game.
const SAVE_FILE="user://harbour_030.json"
const EARLIER_SAVE="user://harbour_v1.json"

var bank
var city
var air
var scenery
var player:CharacterBody3D
var cam:Camera3D
var avatar
var cars
var explore
var arcade
var melee
var sound
var hud
var shadow:MeshInstance3D
var soles:ShaderMaterial
var arrival=[]
var panel="loading"
var origin_panel=""
var msg=""
var msg_time=0.
var started=false
var loaded=false
var yaw=1.875
var pitch=-.106
var first=false
var quality=2
var timing=preload("res://scripts/cadence.gd").new()
var pad=preload("res://scripts/gamepad.gd").new()
var prefs=preload("res://scripts/preferences.gd").new()
var mouse_factor=.00266
var motion=Vector3.ZERO
var fall=0.
var jumped=false
var grounded=true
var last_on_ground=0.
var jump_buffer=0.
var launch_floor=-INF
var armed=false
var weapon_time=0.
var fired=false
var press_pending=false
var run_toggle=false
var camera_reset=true
var dolly=preload("res://scripts/dolly.gd").new()
var camera_zoom=4.25
var veh_zoom=7.11
var zoom=1.
var map_cursor=Vector2.ZERO
var taxi=preload("res://scripts/taxi_shift.gd").new()
var point_way=Vector2.INF
var atlas=preload("res://scripts/atlas.gd").new()
var hint=""
var tutorial=0.
var time=0.
var stand=0.
var cinema_t=0.
var fade=0.
var fade_length=0.
var frame_num=0
var dry_lag=0.
var free_cam=false
var hide_hud=false
var recording=false
var photo_out=""
var districts=preload("res://scripts/suburb_partner.gd").new()
var walkbook=preload("res://scripts/walkbook.gd").new()
var title_preview={}
const Shotfile=preload("res://scripts/shotfile.gd")
var last_shot=""
var lens_controls=preload("res://scripts/photometry.gd").new()
var photo_yaw=0.
var photo_pitch=0.
var photo_fov=53.
var locations=preload("res://scripts/locations.gd").new()
var fixed_origin=Vector3.ZERO
var allow_menu_move=false
var last_drive_cam=0.
var autosave=0.
var last_save={}
var visited={}
var title_option=0
var opener=preload("res://scripts/sunwalk.gd").new()
var build_timer=0
var load_progress=.0
var load_text="准备启动"
var version=ProjectSettings.get_setting("application/config/version")
var boarding=preload("res://scripts/boarding.gd").new()
var ding=preload("res://scripts/ding.gd").new()
var busy=false
var help_back="pause"
var debug_args=OS.get_cmdline_user_args()
var test_run=false
var cached_mouse=Vector2.ZERO
var notify_timer=0.
var approach=0.
var footsteps_cd=0.
var nearest=null
var street=""
var street_left=0.
var last_district=""
var sum_distance=0.
var last_land=Vector3.ZERO
var recovery=0.
var rearview=false
var cab_look=Vector2(0.,-.098)
var sun_before=2
var player_save_label=""
var vignette:ColorRect

var quick_journey=preload("res://scripts/quick_journey.gd").new()
var airport_menu=preload("res://scripts/airport_places.gd").new()
var limits=preload("res://scripts/urban_limits.gd").new()
var diagnostic=preload("res://scripts/frame_history.gd").new()

func _ready():
 Engine.max_fps=120
 get_tree().auto_accept_quit=false
 randomize()
 test_run=debug_args.has("--test") or debug_args.has("--capture") or debug_args.has("--smoke")
 if test_run:seed(15012)
 for arg in debug_args:
  if arg.begins_with("--quality="):quality=clampi(int(arg.split("=")[1]),0,2)
 arrival=JSON.parse_string(FileAccess.get_file_as_string("res://world/arrival.hkd"))
 var arrival13=preload("res://scripts/hkia_t1/kai_tak.gd").at(180.,0.,-439.)
 arrival[13]=["启德机场","Kai Tak Airport",arrival13.x,arrival13.z,-.805]
 arrival.append(["元朗青岭苑","Ching Ling Court",-14810.,-16541.,-2.897])
 if not test_run:
  last_save=resume_file(SAVE_FILE,EARLIER_SAVE)
  quality=clampi(int(last_save.get("quality",quality)),0,2)
  mouse_factor=clampf(float(last_save.get("mouse",mouse_factor)),.0011,.0053)
 prefs.restore(self)
 if not test_run:diagnostic.begin(get_viewport())
 Input.joy_connection_changed.connect(pad.connection)
 var canvas=CanvasLayer.new()
 add_child(canvas)
 vignette=ColorRect.new()
 vignette.mouse_filter=Control.MOUSE_FILTER_IGNORE
 vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var film=ShaderMaterial.new()
 film.shader=load("res://shaders/frame.gdshader")
 vignette.material=film
 canvas.add_child(vignette)
 hud=Interface.new()
 hud.g=self
 canvas.add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 call_deferred("boot")

func stage(v:float,text:String):
 if busy:return
 load_progress=v
 load_text=text
 hud.queue_redraw()
 if not test_run:await get_tree().process_frame

func boot():
 if busy:return
 build_timer=Time.get_ticks_msec()
 await stage(.06,"读取海港材质")
 if busy:return
 bank=Library.new()
 await stage(.21,"点亮维港天际线")
 if busy:return
 cam=Camera3D.new()
 cam.set_cull_mask_value(18,false) # Mirror-only interiors
 cam.near=.061
 cam.far=8920.
 cam.fov=53.
 cam.current=true
 add_child(cam)
 sound=Sound.new()
 add_child(sound)
 sound.build()
 sound.master=prefs.gain
 sound.muted=prefs.muted
 sound.levels()
 city=District.new()
 add_child(city)
 city.visible=false
 city.prepare(bank)
 city.world_lod=quality
 var start=city.grounded(arrival[5][2],arrival[5][3])
 await stage(.29,"加载两岸街区")
 if busy:return
 await city.load_city(start,!debug_args.has("--small"),not test_run)
 if busy:return
 await stage(.58,"规划街上车流")
 if busy:return
 city.read_life()
 var kai=preload("res://scripts/hkia_t1/kai_tak.gd").new()
 kai.name="KaiTakAirport"
 city.surface_root.add_child(kai)
 city.kai_tak=kai
 kai.build(self)
 atlas.build(city.stops)
 city.set_lod(quality)
 await stage(.72,"装配人物和车辆")
 if busy:return
 player=CharacterBody3D.new()
 player.name="Visitor"
 player.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
 player.safe_margin=.012
 add_child(player)
 player.position=start
 var collider=CollisionShape3D.new()
 player.add_child(collider)
 avatar=Human.new()
 player.add_child(avatar)
 avatar.build("evan",true)
 avatar.costume(bank)
 avatar.rotation.y=yaw+PI
 cars=Mobility.new()
 add_child(cars)
 cars.build(city,bank,player,collider,avatar,quality)
 ding.init(city)
 city.crossings.tramway.schedules=ding.lines
 shadow=MeshInstance3D.new()
 shadow.mesh=PlaneMesh.new()
 shadow.mesh.size=Vector2(2.34,2.34)
 soles=ShaderMaterial.new()
 soles.shader=preload("res://shaders/footprint.gdshader")
 shadow.mesh.material=soles
 shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shadow.position.y=.0021
 player.add_child(shadow)
 explore=Explore.new()
 add_child(explore)
 explore.build(self)
 arcade=Arcade.new()
 add_child(arcade)
 arcade.setup(self)
 melee=Melee.new()
 add_child(melee)
 melee.setup(self)
 await stage(.81,"开启车站与码头")
 if busy:return
 scenery=Scenery.new()
 add_child(scenery)
 scenery.visible=false
 scenery.build(city,bank,quality)
 cars.impacts.scenery=scenery
 cars.audio_fx=sound
 scenery.spread(start,true)
 air=Air.new()
 add_child(air)
 air.vapour.mist=clampi(int(last_save.get("mist",1)),0,2)
 air.build(bank,cam,quality,1)
 if prefs.scaler!=0:air.scaling(prefs.scaler)
 air.build_glazing(city)
 # Build one island per loading frame. Opening a nearby gate should never
 # have to construct all four islands, the concourse and 24 aircraft.
 for section in 5:
  await stage(.85+.016*section,"准备启德机场")
  if busy:return
  kai.warm_terminal()
 await stage(.94,"对焦星光大道")
 if busy:return
 lens_controls.golden=last_save.get("golden",false)
 lens_controls.follow_time(self)
 if debug_args.has("--capture"):air.water_visible=true
 opener.frame(self,true)
 scenery.shipping.stage(.55)
 title_camera()
 city.visible=true
 scenery.visible=true
 avatar.visible=true
 shadow.visible=false
 add_child(districts)
 districts.setup(self)
 districts.entries.YUL=preload("res://scripts/market_precinct.gd")
 districts.entries.common=preload("res://scripts/harbour_precinct.gd")
 loaded=true
 panel="title"
 last_land=start
 sound.radio_on=false
 hud.choice=0
 if not last_save.is_empty():
  player_save_label=last_save.get("district","中环")
 if not test_run:fade_in(.84)
 print("HARBOURLIGHT READY   ",version,"   ",Time.get_ticks_msec()-build_timer," ms   ",city.high_rises.size()," city blocks   ",city.traffic.size()," lanes   ",city.stops.size()," stops")
 if debug_args.has("--smoke"):
  begin(false)
  call_deferred("smoke")
 elif debug_args.has("--test") or debug_args.has("--capture"):
  call_deferred("run_diagnostics")

func smoke():
 for j in 9:await get_tree().physics_frame
 print("SMOKE   ",player.position,"   ",cars.parked.size()," cars   ",cars.people.size()," pedestrians   ",city.is_land(player.position.x,player.position.z))
 shutdown()

func shutdown():
 if busy:return
 walkbook.finish_writes()
 if is_instance_valid(districts):districts.shutdown()
 prefs.save(self)
 busy=true
 diagnostic.finish()
 if vignette:vignette.visible=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 if hud:
  hud.visible=true
  hud.queue_redraw()
 set_process(false)
 set_physics_process(false)
 if bank:bank.finish_async()
 if sound:sound.quiet()
 # Stop all capture viewports before unbinding external textures. Otherwise
 # the mirror passes can request new material pipelines while we are closing.
 if DisplayServer.get_name()!="headless":
  get_viewport().disable_3d=true
  for vp in find_children("*","SubViewport",true,false):
   vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
   vp.disable_3d=true
  await get_tree().process_frame
 if air and air.rayglass:air.rayglass.shutdown()
 # Leave the 2D closing card alive, but retire the 3D world before draining
 # compiler jobs. Texture pages can be released even on low-memory drivers.
 if loaded and DisplayServer.get_name()!="headless":
  loaded=false
  for n in [air,scenery,explore,arcade,cars,player,city,cam]:
   if is_instance_valid(n):n.queue_free()
  await get_tree().process_frame
  soles=null
  bank=null
  vignette.material=null
  if test_run:print("RELEASE SKYLINE  ",Engine.get_process_frames())
 for i in range(4):await get_tree().process_frame
 if test_run:
  print("FINAL FRAME  ",int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.)," MB  pipelines ",
   RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH),"/",
   RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE),"/",
   RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),"/",
   RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION))
 # Godot 4.7.2 can enter script shutdown with deferred, low-priority
 # pipeline work still queued. Pass two FIFO markers through that queue
 # before quitting, while the window and the main loop can still respond.
 if DisplayServer.get_name()!="headless":
  var t=Time.get_ticks_msec()
  for round_index in 2:
   var marker=WorkerThreadPool.add_task(_drain_pipeline,false,"Harbourlight: finish frame")
   if marker>=0:
    while not WorkerThreadPool.is_task_completed(marker):
     if hud:hud.queue_redraw()
     await get_tree().process_frame
    WorkerThreadPool.wait_for_task_completion(marker)
   await get_tree().process_frame
  if test_run:print("GRAPHICS DRAINED ",Time.get_ticks_msec()-t," ms")
 get_tree().quit()

# A SceneTree stop (including an editor stop) can bypass the normal asynchronous
# shutdown. Finish queued resource work before the renderer drops its caches.
func _exit_tree():
 if Input.joy_connection_changed.is_connected(pad.connection):
  Input.joy_connection_changed.disconnect(pad.connection)
 if bank:bank.finish_async()
 if busy:return
 if is_instance_valid(sound):sound.quiet()
 if DisplayServer.get_name()=="headless":return
 RenderingServer.force_sync()
 var marker=WorkerThreadPool.add_task(_drain_pipeline,false,"Harbourlight: scene exit")
 if marker>=0:WorkerThreadPool.wait_for_task_completion(marker)
 if OS.is_debug_build():print("SCENE EXIT   ",Engine.get_process_frames()," frames")

static func _drain_pipeline():
 pass

func run_diagnostics():
 var script=load("res://scripts/verify.gd")
 if script!=null:
  var test=script.new()
  add_child(test)
  await test.run(self)
  if not test.errors.is_empty():
   get_tree().quit(2)
   return
 shutdown()

func title_camera():
 opener.continuous(self,cinema_t)
 air.update_mirror()

# A reversible entry point to the waterfront from the cover. No autosave
# until the visitor elects to walk here. Both the original position and
# colour settings are retained when returning to the cover.
func view_harbour():
 if busy or not loaded or started or panel!="title":return
 title_preview={"sun":lens_controls.golden,"mist":air.vapour.mist,"sky":air.weather,"clock":air.clock_id}
 opener.clear(self)
 started=true
 close_panel()
 grounded=true
 tutorial=.0
 first=false
 locations.change(self,1)
 if not lens_controls.in_sun(self) or air.vapour.mist!=2 or air.weather!=0:lens_controls.warm_key(self)
 msg_time=.0
 cam.reset_physics_interpolation()

func back_to_title():
 var old=title_preview
 title_preview={}
 started=false
 free_cam=false
 hide_hud=false
 grounded=true
 camera_reset=true
 lens_controls.golden=old.sun
 air.vapour.mist=int(old.mist)
 air.set_weather(int(old.sky))
 change_time(int(old.clock),false)
 air.vapour.switch(air)
 lens_controls.defaults(self)
 open_panel("title")
 cinema_t=.0
 opener.frame(self,true)
 scenery.shipping.stage(.55)
 title_camera()
 avatar.visible=true
 shadow.visible=false
 msg_time=.0
 fade_in(.3)

func begin(resume:bool):
 if not loaded:return
 opener.clear(self)
 started=true
 hud.choice=0
 panel=""
 if not test_run:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 if resume and not last_save.is_empty():
  load_progression()
 else:
  explore.souvenirs.clear()
  districts.restore({})
  change_time(1,false)
  warp(arrival[0][2],arrival[0][3],arrival[0][4],false)
  visited["0"]=true
  notice("中环海滨   ·   Evan Brooks",2.6)
  tutorial=19.
 camera_reset=true
 fade_in(.46)
 sound.cue("ticket")
 cars.street_lights(player.position)
 update_camera(.016)
 air.update_mirror(true)

func change_time(_id:int=1,notify=true,manual=false):
 var id=clampi(_id,0,3) if manual else 1
 city.show_time(id)
 if explore.current<0:air.set_time(id)
 else:
  air.set_time(id)
  if explore.ride_id!=4:
   air.mode_inside(true)
   if is_instance_valid(explore.interior):explore.interior.adapt()
 lens_controls.follow_time(self)
 if notify:notice(Air.LABELS[id]+"   ·   Shift+T 切换时段")
 scenery.light_tick=0.
 sound.cue("click",-4.)

func light_pick(direction:int=1,shortcut=false):
 var sky=air.vapour
 if shortcut and explore.current>=0:
  notice("走到室外后按 K 调整夕阳光雾")
  return
 if shortcut and air.clock_id!=1:
  change_time(1,false)
 else:
  sky.mist=posmod(sky.mist+direction,sky.ATMOSPHERE.size())
  if air.clock_id==1 and not air.indoors:sky.switch(air)
 if shortcut:
  notice("夕阳光雾   ·   "+sky.ATMOSPHERE[sky.mist]+("   ·   L 切换至中高画质可见光束" if quality==0 else ""),2.4)

func render_pick(index:int):
 air.scaling(index)
 if timing.active:timing.reset()
 notice("渲染分辨率   ·   "+air.scaled_label())
 sound.cue("click")
func quality_pick(q:int):
 quality=posmod(q,3)
 if timing.active:timing.reset()
 air.set_quality(quality)
 if is_instance_valid(explore.interior):explore.interior.adapt()
 city.set_lod(quality)
 cars.config=quality
 scenery.refresh_lod(quality)
 scenery.spread(player.position if not started or explore.current<0 else explore.back_position,true)
 if not started:opener.frame(self,true)
 sound.cue("click")
 camera_reset=true

func release_controls():
 pad.reset()
 fired=false
 press_pending=false
 armed=false
 weapon_time=.0
 if melee:melee.clear()
 rearview=false
 jump_buffer=.0

var pause_after_boarding=false
func open_panel(p:String):
 if boarding.busy:
  if p=="pause":pause_after_boarding=true
  return
 hud.boxes.clear()
 if explore and explore.crossing>0.:explore.cancel_entry()
 if p=="map":hud.switch_map(hud.in_region())
 if p=="help":help_back=panel
 panel=p
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 release_controls()
 hud.choice=hud.last_local if p=="promenade" else 0
 hud.hover=-1
 hud.map_hover=-1
 sound.cue("click")

func close_panel():
 pad.reset()
 panel=""
 if not test_run:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 hud.hover=-1
 sound.cue("click")
 camera_reset=true
 msg_time=0.

func notice(text:String,duration:float=2.35):
 msg=text
 msg_time=duration

func fade_in(seconds:float):
 fade_length=maxf(.02,seconds)
 fade=fade_length

func clear_targets():
 if arcade:arcade.clear()
 if melee:melee.clear()
 armed=false
 fired=false
 press_pending=false
 weapon_time=0.
 if avatar:
  avatar.aim_amt=0.
  avatar.pov(false)
  avatar.kick=0.
  avatar.set_punch_state({"active":false,"hand":-1.,"weight":.0,"extend":.0,"windup":.0,"power":1.})

func state_data():
 if locations.active():
  var entry=locations.record()
  entry.mist=air.vapour.mist
  entry.golden=lens_controls.golden
  entry.suburbs=districts.progress()
  return entry
 var place=explore.back_position if explore.current>=0 else player.position
 var face=explore.back_yaw if explore.current>=0 else yaw
 var record={"v":1,"x":place.x,"z":place.z,"face":face,"time":air.clock_id,"quality":quality,"weather":air.weather,"mist":air.vapour.mist,"golden":lens_controls.golden,"radio":sound.radio_on,"muted":sound.muted,"mouse":mouse_factor,"places":visited,"rooms":explore.last_visited,"stamps":explore.souvenirs,"meters":sum_distance,"best":arcade.record,"district":last_district,"car":cars.type_id,"angle":cars.yaw,"paint_id":cars.chassis_code}
 record.suburbs=districts.progress()
 if explore.current<0 and not cars.driving and districts.active=="SHT":
  # A mid-jump save belongs to the last supported foot, never the air below it.
  var foot=place if grounded else last_land
  var bridge=city.street_y(foot.x,foot.z,foot.y-.082)
  var deck=districts.street_y(foot.x,foot.z,foot.y-.082,bridge)
  if deck>bridge+.06 and absf(foot.y-.082-deck)<.21:
   record.deck_y=deck
   record.x=foot.x
   record.z=foot.z
 return record

func read_slot(path:String) -> Dictionary:
 if not FileAccess.file_exists(path):return {}
 var f=FileAccess.open(path,FileAccess.READ)
 if not f or f.get_length()<4 or f.get_length()>8388608:return {}
 var json=JSON.new()
 if json.parse(f.get_as_text())!=OK:return {}
 var result=json.data
 if not result is Dictionary or result.get("v",0)!=1 or not (result.has("x") and result.has("z")):return {}
 for k in ["x","z","deck_y","face","time","weather","mist","quality","mouse","meters","best","car","angle","paint_id"]:
  if result.has(k) and (typeof(result[k]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(result[k]))):return {}
 # Match the surveyed 12 m terrain grid, including Tung Chung and HKIA.
 if result.x<RegionGrid.ORIGIN_X or result.x>RegionGrid.ORIGIN_X+12.*(RegionGrid.X_COUNT-1):return {}
 if result.z<RegionGrid.ORIGIN_Z or result.z>RegionGrid.ORIGIN_Z+12.*(RegionGrid.Z_COUNT-1):return {}
 for k in ["rooms","places","stamps"]:
  if result.has(k) and not result[k] is Dictionary:return {}
 for k in ["muted","radio","golden"]:
  if result.has(k) and not result[k] is bool:return {}
 if result.has("district") and not result.district is String:return {}
 for item in result.get("stamps",{}).values():
  if not item is String or item.length()>160:return {}
 return result

func read_progress(path:String) -> Dictionary:
 for suffix in ["",".new",".bak"]:
  var entry=read_slot(path+suffix)
  if not entry.is_empty():return entry
 return {}

func resume_file(current:String,earlier:String)->Dictionary:
 var result=read_progress(current)
 if not result.is_empty():return result
 return read_progress(earlier)

func write_progress(path:String,data:Dictionary) -> bool:
 # Keep the last good file on disk at every stage, including after interrupted startups.
 var dst=ProjectSettings.globalize_path(path)
 # A previous run may have stopped after rotating the primary and before
 # promoting .new. Never open that last readable checkpoint for writing.
 var pending=dst+".new"
 var tmp=dst+".writing"
 var previous=dst+".bak"
 var out=FileAccess.open(tmp,FileAccess.WRITE)
 if not out:return false
 out.store_string(JSON.stringify(data,"",false)) # Keep the stamp album in visit order.
 out.flush()
 var ok=out.get_error()==OK
 out.close()
 if not ok or read_slot(tmp).is_empty():
  DirAccess.remove_absolute(tmp)
  return false
 # Recover an interrupted promotion before rotating again. A valid primary
 # always wins, matching read_progress's priority.
 if FileAccess.file_exists(pending):
  if read_slot(dst).is_empty() and not read_slot(pending).is_empty():
   if FileAccess.file_exists(dst) and DirAccess.remove_absolute(dst)!=OK:return false
   if DirAccess.rename_absolute(pending,dst)!=OK:return false
  elif DirAccess.remove_absolute(pending)!=OK:return false
 if DirAccess.rename_absolute(tmp,pending)!=OK:return false
 if FileAccess.file_exists(dst):
  if not read_slot(dst).is_empty():
   if FileAccess.file_exists(previous) and DirAccess.remove_absolute(previous)!=OK:return false
   if DirAccess.rename_absolute(dst,previous)!=OK:return false
  elif DirAccess.remove_absolute(dst)!=OK:return false
 if DirAccess.rename_absolute(pending,dst)!=OK:
  if FileAccess.file_exists(previous):DirAccess.copy_absolute(previous,dst)
  return false
 return true

func save_progress(manual=false):
 if not loaded or not started or not title_preview.is_empty():return true
 var record=state_data()
 autosave=0.
 if not test_run and not write_progress(SAVE_FILE,record):
  notice("本地存档写入失败，请检查剩余空间",4.5)
  return false
 last_save=record.duplicate(true)
 if manual:
  sound.cue("chime")
  notice("漫游进度已保存")
 return true

func restore_deck(p:Dictionary):
 if districts.active=="SHT" and p.has("deck_y") and p.get("car",-1)<0:
  var pos=player.position
  var bridge=districts.street_y(pos.x,pos.z,float(p.deck_y),pos.y-.082)
  if absf(bridge-p.deck_y)<.18 and bridge>pos.y-.07:
   player.position.y=bridge+.082
   last_land=player.position
   player.reset_physics_interpolation()

func load_progression():
 if last_save.is_empty():
  notice("尚无本地漫游记录")
  return
 if explore.current>=0:explore.leave(false)
 if cars.driving:cars.leave(true)
 var p=last_save
 districts.restore(p.suburbs if p.get("suburbs") is Dictionary else {})
 var x=float(p.get("x",arrival[0][2]))
 var z=float(p.get("z",arrival[0][3]))
 if not city.is_land(x,z):x=arrival[0][2];z=arrival[0][3]
 limits.build(self)
 var relocate=limits.gap(Vector2(x,z))>.0
 if relocate:
  var station_exit=limits.nearest_exit(self,Vector2(x,z))
  x=station_exit.x
  z=station_exit.y
 warp(x,z,float(p.get("face",0.)),false)
 if not relocate:restore_deck(p)
 air.vapour.mist=clampi(int(p.get("mist",1)),0,2)
 lens_controls.golden=p.get("golden",false)
 change_time(1,false) # The playable world starts in the same late light on resume.
 air.set_weather(clampi(int(p.get("weather",0)),0,2))
 visited=p.get("places",{}).duplicate()
 explore.last_visited=p.get("rooms",{}).duplicate()
 explore.souvenirs=p.stamps.duplicate() if p.get("stamps") is Dictionary else {}
 arcade.record=int(p.get("best",0))
 sound.radio_on=p.get("radio",false)
 sum_distance=float(p.get("meters",0.))
 var ct=clampi(int(p.get("car",-1)),-1,8)
 if ct>=0 and not relocate:
  var nearby=cars.near_car(player.position,.82)
  if nearby!=null:
   if nearby.id>0:cars.gone[nearby.id]=true
   cars.remove_car(nearby)
  cars.enter(ct,player.position,p.get("angle",yaw),int(p.get("paint_id",0)))
  yaw=cars.yaw
  pitch=-.182
 notice("旧位置在开放范围外，已返回附近港铁站" if relocate else "已回到上次的位置")

func warp(x:float,z:float,angle:float,keep_car=false,stream_neighbours=false):
 # A bad destination cannot enter the road grid, terrain lookup or camera.
 if not is_finite(x) or not is_finite(z):
  x=arrival[0][2]
  z=arrival[0][3]
 if not is_finite(angle):angle=arrival[0][4]
 atlas.foot.clear()
 taxi.stop(self)
 ding.reset()
 if not keep_car:
  ding.remaining=[]
  ding.connect=false
 if explore.crossing>0.:explore.cancel_entry()
 if explore.current>=0:explore.leave(false)
 explore.until_clear=false
 if free_cam:end_photo()
 clear_targets()
 if cars.driving and not keep_car:cars.leave(true)
 if not city.is_land(x,z):
  x=arrival[0][2]
  z=arrival[0][3]
  angle=arrival[0][4]
 var p=city.grounded(x,z)
 player.position=p
 city.update_area(p,true)
 scenery.spread(p,not stream_neighbours)
 cars.clear_beyond(p)
 if not cars.driving and city.in_shell(p):
  p=street_recovery(p)
  player.position=p
  scenery.spread(p,true)
 cars.impacts.clear_player()
 motion=Vector3.ZERO
 fall=0.
 grounded=true
 jump_buffer=0.
 last_on_ground=0.
 yaw=angle
 pitch=-.105 if not cars.driving else -.182
 first=false
 avatar.visible=not cars.driving
 if cars.driving:
  cars.yaw=yaw
  player.rotation.y=yaw
  cars.speed=0.
  cars.angular=0.
  cars.last_safe=p
  cars.on_track()
 else:
  avatar.rotation.y=yaw+PI
  avatar.reset_stride()
 last_land=p
 districts.update_area(self,p,true)
 atlas.set_point(Vector2(p.x,p.z),point_way,true)
 explore.probe(p,true)
 nearest=null
 street_left=0.
 camera_reset=true
 fade_in(.46)
 last_district=explore.name_at(p)
 dry_lag=0.
 if started:
  if cars.stream_eye.distance_squared_to(p)>18496.:
   cars.population(p,true)
  else:
   cars.waiting.scan(cars,p,true)
   cars.fill_parked(p,true)
  cars.street_lights(p)
 player.reset_physics_interpolation()

func visit(index:int):
 if index<0 or index>=arrival.size():return
 if panel!="":close_panel()
 var r=arrival[index]
 warp(r[2],r[3],r[4],false)
 point_way=Vector2.INF
 atlas.set_point(Vector2.ZERO,point_way)
 sound.cue("ticket")
 if index in [18,19,21]:notice("按 E 进楼，再按 Q "+("前往天台，也可以按 F 去办公室" if index==18 else "坐下用餐"),3.2)
 elif index==23:notice("元朗青岭苑   ·   楼门前 F 选层，E 进屋",4.1)
 elif index in [20,22]:notice(r[0]+"   ·   按 E 进楼",3.1)
 else:notice("已到达   "+r[0])
 tutorial=0.

func street_recovery(p:Vector3,force=false)->Vector3:
 # Look for a flat, walkable landing next to the offending shell. Prefer
 # the last good spot when it is still in the same street.
 if not force and not city.in_shell(p):return p
 if last_land.distance_to(p)<14. and last_land.distance_to(p)>1. and not city.in_shell(last_land) and cars.can_fit(last_land,.39):
  return city.grounded(last_land.x,last_land.z)
 for radius in [.61,1.15,1.91,2.86,4.37,6.3,9.,12.,16.,21.,28.,38.,51.,64.,86.,114.,160.,216.]:
  for j in 24:
   var rad=TAU*float(j)/24.+radius*.083
   var at=city.grounded(p.x+radius*cos(rad),p.z+radius*sin(rad))
   if city.in_shell(at) or not cars.can_fit(at,.4):continue
   var good=0
   for direction in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
    var side=at+direction*1.53
    if not city.in_shell(side) and city.is_land(side.x,side.z) and absf(city.ground(side.x,side.z)-at.y)<.56:good+=1
   if good>=2:return at
 return city.grounded(arrival[0][2],arrival[0][3])
func respawn_car():
 if not cars.driving:
  if explore.current>=0:
   if explore.current==7:explore.metro.surface(explore)
   else:explore.leave()
   return
  var clear=street_recovery(player.position,true)
  warp(clear.x,clear.z,yaw)
  notice("已回到附近可步行的街面")
  return
 var p=player.position
 if cars.type_id==8:
  if ding.active and cars.guide and not ding.arrived:
   var route=ding.live
   var next_stop=ding.next
   var dest=ding.end
   var line=ding.lines[route]
   var distance=minf(cars.guide.cursor+12.,line.stops[next_stop][3])
   var pose=city.crossings.tramway.chassis(line,distance)
   var upper_seat=cars.upper_view
   var inside=first
   warp(pose.x,pose.z,pose.y,true)
   first=inside
   cars.upper_view=upper_seat
   ding.engage(self,route,distance,next_stop,dest)
   notice("已回到路轨    ·    继续前往 "+line.stops[dest][0])
   return
  var track=city.crossings.tramway.recover(cars,p)
  if track!=null:
   warp(track.x,track.z,track.y,true)
   notice("电车已回到路轨")
   return
 var best=null
 var dist=1e15
 for k in city.neighbors(p,2):
  for id in city.zones.get(k,{}).get("links",[]):
   var path=city.traffic[int(id)][0]
   for i in range(0,path.size()-2,2):
    var a=Vector2(path[i],path[i+1])
    var z=Vector2(path[i+2],path[i+3])
    var mid=a.lerp(z,.5)
    var u=mid.distance_squared_to(Vector2(p.x,p.z))
    if u<dist and u>19. and a.distance_to(z)>4.86 and city.is_land(mid.x,mid.y) and cars.can_fit(city.grounded(mid.x,mid.y),1.12):
     best=[mid.x,mid.y,atan2(a.x-z.x,a.y-z.y)]
     dist=u
 if best:
  warp(best[0],best[1],best[2],true)
  notice("车辆已返回附近道路")
 else:
  warp(-846.86,1000.8,-.36,true)
  notice("已返回中环海滨")

func f_key():
 if boarding.busy:return
 if avatar.balance.active:return
 if scenery.residences.select_floor(explore):return
 if explore.Estate.select_floor(explore):return
 if explore.hotel.available and not explore.hotel.floor_open:
  explore.hotel.front(explore)
  return
 if is_instance_valid(explore.interior):
  explore.interior.use()
  return
 if explore.current==1 and explore.suites.name_key=="westhall":
  if explore.ride_id<0:explore.west_lounge(false)
  return

 if explore.current==1:
  explore.suites.lift(explore)
  return
 if explore.current>=0:return
 if cars.driving:
  if ding.active and not ding.arrived and ding.dwell<=.0:
   ding.next_exit=true
   notice("将在下一站停车    ·    到站后按 F 下车")
   return
  if absf(cars.speed)>3.5:
   notice("请先减速或按住空格停车")
   return
  var old=cars.yaw
  if not cars.leave():
   notice("两侧空间不足，请把车向前开一点")
   return
  ding.on_alight(self)
  ding.reset()
  yaw=old
  pitch=-.129
  avatar.rotation.y=yaw+PI
  camera_reset=true
  first=false
  if cars.released:
   boarding.at(self,cars.released,false)
   cars.released=null
   return
  sound.cue("door")
  notice("步行模式",1.15)
 else:
  if ding.transfer(self):return
  var car=cars.near_car(player.position)
  if not car:
   notice("走到路边车辆旁，按 F 上车")
   return
  clear_targets()
  boarding.at(self,car,true)
  return
 shadow.visible=not cars.driving
 approach=-.1
 explore.probe(player.position,true)

func complete_vehicle(car,trip):
 if cars.claim(car):
  motion=Vector3.ZERO
  fall=0.
  first=false
  yaw=cars.yaw
  pitch=-.18
  camera_reset=true
  tutorial=11.
  sound.cue("door")
  if cars.type_id==8:
   if trip.size()>=4:
    cars.guide=null
    first=true
    cars.upper_view=true
    cab_look=Vector2(.0,-.106)
    ding.engage(self,trip[0],trip[1],trip[2],trip[3])
   elif car.has("service_id") and car.service_id>=0 and car.stop_idx<car.line.stops.size():
    ding.engage(self,car.service_id,car.cursor,maxi(1,car.stop_idx),car.line.stops.size()-1)
   elif not ding.board_street(self):notice("电车    W / S 驾驶    B 响铃    V 上层    U 线路图",4.)
  elif cars.type_id==7:notice("双层巴士   ·   按 V 切换驾驶座或上层前排",3.6)
  else:notice(cars.brand(cars.type_id,cars.chassis_code)+"   ·   已上车")
 shadow.visible=not cars.driving
 approach=-.1
 explore.probe(player.position,true)

func start_photo():
 lens_controls.tracking=false
 avatar.pov(false)
 if cars.driving and first:
  first=false
  cars.upper_view=false
  cars.cockpit(false)
  yaw=cars.yaw
  pitch=-.159
  camera_reset=true
  update_camera(.016)
 free_cam=true
 release_controls()
 hide_hud=false
 fixed_origin=cam.position
 photo_yaw=cam.rotation.y
 photo_pitch=cam.rotation.x
 photo_fov=cam.fov
 notice("摄影模式  ·  按 F12 保存无界面照片",2.75)

func end_photo():
 if locations.active():
  locations.leave(self)
  if not title_preview.is_empty():back_to_title()
  return
 lens_controls.clear(self)
 free_cam=false
 hide_hud=false
 camera_reset=true
 notice("已退出摄影模式",1.2)

func photo():
 if recording or busy or DisplayServer.get_name()=="headless":return
 recording=true
 hud.visible=false
 await RenderingServer.frame_post_draw
 if busy:return
 var image=get_viewport().get_texture().get_image()
 hud.visible=true
 var slot=walkbook.here(self)
 var recipe=Shotfile.stage(self)
 var result=await walkbook.save_image(self,image,slot,recipe)
 recording=false
 if busy:return
 if result.is_empty():
  notice("照片保存失败，请检查磁盘空间和目录写入权限")
  return
 photo_out=result[0]
 last_shot=result[1]
 if last_shot=="":notice("已保存照片，机位文件写入失败")
 elif not started or not title_preview.is_empty():notice("预览照片与机位已保存，开始游戏后按 O 和 D 查看文件")
 elif slot>=0:
  walkbook.selected=slot
  notice("已收录   ·   "+walkbook.TITLES[slot]+"      O   查看城市影集")
 else:notice("照片和机位已保存   ·   O 打开影集，按 D 查看文件")
 sound.cue("ticket")

func _notification(what):
 if busy:return
 if what==NOTIFICATION_WM_CLOSE_REQUEST:
  if loaded:save_progress()
  shutdown()
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:release_controls()
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and loaded and started and panel=="" and not test_run:
  open_panel("pause")

func toggle_fullscreen():
 if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
 else:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _input(event):
 if busy or not loaded:return
 if panel=="journey":
  if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:quick_journey.cancel(self)
  elif event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B:quick_journey.cancel(self)
  return
 if event is InputEventJoypadButton or event is InputEventJoypadMotion:
  pad.handle(self,event)
  return
 # A button may be released during a door transition, a ride or an overlay.
 # Never let the next gameplay tick inherit a press that has already ended.
 if event is InputEventMouseButton and not event.pressed:
  if event.button_index==MOUSE_BUTTON_LEFT:fired=false
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11:
  toggle_fullscreen()
  return
 if panel!="":
  hud.event_input(event)
  return
 if boarding.busy:
  if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:pause_after_boarding=true
  return
 if explore.crossing>0.:
  if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:explore.cancel_entry()
  return
 var ride=explore.ride_id
 if event is InputEventMouseMotion:
  var mouse_delta=event.screen_relative
  if mouse_delta==Vector2.ZERO:mouse_delta=event.relative
  var dx=mouse_delta.x*mouse_factor
  var dy=mouse_delta.y*mouse_factor
  if flying_hkg():
   var tr=explore.interior.trip
   if dx!=0. or dy!=0.:tr.seats.move(tr,dx,dy)
   return
  if free_cam:
   if dx!=.0 or dy!=.0:lens_controls.tracking=false
   photo_yaw-=dx*.66
   photo_pitch=clampf(photo_pitch-dy*.66,-1.515,1.515)
  elif ride==5:
   explore.cam_az=clampf(explore.cam_az-dx*.71,-.91,.95)
   explore.cam_el=clampf(explore.cam_el-dy*.71,-.55,1.23)
  elif ride==4 and explore.viewer_side!=0:
   explore.viewer_motion(dx,dy)
  elif ride in [0,1,2,4]:
   explore.cam_az-=dx
   explore.cam_el=clampf(explore.cam_el-dy,-.91,.066 if ride==1 and not explore.deck_view else .82)
  elif ride==-1 and cars.driving and first:
   cab_look.x=clampf(cab_look.x-dx*.77,-1.47,1.47)
   cab_look.y=clampf(cab_look.y-dy*.77,-.79,.56)
   last_drive_cam=4.25
  elif ride==-1:
   yaw=wrapf(yaw-dx,-PI,PI)
   pitch=clampf(pitch-dy,-1.269 if not cars.driving else -.93,1.291 if not cars.driving else .51)
   if cars.driving:last_drive_cam=3.5
  return
 if event is InputEventMouseButton:
  var scroll=1. if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.
  if flying_hkg():
   var tr=explore.interior.trip
   if event.pressed and scroll!=0.:tr.seats.move(tr,0.,0.,scroll)
   if event.pressed and event.button_index==MOUSE_BUTTON_MIDDLE:tr.key(KEY_R)
   return
  if event.pressed and scroll!=0.:
   if ride==1:explore.close_boat=clampf(explore.close_boat+scroll*3.,23.,73.)
   elif ride==4:
    if explore.viewer_side!=0:explore.viewer_fov=clampf(explore.viewer_fov+scroll*2.,10.,42.)
   elif free_cam:
    lens_controls.tracking=false
    photo_fov=clampf(photo_fov+scroll*3.,19.,89.)
   elif cars.driving:veh_zoom=clampf(veh_zoom+scroll*.72,4.3,13.8)
   else:camera_zoom=clampf(camera_zoom+scroll*.334,2.16,6.48)
  if ride<0 and not free_cam and not cars.driving:
   if event.button_index==MOUSE_BUTTON_LEFT:
    fired=event.pressed
    if fired:
     press_pending=true
  return
 if not event is InputEventKey:return
 var key=event.physical_keycode if event.physical_keycode!=0 else event.keycode
 if free_cam and event.pressed and lens_controls.key(self,key,event.echo):return
 if event.echo:return
 if key==KEY_C and cars.driving:rearview=event.pressed
 if not event.pressed:return
 if flying_hkg() and key not in [KEY_ESCAPE,KEY_H]:
  explore.interior.trip.key(key)
  return
 if key==KEY_SPACE and explore.current==7 and is_instance_valid(explore.interior) and explore.interior.has_method("goal_station") and explore.interior.public_hall.riding:
  explore.interior.public_hall.skip()
  return
 if key==KEY_F6:
  air.rayglass.request(not air.rayglass.enabled)
  return
 if key==KEY_F7:
  render_pick(air.scaler+(-1 if event.shift_pressed else 1))
  return
 if key==KEY_M and explore.current==7 and is_instance_valid(explore.interior) and explore.interior.has_method("goal_station") and explore.interior.apm.active and not explore.interior.apm.on_board:
  explore.interior.apm.planner(explore.interior)
  return
 if key==KEY_M and explore.current==7 and is_instance_valid(explore.interior) and explore.interior.has_method("goal_station") and not explore.interior.kai_service.is_empty():
  # The standalone Kai Tak bridge uses an airport room with no MTR
  # platform, train or timetable. Never pass that room to the rail planner.
  if event.shift_pressed:
   explore.interior.return_kai()
   quick_journey.residence(self)
  else:notice("Q 返回启德大堂    ·    F3 本场导航")
  return
 if key in [KEY_F,KEY_Q,KEY_F3] and explore.current==7 and is_instance_valid(explore.interior) and explore.interior.has_method("goal_station") and not explore.interior.kai_service.is_empty():
  explore.interior.return_kai()
  if key==KEY_F3:airport_menu.open(self)
  elif key==KEY_F:
   airport_menu.kai_mode=true
   city.kai_tak.departures.open(self,true)
  return
 if key==KEY_F3 and airport_menu.available(self):
  airport_menu.open(self)
  return
 if key==KEY_F8:
  timing.toggle(event.shift_pressed)
  return
 if key==KEY_O and started and title_preview.is_empty():
  if recording:notice("正在保存照片，请稍候")
  else:walkbook.open(self)
  return
 if key==KEY_F12:photo();return
 if key==KEY_H:hide_hud=!hide_hud;return
 if explore.current==7 and is_instance_valid(explore.interior) and explore.interior.has_method("goal_station") and explore.interior.apm.active and not explore.interior.apm.on_board and key in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:
  explore.interior.apm.select_stop(explore.interior,[2,1,3,4,0][key-KEY_1])
  return
 if explore.current==7 and is_instance_valid(explore.interior) and explore.interior.has_method("goal_station") and explore.interior.apm.on_board:
  if key==KEY_ESCAPE:open_panel("pause")
  elif key==KEY_SPACE:explore.interior.apm.skip=true
  elif key in [KEY_F,KEY_E,KEY_Q]:explore.interior.apm.use(explore.interior)
  return
 if key==KEY_F4:
  if ride in [0,3]:notice("到室外后按 F4 看维港暖阳")
  else:lens_controls.warm_key(self)
  return
 if key==KEY_K and ride not in [0,3]:
  light_pick(-1 if event.shift_pressed else 1,true)
  return
 if key==KEY_F2:
  locations.change(self,-1 if event.shift_pressed else 1)
  return
 if locations.active():
  if key==KEY_C and locations.index<2:
   lens_controls.travel(self)
   notice("缓慢运镜" if lens_controls.tracking else "已停止运镜",1.23)
   return
  if key==KEY_SPACE:
   locations.live=not locations.live
   notice("车流继续" if locations.live else "已定格车流",1.22)
   return
  if key in [KEY_ENTER,KEY_KP_ENTER]:
   title_preview={}
   locations.leave(self,true)
   return
 if key==KEY_ESCAPE:
  if free_cam:end_photo()
  else:open_panel("pause")
  return
 if key==KEY_Y and ride not in [0,3]:
  air.set_weather(air.weather+1)
  if is_instance_valid(explore.interior):explore.interior.adapt()
  notice("天气   ·   "+Air.WEATHER_LABELS[air.weather])
  return
 if ride>=0:
  if ride==5 and explore.suites.audition and key in [KEY_F,KEY_N]:explore.suites.toggle_listen(explore)
  if ride==5 and (explore.suites.page_shader!=null or explore.suites.plan.has("views")):
   if key in [KEY_F,KEY_RIGHT,KEY_D]:explore.suites.page(explore,1)
   if key in [KEY_LEFT,KEY_A]:explore.suites.page(explore,-1)
  if key==KEY_V and ride==0:explore.rail.set_seat(explore)
  if key==KEY_V and ride==1:explore.deck()
  if key==KEY_V and ride==4:explore.switch_viewer()
  if key==KEY_T and ride in [1,2,4]:notice(Air.LABELS[air.clock_id]+"   ·   Y 天气 / K 光雾",1.8)
  if key in [KEY_SPACE,KEY_E,KEY_ENTER] or (key==KEY_Q and ride in [4,5]):explore.finish_ride()
  return
 if key==KEY_P:
  if free_cam:end_photo()
  else:start_photo()
  return
 if key==KEY_T:
  if event.shift_pressed and explore.current<0:change_time(1+posmod(air.clock_id,3),true,true)
  else:notice(Air.LABELS[air.clock_id]+"   ·   Shift+T 时段 / Y 天气 / K 光雾",1.8)
  return
 if free_cam:return
 if is_instance_valid(explore.interior) and explore.interior.moving_lift():return
 if key in [KEY_E,KEY_F] and airport_menu.available(self) and city.kai_tak.departures.local_airport(self):
  var kai=city.kai_tak.departures
  if key==KEY_F:
   airport_menu.kai_mode=true
   kai.open(self,true)
   return
  if kai.use(self):return
 match key:
  KEY_X:
   if cars.driving and cars.type_id==0:taxi.toggle(self)
  KEY_Z:
   if explore.current<0 and not cars.driving and districts.interact(self):
    sound.cue("ticket")
  KEY_U:ding.open(self)
  KEY_I:
   if explore.current==7:explore.metro.show(explore)
   elif explore.current<0 and not cars.driving:
    hud.open_stations()
  KEY_E:explore.request_entry()
  KEY_Q:explore.activity()
  KEY_F:f_key()
  KEY_SPACE:
   if not cars.driving:jump_buffer=.165
  KEY_V:
   if cars.type_id>=7 and first and not cars.upper_view:
    cars.upper_view=true
   else:
    cars.upper_view=false
    first=!first
   camera_reset=true
   if cars.driving:
    yaw=cars.yaw
    pitch=-.183
    last_drive_cam=0.
    cab_look=Vector2(0.,-.098)
   notice("上层前排" if cars.upper_view else "驾驶座视角" if cars.driving and first else "第一人称" if first else "跟随视角",1.15)
  KEY_G:
   if not cars.driving:
    clear_targets()
    notice("全港和平漫步  ·  鼠标左键可徒手挥拳",1.8)
  KEY_M:
   if explore.current>=0:
    if explore.current==7:explore.metro.show(explore)
    else:notice("请先按 E 回到街上")
   elif event.shift_pressed and not cars.driving:quick_journey.residence(self)
   else:open_panel("map")
  KEY_F1:open_panel("help")
  KEY_F5:save_progress(true)
  KEY_F9:load_progression()
  KEY_F10:open_panel("promenade")
  KEY_R:respawn_car()
  KEY_N:
   sound.radio()
   notice("港湾电台  /  失重夜航" if sound.radio_on else "电台已关闭")
  KEY_B:
   if cars.driving:sound.cue("trambell" if cars.type_id==8 else "horn")
  KEY_L:
   quality_pick(quality+1)
   notice("画质  ·  "+["流畅","均衡","高画质"][quality])
  KEY_J:
   sound.muted=!sound.muted
   sound.levels()
   notice("声音已关闭" if sound.muted else "声音已开启")
  KEY_TAB:run_toggle=!run_toggle;notice("常跑开启" if run_toggle else "常跑关闭",1.)
  KEY_HOME:visit(0)

func down(key:Key)->float:
 return 1. if Input.is_physical_key_pressed(key) else pad.amount(self,key)

func walk_level(x:float,z:float,ref:float)->float:
 var road=city.street_y(x,z,ref)
 if districts.active=="SHT":road=districts.street_y(x,z,ref,road)
 return road+.082+city.metro.outdoor_tread(x,z)

func flying_hkg():
 return explore.current==7 and is_instance_valid(explore.interior) and explore.interior.has_method("goal_station") and explore.interior.trip.active
func indoor_cart():
 if explore.current==7 and is_instance_valid(explore.interior) and explore.interior.has_method("goal_station"):
  return explore.interior.carts.active!=""
 return false
var fast_braking=false
const STREET_RUN=7.60
const INDOOR_RUN=4.40
func walking(dt:float,axis:Vector2,run:bool):
 if flying_hkg():return
 if explore.current==7 and is_instance_valid(explore.interior) and explore.interior.has_method("goal_station") and explore.interior.public_hall and explore.interior.public_hall.riding:
  explore.interior.public_hall.aisle(dt,axis)
  return
 if indoor_cart():
  explore.interior.carts.drive(dt,axis)
  return
 var p=player.position
 var inside=explore.current>=0
 var target=Basis(Vector3.UP,yaw)*Vector3(axis.x,0,axis.y)
 var sprint=INDOOR_RUN if inside else STREET_RUN
 var cap=sprint if run else (1.93 if inside else 1.76)
 if avatar.balance.active:
  cap=.0
  motion=Vector3.ZERO
  jump_buffer=.0
  release_controls()
 var want=target*cap
 cars.impacts.oncoming=want if not inside else Vector3.ZERO
 # Speed and facing converge separately. Decelerate into a pivot and use
 # a short push-off instead of rotating an entire stride on the planted toe.
 var reverse=motion.dot(want)<-.02
 var decel=want.length_squared()+.01<motion.length_squared()
 var rate=19.8 if reverse else (17.8 if decel else (12.62 if run else 10.8))
 # Preserve the launch time and the old braking distance, including
 # releasing Shift and the direction key together at a doorway.
 var previous_cap=3.75 if inside else 6.18
 if reverse or decel:
  if motion.length_squared()>previous_cap*previous_cap:fast_braking=true
  if fast_braking:rate*=pow(sprint/previous_cap,2.)
 else:
  fast_braking=false
  if run:rate*=sprint/previous_cap
 if not grounded:rate=8.9
 motion=motion.move_toward(want,rate*dt)
 var before=player.position
 var adjust=motion*dt+cars.impacts.walk_motion(dt)
 var collision=player.move_and_collide(adjust)
 if collision!=null:
  cars.impacts.walker_contact(collision,motion.length())
  var hitdir=collision.get_normal()
  var excess=collision.get_remainder().slide(hitdir)
  excess.y=0.
  if excess.length_squared()>.000001:player.move_and_collide(excess)
  motion=motion.slide(hitdir)
  motion.y=0.
 var q=player.position
 var foot=before.y-.082
 if grounded or inside:launch_floor=-INF
 elif is_finite(launch_floor):foot=minf(foot,launch_floor)
 var ground=explore.indoor_y(q) if inside else walk_level(q.x,q.z,foot)
 # A switch between overlapping floors, e.g. at a stair stringer,
 # must never pull an airborne character onto a different storey.
 if inside and (not is_finite(ground) or ground>before.y+.239):
  player.position=before
  ground=explore.indoor_y(before)
  motion=Vector3.ZERO
  if not is_finite(ground) or ground>before.y+.239:
   ground=before.y if grounded else before.y-.25
 var old_ground=ground if inside else walk_level(before.x,before.z,foot)
 if not inside:
  if city.in_shell(q):
   player.position=street_recovery(before)
   ground=city.street_y(player.position.x,player.position.z)+.082
   motion=Vector3.ZERO
   if player.position.distance_squared_to(before)>1.:
    camera_reset=true
    grounded=true
    fall=.0
    last_land=player.position
  elif not city.is_land(q.x,q.z) or (ground-old_ground)>.49:
   player.position=before
   ground=old_ground
   motion=Vector3.ZERO
   if notify_timer<=0.:
    if q.z< -21300. and ground>3.85:
     notice("郊野公园    ·    前方为封闭林区，请沿步道折返",2.63)
    elif not city.is_land(q.x,q.z):notice("已到岸边    ·    沿岸前往码头或返回街道",2.2)
    else:notice("坡面陡峭    ·    请沿山径绕行",2.2)
    notify_timer=5.
  elif grounded:last_land=player.position
 if grounded:last_on_ground=.128
 else:last_on_ground-=dt
 jump_buffer-=dt
 if jump_buffer>0. and last_on_ground>0.:
  jump_buffer=0.
  last_on_ground=-1.
  if not inside:launch_floor=ground-.082
  fall=5.94 if not inside else 4.77
  grounded=false
  sound.step(.22)
 if not grounded:
  fall-=15.83*dt
  var lift=player.move_and_collide(Vector3.UP*fall*dt)
  if lift!=null:
   if fall>0.:fall=0.
   elif lift.get_normal().y>.45:
    grounded=true
    fall=0.
 if player.position.y<=ground+.009 or grounded:
  if not grounded and fall< -3.8:sound.step(1.1)
  if player.position.y-ground<.31 or not grounded:player.position.y=ground
  grounded=true
  fall=0.
 if grounded and player.position.y>ground+.31:
  var floorhit=player.move_and_collide(Vector3.DOWN*.032,true)
  if floorhit==null:grounded=false
 var moving_now=Vector2(player.position.x-before.x,player.position.z-before.z).length()/maxf(dt,.0001)
 var punching=melee!=null and melee.active
 if punching or first:
  avatar.rotation.y=rotate_toward(avatar.rotation.y,yaw+PI,dt*(18.5 if punching else 13.1))
 elif motion.length_squared()>.09:
  var direction=atan2(motion.x,motion.z)
  var turn_rate=lerpf(10.28,6.48,clampf(moving_now/STREET_RUN,.0,1.))
  var change=angle_difference(avatar.rotation.y,direction)
  avatar.rotation.y+=clampf(change*(1.-exp(-dt*16.1)),-dt*turn_rate,dt*turn_rate)
 avatar.pov(first)
 avatar.move_torso(avatar.basis.inverse()*(player.position-before).slide(Vector3.UP),dt,air.showers if not inside else 0.)
 avatar.steps.surface(city if not inside and grounded else null,avatar,dt)
 avatar.visible=true
 shadow.visible=true
 avatar.position.y=-.0092 if not inside else -.003
 shadow.position.y=ground-player.position.y+.0021
 shadow.rotation.y=avatar.rotation.y
 if melee:avatar.set_punch_state(melee.pose_state())
 if avatar.animate(dt,moving_now,not grounded,false,pitch) and footsteps_cd<0:
  footsteps_cd=.172
  sound.step(minf(moving_now*.174,1.))
 sum_distance+=player.position.distance_to(before)
 if not inside:
  if is_instance_valid(city.kai_tak) and player.position.distance_squared_to(city.Kai.THR)<810000.:
   city.kai_tak.departures.walk_in(self,before)
  if explore.current<0:explore.follow_gate(want,dt)

func footprint():
 if not shadow.visible or not avatar.visible or first:return
 var r:Skeleton3D=avatar.rig
 var l=r.get_bone_global_pose(avatar.bones.FootL)
 var p=r.get_bone_global_pose(avatar.bones.FootR)
 var diff=Vector3.UP*(avatar.position.y-shadow.position.y+.011)
 var heel=Vector3(.0,-.0763,-.033)
 var toe=Vector3(.0,-.075,.157)
 soles.set_shader_parameter("heel_l",l*heel+diff)
 soles.set_shader_parameter("fore_l",l*toe+diff)
 soles.set_shader_parameter("heel_r",p*heel+diff)
 soles.set_shader_parameter("fore_r",p*toe+diff)
 soles.set_shader_parameter("altitude",maxf(.0,-shadow.position.y))

func room_limit(w:Vector3)->Vector3:
 if is_instance_valid(explore.interior):return explore.interior.fit(w-Explore.ORIGIN)+Explore.ORIGIN
 if explore.suites.active():return explore.suites.fit(w,Explore.ORIGIN.y)
 var station=explore.current==7
 return Vector3(clampf(w.x,-25.4 if station else -7.52,25.4 if station else 7.52),
  clampf(w.y,Explore.ORIGIN.y+.275,Explore.ORIGIN.y+(3.31 if station else 4.05)),
  clampf(w.z,-3.48 if station else -7.52,5.91 if station else 7.52))

func update_camera(dt):
 if flying_hkg():
  explore.interior.trip.camera()
  return
 if free_cam:
  dolly.valid=false
  var offset=Vector3(down(KEY_D)-down(KEY_A),down(KEY_E)-down(KEY_Q),down(KEY_S)-down(KEY_W)).limit_length(1.)
  if offset.length_squared()>.0:lens_controls.tracking=false
  elif locations.active():lens_controls.follow(self,dt)
  cam.rotation=Vector3(photo_pitch,photo_yaw,0.)
  cam.position+=cam.basis*offset*(21. if down(KEY_SHIFT) else 5.7)*dt
  var rel=cam.position-fixed_origin
  cam.position=fixed_origin+rel.limit_length(10. if explore.current>=0 else 160.)
  if explore.current>=0:
   cam.position=room_limit(cam.position)
  else:cam.position.y=maxf(cam.position.y,city.ground(cam.position.x,cam.position.z)+.41)
  cam.fov=photo_fov
  return
 if indoor_cart():
  # Seated over-the-shoulder view under the canopy: the road is visible
  # through the open front while the roof and rear fleet plate stay clear.
  var buggy=explore.interior.carts.fleet[explore.interior.carts.active]
  dolly.valid=false
  cam.global_position=buggy.to_global(Vector3(.45,1.82,.72))
  cam.look_at(buggy.to_global(Vector3(.04,1.12,-3.4)),Vector3.UP)
  cam.fov=73.
  avatar.visible=false
  shadow.visible=false
  camera_reset=false
  return
 if explore.wek_zone=="cabin" and is_instance_valid(explore.interior) and explore.interior.focus_camera():return
 var driving=cars.driving
 var inside=explore.current>=0
 avatar.pov(first and not driving)
 avatar.visible=not driving and not indoor_cart() and (not first or (melee!=null and melee.first_person_visible()))
 shadow.visible=avatar.visible and not first
 var here=player.position
 last_drive_cam-=dt
 if driving:
  cars.cockpit(first and not rearview and not cars.upper_view)
  if first:
   dolly.valid=false
   var speed=absf(cars.speed)
   yaw=cars.yaw
   if last_drive_cam<=.0 and speed>1.5 and not cars.upper_view:
    cab_look=cab_look.lerp(Vector2(.0,-.098),1.-exp(-dt*3.42))
   if rearview:
    cam.position=cars.actor.to_global(Vector3(.0,1.24,cars.specs[cars.type_id][0]*.51))
    cam.rotation=Vector3(-.113,yaw+PI,.0)
    cam.fov=73.
   elif cars.upper_view:
    var tram=cars.type_id==8
    var seat=Vector3(.197,3.633,-3.426) if tram else Vector3(.411,3.514,-4.596)
    cam.global_transform=cars.player_vehicle.global_transform.translated_local(seat)
    cam.basis=cam.basis*Basis(Vector3.UP,cab_look.x)*Basis(Vector3.RIGHT,cab_look.y)
    cam.fov=69.
   else:
    cam.global_transform=cars.cab.global_transform
    cam.position+=cam.basis*Vector3(cars.angular*.013,.0009*minf(speed/8.,1.)*sin(time*48.),.0)
    cam.basis=cam.basis*Basis(Vector3.UP,cab_look.x)*Basis(Vector3.RIGHT,cab_look.y)
    cam.fov=69.+minf(6.,speed*.13)
   camera_reset=false
   return
 var angle=yaw
 if driving and last_drive_cam<=0. and absf(cars.speed)>1.:
  yaw=lerp_angle(yaw,cars.yaw,1.-exp(-dt*(2.87+minf(1.,absf(cars.speed)*.07))))
  pitch=lerpf(pitch,-.184,1.-exp(-dt*2.82))
  angle=yaw
 if driving and rearview:angle+=PI
 var basis_cam=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,pitch)
 var m_imp=melee.camera_impulse() if melee!=null and not driving else {"pitch":.0,"roll":.0,"shake":.0,"fov_kick":.0}
 var tgt=here+Vector3.UP*1.421
 var dist=camera_zoom
 if not driving:tgt.y-=.786*avatar.balance.low
 var fov=63.
 var side=.334
 if inside:dist=minf(dist,2.87)
 if driving:
  var big=cars.type_id>=7
  dist=veh_zoom+(4.36 if big else 0.)+minf(1.66,absf(cars.speed)*.038)
  side=0.
  tgt=here+Vector3.UP*(2.58 if big else 1.426)
  fov=62.+minf(10.,absf(cars.speed)*.296)
 var desired=tgt+basis_cam.z*dist+basis_cam.x*side
 if first:
  desired=here+Vector3.UP*(1.693-.063*avatar.quick+.015*sin(avatar.phase*2.)*avatar.cycle)
  desired.y-=avatar.balance.low*1.16
  desired-=Basis(Vector3.UP,angle).z*(.139+.049*avatar.quick)
  desired+=basis_cam.x*(.011*sin(avatar.phase)*avatar.cycle)
  fov=73.-float(m_imp.fov_kick)*.22
 else:
  if inside:
   desired=room_limit(desired)
  else:desired.y=maxf(desired.y,city.ground(desired.x,desired.z)+.32)
 var hard_cut=camera_reset or (dolly.valid and dolly.previous.distance_to(tgt)>5.31)
 if first:
  dolly.valid=false
  cam.position=desired
 else:
  if driving:desired=dolly.clear_roof(cars,tgt,desired,dt,hard_cut)
  var mask=1 if driving else 5
  cam.position=dolly.update(get_world_3d().direct_space_state,tgt,desired,dt,mask,hard_cut,driving,cars,inside and explore.current==7)
 if inside and explore.current==7 and is_instance_valid(explore.interior) and explore.interior.has_method("goal_station"):
  var cabin=explore.interior.stands.cabin
  var coach=explore.interior.public_hall
  if coach and coach.riding:
   # The stair cabin is pre-built at the destination. Its local lens
   # constraint must never pull the camera away from the moving bus.
   cam.position=room_limit(desired)
   dolly.valid=false
  elif cabin and (cabin.inside(explore.interior.local()) or cabin.code=="remote"):
   cabin.lens(cam,explore.interior.local(),first)
 if not driving and not first and cam.position.distance_to(tgt)<.846:
  avatar.visible=false
  shadow.visible=false
 var shake_amt=float(m_imp.shake)
 if shake_amt>.001:
  cam.position+=cam.basis*Vector3(sin(time*97.)*.012*shake_amt,cos(time*113.)*.011*shake_amt,.0)
 cam.rotation=Vector3(pitch+float(m_imp.pitch),angle,float(m_imp.roll))
 cam.fov=lerpf(cam.fov,fov,minf(dt*13.1,1.) if not camera_reset else 1.)
 if not first:
  var focus=tgt-basis_cam.z*22.
  if driving:focus=tgt-basis_cam.z*18.
  if cam.position.distance_squared_to(focus)>.001:cam.look_at(focus,Vector3.UP)
  if absf(float(m_imp.pitch))>.0005:cam.rotate_object_local(Vector3.RIGHT,float(m_imp.pitch)*.85)
  if absf(float(m_imp.roll))>.0005:cam.rotate_object_local(Vector3.BACK,float(m_imp.roll)*.65)
 if driving and cars.impact>.0:
  cam.position.y+=sin(time*77.)*.108*cars.impact
 if hard_cut:
  cam.reset_physics_interpolation()
  avatar.palette_buffer.reset()
 camera_reset=false

func clocked(dt:float):
 if not loaded or panel!="":return
 if dt<=.0 or not is_finite(dt):return
 if not player.position.is_finite() or not is_finite(pitch) or not is_finite(yaw):
  visit(0)
  return
 pad.camera(self,dt)
 time+=dt
 if explore.current<0:city.air_traffic(cam.position,time)
 elif free_cam and is_instance_valid(explore.interior) and explore.interior.has_method("apron_view"):explore.interior.apron_view()
 msg_time-=dt
 tutorial-=dt
 notify_timer-=dt
 armed=false
 weapon_time=.0
 footsteps_cd-=dt
 autosave+=dt
 if boarding.busy:
  if not boarding.subway:
   scenery.tick(dt,cam.position)
   cars.tick(dt,player.position)
  boarding.tick(self,dt)
  if not boarding.busy and pause_after_boarding:
   pause_after_boarding=false
   open_panel("pause")
  return
 if autosave>45.:save_progress()
 if explore.crossing>.0:
  explore.at_door(dt)
  return
 if free_cam:
  if locations.active():locations.tick(self,dt)
  update_camera(dt)
  return
 var ride=int(explore.ride_id)
 explore.tick(dt)
 if boarding.busy:return
 if is_instance_valid(explore.interior) and (explore.interior.moving_lift() or (explore.wek_zone=="cabin" and explore.interior.seat>=0)):
  update_camera(dt)
  return
 if ride>=0 or explore.ride_id>=0:
  scenery.tick(dt,cam.position)
  return
 var movement=Vector2(down(KEY_D)-down(KEY_A),down(KEY_S)-down(KEY_W)).limit_length(1.)
 var walking_from=player.position
 if cars.driving:
  var prev=player.position
  if ding.active and absf(movement.y)<.1 and down(KEY_SPACE)==.0:ding.manual_ready=true
  if ding.active and ding.manual_ready and (absf(movement.y)>.1 or down(KEY_SPACE)>0.):
   ding.reset()
   ding.remaining=[]
   if cars.guide:cars.guide.passenger=false
   notice("已接管电车    W / S 驾驶    U 自动乘坐")
  if ding.active:ding.advance(self,dt)
  else:cars.drive(dt,-movement.y,-movement.x,down(KEY_SPACE)>0.)
  if player.position.is_finite():sum_distance+=prev.distance_to(player.position)
  shadow.visible=false
 else:walking(dt,movement,down(KEY_SHIFT)>0. or run_toggle)
 if explore.current<0 and (not player.position.is_finite() or player.position.y< -4.5):
  visit(0)
  return
 if explore.current<0 and explore.ride_id<0 and not ding.active and taxi.stage==0 and not cars.guide:
  limits.constrain(self,walking_from)
 taxi.tick(self,dt)
 if explore.current<0:districts.tick(self,dt)
 var p=player.position
 if explore.current<0:
  atlas.update(dt,Vector2(p.x,p.z),point_way)
  atlas.guide(self,Vector2(p.x,p.z))
  city.update_area(p)
  scenery.spread(p)
  var a=scenery.architecture
  a.doors.tick(p,a.grid(p.x,p.z),dt,not cars.driving)
  scenery.tick(dt,p)
  cars.tick(dt,p)
 if (fired or press_pending) and not cars.driving and not avatar.balance.active:
  press_pending=false
  if melee:melee.trigger(1.0)
 if melee:melee.tick(dt)
 update_camera(dt)
 arcade.tick(dt)
 approach-=dt
 street_left-=dt
 if approach<0.:
  explore.probe(p)
  approach=.126
  nearest=cars.near_car(p) if explore.current<0 and not cars.driving else null
  if explore.current<0:
   last_district=explore.name_at(p)
   var coordinate=Vector2(p.x,p.z)
   if taxi.stage==0 and point_way!=Vector2.INF and coordinate.distance_to(point_way)<(3.5 if atlas.on_foot() else 11.):
    point_way=Vector2.INF
    notice("已到达标记点")
   for i in arrival.size():
    if not visited.has(str(i)) and coordinate.distance_to(Vector2(arrival[i][2],arrival[i][3]))<43.:
     visited[str(i)]=true
     if i!=0:
      notice("到访   "+arrival[i][0]+"   ·   "+str(visited.size())+" / "+str(arrival.size()))
      sound.cue("ticket",-4.)
 if street_left<0. and explore.current<0:
  street_left=.83
  var best=58.*58.
  street=""
  for k in city.near_keys(p,58.):
   for id in city.zones.get(k,{}).get("links",[]):
    var row=city.traffic[int(id)]
    if row[3]=="":continue
    var coords=row[0]
    for i in range(0,coords.size()-2,2):
     var a=Vector2(coords[i],coords[i+1])
     var end=Vector2(coords[i+2],coords[i+3])
     var q=Vector2(p.x,p.z)
     var ds=Geometry2D.get_closest_point_to_segment(q,a,end).distance_squared_to(q)
     if ds<best:best=ds;street=row[3].get_slice(" ",0)
  if street=="":street="维多利亚港"

func _physics_process(dt):
 if not loaded or not started:return
 clocked(dt)

func _process(delta):
 if not hud:return
 hud.queue_redraw()
 if not loaded:return
 diagnostic.tick(self)
 if started:quick_journey.poll(self)
 if started and panel=="journey":quick_journey.frame(self)
 elif started and panel=="":explore.airport_cache.frame(explore)
 if started and flying_hkg():explore.interior.trip.seats.render_pose()
 if started and panel=="" and avatar and not cars.driving:
  avatar.palette_buffer.display(avatar)
  footprint()
 if timing.active:
  if panel=="" and not recording and (test_run or get_window().has_focus()):
   timing.sample(Time.get_ticks_usec())
  else:timing.last=0
 var dt=minf(.066,delta)
 lens_controls.follow_time(self)
 if air.rayglass:air.rayglass.cooling(dt)
 # Schedule once per displayed frame, including the title. Physics may catch up
 # several ticks at a time when a new part of the city comes into view.
 city.region.publish_shade(city)
 if panel!="journey" and (panel=="title" or not bank.district_lines_loaded or delta<.038):
  city.background_warm(1200 if panel=="title" else 480)
 if air.clock_id==1 and not air.indoors and (panel=="title" or (panel=="" and (not locations.active() or locations.live))):
  air.vapour.wind(dt)
 if panel=="title":
  msg_time=maxf(.0,msg_time-dt)
  cinema_t+=dt
  title_camera()
  scenery.tick(dt,cam.position)
 elif panel=="":
  air.conditions(dt,city,explore.ride_id>=0)
  air.update_mirror()
 fade=maxf(0.,fade-dt)
 sound.tick(self,dt)
 frame_num+=1
