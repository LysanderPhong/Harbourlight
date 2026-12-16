extends RefCounted
# Hong Kong Island. Each direction has its own stop sequence and centre line.
const TRACK=preload("res://scripts/tramway.gd")
const PAINT=["59d6b7","ffb073","f18a86","78b7fb","daaff7","ded36e"]
var map=preload("res://scripts/tram_map.gd").new()
var remaining=[]
var connect=false
var change_at=Vector3.ZERO
var lines=[]
var service=0
var origin=0
var target=1
var edit_start=false
var active=false
var live=-1
var next=-1
var end=-1
var dwell=.0
var blocked=.0
var arrived=false
var next_exit=false
var manual_ready=false
var cursor_start=.0
var last_input=.0
var limit=.0
var selection=0
var browse=0
var areas=[]
var panel_note=""
var new_trip=true
func init(city):
 if not lines.is_empty():return
 var table=city.library.json_file("res://world/ding_routes.hkd")
 var scan=TRACK.new()
 for row in table:
  scan.build([row.points])
  var route=scan.routes[0]
  route.stops=row.stops
  lines.append(route)
  scan=TRACK.new()

func near(g,in_car=false):
 var p=Vector2(g.player.position.x,g.player.position.z)
 var best=INF
 var result=[0,0,.0]
 for j in lines.size():
  var route=lines[j]
  if not in_car:
   for i in route.stops.size()-1:
    var d=TRACK.at(route,route.stops[i][3]).distance_to(p)
    if d<best:
     result=[j,i,route.stops[i][3]]
     best=d
   continue
  for k in route.p.size()-1:
   var a=route.p[k]
   var b=route.p[k+1]
   var projection=Geometry2D.get_closest_point_to_segment(p,a,b)
   var distance=p.distance_to(projection)
   if distance>7.:continue
   var t=route.s[k]+a.distance_to(projection)
   if t<route.stops[0][3]-3. or t>route.stops.back()[3]-8.:continue
   var yaw=TRACK.chassis(route,t).y
   var score=distance+absf(angle_difference(yaw,g.cars.yaw))*4.3
   if score>=best or score>3.:continue
   best=score
   var idx=0
   while idx+1<route.stops.size() and route.stops[idx+1][3]<t+5.:idx+=1
   result=[j,idx,t]
 if in_car and not is_finite(best):return []
 return result

func reset():
 active=false
 arrived=false
 live=-1
 dwell=.0
 blocked=.0
 next_exit=false

func open(g):
 init(g.city)
 if g.explore.current>=0 or g.cars.driving and g.cars.type_id!=8:
  g.notice("请先回到街上步行，再按 U 查看电车线路")
  return
 panel_note=""
 var place=near(g,g.cars.driving)
 if active and live>=0:
  service=live
  origin=next if (arrived or dwell>0.) and next+1<lines[live].stops.size() else next-1
  target=mini(origin+3,lines[live].stops.size()-1) if arrived else end
  new_trip=false
 elif not place.is_empty():
  service=place[0]
  origin=place[1]
  target=mini(origin+4,lines[service].stops.size()-1)
  new_trip=not g.cars.driving
 else:
  service=0
  origin=0
  target=4
  new_trip=true
 edit_start=false
 focus()
 map.show(self,g)
 g.open_panel("ding")

func focus():
 selection=origin if edit_start else target
 browse=clampi(selection-4,0,maxi(lines[service].stops.size()-9,0))
 panel_note=""



func confirm(g):
 if edit_start:
  edit_start=false
  focus()
  return
 if g.cars.driving and new_trip:
  panel_note="换线或改上车站前，请先按 F 下车"
  return
 var line=lines[service]
 var t=line.stops[origin][3]
 if g.cars.driving:
  var found=near(g,true)
  if live==service and g.cars.guide:
   t=g.cars.guide.cursor
  elif found.size()>0 and found[0]==service:t=found[2]
  else:
   panel_note="本车不经过该站，请下车后再选线路"
   return
  if line.stops[target][3]<t+1.:
   panel_note="已到总站，请按 F 下车后换线" if next==line.stops.size()-1 and arrived else "已过此站，请选前方站点"
   return
  g.close_panel()
 else:
  var pose=TRACK.chassis(line,t)
  g.close_panel()
  var future=remaining
  g.warp(pose.x,pose.z,pose.y)
  remaining=future
  var at=g.city.grounded(pose.x,pose.z)
  var c=g.cars
  var rail=g.city.crossings.tramway
  var spot=at+Basis(Vector3.UP,pose.y)*Vector3(-2.667,.0,3.38)
  var landing=g.city.grounded(spot.x,spot.z)
  for q in c.moving.duplicate()+c.parked.values():
   var local=Basis(Vector3.UP,-pose.y)*(q.node.position-at)
   if absf(local.x)<2.46 and absf(local.z)<4.72+c.specs[q.t][0]*.51 or q.node.position.distance_to(landing)<2.4:c.remove_car(q)
  if g.city.in_shell(landing) or not c.can_fit(landing,.43):
   for step in [2.25,1.975,1.791,3.04,3.46]:
    var v=at+Basis(Vector3.UP,pose.y)*Vector3(-step,.0,3.38)
    var p=g.city.grounded(v.x,v.z)
    if c.can_fit(p,.39) and not g.city.in_shell(p):
     landing=p
     break
  var vehicle=c.make_car(8,c.moving_id,at,pose.y,true)
  c.moving_id-=1
  rail.assign_train(vehicle,line,t,service,3.42)
  g.player.position=landing
  g.player.reset_physics_interpolation()
  g.first=false
  g.motion=Vector3.ZERO
  g.fade_in(.23)
  g.camera_reset=true
  g.update_camera(.0)
  g.boarding.at(g,vehicle,true,[service,t,origin+1,target])
  return
 engage(g,service,t,origin+1,target)

func on_alight(g):
 connect=arrived and not next_exit and not remaining.is_empty()
 if not connect:remaining.clear()
 change_at=g.player.position
func after_walk(g):
 if connect:
  change_at=g.player.position
  g.notice("换乘 T"+str(1+(remaining[0][0]>>1))+"    F 继续乘车    U 查看行程",6.)
 else:g.notice("步行模式",1.15)
func transfer(g):
 if not connect or remaining.is_empty():return false
 if g.player.position.distance_to(change_at)>15.:
  remaining.clear()
  connect=false
  return false
 var v=remaining.pop_front()
 connect=false
 service=v[0]
 origin=v[1]
 target=v[2]
 new_trip=true
 edit_start=false
 confirm(g)
 return true

func board_street(g):
 init(g.city)
 var hit=near(g,true)
 if hit.is_empty():
  g.notice("此车未在营运路段    W / S 驾驶    按 F 下车后用 U 选站乘车",5.)
  return true
 engage(g,hit[0],hit[2],hit[1]+1,lines[hit[0]].stops.size()-1)
 return true

func engage(g,index,at,start,finish):
 reset()
 live=index
 active=true
 manual_ready=g.down(KEY_W)+g.down(KEY_S)+g.down(KEY_SPACE)==.0
 next=start
 end=finish
 cursor_start=at
 g.cars.guide={"line":lines[live],"cursor":at,"route":-1,"tolerance":.0,"service":live,"passenger":true}
 TRACK.reserve(g.cars)
 g.tutorial=.0
 g.sound.cue("trambell")
 g.notice("已上车   ·   自动行驶    U 选站    V 换视角    W / S 接管驾驶",3.16)

func key(g,k):
 map.key(self,g,k)
func click(g,idx):
 map.click(self,g,idx)

func advance(g,dt):
 var host=g.cars
 if not host.guide or host.type_id!=8 or not host.driving:
  reset()
  return
 var line=lines[live]
 var guide=host.guide
 TRACK.reserve(host)
 var distance_left=line.stops[next][3]-guide.cursor
 if distance_left<=.12 and not arrived and dwell<=.0:
  host.speed=.0
  g.sound.cue("trambell")
  dwell=2.35
  if next>=end or next_exit:
   arrived=true
   end=next
   if not remaining.is_empty() and not next_exit:g.notice("到达换乘站 "+line.stops[end][0]+"    F 下车换乘",6.)
   else:g.notice("已抵达 "+line.stops[end][0]+"    F 下车    U 继续选站",5.)
 if dwell>.0 or arrived:
  dwell-=dt
  host.speed=0.
  host.drive(dt,.0,.0,true)
  if dwell<=.0 and not arrived:
   next+=1
   blocked=.0
   g.sound.cue("door")
  return
 var cap=minf(9.18,sqrt(4.37*maxf(.0,distance_left-.045)))
 var bend=TRACK.chassis(line,minf(guide.cursor+8.,line.total-2.6))
 var change=absf(angle_difference(host.yaw,bend.y))
 cap=minf(cap,clampf(1.68/maxf(.002,change),2.09,9.18))
 host.speed=move_toward(host.speed,cap,dt*(2.32 if cap>host.speed else 3.9))
 host.speed=minf(host.speed,maxf(.0,distance_left/dt))
 var prev=guide.cursor
 host.drive(dt,.33 if host.speed<cap else .0,.0,false)
 if guide.cursor-prev<.004 and distance_left>.23:
  blocked+=dt
  if blocked>1.25 and blocked-dt<=1.25:g.sound.cue("trambell")
  if blocked>5.5 and blocked-dt<=5.5:g.notice("前方受阻，按 R 移到前方可用轨道",4.)
 else:blocked=.0
func draw(u):
 map.draw(self,u)

func status(u):
 if not active or live<0 or not u.g.cars.guide:return
 var route=lines[live]
 var target0=route.stops[next]
 var d=maxf(.0,target0[3]-u.g.cars.guide.cursor)
 var tint=Color(PAINT[live>>1])
 var message="已到达" if arrived else "停站中" if dwell>0. else "等待通行" if blocked>1. else "下一站"
 var yy=u.h-163.
 var x=u.w*.5-236.
 if u.w<1270.:yy=97.
 u.fill(x,yy,472,119,Color("071b20e9"))
 u.fill(x,yy,5,119,tint)
 u.txt(message+"    "+target0[2]+"    "+target0[0],x+22,yy+28,22,u.PAPER,u.BOLD,0,341.)
 u.txt(str(roundi(d))+" m",x+449,yy+28,20,tint,u.BOLD,2)
 u.txt(target0[1],x+22,yy+56,17,tint,u.REG,0,422.)
 u.fill(x+22,yy+78,425.,3.,Color("466565"))
 u.fill(x+22,yy+78,425.*clampf(1.-d/maxf(1.,target0[3]-route.stops[next-1][3]),0.,1.),3.,tint)
 var info="F 下车    ·    U 改目的地" if arrived else "往 "+route.stops[end][0]+"    ·    V 视角   U 选站   F 下一站下车"
 if not remaining.is_empty() and not next_exit:info=("F 下车换乘   " if arrived else "在 "+route.stops[end][0]+" 换乘   ")+"T"+str((remaining[0][0]>>1)+1)+"     ·    U 行程"
 u.txt(info,x+22,yy+99,17,u.MUTED,u.REG,0,430.)
