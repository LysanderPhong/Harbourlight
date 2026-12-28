extends RefCounted
# Indexed exactly like the actual parking plan. The last fields are the
# airframe, atlas operator, edition and stand index used at dispatch.
const KEYS=["a359","b77w","a333","b789","a20n","a21n","b744","a343","a388"]
const TYPES=["A350-900","777-300ER","A330-300","787-9","A320neo","A321neo","747-400","A340-300","A380"]
const OPS={3:["CA","Air China"],48:["KA","Cathay Dragon"],8:["CI","China Airlines"],0:["CX","Cathay Pacific"],91:["BA","British Airways"],92:["UA","United Airlines"],10:["SQ","Singapore Airlines"]}
var rows=[]
var selected=4
var checked=-1
var cursor=0
var schedule_mode=false

func setup(site):
 for i in site.PARK.size()+site.REMOTE.size():
  var p=site.PARK[i] if i<10 else site.REMOTE[i-10]
  var op=["LH","Lufthansa"] if p[3]==4 else OPS[p[1]]
  var slot=420+33*i
  var gate="K%02d"%(i+1) if i<10 else "R%02d"%(i-9)
  var m=KEYS.find(p[0])
  rows.append(["%02d:%02d"%[slot/60,slot%60],op[0]+" "+str(1301+i),"香港國際","Hong Kong International",gate,op[1],"HKG","ABCD","HKG","KAI",p[3],TYPES[m],m,p[1],p[2],i])

# The corresponding services from HKG use the same airframe, livery
# and Kai stand. Keep the original three save slots in their old order.
func append_inbound(schedule):
 var gates=["29","12","31","66","65","33","48","64","28","47","29","29","65","66","31","64","27","12","29","65","48","66","28","27"]
 var legacy={3:"08:13",11:"13:31",4:"17:13"}
 for i in [3,11,4,0,1,2,5,6,7,8,9,10,12,13,14,15,16,17,18,19,20,21,22,23]:
  var row=rows[i].duplicate()
  var slot=375+33*i
  var code=row[1].left(2)
  row[0]=legacy.get(i,"%02d:%02d"%[slot/60,slot%60])
  row[1]=code+" "+("9813" if legacy.has(i) else str(9801+i if i<12 else 9802+i))
  row[2]="啟德環港"
  row[3]="Kai Tak Heritage"
  row[4]=gates[i]
  row[6]="KAI"
  row[7]={"CA":"J","CX":"B","KA":"B","CI":"F","LH":"F","SQ":"E","BA":"G","UA":"G"}[code]
  row[8]="KAI"
  row[9]="T1"
  if row[13]>=91:row[11]+=" · "+("Landor" if code=="BA" else "彩虹")
  elif row[10]:row[11]+=" · "+["","凤凰","梅花","B-165","经典"][row[10]]
  schedule.append(row)

func local_airport(g):
 if g.explore.current>=0 or not is_instance_valid(g.city.kai_tak):return false
 var p=g.player.position
 var q=g.city.Kai.coords(p.x,p.z)
 return q.x>=-466. and q.x<=755. and q.y>=-729. and q.y<=94. and (q.y>=-567. or (q.x>=94. and q.x<=312.))

func gate_spot(site,i):
 if i>=10:return Vector2(122. if i<17 else 278.,-426.)
 return Vector2(site.stand(i)-site.Bridge.AXIS,-412.)

func target(g):
 var k=g.city.Kai
 var q=k.coords(g.player.position.x,g.player.position.z)
 if q.y>=-478. and q.y<=-446.:
  for x in [125.,158.,242.,275.]:
   if absf(q.x-x)<8.3:return -2
 if q.y< -434. or q.y> -405.:return -1
 for i in 10:
  var offset=q-gate_spot(k,i)
  if absf(offset.x)<7. and offset.y>=-8.6 and offset.y<=7.:return i
 for i in [10,17]:
  if q.distance_to(gate_spot(k,i))<7.6:
   return selected if selected>=i and selected<i+7 else i
 return -1

func hint(g):
 var t=target(g)
 var i=t if t>=0 else selected
 var row=rows[i]
 var text="E 上车" if t>=10 else "直行登机 / E" if t>=0 else ("E 值机" if checked!=i else "已值机") if t==-2 else "F 选航班"
 var where="K"+row[4].right(2) if i<10 else ("巴士厅 A" if i<17 else "巴士厅 B")+" · "+row[4]
 var q=g.city.Kai.coords(g.player.position.x,g.player.position.z)
 var d=q.distance_to(gate_spot(g.city.Kai,i))
 return "%s   %s    %s    %d m     %s"%[row[1],"香港国际 HKG",where,roundi(d),text]

func open(g,flights):
 schedule_mode=flights
 cursor=selected+4 if flights else 0
 g.open_panel("hkg")

func key(g,k):
 match k:
  KEY_ESCAPE,KEY_F3:g.close_panel()
  KEY_F,KEY_TAB:
   schedule_mode=not schedule_mode
   cursor=selected+4 if schedule_mode else 0
  KEY_LEFT,KEY_A:cursor=posmod(cursor-1,28)
  KEY_RIGHT,KEY_D:cursor=posmod(cursor+1,28)
  KEY_UP,KEY_W:cursor=posmod(cursor-4,28)
  KEY_DOWN,KEY_S:cursor=posmod(cursor+4,28)
  KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:click(g,cursor)

func click(g,id):
 if id<0 or id>=28:return
 g.close_panel()
 g.release_controls()
 if id>=4:
  selected=id-4
  if schedule_mode:
   g.notice(rows[selected][1]+"   香港国际   "+rows[selected][4]+"    F3 本班登机口",4.)
   return
 var q=gate_spot(g.city.Kai,selected)
 if id==1:q=Vector2(180.,-488.)
 if id==2:q=Vector2(151.2,-464.)
 if id==3:q=Vector2(180.,-691.)
 if id==0 or id>=4:q.y-=5.85
 var p=g.city.Kai.at(q.x,0.,q.y)
 g.warp(p.x,p.z,-.766+PI if id!=2 else -.766-PI*.5)
 g.pitch=.089 if id==0 or id>=4 else -.044
 if is_instance_valid(g.city.kai_tak.hall):g.city.kai_tak.hall.refresh()
 g.update_camera(.0)
 g.notice(hint(g),3.)

# Accept the same gate as E, only when walking out through its opening.
func walk_in(g,before):
 if not local_airport(g):return
 var k=g.city.Kai
 var p=k.coords(g.player.position.x,g.player.position.z)
 if p.y< -406. or p.y> -405. or k.coords(before.x,before.z).y>=-406.:return
 var i=target(g)
 if i>=0 and i<10 and absf(p.x-gate_spot(k,i).x)<1.31:use(g)

func door_transform(site,i):
 var m=rows[i][12]
 var tf=site.jets[i].global_transform.translated_local(Vector3(-site.Bridge.AXIS,0.,site.Bridge.DOOR[m]-site.Bridge.DEPTH))
 tf.origin.y=-14.262+(.0 if i>=10 else site.Bridge.LEVEL[m]-.31)
 return tf

func use(g):
 var i=target(g)
 if i==-1:return false
 if i==-2:
  checked=selected
  g.notice("已值机    "+rows[selected][1]+"    香港国际    "+rows[selected][4]+"    F3 前往登机口",4.)
  return true
 selected=i
 var e=g.explore
 e.kai_boarding=rows[i]
 e.metro.opener(e,e.metro.gate_id(int(e.metro.codes.AIR)))
 e.kai_boarding=[]
 var t=e.interior
 if not is_instance_valid(t) or not t.has_method("goal_station"):return true
 t.kai_service=rows[i]
 t.passed=true
 t.stands.close(t)
 var site=g.city.kai_tak
 site.traffic(g.player.position,g.time,false)
 var jet=site.jets[i]
 var m=rows[i][12]
 site.at_gate=i
 t.stands.assigned[t.flight_pick]=[rows[i][4],jet]
 jet.set_instance_shader_parameter("docking",1.)
 var bus=i>=10
 var tf=door_transform(site,i)
 var c=e.claim_staged(rows[i],"remote" if bus else rows[i][4],tf)
 if not c:c=load("res://scripts/hkia_t1/mobile_steps.gd").new() if bus else t.stands.Cabin.new()
 t.stands.cabin=c
 var floor0=site.THR.y-t.e.ORIGIN.y
 c.link(t,"remote" if bus else rows[i][4],tf,m)
 c.position.y+=floor0+14.262
 c.inverse=c.transform.affine_inverse()
 c.surface.set_shader_parameter("to_cabin",c.global_transform.translated_local(c.origin).affine_inverse())
 g.city.visible=true
 g.scenery.visible=true
 g.air.mode_inside(false)
 if bus:t.public_hall.kai_bus(site,i,c)
 else:
  c.link_run=30.+c.DOOR[m]
  c.link_rise=c.LEVEL[m]-.31
  for side in [-1.,1.]:
   c.hull(Vector3(side*1.42,1.28-c.link_rise*.5,-c.link_run*.5),Vector3(.2,3.4+c.link_rise,c.link_run+.22))
  var start=c.transform*Vector3(0.,0.,1.05-c.link_run)
  t.land(Vector2(start.x,start.z-t.MID),c.level(start),c.transform.basis.get_euler().y+PI)
  g.update_camera(.0)
  g.notice(rows[i][4]+"   沿廊桥直行，尽头左转进舱",4.)
 return true

func draw(u,origin,zoom):
 var white=Color("eff6fc")
 var gold=Color("ffda56")
 var navy=Color("081e36")
 u.txt("啟德機場    KAI TAK",82,92,38,gold,u.BOLD)
 u.txt("選擇航班    →    香港國際 HKG" if schedule_mode else "快速前往    /    登機閘口",586,92,30,white,u.BOLD)
 u.track(Rect2(origin+Vector2(1308,64)*zoom,Vector2(190,58)*zoom),4199,"hkg")
 u.txt("Esc   返回",1345,92,23,white,u.BOLD)
 for id in 28:
  var x=82.+(id%4)*362.
  var y=139.+(id/4)*89.
  var active=u.hover==4100+id or (u.hover<4100 and id==cursor)
  var title=""
  var sub=""
  if id<4:
   title=["本班登機口   "+rows[selected][4],"離港大堂","值機櫃檯","啟德機場站"][id]
   sub=["Selected gate","Departures","Check-in","MTR"][id]
  else:
   var r=rows[id-4]
   title=r[4]+"    "+r[1]+"    "+r[0]
   sub=r[11]+"  ·  "+r[5]
  u.fill(x,y,345.,81.,gold if active else Color("164965") if id<4 else Color("102e47"))
  u.fill(x,y,4.,81.,gold if id==selected+4 else Color("61d9c9") if id<14 else Color("baaff0"))
  u.txt(title,x+17,y+29,24,navy if active else white,u.BOLD,0,315)
  u.txt(sub,x+17,y+58,18,navy if active else Color("badeee"),u.REG,0,315)
  u.track(Rect2(origin+Vector2(x,y)*zoom,Vector2(345,81)*zoom),4100+id,"hkg")
 u.txt("K01 – K10 廊橋     R01 – R07 巴士廳 A     R08 – R14 巴士廳 B      /      全部飛往香港國際機場",82,788,21,white,u.BOLD)
 u.txt("F 切換選班 / 前往    ·    Enter 確認    ·    值機可選    ·    廊橋直行 / 遠機位 E 上車    ·    客艙 E 起飛",82,832,21,gold,u.BOLD)
 u.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
