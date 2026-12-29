extends RefCounted
const FIELD=preload("res://scripts/flights.gd")
const ITEMS=[
 ["T1 離港大堂","Departures",41.,0.],
 ["T1 國泰值機","Check-in A – C",48.,-8.],
 ["T1 北翼值機","Check-in G – L",46.,64.],
 ["T1 抵港大堂","Arrivals",97.,21.45],
 ["T2 離港大堂","Terminal 2",-394.,0.],
 ["T2 自助託運","Bag drop",-389.78,-24.],
 ["T2 美食廣場","Food court",-333.,33.6],
 ["T2 商店街 · 301 – 304","Shops   /   To gates",-284.,27.],
 ["東大堂","East Hall",151.,-45.],
 ["西大堂","West Hall",750.,0.],
 ["中場客運廊","Midfield",1746.,10.],
 ["天際走廊","Sky Bridge",137.6,150.],
 ["本班機登機口","Selected gate",0.,0.],
 ["衛星廳 · 13 – 21","Sky Bridge    /    T1",136.,322.],
 ["遠機位 · 511 – 525","L4    /    Shuttle bus",276.,-517.],
 ["免稅店","Duty free",131.1,-5.25],
 ["捷運 · T1 東","APM East",2,1],
 ["捷運 · T2","APM Terminal 2",1,2],
 ["捷運 · T1 西","APM West",3,2],
 ["捷運 · 中場","APM Midfield",4,2],
 ["南機坪 · 工作車","South apron    /    F",211.,-98.],
 ["北機坪 · 工作車","North apron    /    F",210.,143.],
 ["機場快綫","Airport Express",16.3,0.],
 ["捷運 · 海天","APM SkyPier",0,2],
 ["T2 入境檢查","Immigration",-299.,0.],
 ["T2 行李認領","Baggage reclaim",-330.,0.],
 ["T2 海關","Customs",-366.5,-4.],
 ["T2 接機大堂","Meeting point",-380.,0.],
 ["T2 巴士落客區","Bus stop",-423.,0.],
 ["T2 抵港樓梯","Stairs",-408.,-24.],
 ["T1 入境檢查","Immigration",151.,21.6],
 ["T1 行李認領","Baggage reclaim",125.,21.6],
 ["T1 北翼共用值機","L7   Check-in",66.,106.],
 ["T1 港式茶餐廳","L8   Dining",97.,101.],
 ["T1 北翼升降機","L6   Lift to check-in",50.,112.5],
 ["T1 北翼樓梯","L6   Departures",46.15,69.]]
# Stable destination IDs are independent of their visual positions.
const ORDER=[0,4,12,22, 1,5,8,23, 2,6,9,17, 35,7,10,16, 34,29,11,18, 32,24,13,19, 33,25,14,28, 30,26,15,20, 31,27,3,21]
func step(delta):
 return ORDER[posmod(ORDER.find(cursor)+delta,ORDER.size())]
var kai_mode=false
var cursor=0
var return_trip={}
func at_kat(e):
 return e.current==7 and e.ride_id<0 and e.stop==e.metro.codes.get("KAT",-2)
func available(g):
 var e=g.explore
 if g.free_cam or g.boarding.busy or e.crossing>0.:return false
 if e.current==7:return at_kat(e) or (is_instance_valid(e.interior) and e.interior.has_method("goal_station"))
 return e.current<0 and e.ride_id<0 and not g.cars.driving and g.started and not g.arcade.practice and not g.recording
func open(g):
 if not available(g):return
 var k=g.city.kai_tak.departures
 kai_mode=at_kat(g.explore) or k.local_airport(g)
 if kai_mode:k.open(g,false)
 else:
  g.open_panel("hkg")
  g.quick_journey.prime(g)
func key(g,k):
 if kai_mode:
  g.city.kai_tak.departures.key(g,k)
  return
 match k:
  KEY_ESCAPE,KEY_F3:g.close_panel()
  KEY_LEFT,KEY_A:cursor=step(-1)
  KEY_RIGHT,KEY_D:cursor=step(1)
  KEY_UP,KEY_W:cursor=step(-4)
  KEY_DOWN,KEY_S:cursor=step(4)
  KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:click(g,4100+cursor)
func remember(hall):
 var checked=hall.ticket==hall.flight_pick
 return_trip={"flight":hall.schedule[hall.flight_pick][1],"checked":checked,
  "screened":checked and hall.screened,"bag":checked and hall.bag_accepted,
  "entry":hall.entry_ok,"case":hall.case_two,"channel":hall.channel_two,
  "claimed":hall.claimed,"customs":hall.customs,"souvenirs":hall.souvenirs}

func restore_trip(e):
 if is_instance_valid(e.interior) and not return_trip.is_empty() and e.interior.has_method("goal_station"):
  var hall=e.interior
  var idx=hall.schedule.find_custom(func(row):return row[1]==return_trip.flight)
  if idx>=0:
   hall.choose(idx)
   hall.ticket=idx if return_trip.checked else -1
   hall.screened=return_trip.screened
   hall.bag_accepted=return_trip.bag
   hall.entry_ok=return_trip.entry
   hall.case_two=return_trip.case
   hall.channel_two=return_trip.channel
   hall.claimed=return_trip.claimed
   hall.customs=return_trip.customs
   hall.souvenirs=return_trip.souvenirs
  return_trip.clear()

func click(g,n):
 if n==4199:
  g.close_panel()
  return
 var id=n-4100
 if kai_mode:
  var k=g.city.kai_tak.departures
  if at_kat(g.explore) or k.local_airport(g):k.click(g,id)
  return
 if id<0 or id>=ITEMS.size() or not available(g):return
 cursor=id
 if g.quick_journey.terminal(g,id):return
 var item=ITEMS[id]
 var e=g.explore
 g.close_panel()
 g.release_controls()
 if id in [20,21]:
  var pos=FIELD.WORLD+Basis(Vector3.UP,FIELD.ROT)*Vector3(item[2],0.,item[3])
  if not g.city.is_land(pos.x,pos.z) or g.city.in_shell(pos):
   g.notice("机坪位置暂不可用")
   return
  if e.current>=0:
   var hall=e.interior
   if hall.apm.active:hall.apm.reset(hall)
   remember(hall)
   e.leave(false)
  g.warp(pos.x,pos.z,FIELD.ROT+(.0 if id==20 else PI))
  g.city.air_traffic(g.player.position,g.time,true)
  if not return_trip.is_empty():
   var routes=g.city.airport.ground_routes
   for row in routes.schedule:
    if row[1]==return_trip.flight:
     routes.select(row)
     break
  g.avatar.rotation.y=g.yaw+PI
  g.cars.apron_pool(g.player.position,g.yaw,id)
  g.pitch=.06
  g.notice("F 工作车   ·   "+g.city.airport.ground_routes.direction_hint(),5.)
  return
 if e.current<0:
  e.metro.opener(e,e.metro.gate_id(int(e.metro.codes.AIR)))
  restore_trip(e)
 if not is_instance_valid(e.interior) or not e.interior.has_method("goal_station"):return
 var t=e.interior
 if t.apm.active:t.apm.reset(t)
 if t.public_hall.riding or t.public_hall.remote:t.public_hall.reset_bus()
 t.net.clear_path()
 t.net.waiting=false
 if id in [16,17,18,19,23]:
  t.apm.enter(t,item[2],item[3])
  return
 var p=Vector2(item[2],item[3])
 var level=t.h
 var yaw=-PI*.5
 if id in [3,24,25,26,27,30,31]:
  level+=t.LOWER
  if id!=3:yaw=PI*.5
 if id==32:level+=6.56
 if id==33:level+=9.36
 if id in [7,29,32,33,35]:yaw=PI
 if id==34:yaw=0.
 if id==3:yaw=1.57
 if id==9:yaw=-1.24
 if id==6:yaw=-1.07
 if id==10:yaw=PI
 if id==31:yaw=-.24
 if id==11:
  p.y=186.-t.MID
  p.x=t.sky_x(186.)
  level=t.SKY_LEVEL
  yaw=PI
 if id==12:
  var code=t.schedule[t.flight_pick][4]
  var num=int(code)
  p=t.gate_at[code]
  var normal=Vector2(0,-signf(p.y))
  if num<=12:normal=Vector2.RIGHT if num<=6 else Vector2.LEFT
  if num>=305 and num<=352:normal=Vector2(-preload("res://scripts/hkia_t1/t2_satellite.gd").side(num),0.)
  if num>=301 and num<=304:normal=Vector2.LEFT
  if num>=201 and num<=230:normal=Vector2.RIGHT if num<=215 else Vector2.LEFT
  if num>=40 and num<=71 and p.x>754.:normal=normal.rotated(-normal.y*atan(.24))
  p+=normal*2.16
  yaw=atan2(normal.x,normal.y)
 if id in [8,15]:yaw=.0
 if id in [13,14]:yaw=PI if id==13 else .0
 t.land(p,level,yaw)
 if id in [5,14,15,28]:g.pitch=.014
 t.tick(.016)
 g.avatar.visible=not g.first
 g.update_camera(.0)
 g.msg_time=.0
func draw(u):
 var zoom=minf(u.w/1600.,u.h/900.)
 var origin=(u.size-Vector2(1600,900)*zoom)*.5
 var gold=Color("ffda56")
 var navy=Color("081e36")
 var white=Color("eff6fc")
 u.fill(0,0,u.w,u.h,Color("030f20eb"))
 u.draw_set_transform(origin,0.,Vector2.ONE*zoom)
 u.fill(40,32,1520,830,navy)
 u.fill(40,32,1520,6,gold)
 if kai_mode:
  u.g.city.kai_tak.departures.draw(u,origin,zoom)
  return
 u.txt("HKG",83,93,43,gold,u.BOLD)
 u.txt("機場快速前往",220,93,38,white,u.BOLD)
 u.txt("Airport destinations",522,96,26,Color("b4ccdf"),u.REG)
 u.track(Rect2(origin+Vector2(1308,64)*zoom,Vector2(190,58)*zoom),4199,"hkg")
 u.txt("Esc   返回",1345,92,23,gold if u.hover==4199 else white,u.BOLD)
 var bands=[Color("86d9ee"),Color("75dfc0"),Color("ffcc69"),Color("c0b5ee")]
 for column in 4:
  var at=82.+column*362.
  u.txt(["T1   辦理手續","T2   客運大樓","客運廊及大堂","鐵路及機坪"][column],at+6,137,23,bands[column],u.BOLD)
 for slot in ORDER.size():
  var i=ORDER[slot]
  var x=82.+(slot%4)*362.
  var y=155.+(slot/4)*70.
  var selected=u.hover==4100+i or (u.hover<4100 and i==cursor)
  var tint=gold if selected else Color("123d5b") if i in [16,17,18,19,23] else Color("112f4f")
  u.fill(x,y,345,66,tint)
  u.fill(x,y,4,66,bands[slot%4])
  u.txt(ITEMS[i][0],x+23,y+24,24,navy if selected else white,u.BOLD,0,300)
  u.txt(ITEMS[i][1],x+23,y+49,17,navy if selected else Color("abc4db"),u.REG,0,305)
  u.track(Rect2(origin+Vector2(x,y)*zoom,Vector2(345,66)*zoom),4100+i,"hkg")
 u.txt("方向鍵選擇    Enter 前往    /    點擊地點直接前往",82,811,21,white,u.BOLD)
 u.txt("值機可選    ·    本班機登機口按 E 登機",930,812,19,gold,u.REG)
 u.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)