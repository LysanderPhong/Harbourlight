extends RefCounted

# Both stops belong to a single directed traffic path. Vertex Y stores speed.
var stage=0
var target=Vector2.INF
var finish=Vector2.INF
var previous=Vector2.INF
var dwell=.0
var earned=0
var trips=0
var streak=0
var comfort=100
var previous_speed=.0
var cooldown=.0
var elapsed=.0
var bonus=0
var destination_name=""
func district_name(g,at:Vector2)->String:
 var best=INF
 var name0="市区"
 for row in g.arrival:
  var dist=at.distance_squared_to(Vector2(row[2],row[3]))
  if dist<best:
   best=dist
   name0=row[0]
 return name0+"附近" if best<490000. else "市区"

var fare=0
var distance=.0
var budget=.0
var last=Vector2.ZERO
var serial=0

func offer(net,p:Vector2,forward:Vector2)->bool:
 var cell=Vector2i(floori(p.x/net.SPAN),floori(p.y/net.SPAN))
 var best=INF
 for dx in range(-2,3):
  for dz in range(-2,3):
   var span=net.sectors.get(cell+Vector2i(dx,dz),Vector2i.ZERO)
   for n in mini(span.y,32):
    var e=net.entries[span.x+(n+serial*11)%span.y]
    var j=int(e.x)*3
    var base=net.table[j]
    var i=base+int(e.y)
    var a=net.plan(net.vertices[i])
    var b=net.plan(net.vertices[i+1])
    var start=a.lerp(b,e.z)
    var gap=start.distance_to(p)
    if gap<23. or gap>188.:continue
    var cost=absf(gap-67.)-forward.dot(p.direction_to(start))*43.-forward.dot(a.direction_to(b))*26.+fposmod(e.x*1.731+serial*13.,31.)
    if cost>=best:continue
    var length=start.distance_to(b)
    for k in range(i+2,base+net.table[j+1]):
     var end=net.plan(net.vertices[k])
     length+=end.distance_to(b)
     b=end
     if length>970.:break
     if length>=310.+float(serial%3)*83. and end.distance_to(start)>222.:
      best=cost
      target=start
      finish=end
      budget=length*1.25
      break
 return best<INF

func stop(g):
 if stage==0:return
 if g.point_way==target:g.point_way=previous
 stage=0
 dwell=.0

func toggle(g):
 if stage!=0:
  streak=0
  stop(g)
  g.sound.cue("cancel")
  g.notice("已取消这趟订单")
  return
 var p=g.player.position
 serial+=1
 if not offer(g.cars.motors,Vector2(p.x,p.z),Vector2(-sin(g.cars.yaw),-cos(g.cars.yaw))):
  g.notice("附近暂无订单，驶到主路后再试")
  return
 destination_name=district_name(g,finish)
 previous=g.point_way
 g.point_way=target
 stage=1
 distance=.0
 fare=0
 g.sound.cue("dispatch")
 g.notice("目的地  "+destination_name+"    ·    到标记点停稳一秒接客")

func tick(g,dt:float):
 if stage==0:return
 if not g.cars.driving or g.cars.type_id!=0 or g.explore.current>=0 or g.point_way!=target:
  stop(g)
  return
 var p=Vector2(g.player.position.x,g.player.position.z)
 if stage==2:
  elapsed+=dt
  cooldown=maxf(.0,cooldown-dt)
  var hard=previous_speed-absf(g.cars.speed)>maxf(.035,dt*10.) and previous_speed>4.
  var corner=absf(g.cars.angular*g.cars.speed)>9.8
  if cooldown<=.0 and (g.cars.impact>.19 or hard or corner):
   comfort=maxi(0,comfort-(26 if g.cars.impact>.19 else 7))
   cooldown=1.15
  previous_speed=absf(g.cars.speed)
  distance=minf(budget,distance+minf(p.distance_to(last),absf(g.cars.speed)*dt*1.1))
  fare=29+2*floori(distance/100.)
 last=p
 dwell=dwell+dt if absf(g.cars.speed)<.5 and p.distance_to(target)<13. else .0
 if dwell<1.:return
 dwell=.0
 if stage==1:
  stage=2
  comfort=100
  elapsed=.0
  cooldown=.0
  previous_speed=.0
  fare=29
  target=finish
  g.point_way=target
  g.sound.cue("meter")
  g.notice("乘客已上车，前往目的地")
 else:
  trips+=1
  streak=streak+1 if comfort>=85 else 0
  bonus=(5+mini(streak,5)*2 if streak>0 else 0)+(20 if streak>0 and streak%3==0 else 0)
  earned+=fare+bonus
  stop(g)
  g.sound.cue("paid")
  g.notice("车费 $%d  小费 $%d  舒适度 %d  连续好评 %d  本班 $%d"%[fare,bonus,comfort,streak,earned],5.)

func label(p:Vector3)->String:
 if stage==0:return "X  接单    本班  $%d"%earned
 var left=Vector2(p.x,p.z).distance_to(target)
 var action="停稳一秒" if left<13. else "%d m"%ceili(left)
 return ("接客" if stage==1 else "送客 $%d"%fare)+"   "+action+"   X 取消"
