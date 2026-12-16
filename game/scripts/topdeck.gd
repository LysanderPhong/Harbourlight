extends RefCounted
# Small casts, attached in the local frame of the vehicle body. Reusing the
# same skeletons keeps the cost of passing a tram predictable. The measured
# pads below match the layouts in deckers.py, including the two stairwells.
const Human=preload("res://scripts/human.gd")
const PEOPLE=["ho","lin","wai","yan","cho","chi","wan","kwan","wing","yat"]
const ACTIVITY=["rest","article","sleep","chat","news","article","rest","shop","rest","chat"]
const PLACES=[[1,0,true],[-1,2,false],[-1,3,true],[1,4,false],[1,6,true]]
const COUNTS=[2,4,5]
const GROUPS=[1,2,2]
const RANGES=[21.,39.,57.]
const HEIGHT=.434
var ready=[]
var level=-1
var loading=0.
var built=0
var live_count=0
func warm(host):
 level=host.config
 for i in GROUPS[level]:
  if ready.size()<=i:
   var row=Node3D.new()
   row.name="OnBoard_"+str(i)
   row.visible=false
   host.add_child(row)
   ready.append({"row":row,"cast":[],"vehicle":null,"style":-1,"speed":.0,"yaw":.0,"lean":Vector2.ZERO,"wait":.0})
  var group=ready[i]
  for index in range(group.cast.size(),COUNTS[level]):
   var n=index+i*5
   var person=Human.new()
   group.row.add_child(person)
   person.build(PEOPLE[n],false)
   person.accessorise(host.b)
   person.sitting=true
   person.scale=Vector3.ONE*(.929+fposmod(.26+.113*n,.051))
   person.position=Vector3(.0,HEIGHT-(person.base.y-.113)*person.scale.y,-.079)
   person.rotation.y=PI
   person.animate(.016,.0,false,false,.0)
   person.journey_read(host.b,ACTIVITY[n],.0,fposmod(.283+.327*n,.997))
   person.set_deck(.0,HEIGHT)
   person.animate(.017,.0,false,false,.0)
   group.cast.append(person)
   built+=1
 for i in ready.size():
  var group=ready[i]
  if i>=GROUPS[level]:reset(host,group)
  elif group.vehicle:
   place(group,group.style)
   group.row.reset_physics_interpolation()

func place(group,t:int):
 var half=4.28 if t==8 else 5.45
 var side=(1.034 if t==8 else 1.222)-.324
 var upper=(2.334 if t==8 else 2.215)+.097
 for i in group.cast.size():
  var p=group.cast[i]
  var location=PLACES[i]
  var height=upper if location[2] else .457
  p.visible=i<COUNTS[level]
  p.position=Vector3(side*location[0],height+HEIGHT-(p.base.y-.113)*p.scale.y,-half+.947+.823*location[1]-.079)
  p.onboard.floor_level=height
  p.onboard.lean=Vector2.ZERO
  p.onboard.glance=Vector2.ZERO
  p.animate(.016,.0,false,false,.0)

func reset(host,group):
 if group.style<0:return
 group.row.visible=false
 group.row.reparent(host,false)
 group.vehicle=null
 group.style=-1
 group.lean=Vector2.ZERO
 loading=.0

func release(host,vehicle):
 for group in ready:
  if group.vehicle==vehicle:reset(host,group)
 recount()

func recount():
 live_count=0
 for group in ready:
  if group.style>=0:live_count+=COUNTS[level]

func seat(host,group,vehicle,t,speed,yaw):
 reset(host,group)
 group.style=t
 group.speed=speed
 group.yaw=yaw
 group.wait=.0
 group.vehicle=vehicle
 group.row.reparent(vehicle,false)
 place(group,t)
 group.row.visible=true
 group.row.reset_physics_interpolation()

func scan(host,pos:Vector3):
 if level<0:return
 if host.config!=level:warm(host)
 var options=[]
 var types={}
 var limit=RANGES[level]
 if host.driving and host.type_id>=7:
  options.append([-.1,host.body,host.type_id,host.speed,host.yaw])
 for o in host.moving:
  if o.t<7 or not o.full:continue
  var dist=o.node.position.distance_squared_to(pos)
  if dist>pow(limit+7.,2.):continue
  for group in ready:
   if group.vehicle==o.graphics:dist*=.762
  if dist<=limit*limit:options.append([dist,o.graphics,o.t,o.speed,o.ang])
 options.sort_custom(func(a,b):return a[0]<b[0])
 for i in mini(options.size(),GROUPS[level]):
  var pick=options[i]
  types[pick[1]]=pick
 for group in ready:
  if group.style<0:continue
  if types.has(group.vehicle):types.erase(group.vehicle)
  else:reset(host,group)
 for group in ready:
  if types.is_empty():break
  if group.style>=0:continue
  var v=types.keys()[0]
  var data=types[v]
  seat(host,group,v,data[2],data[3],data[4])
  types.erase(v)
 recount()

func advance(host,pos:Vector3,dt:float):
 if level<0:return
 loading-=dt
 if loading<=.0:
  scan(host,pos)
  loading=.173
 for group in ready:
  if group.style<0:continue
  var motion=.0
  var yaw=.0
  var range2=.0
  if host.driving and host.body==group.vehicle:
   motion=host.speed
   yaw=host.yaw
  else:
   var found=false
   for o in host.moving:
    if group.vehicle!=o.graphics:continue
    motion=o.speed
    yaw=o.ang
    range2=pos.distance_squared_to(o.node.position)
    found=true
    break
   if not found:
    reset(host,group)
    recount()
    continue
  group.wait+=dt
  if (range2>841. and group.wait<.13) or (range2>260. and group.wait<.071):continue
  var elapsed=maxf(.0001,group.wait)
  group.wait=.0
  # Local +z is aft. Lateral load tilts passengers out of the bend.
  var lateral=angle_difference(group.yaw,yaw)*motion/elapsed
  var onset=(motion-group.speed)/elapsed
  group.speed=motion
  group.yaw=yaw
  var aim=Vector2(clampf(lateral*.026,-.198,.198),clampf(onset*.023,-.218,.187))
  group.lean=group.lean.lerp(aim,1.-exp(-elapsed*6.533))
  for i in COUNTS[level]:
   var p=group.cast[i]
   p.onboard.lean=group.lean*(.916+.126*sin(p.phase_offset*6.415))
   p.animate(elapsed,.0,false,false,.0)

