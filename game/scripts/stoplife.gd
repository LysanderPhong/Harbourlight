extends RefCounted
# Maintain a small seated cast near the player. The carriageway is +Z in
# the shelter basis. Seat centres, armrests and deck height use real metres.
const Human=preload("res://scripts/human.gd")
const ACTORS=["lin","ho","cho","wan","chi","yan","kwan","wai"]
const ACTIVITIES=["chat","news","shop","rest","article","rest","chat","news"]
const COUNTS=[2,5,8]
const LOAD=[27.,42.,56.]
const KEEP=[43.,59.,78.]
const SEAT=.511
const DECK=.003
const SEATS=[[0,2,3,1],[1,3,0,2],[3,1,2,0],[2,0,3,1],[1,2,0,3],[3,0,1,2]]
var cast=[]
var occupied={}
var candidate=Vector3.INF
var update_in=.0
var built=0
var live_count=0
var level=-1

func volume(body,center:Vector3,size:Vector3):
 var slot=CollisionShape3D.new()
 var shape=BoxShape3D.new()
 shape.size=size
 slot.shape=shape
 slot.position=center
 body.add_child(slot)

func make(host,k):
 var person=Human.new()
 var seat=Node3D.new()
 var blocker=StaticBody3D.new()
 seat.name="Waiting_"+str(k)
 seat.visible=false
 host.add_child(seat)
 blocker.collision_layer=0
 blocker.collision_mask=0
 volume(blocker,Vector3(.0,1.038,-.158),Vector3(.479,1.011,.452))
 volume(blocker,Vector3(.0,.324,.191),Vector3(.476,.641,.533))
 seat.add_child(blocker)
 seat.add_child(person)
 var at=fposmod(.182+.593*k,.997)
 person.build(ACTORS[k],false)
 person.accessorise(host.b)
 person.sitting=true
 person.position=Vector3(.0,SEAT-(person.base.y-.113)*person.scale.y,-.274)
 person.animate(.016,.0,false,false,.0)
 person.journey_read(host.b,ACTIVITIES[k],DECK,at)
 person.set_deck(DECK,SEAT)
 person.animate(.016,.0,false,false,.0)
 cast.append({"base":seat,"p":person,"body":blocker,"delay":.0,"place":Vector2i.ZERO,"skip":.0,"wait":k*.013,"slot":-1,"key":k,"facing":.0,"aware":.0})
 built+=1

func warm(host):
 host.b.print_sheet("railprops","",.527,.988)
 level=host.config
 for k in range(cast.size(),COUNTS[level]):make(host,k)
func stand_down(w):
 w.base.visible=false
 w.body.collision_layer=0
 if occupied.has(w.place):
  occupied[w.place].erase(w.slot)
  if occupied[w.place].is_empty():occupied.erase(w.place)
 w.slot=-1
 live_count-=1

func allowed(host,node:Transform3D):
 var phy=host.get_world_3d().direct_space_state
 var sphere=SphereShape3D.new()
 sphere.radius=.25
 var q=PhysicsShapeQueryParameters3D.new()
 q.shape=sphere
 q.collision_mask=23
 for spot in [Vector3(.0,1.109,-.135),Vector3(.0,.339,.267)]:
  q.transform=Transform3D(Basis.IDENTITY,node*spot)
  if not phy.intersect_shape(q,1).is_empty():return false
 # Keep both feet on the same level as the bench.
 for sx in [-.15,.15]:
  var foot=node*Vector3(sx,.0,.31)
  var height=host.d.grounded(foot.x,foot.z).y
  if absf(height-foot.y)>.041:return false
 return true

func choose(host,pos:Vector3):
 var radius=LOAD[level]
 var options=[]
 for key in host.d.near_keys(pos,radius+3.):
  var zone=host.d.zones.get(key,{})
  for row in zone.get("busstop",[]):
   var dx=row[0]-pos.x
   var dz=row[1]-pos.z
   var dist=dx*dx+dz*dz
   if dist>radius*radius:continue
   var pt=host.d.grounded(row[0],row[1])
   if absf(pt.y-pos.y)>8.15:continue
   var token=host.d.crossings.token(pt)
   # Seats face out, as in awning.py. Location and route determine which
   # seats get used first so adjacent stops have different arrangements.
   var id=abs(token.x*137+token.y*397+17)
   var howmany=1+int(id%9<6)+int(id%9==0)
   if level==0:howmany=1
   var order=SEATS[id%SEATS.size()]
   var count=occupied.get(token,[]).size()
   if count>=howmany:continue
   var pose=Transform3D(Basis(Vector3.UP,row[2]),pt)
   options.append([dist,token,pose,order,howmany])
 options.sort_custom(func(a,b):return a[0]<b[0])
 var remain=COUNTS[level]-live_count
 for entry in options:
  if remain<=0:break
  var key=entry[1]
  var count=occupied.get(key,[]).size()
  for slot in entry[3]:
   if count>=entry[4] or remain<=0:break
   if slot in occupied.get(key,[]):continue
   var loc=entry[2].translated_local(Vector3(-1.53+.669*slot,.0,.0))
   if not allowed(host,loc):continue
   for w in cast:
    if w.slot>=0:continue
    w.slot=slot
    w.place=key
    w.base.transform=loc
    w.base.visible=true
    w.facing=loc.basis.get_euler().y
    w.body.collision_layer=16
    w.wait=w.key*.013
    w.aware=.0
    w.p.onboard.lean=Vector2.ZERO
    w.p.onboard.glance=Vector2.ZERO
    w.p.animate(.017,.0,false,false,.0)
    w.base.reset_physics_interpolation()
    if not occupied.has(key):occupied[key]=[]
    occupied[key].append(slot)
    count+=1
    live_count+=1
    remain-=1
    break

func scan(host,pos:Vector3,immediate=false):
 if level<0:return
 if level!=host.config:warm(host)
 if not immediate and candidate.distance_squared_to(pos)<19.6:return
 candidate=pos
 for w in cast:
  if w.slot<0:continue
  if w.base.position.distance_squared_to(pos)>KEEP[level]*KEEP[level] or live_count>COUNTS[level]:stand_down(w)
 if live_count<COUNTS[level]:choose(host,pos)
func advance(host,pos:Vector3,dt:float):
 update_in-=dt
 if update_in<=.0:
  update_in=.186
  scan(host,pos)
 for w in cast:
  if w.slot<0:continue
  var delta=pos-w.base.position
  var distance=delta.length_squared()
  w.wait+=dt
  if distance>784. and w.wait<.114 or distance>226. and w.wait<.051:continue
  var elapsed=w.wait
  w.wait=.0
  var side=Vector3.ZERO
  if distance<36.:
   var passer=w.base.basis.inverse()*delta
   var factor=(1.-smoothstep(.982,5.2,sqrt(distance)))*smoothstep(-.47,.331,passer.z)
   var moving=clampf(absf(host.speed)*.144,.0,1.) if host.driving else .0
   w.aware=lerpf(w.aware,factor,1.-exp(-elapsed*6.789))
   w.p.onboard.glance=Vector2(clampf(atan2(passer.x,maxf(passer.z,.37)),-.76,.76),w.aware)
   side=-delta.normalized()*(.087+.238*moving)*factor
  elif w.aware>.0:
   w.aware=.0
   w.p.onboard.glance=Vector2.ZERO
  var lean=Vector2(side.x,side.z)
  w.p.onboard.lean=w.p.onboard.lean.lerp(lean,1.-exp(-elapsed*7.42))
  w.p.animate(elapsed,.0,false,false,.0)
