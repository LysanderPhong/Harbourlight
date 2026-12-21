# Run with a separate test profile from the repository root:
# godot --headless --path game --script <absolute path to this file> -- --walk-audit --quality=2
extends SceneTree

var g
var a
var failed=0

func check(ok:bool,label:String,detail=null):
 if not ok:failed+=1
 print("PASS " if ok else "FAIL ",label," ",detail if detail!=null else "")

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
 g.set_physics_process(false)
 g.set_process(false)
 var e=g.explore
 e.suites.arrive(g,24)
 for i in 3:await physics_frame
 e.request_entry()
 for i in 60:
  if e.crossing<=.0:break
  e.at_door(1./60.)
 for i in 3:await physics_frame
 a=e.interior
 check(e.current==7 and is_instance_valid(a) and a.trace_layout=="metro_air","Airport station")
 if not failed:
  check_terminal()
  var flights=preload("res://scripts/flights.gd")
  for code in ["CZ","CA"]:
   var rows=a.schedule.filter(func(row):return row[1].begins_with(code+" "))
   var mismatched=rows.filter(func(row):return a.stands.carrier(row)!=flights.paint(code) or a.stands.model_id(row)!=(2 if code=="CZ" else 1))
   check(not rows.is_empty() and mismatched.is_empty(),code+" fleet",[rows.size(),mismatched.size()])
  var img=Image.new()
  check(img.load_svg_from_string(FileAccess.get_file_as_string("res://art/livery_titles/CZ_wordmark.svg.hkd"))==OK and img.get_size()==Vector2i(841,284),"CZ atlas source")
 print("AIRPORT CHECK failures=",failed)
 g.shutdown()
 if failed:quit(1)

func check_terminal():

 var coverage=0
 var miss=0
 var bad=0
 var rail=g.explore.rail
 var old=rail.time
 var samples=0
 for gate in a.door_wings:
  coverage+=gate.candidates.size()
 for guest in a.attendants:
  for t in guest.lengths:
   for u in [t,t+.01,t-.01,t+guest.loop]:
    var d=fposmod(u,guest.loop)
    var i=0
    while i<guest.lengths.size()-1 and guest.lengths[i]<d:i+=1
    var prev=.0 if i==0 else guest.lengths[i-1]
    var q=guest.route[i].lerp(guest.route[(i+1)%guest.route.size()],(d-prev)/maxf(.001,guest.lengths[i]-prev))
    if not q.is_equal_approx(a.interpolate_guest(guest,u)):bad+=1
    samples+=1
 check(bad==0,"path samples",[samples,bad])
 check(a.attendants.size()>=267 and g.explore.occupants.size()>=294,"all guests")
 check(coverage<a.door_wings.size()*a.attendants.size(),"bounded door tests",[coverage,a.door_wings.size()*a.attendants.size()])
 for pos in [Vector2(45,0),Vector2(96,30),Vector2(-380,0),Vector2(0,0)]:
  a.land(pos,a.h,.0)
  a.tick(.016)
  for i in 140:
   g.clocked(1./60.)
   if i%7:continue
   for gate in a.door_wings:
    for guest in a.attendants:
     var rel=guest.actor.position-gate.at
     if absf(rel.y)<1.66 and absf(rel.z)<1.384 and absf(rel.x)<gate.w*.67 and not gate.candidates.has(guest):miss+=1
 check(miss==0,"gate candidate omissions",miss)
 check(not is_equal_approx(old,rail.time),"rail advances",[old,rail.time])
 var opened=0
 for gate in a.door_wings:
  a.handle_gates(gate.at,1.)
  if gate.u==1. and gate.leaves[0].scale.x<.05:opened+=1
 check(opened==a.door_wings.size(),"opens on player",opened)
