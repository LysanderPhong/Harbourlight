extends RefCounted
# A commuter alights, walks round to the side of the queue, then joins the next
# train. Pairs swap on successive trains so no actor disappears on the platform.
const BEAT=30.6
const WAIT=Vector2(1.019,-2.166)
const AISLE=Vector2(-.079,-5.476)
const PROFILES=[
 ["chi","ho",-9.6,-1.,.39],["lin","yat",-4.8,1.,.236],["wan","kwan",.0,1.,.061],
 ["cho","wing",4.8,-1.,.387],["wai","ming",9.6,1.,.157]]
var swap=false
var passengers=[]
var incoming=[]
var outgoing=[]
var game
var origin
var frame:Transform3D
var last=.0
var error=.0
var reached=0
var boarded=0

func start(e,parent):
 game=e.g
 origin=e.ORIGIN
 frame=parent.transform
 incoming=[
  [5.54,AISLE,Vector2.ZERO],
  [6.244,Vector2(-.159,-4.892),Vector2(-.114,1.387)],
  [7.432,Vector2(-.204,-3.254),Vector2(.032,1.318)],
  [8.298,Vector2(-.069,-2.147),Vector2(.275,1.294)],
  [9.324,Vector2(.322,-1.036),Vector2(.612,.693)],
  [10.063,Vector2(.933,-.851),Vector2(.696,-.126)],
  [10.868,Vector2(1.136,-1.439),Vector2(-.031,-1.073)],
  [11.86,WAIT,Vector2.ZERO]]
 outgoing=[
  [8.098,WAIT,Vector2.ZERO],
  [8.828,Vector2(.737,-2.644),Vector2(-.748,-1.104)],
  [9.503,Vector2(.318,-3.376),Vector2(-.367,-1.26)],
  [10.466,Vector2(.204,-4.682),Vector2(-.042,-1.332)],
  [11.344,Vector2(.149,-5.693),Vector2(-.098,-.819)],
  [12.121,AISLE,Vector2.ZERO]]
 for row in PROFILES:
  for i in 2:
   var person=e.add_passenger(row[i],Vector3(.0,.016,.0),.0,false,false,parent)
   person.set_deck(.0)
   var body=e.person_body(Vector3(row[2],.0,-5.),.0,false)
   passengers.append({"who":person,"body":body,"origin":row[2],"side":row[3],"pause":row[4],"flip":i==1,"ready":false,"inside":false,"old":Vector2.ZERO,"evade":Vector2.ZERO,"moment":.0,"settled":false})
func path(lines:Array,t:float)->Vector2:
 if t<lines[0][0]:return lines[0][1]
 for j in range(1,lines.size()):
  var end=lines[j]
  if t>=end[0]:continue
  var start=lines[j-1]
  var d=end[0]-start[0]
  var f=clampf((t-start[0])/d,.0,1.)
  var s=f*f
  var u=s*f
  return start[1]*(1.-3.*s+2.*u)+end[1]*(3.*s-2.*u)+d*(start[2]*(u-2.*s+f)+end[2]*(u-s))
 return lines[-1][1]

func tick(clock:float,cab,amount:float,dt:float,pose_riders=true):
 if clock<last:swap=not swap
 var visible_center=cab.position.x
 var player=frame.affine_inverse()*(game.player.position-origin)
 var avatar=Vector2(player.x,player.z)
 for row in passengers:
  var boards=row.flip!=swap
  var p=row.who
  var t=clock-row.pause*(1.327 if boards else 1.)
  var route=outgoing if boards else incoming
  var local=path(route,t)
  local.x=local.x*row.side+row.origin
  var inside=local.y<-4.084
  var riding=inside and (t<5.55 or t>12.118)
  var target=local
  if riding:target.x+=visible_center
  var guard=not inside
  var entering=local.y< -3.248
  var avoid=Vector2.ZERO
  var along=target-avatar
  var range_m=along.length()
  if guard and range_m<.953:
   var sign_dir=signf(along.x)
   if absf(row.evade.x)>.037:sign_dir=signf(row.evade.x)
   if is_zero_approx(sign_dir):sign_dir=row.side
   var need=maxf(.0,sqrt(maxf(.0,.734*.734-along.y*along.y))-along.x*sign_dir)
   var steer=clampf(sign_dir*need,-.87,.87)
   if entering:
    steer=clampf(steer+local.x-row.origin,-.441,.441)-(local.x-row.origin)
   avoid=Vector2(steer,0.)
  row.evade=row.evade.lerp(avoid,1.-exp(-dt*(21. if not avoid.is_zero_approx() else 6.)))
  if inside:row.evade=Vector2.ZERO
  target+=row.evade
  if guard and target.distance_squared_to(avatar)<.585*.585:
   var away=target-avatar
   if away.length_squared()<.0001:away=Vector2(row.side,.0)
   var point=avatar+away.normalized()*.603
   var fx=point.x-row.origin
   if point.y<-3.483:fx=clampf(fx,-.461,.461)
   target=Vector2(row.origin+fx,point.y)
  var moving=local+row.evade
  var delta=moving-row.old
  if not row.ready or dt>.204 or dt<=.0 or delta.length_squared()>.369:delta=Vector2.ZERO
  var v=delta.length()/maxf(dt,.0001)
  var yaw=p.rotation.y
  if v>.056:
   yaw=atan2(delta.x,delta.y)
  elif riding or (boards and t>11.882):
   yaw=.129*row.side
  elif (boards and t<8.44) or (not boards and t>11.12):
   yaw=PI+row.side*(.201+.136*sin(t*.872+row.pause*5.711))
  var first=not row.ready
  var at=Vector3(target.x,.014+.043*(1.-smoothstep(-4.404,-3.9,target.y)),target.y)
  var on_view=not riding or (cab.visible and absf(target.x)<27.33)
  if row.ready and row.inside!=inside:
   if inside:boarded+=1
   else:reached+=1
  if row.ready and absf(target.y+4.079)<.364:
   var travel=absf(target.x-row.origin)
   error=maxf(error,travel+.237-.771*amount)
  var comeback=not p.visible and on_view
  p.visible=on_view
  p.position=at
  p.rotation.y=yaw if first else rotate_toward(p.rotation.y,yaw,dt*(4.36 if v>.09 else 2.674))
  if first or comeback or dt>.112:p.reset_physics_interpolation()
  if on_view and pose_riders:
   p.contact.position.y=(.008-.015)/p.scale.y
   p.move_torso(p.basis.inverse()*Vector3(delta.x,.0,delta.y),dt,.0)
   p.animate(dt,minf(v,1.84),false,false,.0)
  var collidable=guard and on_view
  var bit=16 if collidable else 0
  if row.body.collision_layer!=bit:row.body.collision_layer=bit
  if collidable:row.body.position=frame*Vector3(at.x,.902,at.z)
  row.inside=inside
  row.old=moving
  row.ready=true
 last=clock
