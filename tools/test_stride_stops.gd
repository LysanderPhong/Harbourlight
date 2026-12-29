extends SceneTree
# Deterministic, fixed-step game movement, including acceleration. No rendering
# or OS keyboard needed. Also usable on the preceding build with --baseline.
var g
var baseline=false
var failures=0
var count=0

func _initialize():
 baseline="--baseline" in OS.get_cmdline_user_args()
 call_deferred("run")

func check(ok,label):
 count+=1
 if not ok:
  failures+=1
  print("FAIL ",label)

func tap(code,shift=false):
 var ev=InputEventKey.new()
 ev.keycode=code
 ev.physical_keycode=code
 ev.pressed=true
 ev.shift_pressed=shift
 g._input(ev)
 ev.pressed=false
 g._input(ev)

func measure(run0,angle,axis):
 g.warp(-13834.,-15972.,angle)
 await physics_frame
 var start=g.player.position
 var direction=Basis(Vector3.UP,2.558).z
 var frames0=0
 var speed=0.
 while frames0<1500:
  g.walking(1./60.,axis,run0)
  speed=maxf(speed,g.motion.length())
  frames0+=1
  if direction.dot(g.player.position-start)>=40.:break
 var end=g.player.position
 for j in 60:g.walking(1./60.,Vector2.ZERO,false)
 var brake=direction.dot(g.player.position-end)
 print("RUN ",run0," yaw ",angle," seconds ",frames0/60.," top ",speed," stop ",brake)
 check(absf(speed-((6.18 if baseline else 7.6) if run0 else 1.76))<.01,"top speed")
 check(frames0<1500 and direction.dot(end-start)>=40.,"40m")
 check(g.motion.length()<.001 and brake<=1.12,"stop distance")
 return frames0

func run():
 seed(721518)
 g=load("res://scenes/main.tscn").instantiate()
 root.add_child(g)
 g.test_run=true
 g.set_process_input(false)
 g.last_save={}
 while not g.loaded:await process_frame
 g.begin(false)
 g.set_physics_process(false)
 g.set_process(false)
 g.tutorial=.0
 g.fade=.0
 var face=2.558-PI
 var walk=await measure(false,face,Vector2.UP)
 var sprint=await measure(true,face,Vector2.UP)
 var diagonal=await measure(true,face+PI*.25,Vector2(1,-1).normalized())
 check(sprint==diagonal and sprint<walk,"diagonal speed")
 tap(KEY_TAB)
 check(g.run_toggle,"autorun")
 tap(KEY_TAB)
 check(not g.run_toggle,"autorun toggle")
 if not baseline:
  for expected in [2,3,1,2]:
   tap(KEY_T,true)
   check(g.air.clock_id==expected,"three lighting presets")
 var e=g.explore
 var m=e.metro
 for gate in m.stops[m.codes.YUL].gates:
  var raw=m.arrival_point(gate)
  g.warp(raw.x,raw.z,m.sight(gate))
  await physics_frame
  m.opener(e,gate)
  await physics_frame
  e.leave()
  await physics_frame
  var start=g.player.position
  for j in 90:g.walking(1./60.,Vector2.UP,true)
  var dist=start.distance_to(g.player.position)
  print("YUL ",gate," swept ",dist)
  check(dist>3. and e.current<0 and not g.city.in_shell(g.player.position),"station exit")
 print("STRIDE ",count," checks ",failures," failed")
 g.shutdown()
 if failures:quit(1)
