# Run with --headless --path game --script <absolute path> -- --walk-audit --small
extends SceneTree

var g
var passed=0
var failed=0

func check(ok,label,detail=null):
 if ok:passed+=1
 else:failed+=1
 print("PASS " if ok else "FAIL ",label," ",detail if detail!=null else "")

func frames(n):
 for i in n:await process_frame

func key(k):
 var ev=InputEventKey.new()
 ev.keycode=k
 ev.physical_keycode=k
 ev.pressed=true
 g._input(ev)
 ev.pressed=false
 g._input(ev)

func _initialize():
 call_deferred("run")

func run():
 seed(721518)
 g=load("res://scenes/main.tscn").instantiate()
 root.add_child(g)
 g.test_run=true
 g.set_process_input(false)
 g.last_save={}
 while not g.loaded:await process_frame
 g.begin(false)
 g.grounded=true
 g.air.set_weather(0)
 g.change_time(1,false)
 g.set_process(false)
 g.set_physics_process(false)
 await tests()
 print("PRESS CHECK passed=",passed," failures=",failed)
 g.shutdown()
 await process_frame
 quit(int(failed>0))

func go(code):
 var metro=g.explore.metro
 var gate=metro.gate_id(int(metro.codes[code]))
 var p=metro.arrival_point(gate)
 g.warp(p.x,p.z,metro.sight(gate))
 await frames(2)
 var z=g.districts
 check(z.active==code,"arrive "+code)
 if z.press.DESKS.has(code):
  check(z.press.desk==code and z.nearby(g)==code,"clear arrival "+code,z.nearby(g))
  if z.press.desk==code:
   g.player.position=z.press.point+z.press.heading.global_basis.z*.89

func tests():
 var z=g.districts
 var b=z.press
 z.restore({"dispatch":"-1","edition_1":1,"edition_9":true})
 check(z.memory.is_empty(),"malformed")
 for desk in ["MOK","TST","CEN"]:
  await go(desk)
  if b.desk!=desk:return
  var prev=b.offer
  b.tick(g,90.)
  check(b.offer!=prev,"rotate "+desk)
  key(KEY_Z)
  check(z.memory.has("dispatch"),"assignment "+desk)
  key(KEY_Z)
  key(KEY_Z)
  check(not z.memory.has("dispatch"),"cancel "+desk)
  for index in (3 if desk=="CEN" else 2):
   key(KEY_Z)
   if not z.memory.has("dispatch"):
    check(false,"accept")
    return
   var id=int(z.memory.dispatch.left(1))
   var page=b.PAGES[id]
   var n=b.count(z.memory)
   check(not z.memory.has("edition_"+str(id)),"unpublished first",id)
   await go(page[2])
   var tf=z.stall.counter
   g.player.position=tf*Vector3(0,0,4.3)
   g.cam.global_position=tf*Vector3(0,1.55,5.)
   g.cam.look_at(tf*Vector3(0,1.39,12.),Vector3.UP)
   key(KEY_Z)
   check(z.memory.dispatch.ends_with("0"),"reject facing away")
   g.cam.look_at(tf*Vector3(6.,1.39,.15),Vector3.UP)
   key(KEY_Z)
   check(z.memory.dispatch.ends_with("0"),"reject off-axis")
   g.cam.look_at(tf*Vector3(0,1.39,.15),Vector3.UP)
   await frames(1)
   key(KEY_Z)
   check(z.memory.dispatch.ends_with("1"),"picture",z.hint(g))
   z.restore(JSON.parse_string(JSON.stringify(z.progress())))
   check(b.target(z.memory)==page[3],"restore")
   await go(page[3])
   for choice in [1-page[4],page[4]]:
    g.player.position=z.stall.counter*Vector3(.54 if choice else -.54,0,1.41)
    key(KEY_Z)
    z.stall.tick(g,1.5)
    key(KEY_Z)
    check(z.memory.dispatch.ends_with("2" if choice==page[4] else "1"),"sample",choice)
   await go(desk)
   key(KEY_Z)
   check(b.count(z.memory)==n+1 and not z.memory.has("dispatch"),"print "+desk,id)
   key(KEY_Z)
   check(b.count(z.memory)==n+1 and not z.memory.has("dispatch"),"read again")
   b.tick(g,9.)
 z.restore(JSON.parse_string(JSON.stringify(z.progress())))
 check(b.count(z.memory)==7,"collection")
 key(KEY_Z)
 check(z.memory.has("dispatch"),"replay after all seven")
