extends "res://scripts/metro_hall.gd"
# One continuous walk from the Airport Express ticket hall to the departure pier.
const MID=36.15
const NAVY="102d58"
const CYAN="007369"
const GOLD="ffcd39"
const IVORY="e6e6dd"
const STEELBLUE="8196a9"
# Passenger terminal circulation. Coordinates are in the original airport frame.
const MAIN_GATES=["25","27","26","28","29","30","31","32","33","34","41","60"]
const ROWS1="ABCDEFGHJKL"
const ROWS2="PQRSTUVW"
var trip=preload("res://scripts/hkia_t1/harbour_flight.gd").new()
var carts=preload("res://scripts/hkia_t1/carts.gd").new()
var stands=preload("res://scripts/hkia_t1/stands.gd").new()
var extra_ports={}
var public_hall
var schedule=[]
var selector=preload("res://scripts/airport_board.gd").new()
var apm=preload("res://scripts/airport_train.gd").new()
var boards
var gate_at={}
var gate_labels={}
var lcds
var gate_logos={}
var gate_brands={}
var airlines={}
var wings={}
var lifts=[Vector2(-291.,-3.5),Vector2(150.,-3.2),Vector2(628.,-3.5),Vector2(1750.,-3.5),Vector2(2800.,-3.5)]
var day_picks={}
func xy():
 var q=local()
 return Vector2(q.x,q.z-MID)
const Satellite=preload("res://scripts/hkia_t1/t2_satellite.gd")
const T2Pier=preload("res://scripts/hkia_t1/t2_concourse.gd")
func load_flights():
 schedule=T2Pier.timetable()
 for i in schedule.size():
  var f=schedule[i]
  if f[1]=="CX 135":flight_pick=i
  for row in f[7]:
   if not airlines.has(row):airlines[row]={}
   airlines[row][f[1].left(2)]=f[5]
  if not day_picks.has(f[4]) or (schedule[day_picks[f[4]]][0]<"18:20" and f[0]>="18:20"):day_picks[f[4]]=i
 for i in MAIN_GATES.size():gate_at[MAIN_GATES[i]]=spot[i]
 preload("res://scripts/hkia_t1/stands.gd").add_services(schedule)
 if DisplayServer.get_name()!="headless" and not publish_surfaces:
  boards=preload("res://scripts/airport_displays.gd").new()
  add_child(boards)
  boards.setup(schedule)
  lcds=preload("res://scripts/hkia_t1/gate_display.gd").new()
  add_child(lcds)
  lcds.setup(self)
func row_brands(row):
 if row=="B":return "CATHAY PACIFIC"
 if row=="L":return "BAG DROP"
 if not airlines.has(row):return "SELF CHECK-IN"
 return "   ".join(airlines[row].keys())
func row_color(row):
 if row in ["A","B","C"]:return CYAN
 return {"D":"223869","E":"18605b","F":"17386c","G":"154182","H":"69433b","J":"962737","K":"155896","Q":"1d5b73","R":"aa2843","U":"713b89"}.get(row,NAVY)
var active_desks=[]
var logo_materials={}
var row_signs=[]
func logo_board(at,yaw,width,height):
 var quad=QuadMesh.new()
 quad.size=Vector2(width,height)
 var board=MeshInstance3D.new()
 board.mesh=quad
 board.layers=2
 board.position=at
 board.rotation.y=yaw
 board.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 board.visibility_range_end=190.
 add_child(board)
 return board
func carrier_material(code):
 if logo_materials.has(code):return logo_materials[code]
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/counter_logo.gdshader")
 mat.set_shader_parameter("logo",apron.west_paint.get_shader_parameter("mahan") if code=="W5" else load("res://art/checkin/"+code+".png"))
 logo_materials[code]=mat
 return mat
func operator_at(row,j):
 if row in ["A","B","C"]:return "CX"
 if row=="L":return ""
 var codes=airlines.get(row,{}).keys()
 if codes.is_empty():return ""
 var f=schedule[flight_pick]
 if row in f[7] and j<4:return f[1].left(2)
 return codes[(j/2)%codes.size()]
func island_logo(row,at,yaw,width):
 if publish_surfaces:return
 var code=operator_at(row,0)
 if code=="":
  text3("自助行李託運   Bag Drop",at,.192,WHITE,yaw,width)
  return
 var board=logo_board(at,yaw,width,width*.302)
 board.material_override=carrier_material(code)
 row_signs.append([row,board])
func desk_type(row,j,at,yaw,lower):
 if publish_surfaces:return
 var ax=Basis(Vector3.UP,yaw)
 var code=operator_at(row,j)
 var slot=row+"%02d"%(j+1)
 var service="自助託運  Bag Drop" if row in ["R","S","T","U","L"] else ("商務客位  Business" if j%10<2 else "經濟客位  Economy")
 if row in ["A","B","C"]:service="  ".join(ticket_line("ABC".find(row),-1 if j<10 else 1))
 text3(slot,at+ax*Vector3(.965,.115,.015),.158,GOLD,yaw,.31).shaded=false
 text3(service,at+ax*Vector3(-.164,-.263,.015),.126,WHITE,yaw,1.85).shaded=false
 if code=="":
  text3("Self Bag Drop",at+ax*Vector3(-.164,.1,.01),.224,WHITE,yaw,1.74).shaded=false
  text3("自助託運",lower,.155,WHITE,yaw,1.2).shaded=false
  return
 var top_logo=logo_board(at+ax*Vector3(-.164,.105,.006),yaw,1.91,.508)
 var desk_logo=logo_board(lower,yaw,1.42,.401)
 var info=[row,j,top_logo,desk_logo]
 active_desks.append(info)
 refresh_desk(info)
func refresh_desk(info):
 var mat=carrier_material(operator_at(info[0],info[1]))
 info[2].material_override=mat
 info[3].material_override=mat
func fit_sign(lab,w,ht):
 lab.pixel_size=minf(ht/76.,w/maxf(1.,lab.font.get_string_size(lab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,76).x))
func gate_type(code,at,yaw,w):
 if not gate_labels.has(code):gate_labels[code]=[]
 var lab=text3("Hong Kong",at,.195,WHITE,yaw,w-.12)
 lab.shaded=false
 lab.visibility_range_end=220.
 lab.set_meta("span",w-.12)
 gate_labels[code].append(lab)
 update_gate(code)
func update_gate(code):
 var idx=flight_pick if schedule[flight_pick][4]==code else day_picks.get(code,-1)
 if gate_logos.has(code):
  var badge=gate_logos[code]
  var airline=schedule[idx][1].left(2) if idx>=0 else ""
  if gate_brands.get(badge)!=airline:
   gate_brands[badge]=airline
   badge.visible=airline=="W5" or (airline!="" and ResourceLoader.exists("res://art/checkin/"+airline+".png"))
   if badge.visible:badge.material_override=carrier_material(airline)
 for lab in gate_labels.get(code,[]):
  var message="暫停登機    Gate closed"
  if idx>=0:
   var row=schedule[idx]
   message=row[1]+"   "+row[2]+"  "+row[8]+"   "+row[0]
   if stands.RELIEF.has(code):message+=("   → R"+row[4] if int(code)>=511 else "   備用口")
  if lab.text!=message:
   lab.text=message
   fit_sign(lab,lab.get_meta("span"),.195)
func choose(idx:int):
 if idx<0 or idx>=schedule.size() or trip.active:return
 var old=schedule[flight_pick][4]
 var affected=schedule[flight_pick][7]+schedule[idx][7]
 if idx!=flight_pick:
  if public_hall and (public_hall.riding or public_hall.remote):return
  if stands.cabin and stands.cabin.inside(local()):return
  stands.close(self)
  ticket=-1
  bag_accepted=false
  bag_motion=.0
  if luggage:luggage.visible=false
  screened=false
  passed=false
 flight_pick=idx
 auto_gate=""
 if not is_instance_valid(stands.cabin):stands.prepare(self)
 if public_hall:
  public_hall.refresh_express()
  if int(schedule[idx][4])>=511:public_hall.dock_at(schedule[idx][4])
 # operator_at only substitutes desks 0..3 of the old and new aisles.
 for info in active_desks:
  if info[1]<4 and info[0] in affected:refresh_desk(info)
 for sign0 in row_signs:
  if sign0[0] in affected:sign0[1].material_override=carrier_material(operator_at(sign0[0],0))
 update_gate(old)
 update_gate(schedule[idx][4])
 if boards:boards.tick(g.time,flight_pick)
func add_hall(key):
 if wings.has(key):return
 var wing=preload("res://scripts/airport_expansion.gd").new()
 wings[key]=wing
 wing.install(self,key)
func gate_for():
 var point=xy()
 if point.y< -539. and point.y> -547.5:
  var group=roundi((point.x-227.)/27.)
  if absf(point.x-227.-group*27.)<2.:
   var code=traveller()[4]
   if int(code)>=511 and (int(code)-511)/3==group:return code
   for j in 3:
    code=str(511+group*3+j)
    if day_picks.has(code):return code
 var dist=2.84
 var match0=""
 for code in gate_at:
  var delta=point-gate_at[code]
  var num=int(code)
  var normal=Vector2(0.,-signf(gate_at[code].y))
  if num<=12:normal=Vector2.RIGHT if num<=6 else Vector2.LEFT
  if Satellite.has_gate(num):normal=Vector2(-Satellite.side(num),0.)
  if num>=301 and num<=304:normal=Vector2.LEFT
  if num>=201 and num<=230:normal=Vector2.RIGHT if num<=215 else Vector2.LEFT
  if absf(local().y-h)>.68:continue
  var reader=MAIN_GATES.has(code) and absf(delta.x)<.43 and delta.dot(normal)>=-.08
  if delta.dot(normal)<.32 and not reader:continue
  var gap=delta.length()
  if gap<dist:
   dist=gap
   match0=code
 return match0
func land(at:Vector2,level:float,angle:float):
 carts.reset()
 g.player.position=e.ORIGIN+Vector3(at.x,level+.033,at.y+MID)
 g.motion=Vector3.ZERO
 g.jump_buffer=.0
 g.fall=.0
 g.grounded=true
 g.yaw=angle
 g.avatar.rotation.y=angle+PI
 g.pitch=-.066
 g.player.reset_physics_interpolation()
 g.camera_reset=true
 apron_view()
 g.fade_in(.37)
func goal_station():
 var gate=int(traveller()[4])
 if Satellite.has_gate(gate):return 5
 if gate>=301 and gate<=304:return 1
 if gate>=201 and gate<=230:return 4
 if gate>=40 and gate<=80:return 3
 return 2
func lift_at():
 var q=xy()
 for i in lifts.size():
  if q.distance_to(lifts[i])<3.41:return i+1
 return -1
func check_spot(i):
 var r=schedule[i]
 var row=r[7].left(1)
 if r[9]=="T2":return Vector2(-380.,-56.+ROWS2.find(row)*16.)
 return Vector2(48.9,-40.+ROWS1.find(row)*16.)
func valid_counter():
 if absf(local().y-h-6.56)<.6 and public_hall:
  return schedule[flight_pick][9]=="T1" and public_hall.zone(xy())=="check"
 var q=xy()
 var row=schedule[flight_pick]
 if row[9]=="T2":
  if absf(local().y-h)>.61:return false
  if q.x< -389. or q.x> -337.:return false
  for letter in row[7]:
   if absf(q.y-(-56.+ROWS2.find(letter)*16.))<=8.1:return true
  return false
 if absf(local().y-h)>.61:return false
 for letter in row[7]:
  var z=-40.+ROWS1.find(letter)*16.
  var gap=absf(q.y-z)
  if letter in ["A","B","C"] and absf(q.x-64.)<.69 and absf(q.y-z+6.)<.53:return true
  if q.x>=48.1 and q.x<=50.08 and gap<.71:return true
  if q.x>57.4 and q.x<88.6 and gap>=3.02 and gap<4.32:return true
 return false
func t2_here():return xy().x< -270. and not apm.active
var kai_service=[]
func traveller():
 return schedule[flight_pick] if kai_service.is_empty() else kai_service

func release_kai():
 var k=g.city.kai_tak
 if k.at_gate>=0:
  k.jets[k.at_gate].set_instance_shader_parameter("docking",.0)
  k.at_gate=-1
 public_hall.kai_path=null
 kai_service=[]

func return_kai():
 var ops=g.city.kai_tak.departures
 var q=ops.gate_spot(g.city.Kai,ops.selected)
 var point=g.city.Kai.at(q.x,.0,q.y-6.)
 g.warp(point.x,point.z,PI-.766)
const SECURITY_Z=[-10.77,-6.47,-2.17,2.17,6.47,10.77]
const BAG_Z=[-26.,-24.,-22.,-10.,-8.,-6.,6.,8.,10.,22.,24.,26.]
var bag_accepted=false
var bag_motion=.0
var luggage
var bag_lane=.0
func nearest_lane(z:float,lanes:Array)->float:
 var result=lanes[0]
 for value in lanes:
  if absf(value-z)<absf(result-z):result=value
 return result
func in_scanner():
 var v=xy()
 if t2_here():return absf(v.x+318.)<.86 and absf(v.y-nearest_lane(v.y,SECURITY_Z))<.60
 return absf(local().y-h)<.51 and absf(v.x-112.8)<.81 and absf(v.y-nearest_lane(v.y,[-8.16,-4.08,0.,4.08,8.16,60.,64.,68.]))<.545
func drop_bag():
 if ticket<0:
  g.notice("请先在 "+schedule[flight_pick][7]+" 区办理值机，再到此托运行李")
  return
 if schedule[ticket][9]!="T2" or screened:
  g.notice("此处仅办理二号客运大楼安检前托运")
  return
 if bag_accepted or bag_motion>0.:
  g.notice("行李已托运" if bag_accepted else "正在扫描行李标签")
  return
 bag_lane=nearest_lane(xy().y,BAG_Z)
 if not luggage:luggage=b.instance("carryon2",self,Vector3.ZERO,.0,Vector3.ONE,2)
 luggage.visible=true
 bag_motion=3.8
 move_bag(.0)
 g.sound.cue("ticket")
 g.notice("正在称重及读取行李标签    "+schedule[ticket][1],2.2)
func move_bag(dt):
 if bag_motion<=.0:return
 bag_motion=maxf(.0,bag_motion-dt)
 var roll=smoothstep(.0,2.8,2.8-bag_motion)
 luggage.transform=Transform3D(Basis(Vector3.BACK,-PI*.5),p(-387.16+roll*1.57,.39,bag_lane+.19))
 if bag_motion==.0:
  luggage.visible=false
  bag_accepted=true
  g.sound.cue("ticket")
  g.notice("托运完成    1 件    "+schedule[ticket][1]+"    "+schedule[ticket][3])
func apron_zone(q):
 if apm.active:return "apm"
 if lift_at()>0:return "train"
 if q.x< -270.:
  if q.distance_to(Vector2(-395.,0.))<5.1:return "transfer"
  if q.x< -390.:return "t2land"
  if q.x>= -389.9 and q.x< -387.31 and absf(q.y-nearest_lane(q.y,BAG_Z))<.96:return "bag"
  if absf(q.y)>26. and absf(q.y)<62. and q.x>=-337. and q.x<=-324.9:return "dining"
  if q.x< -332.:return "check"
  if q.x>=-309. and q.x<=-300.8 and absf(q.y)>12. and absf(q.y)<60.:return "shops"
  if q.x> -324.9 and q.x< -322.95 and absf(q.y)>26. and absf(q.y)<62.:return "t2meal"
  if q.x> -300.8 and q.x< -290. and absf(q.y)>12. and absf(q.y)<60.:
   return "coffee" if absf(q.y)<24. else "store"
  return "control" if q.x< -309. and absf(q.y)<11.8 else "gate"
 if q.x>1700.:return "concourse"
 if q.y< -480.:return "bus_lift" if q.distance_to(Vector2(281,-516))<4. else "bus"
 if q.x>132.7 and q.x<144.8 and q.y< -28. and q.y> -39.4:return "store"
 if q.x>112. and q.x<190. and q.y< -21.:return "east"
 if q.distance_to(Vector2(167,7.45))<3.4:return "bus_down"
 if q.x>=32. and q.x<45. and q.y< -10. and q.y> -18.:return "transfer"
 return ""
func new_zone():
 if apm.active:return "apm"
 var v=xy()
 if v.x>20. and local().y<h-3.54:return ""
 if v.x< -270. and v.y>72. and not below():
  var desk=gate_for()
  return "scan"+desk if desk!="" else "concourse"
 var zone=apron_zone(v)
 if zone in ["train","bus_lift","bus_down","transfer"]:return zone
 if (v.x>119. and v.x<1260.) or v.x>1700.:
  var gate=gate_for()
  if gate!="":return "scan"+gate
 return zone
func travel_guide():
 if trip.active:return []
 if public_hall and public_hall.riding:
  var coach=public_hall
  var goal=coach.road(.0 if coach.returning else 1.)
  var task="返回候车厅" if coach.returning else "前往 R"+traveller()[4]
  return [traveller()[1]+"    接驳巴士",task if coach.bus_time>0. else "已到站   E 下车",Vector2(goal.x-coach.shuttle.position.x,0.)]
 if public_hall and public_hall.remote:
  var rel=stands.cabin.inverse*local()
  var goal=stands.cabin.transform*Vector3(0,0,17.)
  var task="沿登机梯上机    ·    车旁 E 返回" if rel.z<15.91 else "平台 E 进入客舱" if rel.x<3.37 else "客舱   ·   E 入座起飞"
  return [traveller()[1]+"   R"+traveller()[4],task,Vector2(goal.x,goal.z-MID)-xy()]
 if apm.active:return apm.guide(self)
 var here=terminal_zone()
 if here.begins_with("scan"):
  var code=here.trim_prefix("scan")
  if day_picks.has(code):
   var row=schedule[day_picks[code]]
   return [row[1]+"   "+row[2]+"   "+row[0],code+(" 号口   E 上车" if int(code)>=511 else " 号口   E 进舱"),Vector2.ZERO]
 if xy().x>=44. and xy().x<=87.1 and xy().y>=94. and local().y>h+6.15 and local().y<h+8.:
  if ticket<0 and schedule[flight_pick][9]=="T1":return [schedule[flight_pick][1]+"    L7","共用值机可选    ·    F3 登机口",Vector2(67.,116.25)-xy()]
  return ["L7    北翼","乘升降机返回 L6",Vector2(50.,112.5)-xy()]
 if t2_here() and below():
  var pos=xy()
  var tgt=Vector2(-309.,0.)
  var task="查验入境证件"
  if entry_ok:
   tgt=Vector2(-342.,-5.8 if pos.y<=0. else 5.8)
   task="领取行李"
  if case_two:
   tgt=Vector2(-373.,-4. if pos.y<=0. else 4.)
   task="海关红绿通道"
  if channel_two!="":
   tgt=Vector2(-391.,0.)
   task="接机大堂    ·    机场快线"
  return ["T2    抵港大堂",task,tgt-pos]
 if terminal_zone() in ["station","dining","shops","store","coffee","t2meal","t2steps","t2kerb","t2guard","t2land"] or (below() and terminal_zone() not in ["takeoff","jetway"]):return []
 var pt=xy()
 var r=traveller()
 var dest=check_spot(flight_pick)
 var stage=r[9]+"   "+r[7]+" 区值机（可选）"
 var ttl=r[1]+"    "+r[2]+"    "+r[0]
 var theme=stands.THEMES[stands.EDITIONS.get(r[1],0)]
 if theme!="":ttl+="   ·   "+theme
 var two=t2_here()
 var gate=int(r[4])
 if not two and pt.y>11. and pt.x>=106. and pt.x<124.:
  return [ttl,"出闸后左转  ·  东大堂" if pt.x<121.73 else "沿地面箭头直行  ·  登机口及捷运",Vector2(122.15,pt.y if pt.x<121.73 else 0.)-pt]
 if passed:
  if stands.cabin and stands.cabin.inside(local()):
   var v=stands.cabin.inverse*local()
   var aisle=stands.cabin.entry_x()
   var target=stands.cabin.transform*(Vector3(0,0,17.) if v.z<16. else Vector3(aisle,0,17.) if v.x<3.35 else Vector3(aisle,0,27.))
   return [ttl,"E 入座起飞   ·   可原路返回" if v.x>3.35 else "沿廊桥前行，左转进入客舱",Vector2(target.x,target.z-MID)-pt]
  if gate>=511:return [ttl,"接驳巴士   E 上车",gate_at[r[4]]-pt]
  if stands.cabin:
   var portal=stands.cabin.transform
   var dir=Vector2(portal.basis.z.x,portal.basis.z.z)
   var cross0=Vector2(dir.y,-dir.x)
   var desk=gate_at[r[4]]
   var end=Vector2(portal.origin.x,portal.origin.z-MID)
   var rel=pt-desk
   var side=(end-desk).dot(cross0)
   var shift=1.052*(-signf(desk.y))/cross0.x if MAIN_GATES.has(r[4]) else (2.07 if gate>=13 and gate<=21 else 2.48)*signf(side if absf(side)>.3 else 1.)
   var turn=2.69 if MAIN_GATES.has(r[4]) else 4.64 if gate==23 else 1.86
   var depth=rel.dot(dir)
   var aim=end
   var msg="沿廊桥前往客舱"
   if depth< -1. and absf(rel.dot(cross0)-shift)>.27:
    aim=desk+cross0*shift-dir*2.16
    msg="从柜台旁的通道进入"
   elif depth<turn-.31:
    aim=desk+cross0*shift+dir*turn
    msg="通过登机闸口"
   elif absf(rel.dot(cross0)-side)>1.1:
    aim=end-dir*(end-pt).dot(dir)
    msg="沿候机区内侧前往廊桥"
   return [ttl,msg,aim-pt]
  return [ttl,"已验票   "+r[4]+" 号口",Vector2.ZERO]
 if pt.x>2300.:
  dest=lifts[4]
  stage="L1 捷运返回主楼"
  if absf(pt.y)>5.:dest=Vector2(Satellite.wing(pt.x),.0)
  if Satellite.has_gate(gate):
   var desk=gate_at[r[4]]
   var x=Satellite.wing(desk.x)
   stage="T2 卫星廊   ·   "+r[4]+" 号口"
   if absf(pt.x-x)<16.:dest=Vector2(x,desk.y) if absf(pt.y-desk.y)>3. else desk-Vector2(Satellite.side(gate)*1.86,0.)
   elif absf(pt.y)<5.:dest=Vector2(x,.0)
 elif Satellite.has_gate(gate):
  dest=lifts[0] if two else lifts[3] if pt.x>1700. else lifts[2] if pt.x>420. else lifts[1]
  stage="L1 捷运前往 T2 卫星廊"
  if two and pt.x< -325.:
   dest=Vector2(-381.,.0) if pt.x< -375. and absf(pt.y)>1. else Vector2(-324.,.0)
   stage="沿中央通道前往安检"
  elif two and pt.x< -313.:
   dest=Vector2(-323.,2.17) if pt.x< -322.8 and absf(pt.y-2.17)>.22 else Vector2(-312.,2.17)
   stage="通过安检通道"
  elif two and pt.y>72.:dest=Vector2(-284.,68.) if pt.y<90. else Vector2(-296.,88.)
 elif pt.x>1700. and goal_station()!=4:
  dest=lifts[3]
  stage="L1 捷运返回 T1"
 elif terminal_zone().begins_with("scan"):
  return [ttl,"登机口 "+r[4]+"    ·    F3 直达",gate_at[r[4]]-pt]
 elif gate>=301 and gate<=304:
  dest=gate_at[r[4]]+Vector2.LEFT*1.95
  stage="T2 客运廊    ·    "+r[4]+" 号口"
  if not two:
   dest=lifts[2] if pt.x>420. else lifts[1]
   stage="L1 捷运前往 T2"
  elif pt.x< -325. and pt.y<72.:
   dest=Vector2(-381.,.0) if pt.x< -375. and absf(pt.y)>1. else Vector2(-324.,.0)
   stage="沿中央通道前往安检"
  elif pt.x< -313. and pt.y<72.:
   dest=Vector2(-323.,2.17) if pt.x< -322.8 and absf(pt.y-2.17)>.22 else Vector2(-312.,2.17)
   stage="通过安检通道"
  elif pt.y<72.:
   dest=Vector2(-284.,2.17 if pt.x< -288. else 78.)
   stage="沿商店外侧进入 T2 客运廊"
  elif pt.y<88.:dest=Vector2(-296.,90.)
  elif absf(pt.y-dest.y)>3.:dest.x=-296.
 elif two:
  dest=lifts[0]
  stage="L1 捷运前往 T1"
 elif gate>=201 and gate<=230 and pt.x<1700.:
  dest=lifts[2] if pt.x>420. else lifts[1]
  stage="L1 捷运往中场"
 elif gate>=40 and gate<=80 and pt.x<400.:
  dest=lifts[1]
  stage="L1 捷运往西大堂"
 elif gate>=511 and pt.y> -480.:
  dest=Vector2(167,7.45)
  stage="L4 旅客专车"
 else:
  dest=gate_at.get(r[4],Vector2.ZERO)
  stage="登机口  "+r[4]
  if gate>=40 and gate<=71 and dest.x>754. and pt.x<766.:dest=Vector2(760.,0.)
  if gate in range(13,22) and pt.y<301.:
   dest=Vector2(134.71 if pt.y<62. else 136.,25. if pt.y<22. else 306.)
   stage="24 旁上天际走廊"
  if gate<=12 and pt.y> -21.:
   dest=Vector2(150.,0.) if pt.x<141. else Vector2(150.,-25.)
   stage="东大堂 1 – 9 号口" if gate<10 else "中央客运廊 10 – 12 号口"
 return [ttl,stage,dest-pt]
func moving_lift()->bool:return apm.on_board or super.moving_lift()
func _exit_tree():
 collect_charts()
 if preparing and not carts.get_parent():carts.free()
 if apm.active:apm.reset(self)
 super._exit_tree()
var apron
var skyline
var terminal_props
var landside=-1
var reclaim
var reclaim_two
var entry_ok=false
var case_two=false
var channel_two=""
var sunbeam
var ticket=-1
var flight_pick=0
var screened=false
var passed=false
var auto_gate=""
var souvenirs=0
var zone_name=""
var info_brush=[]
var counter_z=[-40.,-24.,-8.,8.,24.,40.]
var spot=[Vector2(175.48,-13.),Vector2(249.169,-13.),Vector2(259.62,13.),Vector2(332.2,13.),Vector2(345.,-13.),Vector2(414.,13.),Vector2(417.,-13.),Vector2(484.,13.),Vector2(490.,-13.),Vector2(557.,13.),Vector2(650.,-34.),Vector2(706.,34.)]
func p(x,y,z):
 return Vector3(x,h+y,MID+z)
func build():
 if not e.kai_boarding.is_empty():
  # The exterior scene supplies the apron and the sun at Kai Tak.
  kai_service=e.kai_boarding
  radius=3430.
  style="airport"
  schedule=T2Pier.timetable()
  stands.add_services(schedule)
  add_child(carts)
  public_hall=preload("res://scripts/hkia_t1/public_hall.gd").new()
  public_hall.install(self,"kai")
  return
 for work in build_sections():work.call()

# The synchronous and train-prefetch paths must emit the same primitive
# order. Surface indices in metro_air.hkd depend on that order.
var preparing=false
var field_images=[]
func build_sections()->Array:
 if preparing and not publish_surfaces and DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().has("--no-gather"):
  start_charts()
 var work=[station_shell,load_flights,terminal_roofs]
 work.append(roof.bind(32.,124.,48.,6,15.15,3.27))
 work.append(roof.bind(124.,154.,21.,3,8.32,2.37))
 work.append(roof.bind(154.,590.,21.,3,8.32,2.37))
 work.append_array([sky_gallery,surround,ground_terminal])
 for j in counter_z.size():work.append(island_row.bind(j,counter_z[j]))
 work.append_array([info_desk,passport,arrivals,finish_arrivals,piazza,terminal_dressing])
 for i in spot.size():work.append(pier_gate.bind(i))
 work.append(gate_seats)
 if not publish_surfaces:
  var first=[0]
  work.append(func():first[0]=attendants.size())
  for route0 in terminal_routes():
   for start0 in range(0,int(route0[3]),6):work.append(populate_route.bind(route0,first,start0))
  work.append(index_routes)
 work.append(airfield)
 if not publish_surfaces:
  work.append_array([field_materials,field_fleet])
  for j in range(23,31):work.append(skyline_row.bind(j))
  if preparing:work.append(warm_apron_models)
  work.append(airfield_sea)
 work.append(posters)
 if not publish_surfaces:
  for area in ["links","aisles","T2","west","east","mid","bus"]:
   work.append(build_annex.bind(area))
   work.append(finish_annex.bind(area))
  work.append(start_satellite)
  for x in Satellite.WINGS:
   work.append(satellite_pier.bind(x))
   for side in [-1.,1.]:work.append(satellite_gates.bind(x,side))
  work.append(finish_annex.bind("sat"))
  work.append_array([install_public_hall,install_stands,carts.install.bind(self),activate_flight])
 work.append(finish_terminal)
 if preparing:work.append(load_bounce)
 return work

func station_shell():
 super.build()

func terminal_roofs():
 radius=3430.
 polished_storeys=[h+LOWER,h,top,.0,SKY_LEVEL]
 deck(h,Vector4(8.11,5.817,11.39,.738),"ebf4fd")
 corridor_to_terminal()

func posters():
 for i in 8:
  var y=1. if i%2==0 else -1.
  var x=168.+floorf(i/2.)*119.
  var display=p(x,5.651,y*5.313)
  box(display,Vector3(.181,2.013,6.21),NAVY,METAL)
  for z in [-2.377,2.377]:rod(display+Vector3(.0,.96,z),display+Vector3(.0,4.967,z),.037,SILVER)
  for f in [-1.,1.]:
   preload("res://scripts/campaigns.gd").panel(self,display+Vector3.RIGHT*f*.119,PI*.5*f,6.104,1.902,[0,7,8,9,26,27,34,35][i])

func begin_annex(area):
 var annex0=preload("res://scripts/airport_expansion.gd").new()
 wings[area]=annex0
 annex0.begin_annex(self,area)

func build_annex(area):
 begin_annex(area)
 if preparing:subtasks.append_array(wings[area].sections())
 else:wings[area].build()

var satellite_plan=Satellite.new()
func start_satellite():
 begin_annex("sat")
 if preparing:subtasks.append_array(satellite_plan.link_steps(wings.sat))
 else:satellite_plan.concourse(wings.sat)

func satellite_pier(x):
 satellite_plan.pier(wings.sat,x)

func satellite_gates(x,s):
 if preparing:
  for first_gate in [0,4,8]:subtasks.append(satellite_plan.gate_row.bind(wings.sat,x,s,first_gate,4))
 else:satellite_plan.gate_row(wings.sat,x,s)

func finish_annex(area):
 if preparing:enqueue_bake(wings[area])
 else:wings[area].finish_interior()

var subtasks=[]
const Visibility=preload("res://scripts/hkia_t1/hall_visibility.gd")

func enqueue_bake(wing):
 var bins={}
 subtasks.append(Visibility.build.bind(wing))
 subtasks.append(Visibility.signs.bind(wing))
 for key in wing.groups:
  var count=wing.groups[key].size()
  for i in range(0,count,4500):
   subtasks.append(wing.airport_bins.bind(bins,key,i,mini(i+4500,count)))
 subtasks.append(upload_bins.bind(wing,bins))

func upload_bins(wing,bins):
 var chunk=[]
 var count=0
 for key in bins:
  chunk.append([key,bins[key]])
  count+=bins[key].size()
  if count>=3400 or chunk.size()>=36:
   subtasks.append(upload_chunk.bind(wing,chunk))
   chunk=[]
   count=0
 if not chunk.is_empty():subtasks.append(upload_chunk.bind(wing,chunk))
 bins.clear()
 wing.groups.clear()
 if wing.mirror_pass:wing.mirror_pass.use_occlusion_culling=true

func upload_chunk(wing,chunk):
 for item in chunk:wing.upload_section(item[0],item[1])
 chunk.clear()

func install_public_hall():
 public_hall=preload("res://scripts/hkia_t1/public_hall.gd").new()
 public_hall.install(self,"public")

func install_stands():
 if preparing:subtasks.append_array(stands.sections(self))
 else:stands.init(self)

func activate_flight():
 choose(flight_pick)

func finish_terminal():
 if publish_surfaces:
  # A survey skips carts.install(). Still parent the empty fleet so its
  # collision shape is released with the hall.
  add_child(carts)
 detail="机场站    /    一号客运大楼"
 adapt()

# This worker owns only a FileAccess and byte buffers. Uploading a chart
# touches the renderer and remains a distinct main-thread preparation step.
const AIR_CHART="res://world/illumination/metro_air_52644.hkd"
const AIR_ROWS=824
const AIR_WIDTH=3840
const AIR_HEIGHT=3520
var chart_worker:Thread
var charts_applied=false

static func decode_charts()->Array:
 if not FileAccess.file_exists(AIR_CHART):return []
 var data=FileAccess.get_file_as_bytes(AIR_CHART)
 if data.size()<24 or data.slice(0,4).get_string_from_ascii()!="HGI2" or data.decode_u32(4)!=52644:return []
 if data.decode_u32(8)!=AIR_WIDTH or data.decode_u32(12)!=AIR_HEIGHT or data.decode_u32(16)!=AIR_ROWS:return []
 var size0=AIR_ROWS*512*16
 var total_size=size0+AIR_WIDTH*AIR_HEIGHT*4
 var raw=data.slice(20).decompress(total_size,FileAccess.COMPRESSION_DEFLATE)
 if raw.size()!=total_size:return []
 return [raw.slice(0,size0),raw.slice(size0)]

func start_charts():
 if chart_worker or OS.has_feature("web"):return
 var job=Thread.new()
 if job.start(decode_charts,Thread.PRIORITY_LOW)==OK:chart_worker=job

func collect_charts()->Array:
 if not chart_worker:return []
 var data=chart_worker.wait_to_finish()
 chart_worker=null
 return data if data is Array else []

func load_bounce():
 if charts_applied:return
 var data=collect_charts()
 if trace_layout=="metro_air" and primitives==52644 and data.size()==2:
  apply_bounce(AIR_WIDTH,AIR_HEIGHT,AIR_ROWS,data[0],data[1])
 else:
  super.load_bounce()
 charts_applied=true

func ground_terminal():
 # The playable decks sit at h above the apron. When seen from the remote
 # bus ramp the old model showed only roofs and glass floating over airfield
 # grass. Build a continuous ground-storey podium under the main hall,
 # leaving the L5 arrivals hall as a recessed opening above its own plinth.
 const BASE=-14.262
 var LOW=h+LOWER-.19
 var TOP=h-.16
 var stone="aeb0a7"
 var shade="7e8b8e"
 var bands=[
  [32.,84.,-11.85,84.15,TOP],
  [84.,124.,-11.85,36.4,TOP],
  [124.,166.,15.15,36.4,TOP],
  [166.,590.,15.15,57.15,TOP],
  [84.,166.,36.4,80.15,LOW]]
 for q in bands:
  var x0=float(q[0]);var x1=float(q[1]);var z0=float(q[2]);var z1=float(q[3]);var top=float(q[4])
  box(Vector3((x0+x1)*.5,(BASE+top)*.5,(z0+z1)*.5),Vector3(x1-x0,top-BASE,z1-z0),stone,PANEL)
  # Deep shadow reveal and darker kerb make the lower storey read as a
  # grounded building volume instead of a flat slab.
  box(Vector3((x0+x1)*.5,BASE+.36,(z0+z1)*.5),Vector3(x1-x0+.16,.72,z1-z0+.16),shade,PANEL)
  box(Vector3((x0+x1)*.5,top-.23,(z0+z1)*.5),Vector3(x1-x0+.24,.46,z1-z0+.24),shade,PANEL)
  box(Vector3((x0+x1)*.5,(top+BASE)*.5,(z0+z1)*.5),Vector3(x1-x0+.055,.16,z1-z0+.055),"c7c7bc",PANEL)
 # Tall ground-floor glazing strips on the apron face of the main hall.
 for zc in [5.,25.,45.,65.]:
  if zc>36.4 and zc<80.15:continue
  box(Vector3(83.96,-6.4,zc),Vector3(.06,7.78,15.8),"527486",GLASS)
  for dz in [-8.,0.,8.]:
   box(Vector3(83.91,-6.4,zc+dz),Vector3(.11,8.2,.28),"e2e7e2",PANEL)
 for xc in [190.,238.,286.,334.,382.,430.,478.,526.,574.]:
  box(Vector3(xc,-6.4,15.12),Vector3(35.8,7.6,.06),"527486",GLASS)
  for dx in [-16.,0.,16.]:
   box(Vector3(xc+dx,-6.4,15.07),Vector3(.3,8.1,.12),"e2e7e2",PANEL)
 # Arrivals frontage repeats the same solid base down to apron level.
 for xc in [96.,116.,136.,156.]:
  box(Vector3(xc,(BASE+LOW)*.5,80.19),Vector3(17.6,LOW-BASE,.08),"9a9f98",PANEL)
func adapt():
 if preparing or not kai_service.is_empty():return
 super.adapt()
 if not apron:return
 g.cam.far=3430.
 var air=g.air
 var clock=air.clock_id
 var rain=air.showers
 var env=air.env
 var local_sun=[Vector3(-.42,.73,-.53),Vector3(.829,.236,-.548),Vector3(.892,.145,-.514),Vector3(.23,.48,-.46)][clock].normalized()
 env.ambient_light_color=Color(["d1e4ef","abc4dd","a8c9e9","a6bfe8"][clock])
 env.ambient_light_energy=[.304,.221,.197,.176][clock]
 env.background_energy_multiplier=[1.47,.79,.692,.294][clock]*(1.-.244*rain)
 if clock==1:
  air.sky_mat.set_shader_parameter("solar",local_sun)
  for matkey in b.RAMP:
   if b.mats.has(matkey):b.mats[matkey].set_shader_parameter("solar",local_sun)
 sunbeam.rotation=Basis.looking_at(-local_sun,Vector3.UP).get_euler()
 sunbeam.light_color=Color(["fff2db","ffce8c","ffc599","96b8e2"][clock])
 sunbeam.light_energy=[2.44,3.739,1.113,.282][clock]*(1.-.797*rain)
 sunbeam.light_angular_distance=.76
 sunbeam.light_volumetric_fog_energy=1.791
 sunbeam.light_specular=.719
 sunbeam.directional_shadow_split_1=.076
 sunbeam.directional_shadow_split_2=.213
 sunbeam.directional_shadow_split_3=.524
 sunbeam.directional_shadow_max_distance=202.
 sunbeam.shadow_normal_bias=.681
 sunbeam.shadow_bias=.018
 sunbeam.shadow_blur=1.18
 sunbeam.visible=g.quality>0
 env.fog_enabled=true
 env.fog_light_color=Color(["bfced8","d9c5ab","829ac1","58678a"][clock])
 env.fog_light_energy=.64
 env.fog_density=.000226+rain*.000412
 env.fog_aerial_perspective=.114
 env.fog_sky_affect=.047
 env.fog_sun_scatter=.016
 env.adjustment_contrast=1.083
 env.adjustment_saturation=1.014
 mood([.862,.899,.969,1.012][clock],true,[.00112,.002032,.0012,.00058][clock])
 env.glow_hdr_threshold=.974
 env.glow_intensity=.371
 if observer:
  observer.environment.background_energy_multiplier=env.background_energy_multiplier
  observer.environment.sky=env.sky
  observer.environment.sky_rotation=env.sky_rotation

func corridor_to_terminal():
 floorplate(half,32.,MID-2.59,MID+2.59,h,"959da1")
 for side in [-1.,1.]:
  block(p(26.212,2.061,side*2.663),Vector3(11.625,4.178,.184),IVORY,PANEL)
  strip(p(26.222,3.82,side*2.24),Vector3(11.524,.073,.124),WHITE,2.53)
  box(p(26.221,.261,side*2.534),Vector3(11.513,.48,.083),SILVER,METAL)
 box(p(26.219,4.128,0),Vector3(11.661,.224,5.25),IVORY,PANEL)
 panel(p(20.25,3.21,0.),4.816,"↑   一號客運大樓    離港","Terminal 1   •   Departures",-PI*.5,GOLD,.903,NAVY)
 text3("一號客運大樓   ↑   離港",p(32.301,3.285,.0),.289,"ffd367",-PI*.5,5.06)
 text3("Terminal 1    •    Departures",p(32.301,2.944,.0),.181,"eaf3ff",-PI*.5,5.18)
 panel(p(32.37,3.127,0.),5.883,"↑   機場快綫    市區","Airport Express   •   Trains to city",PI*.5,JADE,1.014,NAVY)
 panel(p(4.47,3.179,-3.253),4.716,"一號客運大樓   →","Terminal 1    Departures",.0,GOLD,.834,NAVY)
 panel(p(4.47,3.179,-3.388),4.716,"←   一號客運大樓","Terminal 1    Departures",PI,GOLD,.834,NAVY)
func arc(z:float,w:float,rise:float):
 return rise*(1.-pow(z/(.5*w),2.))
func roof(x0:float,x1:float,half_w:float,n:int,base:float,rise:float):
 if x0==32. or x0==154.:
  var x=94. if x0==32. else 156.
  var z=22. if x0==32. else 3.2
  floorplate(x0,x-2.,MID-half_w,MID+half_w,h,"a3a7a7",false)
  floorplate(x+2.,x1,MID-half_w,MID+half_w,h,"a3a7a7",false)
  floorplate(x-2.,x+2.,MID-half_w,MID+z,h,"a3a7a7",false)
  floorplate(x-2.,x+2.,MID+z+16.,MID+half_w,h,"a3a7a7",false)
 else:floorplate(x0,x1,MID-half_w,MID+half_w,h,"a3a7a7")
 var w=2.*half_w/n
 var length=x1-x0
 var center=(x0+x1)*.5
 var divisions=roundi(length/8.65)
 var pitch=length/divisions
 # Reserve the legacy T1 atlas slots. The continuous roof across A–L
 # is instanced in the aisles wing and owns the new columns.
 invisible_proxy=x0==32.
 for k in n:
  var cz=(k+.5)*w-half_w
  for j in 16:
   var z0=(j-8.)*w/16.
   var z1=(j-7.)*w/16.
   var y0=arc(z0,w,rise)+base
   var y1=arc(z1,w,rise)+base
   var tilt0=-atan2(y1-y0,z1-z0)
   var depth=Vector2(z1-z0,y1-y0).length()
   var lit=j in [7,8]
   var cross=p(center,(y0+y1)*.5,cz+.5*(z0+z1))
   if lit:
    part(0,cross,Vector3(length,.029,depth+.011),Basis(Vector3.RIGHT,tilt0),"a9ccdd",GLASS,.0)
    for i in divisions*3:
     var rail=Vector3(x0+(i+.5)*pitch/3.,cross.y,cross.z)
     part(0,rail,Vector3(.053,.113,depth+.016),Basis(Vector3.RIGHT,tilt0),STEELBLUE,METAL,.0)
   else:
    part(0,cross,Vector3(length,.087,depth+.014),Basis(Vector3.RIGHT,tilt0),"dddfdc" if j%2 else "e6e7e3",PANEL,.014)
   box(p(center,y0-.085,cz+z0),Vector3(length,.084,.055),"a3b1b9",METAL)
   for a in divisions:
    var x=x0+(a+.5)*pitch
    if j%2==0:
     var step=w/8.
     var y2=arc(z0+step,w,rise)+base
     beam(p(x,y0-.123,cz+z0),p(x,y2-.123,cz+z0+step),.149,.163,WHITE,PANEL)
    if lit:
     var s=-1 if j==7 else 1
     var v=cz
     var top0=base+rise
     var l=p(x-pitch*.5,top0-.883,v)
     var r=p(x+pitch*.5,top0-.883,v)
     var apex=p(x,top0-.146,v+s*w/16.)
     beam(l,apex,.153,.156,WHITE)
     beam(r,apex,.153,.156,WHITE)
     if j==7:
      beam(l,r,.188,.247,IVORY)
      strip(p(x,top0-1.012,v),Vector3(pitch-.327,.061,.118),"fff4dd",3.53)
      rod(p(x,top0-.846,v),apex,.055,SILVER)
      rod(p(x,top0-.846,v),p(x,top0-.146,v-s*w/16.),.055,SILVER)
    if j in [0,4,10,14] and x0<154.:
     var end0=z0+w/8.
     var direction0=1. if (a+j/2)%2==1 else -1.
     beam(p(x-pitch*.488*direction0,y0-.102,cz+z0),p(x+pitch*.488*direction0,arc(end0,w,rise)+base-.102,cz+end0),.048,.047,"97a1a6",METAL)
    if j in [4,11]:
     box(p(x,y0-.156,cz+z0),Vector3(.601,.145,.561),"9ba7ab",METAL)
     strip(p(x,y0-.249,cz+z0),Vector3(.515,.048,.479),"fffcea",2.927)
  if k>0:
   var z=k*w-half_w
   for j in range(1,divisions,3 if half_w>25. else 4):
    var x=x0+j*pitch
    if absf(z)<1.:continue
    if x>148. and x<157.:continue
    var pillar=p(x,0,z)
    post(pillar+Vector3.UP*(base-.785)*.5,.429,base-.785,"e8e9e4",PANEL)
    post(pillar+Vector3.UP*.276,.449,.524,"89969d",METAL)
    for t in range(16):
     var phi=TAU*t/16.
     var radial=Vector3(sin(phi),.0,cos(phi))
     box(pillar+radial*.424+Vector3.UP*(base-1.572),Vector3(.081,.607,.014),"273440",METAL,phi)
    for y in [base-1.914,base-1.225]:post(pillar+Vector3.UP*y,.453,.061,SILVER,METAL)
    if not invisible_proxy:hull(pillar+Vector3.UP*1.9,Vector3(.791,3.8,.791))
    for ht in [.14,.37,base-2.23,base-1.972]:
     post(pillar+Vector3.UP*ht,.455,.078,SILVER,METAL)
    for s in [-1.,1.]:
     rod(p(x,base-2.23,z),p(x+2.78*s,base-.731,z),.109,WHITE)
 invisible_proxy=false
 for s in [-1.,1.]:
  var z=s*half_w
  if x0==124. and s>.0:
   for area in [Vector2(124.,131.8),Vector2(142.2,154.)]:
    var cx=(area.x+area.y)*.5
    var segment_w=area.y-area.x
    if area.x>140.:invisible_proxy=true
    else:hull(p(cx,4.,z),Vector3(segment_w,9.,.275))
    box(p(cx,base*.5,z),Vector3(segment_w,base,.039),"a3c7d7",GLASS)
    for ht in [.22,1.1,3.837,6.52]:box(p(cx,ht,z),Vector3(segment_w,.117,.18),STEELBLUE,METAL)
    for i in 4:box(p(area.x+segment_w*i/3.,base*.5,z),Vector3(.136,base,.245),SILVER,METAL)
   invisible_proxy=false
   box(p(137.,6.83,z),Vector3(10.42,3.451,.254),IVORY,PANEL)
   continue
  if x0==154. or x0==590.:
   pier_facade(s,z,x0,x1,base,pitch,divisions)
   continue
  # Keep the same number of T1 lightmap entries whilst cutting two openings.
  if x0==32. and s>0.:
   z+=80.
   invisible_proxy=true
  if x0==124. and s<0.:
   length=15.4
   center=131.7
   pitch=length/divisions
  if not invisible_proxy:hull(p(center,4.,z),Vector3(length,9.,.291))
  for level in [.2,1.1,3.857,6.52,base-.45]:
   box(p(center,level,z),Vector3(length,.127,.178),STEELBLUE,METAL)
  for j in range(0,divisions*3+1):
   var x=x0+j*pitch/3.
   box(p(x,base*.5,z),Vector3(.122,base,.243),"56717b",METAL)
   if j%3==0:
    post(p(x,base*.5,z-s*.52),.212,base,IVORY)
    for v in [2.716,5.081,7.447]:
     rod(p(x,v,z-s*.52),p(x,v+.309,z),.047,CHARCOAL)
  # A clear curtain wall admits low sunlight across the check-in floor.
  for j in divisions:
   var xx=x0+(j+.5)*pitch
   box(p(xx,base*.5,z+s*.071),Vector3(pitch-.013,base,.033),"abcada",GLASS)
   if x0==32.:
    for k in [0.,1.,2.]:
     box(p(xx,.308+k*.098,z-s*.129),Vector3(pitch-.037,.041,.073),CHARCOAL,METAL)
    for level in [1.132,3.878,6.541,base-.48]:
     box(p(xx,level,z-s*.106),Vector3(pitch-.023,.042,.131),"cddadf",METAL)
    for k in [-1.,1.]:
     rod(p(xx+k*pitch*.5,.212,z-s*.512),p(xx,base-.525,z-s*.52),.031,"a7b9c4")
    box(p(xx,.154,z),Vector3(pitch,.299,.473),SILVER,METAL)
    box(p(xx,base+.187,z+s*.473),Vector3(pitch,.18,2.81),WHITE,PANEL)
    if j%2==0:
     lamp(p(xx,7.618,z-s*6.),"ebf2ff",1.625,12.4)
  invisible_proxy=false

const SOUTH_PORTS=[[189.481, "25A"], [196.481, "25B"], [263.169, "27A"], [270.169, "27B"], [358.754, "29A"], [365.754, "29B"], [430.865, "31A"], [437.865, "31B"], [504.379, "33A"], [511.379, "33B"]]
const NORTH_PORTS=[[238.584, "26B"], [245.584, "26A"], [311.261, "28B"], [318.261, "28A"], [392.739, "30B"], [399.738, "30A"], [463.361, "32B"], [470.361, "32A"], [536.313, "34B"], [543.313, "34A"]]
const RUNS={"25A": 30.708, "25B": 30.708, "27A": 29.118, "27B": 29.118, "29A": 31.146, "29B": 31.186, "33A": 33.827, "33B": 33.821, "26A": 22.779, "26B": 22.779, "28A": 22.997, "28B": 22.997, "32A": 22.044, "32B": 22.058, "41A": 90.394, "41B": 95.453, "31A": 31.58, "31B": 31.63, "30A": 23.91, "30B": 23.845, "34A": 18.742, "34B": 18.787, "60A": 103.856, "60B": 98.967}
var gangways=[]

func pier_facade(s,z,x0,x1,base,pitch,count):
 var doors=NORTH_PORTS if s>0. else SOUTH_PORTS
 if x0==590.:doors=[[701.586, "60B"], [706.596, "60A"]] if s>.0 else [[691.684, "41A"], [696.522, "41B"]]
 var lo=x0
 for j in doors.size()+1:
  var hi=x1 if j==doors.size() else doors[j][0]-1.86
  var cx=(lo+hi)*.5
  invisible_proxy=x0==154. and (j==doors.size() or (s<0. and j==0))
  if not invisible_proxy:hull(p(cx,3.99,z),Vector3(hi-lo,8.08,.245))
  box(p(cx,base*.5,z+s*.071),Vector3(hi-lo,base,.033),"abcada",GLASS)
  for level in [.2,1.1]:
   box(p(cx,level,z),Vector3(hi-lo,.127,.178),STEELBLUE,METAL)
  invisible_proxy=false
  if j==doors.size():break
  var xx=doors[j][0]
  box(p(xx,(base+3.65)*.5,z+s*.071),Vector3(3.72,base-3.65,.033),"abcada",GLASS)
  jet_door(xx,s,z,doors[j][1])
  lo=xx+1.86
 for level in [3.857,6.52,base-.45]:
  box(p((x0+x1)*.5,level,z),Vector3(x1-x0,.127,.178),STEELBLUE,METAL)
 for j in range(count*3+1):
  var x=x0+j*pitch/3.
  var cut=false
  for d in doors:
   if absf(x-d[0])<2.118:cut=true
  var retired=j%3==0 and not cut
  if x0==154. and (absf(x-575.)<2.32 or (s<0. and absf(x-181.)<2.32)):cut=true
  var sill=3.65 if cut else .0
  box(p(x,(base+sill)*.5,z),Vector3(.122,base-sill,.243),STEELBLUE,METAL)
  if retired and cut:invisible_proxy=true
  if retired:
   post(p(x,base*.5,z-s*.52),.212,base,IVORY)
   for v in [2.716,5.081,7.447]:
    rod(p(x,v,z-s*.52),p(x,v+.309,z),.047,CHARCOAL)
  if retired and cut:invisible_proxy=false

func jet_door(x,s,z,code):
 var face=PI if s>0. else .0
 var axis=Basis(Vector3.UP,face)
 var root=p(x,0,z)
 var length=RUNS[code]-2.413
 gangways.append([x,s,MID+z,length,code])
 var end=root+Vector3(0.,-.632*length/RUNS[code],s*length)
 # The same endpoints drive the collision, carpet, rails and camera limits.
 beam(root+Vector3.UP*.157,end+Vector3.UP*.157,3.118,.043,"435868",FABRIC)
 invisible_proxy=true
 box(end+Vector3.UP*1.48,Vector3(3.251,2.83,.18),STEELBLUE,METAL)
 # Preserve the two retired sign primitives in the baked irradiance index.
 for unused in 2:box(end,Vector3.ONE,STEELBLUE,PANEL)
 invisible_proxy=false
 for side0 in [-1.,1.]:
  var hand=Vector3(1.412*side0,1.13,0.)
  hull((root+end)*.5+Vector3(1.561*side0,1.26,0),Vector3(.143,3.862,length+.021))
  rod(root+hand,end+hand,.043,SILVER)
  var offset0=Vector3(1.223*side0,.186,0.)
  beam(root+offset0,end+offset0,.042,.011,GOLD)
  var light0=Vector3(.862*side0,2.451,0.)
  beam(root+light0,end+light0,.077,.062,WARM,BASIC,2.538)
 # Recessed double doors, glazed vision panels and an exterior weather seal.
 block(root+Vector3.UP*3.165,Vector3(3.92,.985,.866),NAVY,PANEL)
 box(root+axis*Vector3(-1.383,3.164,.449),Vector3(1.087,.92,.042),GOLD,PANEL)
 text3(code,root+axis*Vector3(-1.383,3.172,.483),.54,NAVY,face,1.02)
 text3("登機閘口",root+axis*Vector3(.41,3.345,.455),.296,WHITE,face,2.12)
 text3("Boarding Gate",root+axis*Vector3(.41,3.014,.455),.219,WHITE,face,2.12)
 for side in [-1.,1.]:
  var j=root+axis*Vector3(1.561*side,1.344,-.013)
  block(j,Vector3(.644,2.688,.767),"bfcad0",METAL)
  box(j+axis*Vector3(-.275*side,.0,.416),Vector3(.079,2.68,.061),"46535b",METAL)
  strip(j+axis*Vector3(.0,.511,.401),Vector3(.037,1.153,.026),"fff2d9",2.6)
  if side>0.:
   box(j+axis*Vector3(.0,-.191,.468),Vector3(.216,.326,.118),CHARCOAL,PANEL)
   strip(j+axis*Vector3(.0,-.159,.533),Vector3(.167,.064,.014),"85edd4",1.28)
  var door=root+axis*Vector3(1.664*side,.0,-.129)
  hull(door+Vector3.UP*1.33,Vector3(1.228,2.66,.112))
  for dx in [-.553,.553]:
   box(door+Vector3(dx,1.34,0),Vector3(.119,2.68,.129),"586670",METAL)
  for sill in [[.411,.822],[2.451,.46]]:
   box(door+Vector3.UP*sill[0],Vector3(1.016,sill[1],.112),"81939e",METAL)
  box(door+Vector3.UP*1.523,Vector3(.995,1.405,.04),"91b8c0",GLASS)
  for level in [.124,1.016,1.351,1.427]:
   box(door+axis*Vector3(0,level,.079),Vector3(1.189,.061 if level>1.2 else .109,.042),GOLD if level>1.2 else SILVER,METAL)
  rod(door+axis*Vector3(-.39*side,.775,.183),door+axis*Vector3(-.39*side,1.468,.183),.036,SILVER)
  for level in [.841,1.415]:
   rod(door+axis*Vector3(-.39*side,level,.061),door+axis*Vector3(-.39*side,level,.185),.03,SILVER)
  box(root+axis*Vector3(1.658*side,1.398,-1.085),Vector3(.272,2.797,1.721),IVORY,PANEL)
  strip(root+axis*Vector3(1.217*side,2.527,-1.112),Vector3(.072,.06,1.71),"fff4de",2.7)
 box(root+axis*Vector3(0,2.713,-1.143),Vector3(3.391,.302,1.887),WHITE,PANEL)
 box(root+axis*Vector3(0,.033,-.909),Vector3(3.36,.122,2.033),STEELBLUE,METAL)
 box(root+axis*Vector3(0,.026,1.56),Vector3(2.619,.028,2.801),"273445",FABRIC)
 for j in [-1.,1.]:
  box(root+axis*Vector3(1.285*j,.047,1.555),Vector3(.041,.009,2.77),GOLD,METAL)
 strip(root+axis*Vector3(0,2.671,.223),Vector3(2.41,.052,.069),"ffe6c9",2.984)
 lamp(root+axis*Vector3(0,2.441,.883),"ffefd6",1.4,4.42)

func surround():
 for side in [-1.,1.]:
  invisible_proxy=true
  box(p(32.,2.092,side*25.296),Vector3(.25,4.184,45.414),"98aeb9",METAL)
  invisible_proxy=false
  box(p(32.,8.786,side*25.296),Vector3(.045,9.17,45.414),"c2dcea",GLASS)
  box(p(32.,14.18,side*25.296),Vector3(.232,1.55,45.414),"d5e1e7",PANEL)
  for y in [4.193,6.425,8.669,10.901,13.133]:
   box(p(32.242,y,side*25.296),Vector3(.188,.097,45.413),STEELBLUE,METAL)
  block(p(124.,7.5,side*34.5),Vector3(.22,15.01,27.),IVORY,PANEL)
  for j in 14:
   var z=side*(4.208+j*3.216)
   box(p(32.227,8.88,z),Vector3(.179,9.38,.178),"546976",METAL)
   strip(p(32.25,3.718,z),Vector3(.076,.081,3.196),"ffe6c6",2.611)
   if j%3==0:rod(p(32.344,4.186,z),p(32.346,12.98,z+side*3.182),.047,SILVER)
 box(p(32,9.51,.0),Vector3(.276,10.84,5.202),IVORY,PANEL)
 box(p(124,12.6,0.),Vector3(.345,4.8,42.),IVORY,PANEL)
 roof(590.,754.,42.,6,11.6,3.27)
 for side in [-1.,1.]:
  block(p(590.,6.56,side*31.5),Vector3(.24,13.13,21.),"c8d1cc",PANEL)
  for x in [604.,629.,682.,731.]:
   plant(p(x,.0,side*12.3),2.48)
   lamp(p(x,4.4,side*14.),"ffdfa9",4.56,13.)
  for i in 5:
   var x=615.+i*26.
   for s in [-1.,1.]:seats(p(x,.0,side*17.+s*.58),8,PI if s<.0 else .0,"445463")
   case_at(p(x+3.74,.0,side*17.),i%4)
  for i in 3:
   var x=621.+i*41.
   var face=PI*.5
   var sign0=p(x,5.14,side*5.2)
   panel(sign0,7.21,"西大堂    60    →" if side>0. else "←    41    西大堂","West Hall    /    Gates", -face,GOLD,1.476,NAVY)
   for z0 in [-2.41,2.41]:rod(sign0+Vector3(0,.651,z0),sign0+Vector3(0,7.14,z0),.043,SILVER)
  var desk=p(606.,.0,side*23.)
  block(desk+Vector3.UP*.56,Vector3(4.56,1.12,1.35),"e1d4c2",MARBLE)
  strip(desk+Vector3.UP*1.15,Vector3(4.61,.074,1.42),"fcd696",1.25)
  person("lei",desk+Vector3(0,0,1.6),PI)
  board_at(p(597.,3.57,side*12.62),597.,side)
 for sign0 in [-1.,1.]:
  hull(p(754.,6.11,sign0*23.),Vector3(.26,14.61,38.))
 invisible_proxy=true
 box(p(754.,6.67,.0),Vector3(.11,13.34,84.),"aac5cd",GLASS)
 for j in range(-14,15):box(p(753.88,6.69,3.*j),Vector3(.23,13.38,.134),STEELBLUE,METAL)
 for y0 in [.21,1.07,4.17,8.36,11.1,13.04]:box(p(753.89,y0,0.),Vector3(.21,.127,84.),SILVER,METAL)
 invisible_proxy=false
 for j in range(166,579,32):
  for side in [-1.,1.]:
   strip(p(j,.008,side*3.39),Vector3(31.992,.006,.054),"e5d5bc",.5)
   box(p(j,.002,side*3.56),Vector3(31.992,.006,.058),"535b62",METAL)
 for j in [50.,96.,143.,191.,278.,343.]:
  var x=j
  var title0="離港   ↑    Departures" if j<120 else "登機閘口   ↑    Gates   25 – 34"
  var sign_y=6.87 if x<120 else 4.197
  for z in [-3.62,3.62]:rod(p(x,sign_y+.49,z),p(x,20.31 if x<120 else 9.29,z),.038,SILVER)
  box(p(x,sign_y,.0),Vector3(.194,.88,6.64),NAVY,PANEL,.0,.493)
  text3(title0,p(x-.106,sign_y+.033,.0),.414,"ffe271",-PI*.5,6.42)
  text3("↑    抵港   Arrivals      機場快綫",p(x+.106,sign_y+.006,0.),.361,WHITE,PI*.5,6.42)
var marks={}
func corporate(at:Vector3,yaw:float,length:float):
 if publish_surfaces:return
 for part0 in 2:
  if not marks.has(part0):
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://shaders/checkin.gdshader")
   mat.set_shader_parameter("insignia",b.tex("air_titles.png"))
   mat.set_shader_parameter("crop",Vector4(6.,6.,241.,287.) if part0==0 else Vector4(319.,136.,1724.,161.))
   marks[part0]=mat
  var plane=QuadMesh.new()
  plane.size=length*(Vector2(.131,.156) if part0==0 else Vector2(.788,.07359))
  plane.material=marks[part0]
  var mark=MeshInstance3D.new()
  mark.mesh=plane
  mark.position=at+Basis(Vector3.UP,yaw)*Vector3(length*(-.415 if part0==0 else .092),0.,0.)
  mark.rotation.y=yaw
  mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  mark.visibility_range_end=190.
  add_child(mark)

func carrier_mark(code,at:Vector3,yaw:float,span:float):
 if publish_surfaces:return
 var row=["JX","CI","SQ","CA","BA","JL","CX","NH"].find(code)
 if row<0:
  text3(code,at,.171,PAPER,yaw,span)
  return
 if not marks.has(10+row):
  var faceplate=StandardMaterial3D.new()
  faceplate.albedo_texture=preload("res://art/carrier054.png")
  faceplate.uv1_scale=Vector3(1.,.125,1.)
  faceplate.uv1_offset=Vector3(.0,row*.125,.0)
  faceplate.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
  faceplate.alpha_scissor_threshold=.39
  faceplate.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  preload("res://scripts/display_finish.gd").printed(faceplate,faceplate.albedo_texture,.295)
  marks[10+row]=faceplate
 var plane=QuadMesh.new()
 plane.size=Vector2(span,span*.125)
 plane.material=marks[10+row]
 var mark=MeshInstance3D.new()
 mark.mesh=plane
 mark.position=at
 mark.rotation.y=yaw
 mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mark.visibility_range_end=210.
 add_child(mark)
func ticket_line(index:int,side:float):
 if index==0:return ["經濟客艙","Economy"]
 if index==1:return ["頭等客艙","First"] if side<0 else ["商務客艙","Business"]
 if index==2:return ["特選經濟客艙","Premium Economy"] if side<0 else ["經濟客艙","Economy"]
 return ["行李託運","Bag drop"]

func belt_line(x0:float,z0:float,n:int,step:float,axis:Vector3,color0):
 for j in n:
  var v=p(x0,0.,z0)+axis*j*step
  post(v+Vector3.UP*.487,.027,.974,SILVER)
  post(v+Vector3.UP*.039,.174,.069,"384149")
  post(v+Vector3.UP*.929,.047,.1,CHARCOAL)
  if j+1<n:beam(v+Vector3.UP*.911,v+Vector3.UP*.911+axis*step,.014,.063,color0,FABRIC)

func counter_airport():return "HONG KONG     香港國際機場"
func island_row(index:int,z:float):
 var row=["A","B","C","D","E","F"][index]
 var cathay=index<3
 var col="00665e" if cathay else ["253868","86243a","253868","932235","1f3968","a61224"][index]
 var line=row_brands(row)
 col=row_color(row)
 var length=31.18
 var x=73.
 block(p(x,.405,z),Vector3(length,.81,4.302),"909798",METAL)
 box(p(x,2.792,z),Vector3(length,.38,4.317),"d7d8d2",PANEL)
 box(p(x,3.01,z),Vector3(length+.361,.123,4.992),"ebebe8",PANEL)
 box(p(x,.989,z),Vector3(length-.082,.484,1.032),CHARCOAL,METAL)
 for v in [-1.,1.]:
  var face=.0 if v>0 else PI
  var type0=ticket_line(index,v)
  var hue="947955" if index==1 else "84989e" if index==2 and v<0 else col
  strip(p(x,2.926,z+v*2.514),Vector3(length+.184,.061,.064),"f1fbff",2.143)
  box(p(x,2.731,z+v*2.48),Vector3(length,.29,.074),"5d686b",METAL)
  for j in 10:
   var px=x+(j-4.5)*3.102
   var desk_id=j+1 if v<0 else 20-j
   post(p(px-1.406,1.592,z+v*.914),.081,2.48,IVORY)
   box(p(px,.565,z+v*2.205),Vector3(1.69,.982,.944),"cdc9bc",PANEL)
   box(p(px,.141,z+v*2.374),Vector3(1.736,.286,.717),CHARCOAL,METAL)
   box(p(px,1.085,z+v*2.18),Vector3(1.812,.084,1.202),"787e7e",MARBLE)
   box(p(px,.779,z+v*2.69),Vector3(1.574,.434,.044),hue,PANEL)
   strip(p(px,.219,z+v*2.735),Vector3(1.692,.024,.042),"cfebef",.82)
   preload("res://scripts/display_finish.gd").monitor(self,p(px+.123,1.322,z+v*1.877),face+PI,.538,.294)
   box(p(px+.123,1.322,z+v*1.912),Vector3(.558,.321,.061),"242d33",METAL)
   box(p(px+.123,1.138,z+v*1.912),Vector3(.063,.166,.058),SILVER,METAL)
   box(p(px-.481,1.177,z+v*2.483),Vector3(.32,.116,.381),BLACK,METAL)
   strip(p(px-.481,1.221,z+v*2.658),Vector3(.276,.057,.053),"8ce9ad",.538)
   for side in [-1.,1.]:box(p(px+1.503+.544*side,.367,z+v*2.663),Vector3(.124,.73,2.38),SILVER,METAL)
   box(p(px+1.503,.367,z+v*2.661),Vector3(1.111,.558,2.382),BLACK,METAL)
   box(p(px+1.503,.633,z+v*2.63),Vector3(.991,.051,2.302),"303535",FABRIC)
   for part0 in 5:box(p(px+1.503,.669,z+v*(3.164+part0*.142)),Vector3(.979,.046,.094),"889596",METAL)
   if j%4==2:box(p(px+1.503,.864,z+v*2.971),Vector3(.52,.394,.742),"797679" if j==2 else "7f4645",FABRIC)
   for lug in [-.77,.77]:
    box(p(px+lug,2.621,z+v*2.118),Vector3(.061,.242,.161),SILVER,METAL)
   box(p(px,2.18,z+v*2.214),Vector3(2.384,.873,.133),BLACK,METAL)
   box(p(px,2.178,z+v*2.29),Vector3(2.305,.794,.034),"090e12",METAL)
   box(p(px+v*.992,2.176,z+v*2.316),Vector3(.274,.791,.022),"101620",METAL)
   box(p(px-v*.154,2.059,z+v*2.313),Vector3(1.952,.012,.021),"0d141b",METAL)
   var slot=1 if j%3==1 else 2 if index==1 else 0
   desk_type(row,desk_id-1,p(px,2.18,z+v*2.34),face,p(px,.779,z+v*2.723))
   if j%5==1:
    strip(p(px,2.578,z+v*1.711),Vector3(2.33,.037,.211),"ffe3b1",2.631)
   if j%4==1:
    person(["chi","lei","ho","wan","cho"][posmod(j+index,5)],p(px,.0,z+v*3.43),PI if v>0 else .0)
    case_at(p(px+.411,.0,z+v*3.553),index+j)
  belt_line(56.18,z+v*4.67,11,2.539,Vector3.RIGHT,hue)
  belt_line(53.69,z+v*5.72,5,2.459,Vector3.RIGHT,hue)
  for xx in [56.97,68.27,82.13]:
   var chip=p(xx,0.,z+v*4.109)
   post(chip+Vector3.UP*.841,.061,1.681,SILVER)
   box(chip+Vector3.UP*1.766,Vector3(.11,.852,.673),hue,PANEL)
   text3(type0[1]+"\n"+type0[0],chip+Vector3(-.063,1.78,.0),.105,WHITE,-PI*.5,.602)
 for j in [55.656,89.761]:
  var side=-1 if j<70 else 1
  var yaw=PI*.5*side
  post(p(j,4.27,z),.306,8.54,WHITE)
  box(p(j,5.171,z),Vector3(1.948,3.164,2.975),NAVY,PANEL,.0,.25)
  text3(row,p(j+1.005*side,5.188,z),2.346,WHITE,yaw,2.77)
  for v in [-1.,1.]:text3(row,p(j,5.181,z+v*1.505),1.442,WHITE,.0 if v>0 else PI,1.731)
  strip(p(j,3.581,z),Vector3(2.047,.112,3.06),GOLD,.99)
  block(p(j,1.75,z),Vector3(1.893,3.507,2.896),col,PANEL)
  island_logo(row,p(j+side*.986,2.944,z),yaw,2.55)
  for v in [-1.,1.]:
   var title=ticket_line(index,v)
   var center=p(j+side*.973,2.28 if v<0. else 1.517,z)
   strip(center+Vector3(0.,.349,0.),Vector3(.029,.014,2.684),"bdd0d1",.81)
   text3(("←   " if v*side>0 else "")+title[1]+("    →" if v*side<0 else ""),center+Vector3(.018*side,.063,0.),.231,PAPER,yaw,2.717)
   text3(title[0],center+Vector3(.018*side,-.176,.0),.169,WHITE,yaw,2.51)
  strip(p(j+side*.976,.878,z),Vector3(.043,.379,2.88),"e8e6dd",.87)
  text3(counter_airport(),p(j+side*1.013,.88,z),.121,NAVY,yaw,2.533,false)
 for j in 5:
  var kz=z+(j-2.)*1.645
  var base=p(50.,0.,kz)
  block(base+Vector3(.056,.46,0.),Vector3(.548,.892,.542),"9faeaf",METAL)
  box(base+Vector3(-.181,.52,0.),Vector3(.143,.822,.562),IVORY,PANEL)
  box(base+Vector3(.0,.088,.0),Vector3(.731,.141,.66),"556364",METAL)
  box(base+Vector3(-.061,.989,.0),Vector3(.819,.129,.729),"ebeeeb",PANEL)
  var tilt0=Basis(Vector3.FORWARD,.263)
  part(0,base+Vector3(.067,1.33,0.),Vector3(.158,.651,.788),tilt0,BLACK,METAL,.0)
  part(0,base+Vector3(-.021,1.36,.0),Vector3(.023,.563,.704),tilt0,col,BASIC,.559)
  preload("res://scripts/display_finish.gd").lcd(self,base+Vector3(.067,1.33,.0)+tilt0*Vector3(-.111,.0,.0),-PI*.5,.729,.587,5,0,0,.263)
  box(base+Vector3(-.273,.813,.0),Vector3(.046,.147,.397),BLACK)
  strip(base+Vector3(-.308,.813,.0),Vector3(.02,.017,.322),JADE,1.442)
  box(base+Vector3(-.217,1.061,-.147),Vector3(.286,.048,.181),BLACK)
  strip(base+Vector3(-.24,1.094,-.147),Vector3(.195,.013,.142),"85cce1",.693)
 lamp(p(66.,5.382,z),WHITE,2.1,12.)
 lamp(p(85.,5.382,z),"ffe6c2",1.35,10.)

func case_at(at:Vector3,j:int):
 box(at+Vector3.UP*.353,Vector3(.36,.581,.25),["3a4552","a4947e","7c3643","54909c"][j%4],FABRIC)
 for d in [-.088,.088]:
  post(at+Vector3(d,.794,-.081),.014,.375,SILVER)
  post(at+Vector3(d,.04,.0),.037,.08,CHARCOAL)
 box(at+Vector3(.0,.997,-.081),Vector3(.217,.035,.046),BLACK)
 box(at+Vector3(.0,.351,.0),Vector3(.374,.575,.031),"232a33",METAL)
 for dx in range(-2,3):
  box(at+Vector3(dx*.051,.362,.124),Vector3(.019,.427,.019),["475769","bbaa8f","984952","5d98a9"][j%4])
 box(at+Vector3(.11,.701,-.08),Vector3(.072,.155,.019),WHITE,PANEL)
func board_at(v:Vector3,x:float,side:float):
 var yaw=-PI*.5

 for d in [-4.61,4.61]:
  post(v+Vector3(.0,-.669,d),.094,5.819,SILVER)
  post(v+Vector3(.0,-3.262,d),.308,.117,CHARCOAL)
 block(v,Vector3(.371,4.159,9.867),"131d26",METAL)
 # Keep the surveyed backing surfaces so lightmap chart indices remain stable.
 invisible_proxy=true
 box(v+Vector3(-.202,1.691,0.),Vector3(.048,.587,9.742),"033376",PANEL)
 for j in 14:
  var pos=v+Vector3(-.214,.902-.209*j,.0)
  box(pos,Vector3(.034,.204,9.736),"0b3567",PANEL)
  box(pos+Vector3(-.034,.0,-3.432),Vector3(.024,.156,.237),CYAN,PANEL)
 for z in [-3.22,-.02,3.231]:box(v+Vector3(-.241,-.46,z),Vector3(.009,2.921,.013),"060e17")
 invisible_proxy=false
 if boards:boards.place(v+Vector3(-.201,.0,.0),yaw,9.811,4.106)
 panel(v+Vector3(.26,.0,.0),8.974,"↑   機場快綫    巴士    的士","Airport Express     Bus     Taxi",PI*.5,GOLD,1.916,NAVY)
 plant(p(x,.0,side*14.316),1.48)
func info_desk():
 for x in [39.,100.62]:
  for s in [-1.,1.]:
   board_at(p(x,3.397,s*8.499),x,s)

 for s in [-1.,1.]:
  for i in 4:
   var at=p(44.,.0,s*[15.4,31.,38.,45.][i])
   seats(at,7,-PI*.5,"456377")
   case_at(at+Vector3(-.489,.0,2.422),i)
   if i%2:person("chi",at,-PI*.5,true)


func control_desk(base:Vector3,dir:float,span:float):
 var face=dir*PI*.5
 for s in [-1.,1.]:
  var mid=base+Vector3(.0,.0,span*s)
  block(mid+Vector3.UP*.527,Vector3(2.231,1.054,.316),"c8cecd",METAL)
  box(mid+Vector3.UP*1.072,Vector3(2.319,.092,.342),"202f38",METAL)
  box(mid+Vector3(dir*.64,1.348,.0),Vector3(.181,.621,.251),"314453",PANEL)
  box(mid+Vector3(dir*.742,1.416,.0),Vector3(.041,.31,.217),BLACK,METAL)
  preload("res://scripts/display_finish.gd").lcd(self,mid+Vector3(dir*.768,1.416,.0),face,.208,.303,8,0)
  strip(mid+Vector3(dir*1.118,.625,.0),Vector3(.046,.583,.068),"2ef29f",1.518)
  strip(mid+Vector3(dir*.934,1.137,.0),Vector3(.176,.02,.168),"95cedb",.931)
  box(mid+Vector3(0.,1.52,.0),Vector3(.891,.811,.044),"a3d4dd",GLASS)
  box(mid+Vector3(-.398,1.469,.0),Vector3(.077,.763,.053),SILVER,METAL)
  if s*dir>0.:
   post(mid+Vector3(-dir*.813,1.472,0.),.087,.833,"737e83")
   box(mid+Vector3(-dir*.823,1.769,.0),Vector3(.156,.396,.353),BLACK,PANEL)
   preload("res://scripts/display_finish.gd").lcd(self,mid+Vector3(-dir*.739,1.769,.0),face,.314,.376,8,0)
func passport():
 for side in [-1.,1.]:
  block(p(106.,3.647,side*28.6),Vector3(.56,7.318,38.82),IVORY,PANEL)
  for j in 12:
   box(p(105.614,3.682,side*(10.29+j*3.186)),Vector3(.141,7.282,.071),SILVER,METAL)
  seats(p(102.872,0.,side*23.),13,-PI*.5,"385a65")
  panel(p(105.611,3.021,side*18.2),7.473,"離港    自助保安閘口","Departures    E-Security Gates",-PI*.5,GOLD,1.62,NAVY)
  block(p(113.64,2.67,side*10.859),Vector3(14.764,5.341,.176),IVORY,PANEL)
  for j in 7:
   var x=107.31+j*2.04
   box(p(x,2.752,side*10.676),Vector3(2.288,3.539,.097),"6d92ae",GLASS)
   box(p(x,.897,side*10.586),Vector3(2.464,.083,.116),SILVER,METAL)
  belt_line(99.68,side*2.891,3,2.47,Vector3.RIGHT,NAVY)
  belt_line(102.06,side*5.344,2,2.47,Vector3.RIGHT,NAVY)
  for z in [3.671,8.041]:
   rod(p(105.52,4.338,z*side),p(105.52,20.47-.0165*z*z,z*side),.042,SILVER)
  for x in [107.,110.,113.,116.,119.,122.]:
   box(p(x,5.575,side*5.473),Vector3(2.987,.203,10.973),IVORY,PANEL)
   strip(p(x,5.424,side*5.473),Vector3(.387,.056,10.421),WHITE,2.43)
   strip(p(x+1.441,5.452,side*5.473),Vector3(.014,.059,10.911),"81888b",.11)
  lamp(p(110.,4.744,side*3.972),WHITE,1.713,7.8)
  lamp(p(119.,4.744,side*3.972),WHITE,1.557,7.32)
 for j in range(-4,5):
  var z=j*2.04
  control_desk(p(106.,.0,z),-1.,.823)
  if j%2==0:
   for s in [-1.,1.]:
    block(p(112.8,1.226,z+.812*s),Vector3(1.191,2.451,.291),"f0f4f4",PANEL)
    box(p(112.76,1.207,z+.647*s),Vector3(.983,2.245,.041),"66919a",PANEL)
    strip(p(112.196,1.294,z+.819*s),Vector3(.061,2.148,.053),"72efd3",1.087)
   box(p(112.77,2.47,z),Vector3(1.231,.23,1.934),IVORY)
   strip(p(112.141,2.447,z),Vector3(.031,.076,.491),JADE,1.265)
   control_desk(p(120.618,.0,z),-1.,.842)
   var n=str(5+j)
   box(p(120.6,2.32,z),Vector3(.239,.443,1.821),NAVY,PANEL)
   text3("↑   "+n+"    e-Channel",p(120.457,2.325,z),.165,JADE,-PI*.5,1.622)
  else:
   block(p(112.118,.54,z),Vector3(6.843,1.063,1.404),"b7c4c8",METAL)
   box(p(112.412,1.421,z),Vector3(3.083,1.216,1.592),"ebefed",PANEL)
   box(p(112.422,1.578,z),Vector3(2.294,1.151,1.574),"f2f6f3",PANEL)
   for s in [-1.,1.]:
    box(p(112.448,1.36,z+.812*s),Vector3(2.301,.821,.043),"e3eeed",PANEL)
    strip(p(112.47,1.652,z+.842*s),Vector3(1.975,.059,.033),"1bafac",1.111)
    box(p(112.412+1.567*s,1.348,z),Vector3(.113,.819,1.221),BLACK,FABRIC)
    for t in range(9):box(p(112.412+1.641*s,1.321,z+(t-4)*.129),Vector3(.028,.684,.017),"444c53",FABRIC)
    for t in range(9):box(p(112.412+s*(1.68+t*.158),1.095,z),Vector3(.113,.113,1.309),"637274",METAL)
   for t in [108.982,109.817,114.831]:
    box(p(t,1.207,z),Vector3(.763,.166,.986),"a6bebf",PANEL)
    box(p(t,1.289,z),Vector3(.667,.034,.853),"728a8d",PANEL)
   block(p(120.33,.623,z),Vector3(2.348,1.237,1.526),"a7b1b4",METAL)
   box(p(120.33,1.839,z),Vector3(.133,1.394,1.526),"9bb7c1",GLASS)
   preload("res://scripts/display_finish.gd").monitor(self,p(120.17,1.37,z),-PI*.5,.709,.365)
   box(p(120.241,1.37,z),Vector3(.13,.391,.744),BLACK)
   for side in [-1.,1.]:post(p(120.33,1.896,z+side*.711),.048,1.366,SILVER)
 for x in [105.46,109.3,118.547]:
  var content0=["離港    Departures","自助保安閘口    E-Security Gates"] if x<106. else ["保安檢查    Security Check","所有旅客    All Passengers"] if x<115. else ["出境檢查    Immigration","e-道    e-Channel      ↑     訪港旅客    Visitors"]
  box(p(x,3.677,.0),Vector3(.246,1.46,19.246),NAVY,PANEL,0.,.41)
  text3(content0[0],p(x-.148,3.946,0.),.535,GOLD,-PI*.5,18.)
  text3(content0[1],p(x-.148,3.324,0.),.359,WHITE,-PI*.5,18.)
  for side in [-1.,1.]:
   text3("↑",p(x-.148,3.691,side*8.519),.81,GOLD,-PI*.5,.915)
   rod(p(x+.07,4.36,side*7.351),p(x,5.521,side*7.351),.027,SILVER)
 panel(p(123.,3.93,0.),18.89,"抵港     行李認領    →","Arrivals     Baggage Reclaim    L5",PI*.5,GOLD,1.716,NAVY)
 for position0 in [p(107.,.0,-5.36),p(116.314,.0,3.168),p(103.318,.0,6.611),p(117.528,.0,-4.92)]:person("ho",position0,-PI*.5)

const LOWER=-7.04
var claimed=false
var customs=""
func arr(x,y,z):
 return p(x,LOWER+y,z)
func level_connection(x:float,z:float,line:String,target=null):
 var kit=target if target!=null else self
 kit.stairs(x,MID+z,MID+z+16.,h,h+LOWER,3.93,true,"7e878a")
 for side in [-1.,1.]:
  var a=p(x+side*2.024,.0,z)
  var q=arr(x+side*2.024,.0,z+16.)
  kit.hull(a+Vector3(0.,-3.29,8.),Vector3(.094,9.283,16.))
  kit.beam(a-Vector3.UP*.384,q-Vector3.UP*.384,.261,.45,"617482")
  for j in 9:
   var pt=p(x+side*2.007,.0,z+j*2.)
   kit.post(pt+Vector3.UP*.541,.043,1.095,SILVER)
   if j<8:kit.box(pt+Vector3(.0,.513,1.),Vector3(.064,.981,1.972),"97b0bc",GLASS)
  kit.rod(a+Vector3.UP*1.091,a+Vector3(.0,1.091,16.),.057,SILVER)
  kit.rod(a+Vector3.UP*3.517,a+Vector3.UP*6.64,.051,SILVER)
 kit.railing(p(x-2.,0.,z+16.),p(x+2.,0.,z+16.),.135)
 kit.hull(p(x,.556,z+16.044),Vector3(4.,1.117,.092))
 kit.panel(p(x,3.171,z-.16),4.31,"↓  "+line,"Arrivals    L5",PI,GOLD,1.024,NAVY)
 kit.panel(arr(x,3.04,z+16.567),4.172,"↑    離港大堂","Departures    L7",0.,GOLD,.86,NAVY)
 lamp(arr(x,4.372,z+14.),WHITE,2.4,8.)
func arrivals():
 level_connection(94.,22.,"接機大堂")
 level_connection(156.,3.2,"抵港    行李認領")
 floorplate(84.,166.,MID+.4,MID+44.,h+LOWER,"acb1b0")
 for k in [84.,166.]:
  block(arr(k,3.,22.2),Vector3(.347,6.17,43.59),IVORY,PANEL)
 for z in [.4,44.]:
  if z<1.:
   block(arr(125.,3.,z),Vector3(82.,6.17,.312),"b5c0c5",METAL)
  else:
   # Gate 24 slopes over the north end of immigration.
   for segment in [[84.,146.4,6.17],[146.4,151.6,5.16],[151.6,166.,6.17]]:
    var height=segment[2]
    block(arr((segment[0]+segment[1])*.5,height*.5-.085,z),Vector3(segment[1]-segment[0],height,.312),"b5c0c5",METAL)
  for i in 16:
   var x=86.58+i*5.13
   box(arr(x,2.706,z+(.202 if z<1. else -.202)),Vector3(4.998,3.25,.113),"7196ac",GLASS)
   strip(arr(x,4.61,z+(.272 if z<1. else -.272)),Vector3(5.024,.176,.138),WHITE,.967)
 for i in 16:
  var x=86.5+i*5.082
  for j in 8:
   var z=3.041+j*5.449
   if absf(x-94.)<4.82 and z>19. and z<40.78:continue
   if absf(x-156.)<4.582 and z<21.966:continue
   if j==7 and absf(x-149.)<5.15:
    box(arr(x,5.01,z),Vector3(5.024,.12,5.42),"dce0df",PANEL)
    continue
   box(arr(x,5.326,z),Vector3(5.024,.152,5.42),"dce0df",PANEL)
   for s in [-1.,1.]:
    strip(arr(x+s*1.79,5.221,z),Vector3(.181,.076,4.617),"f4fafb",2.441)
   if (i+j)%3==0:lamp(arr(x,4.64,z),"e7eeff",2.17,9.01)
 for x in [89.,101.,113.,136.,154.,162.]:
  for z in [7.,(13. if x==113. else 20.),36.]:
   if x==154.:continue
   post(arr(x,2.67,z),.399,5.34,SILVER)
   post(arr(x,.424,z),.425,.838,"6d7983")
   hull(arr(x,1.,z),Vector3(.72,2.,.72))
 for x in [105.,144.]:
  for z in [7.,36.19]:
   block(arr(x,2.644,z),Vector3(.51,5.29,13.52),IVORY,PANEL)
   for j in range(-4,5):
    box(arr(x+.283,2.691,z+j*1.453),Vector3(.073,5.114,.032),SILVER)
 for j in range(-3,4):
  control_desk(arr(144.,.0,21.6+j*2.168),1.,.896)
 panel(arr(145.33,3.363,21.624),15.44,"入境檢查    所有旅客","Immigration    All Passengers",PI*.5,GOLD,1.568,NAVY)
 panel(arr(150.1,3.531,21.64),7.4,"↑  抵港    行李認領","Arrivals   •   Baggage Reclaim",PI*.5,GOLD,1.194,NAVY)
 for sign0 in [-1.,1.]:
  var z=21.6+sign0*3.89
  var is_red=sign0>0
  var c0="bc2334" if is_red else "067147"
  box(arr(105.,3.619,z),Vector3(.62,2.041,7.753),c0,PANEL,.0,.581)
  text3("紅通道" if is_red else "綠通道",arr(105.338,4.024,z),.551,WHITE,PI*.5,6.39)
  text3("有物品申報" if is_red else "無物品申報",arr(105.338,3.47,z),.371,WHITE,PI*.5,6.2)
  text3("Goods to declare" if is_red else "Nothing to declare",arr(105.338,3.025,z),.297,WHITE,PI*.5,6.2)
  for side in [-1.,1.]:
   var w=z+3.617*side
   block(arr(105.,1.37,w),Vector3(.766,2.746,.412),c0,PANEL)
   block(arr(105.,.513,w-side*.748),Vector3(4.092,1.017,1.316),IVORY,PANEL)
   box(arr(105.,1.08,w-side*.748),Vector3(4.18,.123,1.428),SILVER,METAL)
   preload("res://scripts/display_finish.gd").monitor(self,arr(105.818,1.331,w-side*.748),PI*.5,.711,.395)
   box(arr(105.76,1.331,w-side*.748),Vector3(.102,.418,.732),BLACK)
   plant(arr(102.42,.0,w-side*.824),1.223)
  for v in range(5):
   box(arr(108.177+v*.861,.012,z),Vector3(.57,.018,3.108),c0,PANEL)
  person("lei" if is_red else "wan",arr(106.,0.,z+1.426),PI*.5)
 panel(arr(113.7,3.827,21.6),12.06,"海關    ↑    抵港大堂","Customs     •     Arrivals Hall",PI*.5,GOLD,1.49,NAVY)
 for i in 4:
  var z=[5.93,14.193,29.31,37.66][i]
  var cx=125.
  block(arr(cx,.361,z),Vector3(17.432,.734,3.076),SILVER,METAL)
  for side in [-1.,1.]:
   post(arr(cx+side*8.672,.372,z),1.534,.722,SILVER)
   post(arr(cx+side*8.672,.749,z),1.469,.089,BLACK)
   post(arr(cx+side*8.672,.864,z),.511,.274,"98a6a8")
   for r in range(45):
    box(arr(cx+(r-22.)*.379,.735,z+side*.972),Vector3(.362,.092,1.041),"293238" if (r%7) else "555a60",FABRIC)
  box(arr(cx,.862,z),Vector3(17.361,.269,.878),"bfc5c4",METAL)
  for side in [-1.,1.]:
   var rim=z+1.525*side
   box(arr(cx,.302,rim),Vector3(17.332,.424,.069),"737b7d",METAL)
   box(arr(cx,.633,rim),Vector3(17.384,.043,.095),"2c3639",METAL)
   strip(arr(cx,.11,rim),Vector3(17.307,.029,.082),"ffd48b",1.664)
   for j in range(-7,8):
    box(arr(cx+j*1.134,.391,rim+side*.042),Vector3(.021,.493,.023),"393e43",METAL)
   for k in 32:
    var ang=k*TAU/32.
    var az=Basis(Vector3.UP,ang)
    var p0=arr(cx+8.672*side,.797,z)
    box(p0+az.z*1.024,Vector3(.021,.011,.91),"171d21",METAL,ang)
   for j in range(-22,23):
    box(arr(cx+float(j)*.379,.783,z+side*.944),Vector3(.014,.014,1.072),"161b20",METAL)
   post(arr(cx+8.672*side,.103,z),1.519,.201,"242c31")
   box(arr(cx,.023,rim+side*.722),Vector3(16.337,.012,.046),"ebc676",PANEL)
  for side in [-1.,1.]:
   var x=cx+side*3.886
   for s in [-1.,1.]:
    post(arr(x+.814*s,1.396,z),.055,1.067,SILVER)
   box(arr(x,1.646,z),Vector3(2.079,.92,.186),NAVY,PANEL)
   for s in [-1.,1.]:
    text3("香港國際機場",arr(x,1.787,z+s*.102),.18,WHITE,.0 if s>0 else PI,1.88)
    text3("HONG KONG",arr(x,1.504,z+s*.102),.179,GOLD,.0 if s>0 else PI,1.81)

  post(arr(cx,2.159,z),.066,2.66,SILVER)
  for side in [-1.,1.]:
   var rz=.0 if side>0 else PI
   var screen0=arr(cx,2.758,z+side*.093)
   box(screen0,Vector3(4.163,1.366,.141),NAVY,PANEL)
   preload("res://scripts/display_finish.gd").lcd(self,screen0+Vector3(.0,.0,side*.079),rz,4.092,1.318,6,i)

 for z in [12.,16.,26.,31.]:
  seats(arr(88.,.0,z),5,PI*.5,"44657a")
  case_at(arr(89.,0.,z+.47),int(z))
  plant(arr(87.,0.,z+1.798),1.43)
 panel(arr(90.78,3.517,13.781),6.136,"接機大堂  A    ↑    機場快綫","Arrivals Hall A    Airport Express",PI*.5,JADE,1.284,NAVY)
 panel(arr(86.15,3.388,21.761),7.26,"歡迎來到香港","Welcome to Hong Kong",PI*.5,GOLD,1.624,NAVY)


func below():
 return local().y<h-3.54
func arrival_zone():
 var v=local()
 if v.x<88.91 and absf(v.z-MID-21.6)<2.95:return "arrival_info"
 if v.x>142.:return "immigration"
 if public_hall and public_hall.claim_near(xy()):return "claim"
 if v.x>112.:return "belts"
 if absf(v.x-105.)<2.6 and absf(absf(v.z-MID-21.6)-3.89)<1.54:return "customs"
 return "welcome"

func shop_point(i,x,y,z):
 return p(x,y,z-20.*i)
func boutiques():
 for i in 2:
  var zero=i==0
  var x=132.899 if zero else 138.75
  var col="251f1d" if zero else "eee9df"
  var label0="DUTY ZERO" if zero else "BEAUTY & YOU"
  var metal="ba9562" if zero else "b48675"
  block(shop_point(i,x,2.389,-19.31),Vector3(11.963,4.778,.237),col,PANEL)
  box(shop_point(i,x,4.823,-14.255),Vector3(11.982,.303,10.31),col,PANEL)
  box(shop_point(i,x,4.087,-9.113),Vector3(11.962,1.323,.351),"121316" if zero else "e4ded9",PANEL)
  strip(shop_point(i,x,3.432,-9.079),Vector3(11.964,.047,.386),"ffdfac",1.648)
  text3(label0,shop_point(i,x-.493 if zero else x,4.107,-8.904),.722,WHITE if zero else "272327",.0,9.553,zero)
  if zero:text3("by cdf",shop_point(i,x+2.217,3.962,-8.881),.297,GOLD,.0,1.798)
  for end in [-1.,1.]:
   var px=x+end*5.837
   block(shop_point(i,px,1.802,-9.351),Vector3(.249,3.616,.636),metal,METAL)
   strip(shop_point(i,px,1.88,-9.001),Vector3(.067,3.011,.027),PAPER,1.1)
  for j in 3:
   var xx=x+(j-1)*3.793
   var brand=["GLENFIDDICH","THE MACALLAN","HENNESSY","DIOR","CHANEL","LANCÔME"][i*3+j]
   var back="171715" if zero else "242025"
   box(shop_point(i,xx,2.082,-18.773),Vector3(3.719,4.15,.41),back,PANEL)
   text3(brand,shop_point(i,xx,3.401,-18.537),.304,WHITE,.0,3.275)
   for k in 5:
    var y=.312+.558*k
    box(shop_point(i,xx,y,-18.324),Vector3(3.64,.068,.67),metal,METAL)
    strip(shop_point(i,xx,y+.49,-18.043),Vector3(3.555,.035,.047),PAPER if zero else WHITE,1.553)
    for item in range(11):
     var a=shop_point(i,xx+(item-5)*.297,y+.224,-18.219)
     var color0=["b16036","bf8451","81523e","6c3523","8c6343","a7bdbb"][posmod(item/4+j+k,6)] if zero else ["d1adb7","dbc294","d5d0c1","ebdbdd","e0d8be","dac5bb"][posmod(item/4+j+k,6)]
     box(a,Vector3(.209,.372,.239),color0,PANEL)
     box(a+Vector3(.0,.049,.129),Vector3(.142,.086,.017),IVORY,PANEL)
   var pos0=shop_point(i,xx,.0,-11.43 if j!=1 else -14.23)
   block(pos0+Vector3.UP*.457,Vector3(2.381,.898,1.229),col,WOOD)
   box(pos0+Vector3.UP*.913,Vector3(2.536,.093,1.302),IVORY,MARBLE)
   strip(pos0+Vector3.UP*.852,Vector3(2.427,.039,1.254),PAPER,1.802)
   box(pos0+Vector3.UP*.079,Vector3(2.431,.137,1.264),metal,METAL)
   text3(brand,pos0+Vector3(.0,.466,.636),.173,PAPER if zero else BLACK,.0,2.218,zero)
   var h0=.278 if zero else .203
   for k in 8:
    for r in 2:
     var item=pos0+Vector3((k-3.5)*.273,.974,-.354+r*.504)
     post(item+Vector3.UP*h0*.51,.086,h0,"92562b" if zero else ["c99192","c7bdb7","dfcbb0"][j],METAL)
     post(item+Vector3.UP*(h0+.059),.041 if zero else .069,.116,BRASS if k%3 else BLACK)
     box(item+Vector3(.0,h0*.51,.082),Vector3(.116,.076,.021),PAPER)
   if zero:
    for off in [-.55,.55]:strip(shop_point(i,xx+off,4.573,-14.),Vector3(.093,.048,8.909),"ffdcab",2.23)
   else:
    for z in [-12.182,-16.265]:
     for k in 24:
      var u=TAU*k/24.
      var v=TAU*(k+1)/24.
      var pos1=shop_point(i,xx,4.347,z)
      beam(pos1+Vector3(cos(u),.0,sin(u))*1.47,pos1+Vector3(cos(v),.0,sin(v))*1.47,.123,.137,WHITE,BASIC,2.587)
   lamp(shop_point(i,xx,3.476,-13.97),"ffe0bc" if zero else "fff8f4",3.862,7.)
  person("lei" if zero else "wan",shop_point(i,x+.38,.0,-15.34),.0)
 plant(p(139.75,.0,-9.329),1.59)

func piazza():
 boutiques()
 coffee_shop(1.)
 for s in [-1.,1.]:
  var face=PI if s>0. else .0
  # Restrooms with a baffled doorway, vanity and private stalls.
  block(p(208.,2.084,16.36*s),Vector3(15.,4.176,.217),IVORY,TILE)
  block(p(214.481,2.08,11.26*s),Vector3(12.132,4.156,.212),"8198a7",TILE)
  block(p(202.71,2.08,11.26*s),Vector3(4.43,4.156,.212),"8198a7",TILE)
  for end in [200.56,215.47]:
   block(p(end,2.08,13.876*s),Vector3(.213,4.151,5.238),IVORY,TILE)
  box(p(208.,4.136,s*13.89),Vector3(15.3,.151,5.367),IVORY,PANEL)
  panel(p(206.794,3.26,s*11.08),5.62,"洗手間    "+("女" if s>0 else "男"),"Toilets     WC",face,GOLD,.994,NAVY)
  strip(p(207.41,3.987,s*13.65),Vector3(13.06,.056,.34),"f1ffff",2.57)
  block(p(203.,.438,s*15.81),Vector3(4.68,.875,.881),IVORY,MARBLE)
  box(p(203.,1.726,s*16.117),Vector3(4.61,1.477,.111),"8bb0bc",METAL)
  for i in 3:
   post(p(201.436+1.496*i,.889,s*15.79),.273,.113,WHITE,MARBLE)
   post(p(201.436+1.496*i,1.059,s*16.071),.031,.306,SILVER)
  for i in 5:
   block(p(206.15+1.931*i,1.119,s*14.963),Vector3(1.862,2.08,.143),"becacb",PANEL)
   box(p(205.511+1.931*i,1.131,s*14.86),Vector3(.083,.091,.113),BLACK)
  lamp(p(206.,3.154,s*13.587),WHITE,2.213,6.72)
func pier_gate(i:int,local_code:String=""):
 var x=spot[i].x
 var s=signf(spot[i].y)
 var face=PI if s>0. else .0
 var gate_code=MAIN_GATES[i] if local_code.is_empty() else local_code
 var col=[CYAN,"af2342",CYAN,CYAN,CYAN,"594a3f","293d81","1f4295","b5264e","0d2352","aa1b2d","aa1b2d"][i]
 var at=p(x,.0,spot[i].y)
 var plane=Basis(Vector3.UP,face)
 var arr0=at+plane*Vector3(-.487,3.23,.383)
 if lcds and lcds.has_method("header"):lcds.header(gate_code,arr0,face)
 else:preload("res://scripts/hkia_t1/gate_furniture.gd").header(self,self,gate_code,arr0,face,6.13)
 for d in [-2.72,2.72]:
  rod(arr0+plane*Vector3(d,.86,.0),arr0+plane*Vector3(d,5.452,.0),.053,SILVER)
 var q=at+plane*Vector3(-5.371,0.,1.111)
 block(q+Vector3.UP*2.012,Vector3(1.851,4.024,1.221),NAVY,PANEL,face)
 for yaw in [face,face+PI*.5,face-PI*.5]:
  var dist0=.636 if yaw==face else .946
  var az=Basis(Vector3.UP,yaw)
  text3(gate_code if yaw==face else "→" if yaw>face else "←",q+az*Vector3(.0,3.217,dist0),1.024,GOLD,yaw,1.671 if yaw==face else 1.17)
  text3("登機閘口   Gate",q+az*Vector3(.0,2.446,dist0),.172,PAPER,yaw,1.137)
 var kiosk=q+plane*Vector3(.0,1.46,.668)
 box(kiosk,Vector3(1.504,1.223,.04),BLACK,METAL,face)
 invisible_proxy=true
 for l in 3:
  var line=kiosk+plane*Vector3(.0,.162-.254*l,.035)
  box(line,Vector3(1.426,.219,.027),BLACK,METAL,face)
 invisible_proxy=false
 preload("res://scripts/display_finish.gd").lcd(self,kiosk+plane*Vector3(.0,.0,.029),face,1.471,1.184,7,0)

 block(at+plane*Vector3(-1.981,.524,.0),Vector3(3.849,1.048,1.184),"bbbdba",METAL,face)
 box(at+plane*Vector3(-1.983,1.09,.0),Vector3(4.072,.129,1.22),WHITE,MARBLE,face)
 box(at+plane*Vector3(-1.981,.638,.607),Vector3(3.768,.678,.032),col,PANEL,face)
 text3("登機閘口    GATE  "+gate_code,at+plane*Vector3(-1.98,.621,.63),.26,PAPER,face,2.98)
 for j in [-2.978,-.94]:
  preload("res://scripts/display_finish.gd").monitor(self,at+plane*Vector3(j,1.384,-.048),face+PI,.605,.366)
  box(at+plane*Vector3(j,1.384,.0),Vector3(.622,.389,.087),BLACK,METAL,face)
  person("yan" if j> -1. else "ho",at+plane*Vector3(j,.0,-1.211),face)
 for j in range(4):
  var post0=at+plane*Vector3(.373+j*1.358,.0,.0)
  block(post0+Vector3.UP*.536,Vector3(.319,1.072,1.783),SILVER,METAL)
  box(post0+Vector3.UP*1.08,Vector3(.371,.134,1.816),BLACK,PANEL)
  strip(post0+plane*Vector3(.0,.616,.901),Vector3(.041,.804,.041),JADE,1.221)
  post(post0+Vector3.UP*1.407,.037,.639,CHARCOAL)
  box(post0+Vector3.UP*1.694,Vector3(.273,.421,.113),BLACK,PANEL)
  box(post0+plane*Vector3(.0,1.688,.067),Vector3(.233,.331,.022),BLACK,METAL)
  preload("res://scripts/display_finish.gd").lcd(self,post0+plane*Vector3(.0,1.688,.083),face,.231,.327,8,0)
  strip(post0+plane*Vector3(.0,1.16,.533),Vector3(.239,.031,.31),"83d0bc",.803)
 for j in range(3):
  # Leave a clear central approach for the traveller and the follow camera.
  var sign0=at+plane*Vector3([-1.264,2.389,4.436][j],.0,4.971)
  hull(sign0+Vector3.UP*.737,Vector3(.79,1.474,.148),face)
  hull(sign0+plane*Vector3(.0,.491,-1.733),Vector3(.143,.982,3.433),face)
  belt_line(sign0.x,sign0.z-MID,3,1.738,plane*Vector3.FORWARD,col)
  var plaque=sign0+Vector3.UP*1.224
  post(sign0+Vector3.UP*.567,.036,1.134,SILVER)
  box(plaque,Vector3(.777,.473,.089),col,PANEL,face)
  var content0=["頭等  /  商務\nFirst  Business","特選經濟\nPremium\nEconomy","經濟客艙\nEconomy"][j]
  text3(content0,plaque+plane*Vector3(.0,.0,.056),.096,WHITE,face,.716)
  strip(plaque+plane*Vector3(.0,-.205,.056),Vector3(.706,.018,.012),GOLD,1.,face)
 for c in [-1.,1.]:
  for n0 in range(2):
   var px=x+(10.64+n0*6.381)*c
   if s>0. and px>572. and px<576.:px=585.6
   if px>152. and px<161. and s>0.:continue
   box(p(px,.008,(10.491+absf(spot[i].y)-13.)*s),Vector3(6.379,.016,12.223),"536070",FABRIC)
   for row in 3:
    var seat=p(px,.0,(6.+row*2.612+absf(spot[i].y)-13.)*s)
    var cloth="9b3041" if posmod(row+n0+i+int(c),3)==1 else ("62666d" if row==1 else "384652")
    seats(seat,8,face+PI,cloth)
    var support=Basis(Vector3.UP,face+PI)
    for leg in [-1.,1.]:
     var v0=seat+support*Vector3(leg*1.878,.273,-.067)
     for fwd in [-1.,1.]:
      beam(v0,v0+support*Vector3(.0,-.224,.243*fwd),.043,.078,"7d8284",METAL)
    if row==1:
     person("ho" if c>0 else "lei",seat+Vector3(.322,.0,.0),face+PI,true)
     case_at(seat+Vector3(-2.139,.0,.413*s),n0)
    if row!=1 and posmod(n0*3+i+row+int(c),3)!=0:
     var which=posmod(n0*3+i+row+int(c)*3,7)
     person(["lin","wai","yat","wan","chi","yan","cho"][which],seat+Vector3((float(which)-3.5)*.626,.0,.0),face+PI,true,["chat","article","","news","","chat",""][which])
    if row==0 and n0==0:case_at(seat+Vector3(.94,.0,s*.521),i+1)
    var hub=seat+Vector3(2.718,.0,0.)
    box(hub+Vector3.UP*.478,Vector3(.234,.951,.352),CHARCOAL,METAL)
    strip(hub+Vector3.UP*.963,Vector3(.242,.033,.362),"50cceb",1.045)
    box(hub+Vector3(.0,.798,-.183*s),Vector3(.165,.087,.032),SILVER,METAL)
 lamp(at+Vector3(0.,4.847,-3.722*s),"f6f2e1",2.29,11.)
func gate_seats():
 # The two suspended blades separate the gate directions at eye height.
 for x0 in [149.36,205.4,289.11,372.5,451.,527.]:
  for s0 in [-1.,1.]:
   var at0=p(x0,5.811,3.453*s0)
   box(at0,Vector3(.149,4.316,1.15),"0b2450",PANEL,.0,.212)
   for dx in [-.384,.384]:rod(at0+Vector3(.0,2.12,dx),at0+Vector3(.0,4.526,dx),.024,SILVER)
   for side in [-1.,1.]:
    var face=PI*.5*side
    var plate=at0+Vector3.RIGHT*.088*side
    var dest0=("25" if s0<.0 else "26") if x0<200. else ("27" if s0<.0 else "28")
    if x0>520.:dest0="34" if s0>.0 else "33"
    elif x0>450.:dest0="32" if s0>.0 else "33"
    elif x0>365.:dest0="30" if s0>.0 else "31"
    elif x0>275.:dest0="28" if s0>.0 else "29"
    text3("閘口",plate+Vector3.UP*1.111,.241,PAPER,face,.77)
    text3("Gates",plate+Vector3.UP*.781,.222,PAPER,face,.97)
    text3(dest0,plate-Vector3.UP*.022,.669,GOLD,face,.995)
    var sideways=x0>275. and s0<.0
    text3(("←" if side<.0 else "→") if sideways else ("↑" if side<.0 else "↓"),plate-Vector3.UP*1.063,.654,GOLD,face,.831)
 for x in [161.,194.,223.,275.,295.,319.,351.,379.,448.,475.,528.,572.]:
  for s in [-1.,1.]:plant(p(x,.0,17.228*s),1.542)

# Baked on the level collision surfaces with Godot's Recast generator.
# Each loop is a complete accessible circuit on one side of the checkpoint.
var flight_crowd=false
var spacing_frame=.0
var rollers=0
var hold_error=.0
func terminal_routes():
 var journeys=JSON.parse_string(FileAccess.get_file_as_string("res://world/t1flows.hkd"))
 # Short loops stay within the new islands' clear circulation strips.
 for side in [-1.,1.]:
  for lane in [0.,16.,32.]:
   if side<0. and lane==.0:continue
   var z=lane*side
   journeys.append(["pierT2",false,[[-391.,z-1.6],[-334. if lane==32. else -328.,z-1.6],[-334. if lane==32. else -328.,z+1.6],[-391.,z+1.6]],6,[[7,7]]])
  journeys.append(["exitT2",false,[[-308.,side*1.],[-306.,side*1.],[-306.,side*40.],[-308.,side*40.]],4,[[6,6]]])
  journeys.append(["pierMid",false,[[1745.,side*14.],[1748.,side*14.],[1748.,side*177.],[1745.,side*177.]],8,[[8,8]]])
 for z in [48.,80.,112.]:
  journeys.append(["checkNorth",false,[[55. if z==112. else 49.,z-1.],[91.,z-1.],[91.,z+1.],[55. if z==112. else 49.,z+1.]],7,[[7,7]]])
 for side in [-1.,1.]:
  var x=151.+side*5.17
  journeys.append(["pierEast",false,[[x-.49,-42.],[x-.49,-375.],[x+.49,-375.],[x+.49,-42.]],12,[[6,6]]])
  journeys.append(["pierWest",false,[[777.,side*18.64-1.2],[1240.,side*129.76-1.2],[1240.,side*129.76+1.2],[777.,side*18.64+1.2]],14,[[6,6]]])
  journeys.append(["pierDining",false,[[-326.,side*27.],[-326.,side*59.],[-324.8,side*59.],[-324.8,side*27.]],5,[[4,4]]])
  journeys.append(["pierRetail",false,[[-302.,side*14.],[-302.,side*57.],[-304.,side*57.],[-304.,side*14.]],6,[[5,5]]])
  journeys.append(["pierFar",false,[[1752.,side*31.],[1752.,side*318.],[1753.8,side*318.],[1753.8,side*31.]],7,[[7,7]]])
 journeys.append(["pierJunction",false,[[758.,-21.],[758.,21.],[761.,21.],[761.,-21.]],7,[[7,7]]])
 journeys.append(["pierSatellite",false,[[131.,309.],[145.,309.],[145.,325.],[131.,325.]],7,[[6,6]]])
 journeys.append(["pierCoach",false,[[220.,-520.],[343.,-520.],[343.,-524.],[220.,-524.]],6,[[6,6]]])
 journeys.append(["pierInbound",true,[[-367.,-1.5],[-316.,-1.5],[-316.,1.5],[-367.,1.5]],6,[[7,7]]])
 journeys.append(["pierUpper",false,[[53.,105.],[82.,105.],[82.,112.],[53.,112.]],6,[[6,6]]])
 T2Pier.flows(journeys)
 Satellite.flows(journeys)
 return journeys

func populate_route(plan0,first,start0):
 var seq=attendants.size()-first[0]
 var lower=plan0[1]
 var sequence=[]
 for a in plan0[2]:sequence.append(p(a[0],(LOWER if lower else 6.56 if plan0[0]=="pierUpper" else .0)+.018,a[1]))
 var size0=int(plan0[3])
 for j in range(start0,mini(size0,start0+6)):
  var k=seq*31+j*47+11
  var skin=["wai","yan","lei","lin","wan","chi","wing","ho","yat","cho"][posmod(seq*3+j*4,10)]
  var slot=fposmod((j+.271+.13*sin(float(k)))/size0+.0357*(seq-j),1.)
  var pace=1.12+fposmod(.061*(seq-j),.228)+.059*sin(k)
  circulate(skin,sequence,slot,pace,1+posmod(k,7))
  var a=attendants.back()
  a.index=seq
  # Spread the first off-screen movement sample across the interval.
  # Never add fictitious elapsed time to a passenger's trip.
  a.first_sample=(seq%18)/18.
  a.label=plan0[0]
  a.preferred=pace
  a.idle=.0
  a.needs=1.
  a.offset=Vector3.ZERO
  a.drift=Vector3.ZERO
  a.room=plan0[4]
  a.line=a.loop/float(size0)
  a.flow=1.
  a.yield_side=.0
  a.actor_id=attendants.size()-1-j+(j+1)%size0
  a.bag=null
  if (plan0[0]=="central" or plan0[0].begins_with("pier")) and j%3!=2:
   a.bag=b.instance("carryon"+str(posmod(k+j,4)),self,Vector3.ZERO,.0,Vector3.ONE,2)
   a.bag_side=-1. if k%2==0 else 1.
   a.actor.work("aboard",-1,slot)
   a.actor.task=""
   rollers+=1
   roll_case(a)
  seq+=1

func index_routes():
 flight_crowd=true
 # A path stays within the bounds of its segment endpoints. Include room
 # for yielding, the gate sensor and contact with the player.
 var bounds:Array[AABB]=[]
 for guest in attendants:
  var box0=AABB(guest.route[0],Vector3.ZERO)
  for pt in guest.route:box0=box0.expand(pt)
  bounds.append(box0.grow(3.))
 for gate in door_wings:
  var candidates=[]
  for i in bounds.size():
   if bounds[i].grow(gate.w*.67).has_point(gate.at):candidates.append(attendants[i])
  gate.candidates=candidates

func roll_case(a,placed=false):
 var actor=a.actor
 var side=a.bag_side
 var bag=a.bag
 if not placed:position_case(actor,bag,side)
 var grasp=bag.to_global(Vector3(.0,.932,.073))
 var pose=actor.rig
 var d0=actor.workplace[1 if side>0. else 0]
 d0.pole=Vector3(d0.sign*.324,-.163,-.954)
 var wrist=Quaternion(Vector3.BACK,side*.082)*Quaternion(Vector3.RIGHT,-.421)
 var to_grip=Vector3(.0,-.063,.009)
 var aim=pose.to_local(grasp)-wrist*to_grip
 actor.reach(d0,pose.get_bone_global_pose(actor.bones.Chest),aim,.13,.086,wrist)
 var gap=pose.to_global(pose.get_bone_global_pose(d0.k)*to_grip)-grasp
 if actor.finger_control:actor.suit.set_blend_shape_value(1 if side>0. else 2,.809)
 hold_error=maxf(hold_error,gap.length())

func position_case(actor:Node3D,bag:Node3D,side:float):
 var dir=actor.basis.orthonormalized()
 bag.transform=Transform3D(dir,actor.position+dir*Vector3(.376*side,-.013,-.167))

func footfall(dt:float):
 # A short forward scan apportions yielding between merging queues. Never
 # change a customer's level or push through the obstacles at the edge.
 spacing_frame-=dt
 if spacing_frame>.0:return
 var here=local()
 spacing_frame=.086
 var nearby=[]
 var positions=PackedVector3Array()
 var headings=PackedVector3Array()
 var cells={}
 # The contact radius is sqrt(6.713) < 2.6 m. Insert each actor into the
 # cells touched by that square, in original order for deterministic yields.
 const R=2.6
 const CELL=2.*R
 for a in near_routes:
  if not a.has("label"):continue
  var pos:Vector3=a.actor.position
  var gap:Vector3=here-pos
  var dist2=gap.length_squared()
  if dist2>22500. or absf(gap.y)>6.:
   a.needs=1.
   a.drift=Vector3.ZERO
   a.idle=.0
   continue
  a.needs=1.
  a.drift=Vector3.ZERO
  var ahead=fposmod(attendants[a.actor_id].way-a.way,a.loop)
  a.flow=clampf(1.+.024*(ahead-a.line),.68,1.141)
  if absf(gap.y)>3.45 or dist2>17940.:
   a.idle=.0
   continue
  var j=nearby.size()
  nearby.append(a)
  positions.append(pos)
  headings.append(a.actor.basis.z.normalized())
  var low_cell=Vector2i(floori((pos.x-R)/CELL),floori((pos.z-R)/CELL))
  for dz in 2:
   for dx in 2:
    var key=low_cell+Vector2i(dx,dz)
    if not cells.has(key):cells[key]=[]
    cells[key].append(j)
 for i in nearby.size():
  var a=nearby[i]
  var forward=headings[i]
  var left:Vector3=a.actor.basis.x.normalized()
  var separation:Vector3=here-positions[i]
  var side=left.dot(separation)
  var space=a.room[int(a.room.size()*a.way/a.loop)%a.room.size()]
  var low=.10*float(space[0])
  var high=.10*float(space[1])
  var current=left.dot(a.offset)
  var target=.0
  if absf(separation.y)<1.34 and separation.dot(forward)>-.823 and separation.length_squared()<9. and absf(side+current)<1.122:
   if a.yield_side==.0:
    a.yield_side=-1. if (side+current>.0 and low+side+current>.788) or high-side-current<.788 else 1.
   target=a.yield_side*(.998 if a.bag else .831)+side+current
   target*=1.-smoothstep(1.11,3.,separation.length())
   if absf(side)<.747 and separation.dot(forward)>.0:
    a.needs=minf(a.needs,lerpf(smoothstep(.712,1.638,separation.length()),1.,smoothstep(.45,.737,absf(side))))
  else:a.yield_side=.0
  var cell=Vector2i(floori(positions[i].x/CELL),floori(positions[i].z/CELL))
  for j in cells[cell]:
   if i==j:continue
   var rel=positions[j]-positions[i]
   var dist=rel.length_squared()
   if dist>6.713 or absf(rel.y)>.82:continue
   var other=nearby[j]
   var ahead=rel.dot(forward)
   if ahead<-.11:continue
   var offset=rel.dot(left)
   var gap=.788 if a.bag or other.bag else .636
   if absf(offset)>gap+.329:continue
   var same=forward.dot(headings[j])
   if same<-.49:
    var sign0=1. if absf(offset)<.053 or offset<.0 else -1.
    var amount=.87 if a.bag or other.bag else .684
    var more=clampf((amount-absf(offset))*.63,.0,.493)
    if more>.0:
     var evade=(current+sign0*more)*(1.-smoothstep(1.17,2.59,sqrt(dist)))
     if absf(evade)>absf(target):target=evade
     a.needs=minf(a.needs,.773)
   elif same>.53 or i>j:
    var yield0=smoothstep(gap,gap+.76,ahead)
    a.needs=minf(a.needs,lerpf(yield0,1.,smoothstep(gap-.167,gap+.259,absf(offset))))
  a.drift=left*clampf(target,-low,high)
  if a.idle>2.51 and separation.length_squared()>1.44:a.needs=maxf(a.needs,.48)
  if a.needs<.122:a.idle+=.086
  else:a.idle=.0

# Active travellers are always sampled on their original clock. The
# remaining routes use a time wheel, with immediate promotion on warps.
var crowd_epoch=0
var near_routes=[]
var away_routes=[]
var crowd_center=Vector3.INF
var refresh_crowd=.0
var crowd_time=.0
var close_routes=[]
var routes_frame=-1
func route_set(here:Vector3,dt:float):
 crowd_time+=dt
 refresh_crowd-=dt
 # At low FPS several fixed steps can precede one draw. Keep the player
 # collision neighbourhood, platform and walkers on the 60 Hz clock;
 # other routes already have 37–270 ms intervals and use last_route.
 var drawing=Engine.get_process_frames()
 var fixed=Engine.is_in_physics_frame()
 if fixed and drawing==routes_frame and refresh_crowd>.0 and dt<=.034 and here.distance_squared_to(crowd_center)<=36.:
  return close_routes
 routes_frame=drawing if fixed else -1
 if refresh_crowd<=.0 or here.distance_squared_to(crowd_center)>36. or dt>.11:
  crowd_center=here
  refresh_crowd=.42
  near_routes.clear()
  close_routes.clear()
  if away_routes.is_empty():
   for j in 17:away_routes.append([])
  else:
   for group in away_routes:group.clear()
  for a in attendants:
   if not a.has("label"):
    near_routes.append(a)
    close_routes.append(a)
    continue
   var gap=here-a.actor.position
   if gap.length_squared()<1296.:close_routes.append(a)
   if a.actor.visible or (gap.length_squared()<21400. and absf(gap.y)<13.) or dt>.11:
    near_routes.append(a)
    a.away=false
   else:
    away_routes[a.index%17].append(a)
    # Only footfall can change these four properties, and it visits
    # near_routes exclusively. Reset once when leaving that set.
    if a.get("away",false):continue
    a.away=true
    a.needs=1.
    a.flow=1.
    a.drift=Vector3.ZERO
    a.idle=.0
 return near_routes+away_routes[drawing%17 if fixed else crowd_epoch%17]

# The route and collider advance at the fixed physics rate. When several
# ticks precede one draw, only the final bone palette and suitcase reach
# can be seen. Keep the elapsed time and travelled distance of every tick.
var pending_skins=[]

func solve_traveller(a,elapsed:float,speed:float,gap:float,placed:bool):
 var actor=a.actor
 if gap<400. or not actor.distant.sample(actor,elapsed,speed,gap>2601.):
  actor.animate(elapsed,speed,false,false,.0)
 if a.bag:roll_case(a,placed)

func show_traveller(a):
 var elapsed:float=a.skin_time
 if elapsed<=.0:return
 a.skin_time=.0
 if not is_instance_valid(a.actor):return
 # A hit queued after the last physics step belongs to the next tick.
 # Never integrate that displacement from the rendering callback.
 var stagger:float=a.actor.stagger_time
 if stagger>.0:a.actor.stagger_time=.0
 solve_traveller(a,elapsed,a.skin_distance/elapsed,a.skin_gap,true)
 if stagger>.0:a.actor.stagger_time=stagger

func show_travellers():
 for a in pending_skins:show_traveller(a)
 pending_skins.clear()

func queue_traveller(a,elapsed:float,speed:float,gap:float):
 var prior:float=a.get("skin_time",.0)
 if prior<=.0:
  if pending_skins.is_empty():
   get_tree().process_frame.connect(show_travellers,CONNECT_ONE_SHOT)
  pending_skins.append(a)
  a.skin_distance=.0
 a.skin_distance+=speed*elapsed
 a.skin_time=prior+elapsed
 a.skin_gap=gap
 if a.bag:position_case(a.actor,a.bag,a.bag_side)

func traffic(dt:float):
 if not flight_crowd:
  super.traffic(dt)
  return
 crowd_epoch+=1
 var here=local()
 var due=route_set(here,dt)
 footfall(dt)
 var cam:Camera3D=g.cam
 var eye=cam.global_position-e.ORIGIN
 var rear=cam.global_basis.z
 var planes=cam.get_frustum()
 var on_platform=absf(here.x)<32. and absf(here.z)<96.
 # Synchronous scripts and manual simulations don't have a matching
 # drawing step. Keep their immediate pose and contact semantics.
 var batch=Engine.is_in_physics_frame() and dt>.0 and is_inside_tree()
 for a in due:
  if not a.has("label"):
   # Platform commuters still walk, yield and trigger doors. Their poses
   # are only needed inside the enclosed rail hall and its approaches.
   var pose=on_platform
   if not pose and here.distance_squared_to(a.actor.position)<22500.:
    # A player can turn back towards the glazed entrance.
    pose=g.cam.is_position_in_frustum(a.actor.global_position+Vector3.UP)
   move_guest(a,dt,false,pose)
   continue
  var actor=a.actor
  var elapsed_route=crowd_time-a.get("last_route",.0)
  a.last_route=crowd_time
  var delta0:Vector3=actor.position-here
  var gap=delta0.length_squared()
  var seen=absf(delta0.y)<5.64 and gap<17830.
  if seen!=actor.visible:
   actor.visible=seen
   if a.bag:a.bag.visible=seen
  a.stopped+=elapsed_route
  var interval=.27 if not seen else .085 if gap>2916. else .037 if gap>686. else .0
  if a.stopped<interval*(1.-a.first_sample):continue
  a.first_sample=.0
  var step0=a.stopped
  a.stopped=.0
  var speed=move_toward(a.pace,a.preferred*a.needs*a.flow,step0*(4.936 if a.needs<.75 else 1.407))
  a.pace=speed
  a.way=fposmod(a.way+step0*speed,a.loop)
  a.offset=a.offset.lerp(a.drift,1.-exp(-6.811*step0))
  # Most travellers spend many frames on one straight segment. Reuse
  # its endpoints for both tangent samples only when neither crosses
  # a corner (including the wrap point at the end of a loop).
  var route:PackedVector3Array=a.route
  var lengths:Array=a.lengths
  var way:float=a.way
  var n=mini(lengths.bsearch(way),lengths.size()-1)
  var start:float=.0 if n==0 else lengths[n-1]
  var end:float=lengths[n]
  var span=maxf(.001,end-start)
  var src=route[n]
  var dst=route[(n+1)%route.size()]
  var next=src.lerp(dst,(way-start)/span)
  if not seen and gap>21316. and a.collider.collision_layer==0:
   # Out of interaction range. Keep actual route position and gait,
   # defer the two tangent samples until the next visible approach.
   actor.position=next+a.offset
   a.last_free=a.way
   continue
  var facing:Vector3
  if way-.123>start and way+.49<end:
   facing=src.lerp(dst,(way+.49-start)/span)-src.lerp(dst,(way-.123-start)/span)
  else:
   facing=interpolate_guest(a,way+.49)-interpolate_guest(a,way-.123)
  actor.rotation.y=rotate_toward(actor.rotation.y,atan2(facing.x,facing.z),3.761*step0)
  next+=a.offset
  # Match the airport's existing off-camera pose wheel. Retain a 20 m
  # apron on both sides of the frustum for shadows, glass and floor
  # reflections. Recheck every motion sample even when the camera pivots.
  var posing=seen and (gap<324. or (crowd_epoch+a.index)%9==0)
  if seen and not posing and rear.dot(next-eye)<9.:
   var at=next+e.ORIGIN
   posing=planes.size()!=6 or (planes[2].distance_to(at)<=20. and planes[4].distance_to(at)<=20.)
  if posing:actor.move_torso(actor.basis.inverse()*(next-actor.position),step0,.0)
  position_guest(a,next)
  if not seen:continue
  if not posing:
   a.pose_wait=minf(.19,a.get('pose_wait',.0)+step0)
   if a.bag:position_case(actor,a.bag,a.bag_side)
   continue
  actor.set_deck(next.y,.0)
  var elapsed=step0+a.get("pose_wait",.0)
  a.pose_wait=.0
  if gap<42. or actor.social>0.:actor.observe(g.player.global_position,elapsed,gap<42.)
  if batch and gap>9. and elapsed>.0 and actor.stagger_time<=.0 and actor.flinch<=.0 and actor.stumble<=.0 and actor.social<=.0:
   queue_traveller(a,elapsed,speed,gap)
  else:
   # A reaction can begin between two catch-up ticks. Consume any queued
   # gait first and never defer the reaction's physical displacement.
   if a.get("skin_time",.0)>.0:show_traveller(a)
   solve_traveller(a,elapsed,speed,gap,false)
 handle_gates(here,dt)

func outlook():
 for s in [-1.,1.]:
  var pos0=Vector3(13.551*s,3.284,.0)
  box(pos0,Vector3(.313,8.053,54.),"526977",METAL)
  for j in range(-10,11):
   strip(pos0+Vector3(-s*.281,1.147,j*2.591),Vector3(.179,3.491,2.447),"90b5cb",.79)
  for j in range(-3,4):
   panel(pos0+Vector3(-s*.461,-.713,j*7.811),6.561,"香港國際機場","Hong Kong International Airport",-s*PI*.5,GOLD,.917,NAVY)
func airfield():
 sunbeam=daylight(true)
 if publish_surfaces:return
 reclaim=preload("res://scripts/baggage.gd").new()
 add_child(reclaim)
 reclaim.build(self)
 reclaim_two=preload("res://scripts/baggage.gd").new()
 add_child(reclaim_two)
 reclaim_two.fronts=[-18.,-8.,8.,18.]
 reclaim_two.position.x=-467.
 reclaim_two.build(self)
 reclaim_two.custom_aabb=AABB(Vector3(113.,h+LOWER,MID-20.),Vector3(24.,2.,40.))
 reclaim_two.visible=false

func field_materials():
 b.airside(field_images)
 field_images=[]
 if preparing:e.airport_cache.queue_models(self)
 preload("res://scripts/flights.gd").paint_atlas(b)

func field_fleet():
 apron=preload("res://scripts/flights.gd").new()
 add_child(apron)
 if preparing:
  subtasks.append_array(apron.assembly(b,true))
  subtasks.append(field_background)
 else:
  apron.assemble(b,true)
  field_background()

func field_background():
 # The airport scenery includes low-detail closed shells at T2 and midfield.
 for node in apron.get_children():
  if node is MeshInstance3D and node.mesh==b.model("apron_env"):terminal_props=node
 var background=Node3D.new()
 skyline=background
 apron.add_child(background)
 background.transform=Transform3D(Basis(Vector3.UP,apron.ROT),apron.WORLD).affine_inverse()

func skyline_row(j):
 var region=g.city.region
 for i in range(8,15):
  var key=j*63+i
  if not region.index.has(key):continue
  for kind in ["d","r","b"]:
   if kind=="d" and (j<24 or j>26 or i<9 or i>11):continue
   if not region.index[key].has(kind):continue
   g.city.static_mesh(region.PATH+kind+str(key)+".hkm",skyline,2,false)

func warm_apron_models():
 # Same bands as flights.update(). Only preload what the first apron
 # camera will request, one unique mesh at a time.
 var eye=apron.to_local(e.ORIGIN+p(176.,1.7,-19.))
 var seen={}
 for item in apron.planes:
  if item[0] in apron.jets:continue
  var node=item[0]
  var r=eye.distance_to(node.position+node.basis.z*31.)
  if r>=532.:continue
  var key=item[1]+("_0" if r<183. else "_1")
  if not seen.has(key):
   seen[key]=true
   subtasks.append(b.model.bind(key))

func airfield_sea():
 var sea=PlaneMesh.new()
 sea.size=Vector2(14000,14000)
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color("426676")
 sea.material=mat
 var mi=MeshInstance3D.new()
 mi.mesh=sea
 mi.position.y=-3.677
 apron.add_child(mi)
 apron.update(e.ORIGIN+p(176.,1.7,-19.),g.time,true)
func apron_view():
 if not kai_service.is_empty():
  if apron:apron.visible=false
  return
 if apron:
  # No sightline from the enclosed station into the airfield.
  var a=local()
  var pier_view=a.x< -150. and a.z>MID+38. and not below()
  apron.visible=not apm.active and (pier_view or (a.x> -260. and (a.x>18.8 or a.z>62. or a.z<B)))
  if apron.visible:
   var original=a.x> -250. and a.x<754. and a.z> -480. and not (a.x>130. and a.x<172. and a.z<MID-21.)
   if skyline:skyline.visible=original
   if terminal_props:terminal_props.visible=original and a.z<284.
   apron.update(g.cam.position,g.time)
func port_at(q:Vector3):
 if q.x<182. or q.x>750. or absf(q.z-MID)<20.79 or q.y<h-1.7:return []
 for lane in gangways:
  if absf(q.x-lane[0])>1.814:continue
  var run=lane[1]*(q.z-lane[2])
  if run>=-.2 and run<=lane[3]+.361:return lane
 return []
func height_at(q:Vector3)->float:
 if public_hall and public_hall.riding:return public_hall.shuttle.position.y
 if stands.cabin and stands.cabin.inside(q):return stands.cabin.level(q)
 if public_hall and public_hall.remote:return stands.cabin.position.y if not kai_service.is_empty() else -14.262
 if apm.active:return apm.FLOOR
 var lane=port_at(q)
 if not lane.is_empty():return h+.177-.632*maxf(.0,lane[1]*(q.z-lane[2]))/RUNS[lane[4]]
 if public_hall:
  var level0=public_hall.level(q)
  if is_finite(level0):return level0
 # The fixed T2 jetways project 18 m past the outer wall. Preserve
 # departures height all the way to the articulated section, both ways.
 if q.x>=-277. and q.x<=-258.9:
  for z in T2Pier.BAY:
   if absf(q.z-MID-z-4.75)<1.71:return h
 if q.x< -270.:
  var z2=q.z-MID
  if absf(q.x+408.)<2.02 and z2>=-21. and z2<=-5.:
   var sl=h+LOWER*(z2+21.)/16.
   if q.y>=sl-.23:return sl
  return h+LOWER if q.y<h-3.86 else h
 if q.x>753. or q.z<MID-49. or (q.x>112. and q.z<MID-21.):return h
 if on_sky(q):return sky_y(q.z)
 if q.x>=20.28:
  var z=q.z-MID
  for slot in [Vector2(94.,22.),Vector2(156.,3.2)]:
   if absf(q.x-slot.x)<2.02 and z>=slot.y and z<=slot.y+16.:
    var level=h+LOWER*(z-slot.y)/16.
    if q.y>level-.204:return level
  return h+LOWER if q.y<h-3.86 else h
 return super.height_at(q)
func fit(q:Vector3):
 if public_hall and public_hall.riding:
  var bus=public_hall.shuttle.transform
  return bus*(bus.affine_inverse()*q).clamp(Vector3(-5.61,.16,-1.37),Vector3(5.61,2.49,1.37))
 if public_hall and public_hall.remote:return stands.cabin.camera_fit(q,local())
 if stands.cabin and stands.cabin.inside(local()):return stands.cabin.camera_fit(q,local())
 if apm.active:return apm.fit(self,q)
 # Irradiance surveys build the base hall without the pier extensions.
 for id in extra_ports if local().x>2300. else stands.extensions+T2Pier.FLIGHTS.values():
  if not extra_ports.has(id):continue
  var tf=extra_ports[id]
  var at=tf.affine_inverse()*local()
  if absf(at.y)<1.25 and absf(at.x)<1.7 and at.z>=-18.15 and at.z<.1:
   var v=tf.affine_inverse()*q
   if stands.cabin and stands.current==id and at.z> -3.6:
    return stands.cabin.camera_fit(q,local())
   return tf*Vector3(clampf(v.x,-1.29,1.29),clampf(v.y,.16,2.54),clampf(v.z,-19.,-.07))
 var a=xy()
 if a.x>42. and a.x<108. and a.y>64. and a.y<126. and local().y>h+.35:
  return Vector3(q.x,clampf(q.y,local().y+.16,h+14.),minf(q.z,MID+127.7))
 if a.x< -270.:
  if absf(a.x+408.)<2.13 and a.y>=-21. and a.y<=-5.:
   return Vector3(clampf(q.x,-409.8,-406.2),clampf(q.y,local().y+.18,local().y+2.48),q.z)
  if below():return Vector3(clampf(q.x,-416.7,-277.3),clampf(q.y,h+LOWER+.16,h-1.91),clampf(q.z,MID-30.8,MID+30.8))
  if a.y>72. or (a.y>67. and a.x> -292.):
   var lo=-291.7 if minf(q.z-MID,a.y)<72. else -315.7
   return Vector3(clampf(q.x,lo,-277.3),clampf(q.y,h+.16,h+9.),clampf(q.z,MID+61.,MID+399.7))
  var edge=-425.98 if a.x< -417. or absf(a.y)<3.6 else -416.7
  return Vector3(clampf(q.x,edge,-277.3),clampf(q.y,h+.16,h+7.6),clampf(q.z,MID-69.8,MID+69.8))
 if a.x>2300.:return Satellite.fit(a,q,h,MID)
 if a.x>1700.:return Vector3(clampf(q.x,1706.15,1793.85),clampf(q.y,h+.16,h+8.),clampf(q.z,MID-356.7,MID+356.7))
 if a.y< -480.:return Vector3(clampf(q.x,211.2,350.8),clampf(q.y,h+.16,h+7.),clampf(q.z,MID-547.1,MID-510.2))
 if a.x>753.:return Vector3(minf(q.x,1264.),clampf(q.y,h+.16,h+8.),clampf(q.z,MID-170.,MID+170.))
 if a.y< -20.7 and a.x>=112. and a.x<190.:return Vector3(clampf(q.x,113.16,188.84),clampf(q.y,h+.16,h+8.),maxf(q.z,MID-404.8))
 var lane=port_at(local())
 if not lane.is_empty() and lane[1]*(q.z-lane[2])>-.1:
  var run=clampf(lane[1]*(q.z-lane[2]),-.08,lane[3]-.226)
  var floor0=h+.177-.632*run/RUNS[lane[4]]
  return Vector3(clampf(q.x,lane[0]-1.278,lane[0]+1.278),clampf(q.y,floor0+.16,floor0+2.13),lane[2]+lane[1]*run)
 if on_sky(local()) or on_sky(q) and local().y>h-.521:
  var center=sky_x(q.z)
  var span=21. if q.z>336. else 4.78 if q.z<98. or q.z>294. else 9.06
  if q.z<57.16:return Vector3(q.x,clampf(q.y,h+.17,h+6.8),q.z)
  # The camera climbs with the player, not with the far end of its boom.
  return Vector3(clampf(q.x,center-span,center+span),clampf(q.y,sky_y(q.z)+.163,sky_y(q.z)+4.96),minf(q.z,377.62))
 if a.x>20.4 and a.x<32. and absf(a.y)>2.58:
  return Vector3(maxf(q.x,20.63),clampf(q.y,h+.16,h+6.1),q.z)
 if q.x>19.72 and (absf(q.z-MID)<3. or local().x>20.37):
  if below():
   return Vector3(clampf(q.x,84.4,165.6),clampf(q.y,h+LOWER+.148,h-.89),clampf(q.z,MID+.66,MID+43.8))
  var bound=2.34 if q.x<32. else 47.73 if q.x<124. else 20.735
  if q.x>590.:bound=41.81
  return Vector3(minf(q.x,1253.67),clampf(q.y,minf(h,local().y)+.147,h+(3.767 if q.x<32. else 7.971)),clampf(q.z,MID-bound,MID+(127.72 if q.x>=32. and q.x<124. else bound)))
 return super.fit(q)
func at_platform():
 return not apm.active and absf(local().x)<19.71 and super.at_platform()
func at_surface():
 return not apm.active and absf(local().x)<19.71 and super.at_surface()
func t2_service(q):
 if absf(q.x+408.)<2.04 and q.y>=-21. and q.y<=-5.:return "t2steps"
 if q.distance_to(Vector2(-408.,16.55))<2.13:return "t2lift"
 if not below():
  if q.x< -416.95:return "t2kerb"
  if q.distance_to(Vector2(-408.,-23.))<2.25:return "t2steps"
  if q.distance_to(Vector2(-408.,-3.))<2.4:return "t2guard"
  if q.x< -400.:return "t2land"
  return ""
 if q.distance_to(Vector2(-284.,-3.52))<2.6:return "t2rail"
 if q.x> -314.:return "t2entry" if absf(q.x+309.)<4.2 else "t2entryguide"
 for z in [-18.,-8.,8.,18.]:
  if absf(q.x+342.)<9. and absf(absf(q.y-z)-2.22)<.79:return "t2collect"
 if q.x> -369.:return "t2customsguide" if q.x< -363. and absf(q.y)<8. else "t2bags"
 if q.x>=-376. and absf(q.y)<8.:return "t2channel"
 if q.distance_to(Vector2(-408.,-3.15))<2.06:return "t2steps"
 if q.x< -387. and absf(q.y)<5.:return "t2express"
 return "t2meet"
func terminal_zone():
 if trip.active:return "airborne"
 if public_hall and public_hall.riding:return "bus_seat"
 if stands.cabin and stands.cabin.inside(local()):
  # Widebody 3-4-3 cabins have window seats left of the old 3.37 threshold.
  if (stands.cabin.inverse*local()).x>(3.37 if not stands.cabin.is_widebody() else 2.0):return "takeoff"
  if not public_hall.remote:return "jetway"
 if not kai_service.is_empty() and public_hall.remote:return public_hall.zone(xy())
 if not apm.active and not public_hall.remote:
  var nearby=stands.nearby(self)
  if nearby!="":return "scan"+nearby
 if t2_here():
  var service2=t2_service(xy())
  if service2!="":return service2
 if public_hall and not apm.active and not t2_here():
  var service=public_hall.zone(xy())
  if service!="":return service
  if in_scanner():return "control"
 var extra=new_zone()
 if extra!="":return extra
 var a=local()
 var z=a.z-MID
 if on_sky(a):return "sky"
 if not port_at(a).is_empty():return "gate"
 if a.x<20.32:return "station"
 if below():return arrival_zone()
 if a.x<32.:return "bridge"
 if a.x<96.:return "check"
 if a.x<121.:return "control" if absf(z)<9.12 or absf(z-64.)<6. else "check"
 if a.x<124.:return "retail"
 if absf(a.x-160.4)<4.72 and z>8. and z<14.:return "coffee"
 if a.x<155.:
  if z>4. and absf(a.x-137.)<5.82:return "sky_entry"
  if a.x>126.7 and a.x<139.1 and z< -5.1 and z> -19.4:return "store"
  if z< -5. and a.x>=139.4:return "east"
  return "retail"
 if a.x>200.28 and a.x<215.71 and absf(z)>10.76:return "wc"
 return "gate"
func label()->String:
 if trip.active:return ("机外跟拍" if trip.seats.seated else "回到座位")+"    ·    "+traveller()[1]
 if not kai_service.is_empty() and terminal_zone()=="jetway" and (stands.cabin.inverse*local()).z<15.:return "沿廊桥前行    "+traveller()[4]
 if terminal_zone()=="jetway":return "进入客舱    "+traveller()[1]
 if terminal_zone()=="takeoff":return "入座起飞    ·    "+(traveller()[2] if not kai_service.is_empty() or traveller()[6]=="KAI" else "维港观光往返")
 if carts.active!="":return "电瓶车    "+str(roundi(absf(carts.speed)*3.6))+" km/h    ·    F 下车"
 var k=terminal_zone()
 match k:
  "t2steps":return "沿楼梯往返抵港与离港大堂"
  "t2guard","t2land":return "查看二号客运大楼楼层指引"
  "northlift":return "升降机    ↓    L6 离港检查" if local().y>h+3. else "升降机    ↑    L7 值机"
  "express":return "查看离港航班"
  "t2lift":return "升降机    ↑    离港大堂" if below() else "升降机    ↓    抵港大堂"
  "t2kerb":return "巴士落客区   ·   正门直行往 T1 和机坪"
  "t2rail":return "升降机    ↓    捷运月台"
  "t2entryguide":return "查看入境检查指引"
  "t2entry":return "查验入境证件" if not entry_ok else "查看行李带"
  "t2bags":return "查看行李带指引"
  "t2collect":return "已领取行李" if case_two else "领取托运行李"
  "t2customsguide":return "查看海关通道指引"
  "t2channel":return "红通道   有物品申报" if xy().y>0 else "绿通道   无物品申报"
  "t2meet":return "查看接机大堂指引"
  "t2express":return "前往机场快线    /    T1"
  "dining":return "查看美食广场菜单"
  "shops":return "查看商店指南"
  "t2meal":return "点餐    美食广场"
  "refresh":return "饮水及充电"
  "lounge":return "贵宾室登记"
  "buffet":return "领取自助餐饮"
  "remote_return":return "乘接驳巴士返回候车厅"
  "remote_cabin":return "沿登机梯前往舱门"
  "remote_door":return "进入客舱    "+traveller()[1]
  "bus_seat":
   if public_hall.bus_time<=0.:return "下车"
   return "松手" if public_hall.gripping else "扶稳"
  "foodcourt":return "查看茶餐厅菜单"
  "meal":return "领取茶餐"
  "t1bag":return "自助托运行李"
  "station":return "进入 T1 离港大堂" if at_surface() else super.label()
  "apm":return apm.label(self)
  "transfer":return "经连接通道前往 "+("T1" if t2_here() else "T2")
  "train":return "升降机    ↓    L1  旅客捷运系统"
  "bus_down":return "升降机    ↓    L4  旅客专车"
  "bus_lift":return "升降机    ↑    L6  东大堂"
  "belts":return "查看行李带指引"
  "immigration":return "查看抵港指引"
  "claim":return "领取行李"
  "customs":return "前往红通道" if local().z-MID>21.6 else "前往绿通道"
  "arrival_info":return "问询机场快线与接驳交通"
  "welcome":return "查看接机大厅指引"
  "sky","sky_entry":return "查看天际走廊指引"
  "bridge":return "进入 T1 离港大堂" if absf(xy().y)<2.6 else "查看客运大楼指引"
  "check":return "查看值机区指引" if not valid_counter() else ("重新值机    " if ticket>=0 else "办理登机    ")+schedule[flight_pick][1]+"   "+schedule[flight_pick][3]
  "bag":return "已托运 1 件" if bag_accepted else "自助托运行李"
  "control":return "核验登机牌"
  "store":
   if t2_here():return "选购旅行杂志" if absf(xy().y)>=36. and absf(xy().y)<48. else "选购护肤套装" if absf(xy().y)<36. else "选购免税礼物"
   return "选购免税礼物"
  "coffee":return "点一杯拿铁"
  "wc":return "使用洗手间"
  "retail","gate","east","bus","concourse":return "查看登机牌与航班" if ticket>=0 else "查看离港航班"
 var code=k.trim_prefix("scan")
 if not day_picks.has(code):return "暂无排班    查看离港航班"
 var row=schedule[day_picks[code]]
 return code+"    "+row[1]+("    乘车至 R"+row[4] if int(code)>=511 else "    进入客舱")
func hints()->String:
 if trip.active:return "鼠标环视   V 视角   H 隐藏界面   空格 下一阶段   Q 返回"
 if terminal_zone()=="jetway":return "直接向前走入客舱    ·    可步行通过廊桥"
 if not kai_service.is_empty() and public_hall.riding:return "WASD 走动   E 扶稳 / 松手    空格 跳过" if public_hall.bus_time>0. else "E 下车登梯"
 if not kai_service.is_empty() and public_hall.remote and terminal_zone()!="takeoff":return "沿客梯上行    ·    平台 E 进舱    ·    Q 返回启德"
 if not kai_service.is_empty() and terminal_zone()=="jetway":return "沿廊桥直行，尽头左转进舱    ·    Q 返回启德"
 if not kai_service.is_empty():return "E 入座起飞    ·    Q 返回启德登机口"
 if terminal_zone()=="takeoff":return "E 就近入座起飞    ·    飞行中 WASD 换座    ·    Q 返回 T1"
 if carts.active!="":return "W/S 加减速    A/D 转向    F 下车"
 if carts.nearby()!="":return "F  驾驶机场电瓶车"
 var k=terminal_zone()
 if k=="remote_return":return "E 乘车返回    ·    向前登梯    ·    后退步行回机坪"
 if k=="remote_cabin":return "登梯后 E 进舱    ·    Q 返回 T1"
 if k=="remote_door":return "E 进舱    ·    可原路返回"
 if k=="t2kerb":return "E 走出正门    ·    过斑马线往 T1    ·    左转往 511 – 525" if absf(xy().y)<1.85 else "沿路缘到中央斑马线    ·    Q 返回 T2 门外"
 if k=="bus_seat":return "WASD 走动    ·    E 扶稳 / 松手    ·    空格 跳过" if public_hall.bus_time>0. else "E 下车"
 if k.begins_with("scan"):
  var code=k.trim_prefix("scan")
  if not day_picks.has(code):return "F 选航班    ·    F3 直达"
  return "E 上接驳巴士    ·    F 选航班" if int(code)>=511 else "廊桥可直接走入    ·    F 选航班"
 if k=="apm":return apm.hint(self)
 if k=="transfer":return "E  前往另一座客运大楼    ·    F  离港航班"
 if k=="train":return "E  下楼    ·    月台可选择终点    ·    Q  离开机场"
 if k=="bag":return "E  自助托运    ·    F  离港航班" if ticket>=0 else "请先值机    ·    F  离港航班"
 if k=="check":
  var row=schedule[flight_pick]
  return "F  航班表    ·    "+row[9]+"   "+row[7]+" 区    ·    E  值机    ·    Q  离开"
 if k=="station":
  if at_surface():return "E 前往 T1 离港大堂    ·    Q 回到街面"
  if local().z>31. and local().z<42.:return "大堂东侧通道 → 一号客运大楼    ·    M  线路"
  return super.hints()
 if k in ["sky","sky_entry"]:return "沿楼梯往上到 L9 观景走廊    ·    原路返回 24 号口" if local().z<98. else "L9 天际走廊    ·    13 – 21 卫星客运廊    /    24 一号客运大楼"
 if below() and t2_here():return "入境检查  →  行李认领  →  海关  →  接机区    ·    F3 快速前往"
 if below():return "L5    入境检查  →  行李认领  →  海关  →  接机大厅 A    ·    Q  回街上"

 if ticket>=0:return "已值机    ·    F3 本班机登机口    ·    Q 离开"
 return "F 选航班    ·    F3 本班机登机口    ·    值机可选"
func express_arrival():
 if net.waiting:return
 net.clear_path()
 land(Vector2(38.,0.),h,-PI*.5)
 g.fade_in(.16)
 g.notice("T1 离港大堂    ·    F 选择航班    /    左侧通往 T2")
func enter_cabin():
 var c=stands.cabin
 var seat=c.transform*Vector3(c.entry_x(),0,17.)
 land(Vector2(seat.x,seat.z-MID),c.level(seat),c.transform.basis.get_euler().y+PI)
 g.notice(traveller()[1]+"   "+traveller()[3]+"    ·    E 入座起飞    ·    Q 返回 "+("T1" if kai_service.is_empty() else "启德"))
func interact():
 if carts.active!="":return
 var k=terminal_zone()
 if k in ["jetway","remote_door"]:
  if k=="jetway" and not kai_service.is_empty() and (stands.cabin.inverse*local()).z<15.:
   g.notice("沿廊桥直行，到尽头左转进舱")
   return
  enter_cabin()
  return
 if k=="takeoff":
  trip.start(self)
  return
 if k=="station" and at_surface():
  express_arrival()
  return
 if k=="station":
  super.interact()
  return
 match k:
  "northlift":land(Vector2(50.,112.5),h if local().y>h+3. else h+6.56,PI)
  "foodcourt":g.notice("菠萝油 $26    云吞面 $58    冻奶茶 $24    ·    到柜台取餐")
  "express":selector.open(g,self)
  "t2lift":land(Vector2(-408.,16.74),h if below() else h+LOWER,PI)
  "t2rail":apm.enter(self,1,2)
  "t2entryguide":g.notice("沿中央通道前往入境柜台，靠近后按 E")
  "t2entry":
   if absf(xy().x+309.)>4.2:
    g.notice("请到入境检查柜台办理入境手续")
    return
   entry_ok=true
   g.sound.cue("ticket")
   g.notice("已通过入境检查    行李认领 01 – 04")
  "t2collect":
   if not entry_ok:g.notice("请先到入境检查柜台查验证件")
   elif case_two:g.notice("已领取行李")
   else:
    case_two=true
    g.sound.cue("ticket")
    g.notice("已取回行李    请选择红通道或绿通道")
  "t2customsguide":g.notice("有物品申报请走红通道，无申报物品请走绿通道")
  "t2channel":
   if not entry_ok:g.notice("请先办理入境手续")
   elif not case_two:g.notice("请先到行李带领取托运行李")
   else:
    channel_two="红" if xy().y>0 else "绿"
    g.notice("已通过"+channel_two+"通道    前方为接机区与机场快线")
  "t2express":land(Vector2(14.,.0),h,PI*.5)
  "t2steps","t2guard","t2land":g.notice("面向值机区    左侧楼梯或右侧升降机可往返抵港层")
  "t2meet":g.notice("中央通道可前往机场快线    两侧设有等候座椅")
  "t2bags":g.notice("靠近行李带长边按 E 提取行李    海关设在接机区前")
  "t2kerb":
   if absf(xy().y)<1.85:t2_exit()
   else:g.notice("从中央斑马线步行至 T1    ·    沿青色步道往 511 – 525")
  "dining":g.notice("港式茶餐厅    ·    粥面家    ·    烘焙坊    靠近柜台按 E 点餐")
  "shops":g.notice("咖啡    ·    美妆    ·    书报    ·    免税店    进店按 E 选购")
  "t2meal":
   var dish=["菠萝油和冻奶茶","云吞面","蛋挞和咖啡"][clampi(roundi((absf(xy().y)-32.)/12.),0,2)]
   g.sound.cue("ticket")
   public_hall.meal=true
   g.notice("已取餐    "+dish)
  "remote_return":public_hall.ride(true)
  "remote_cabin":g.notice(traveller()[1]+"    沿客梯上行，到平台后按 E 进入客舱")
  "bus_seat":public_hall.leave_bus()
  "refresh","lounge","meal","t1bag","buffet":public_hall.act(k)
  "apm":apm.interact(self)
  "transfer":
   if t2_here():land(Vector2(38.,-12.),h,-PI*.5)
   else:land(Vector2(-395.,0.),h,-PI*.5)
  "train":
   var from_stop=lift_at()
   var destination=goal_station()
   if from_stop==2 and destination==2:destination=1
   apm.enter(self,from_stop,destination)
  "bus_down":land(Vector2(281.,-518.),h,0.)
  "bus_lift":land(Vector2(167.,8.),h,PI)
  "belts":g.notice("靠近行李带长边按 E 领取行李")
  "immigration":g.notice("抵港    通过入境大堂后前往 5–8 号行李带")
  "claim":
   if claimed:
    g.notice("已领取本次行李")
    return
   claimed=true
   g.sound.cue("ticket")
   g.notice("已领取行李    前方为海关红绿通道")
  "customs":
   customs="红" if local().z-MID>21.6 else "绿"
   g.notice("已选择"+customs+"通道    前往接机大堂 A")
  "arrival_info":g.notice("上楼后直行至机场快线，或按 F3 选择巴士落客区")
  "welcome":g.notice("欢迎来到香港    接机区北侧楼梯返回离港层及机场快线")
  "sky","sky_entry":g.notice("24 号口旁上楼    ·    沿天际走廊到另一端下楼，前往卫星客运廊")
  "bridge":
   if absf(xy().y)<2.6:express_arrival()
   else:g.notice("直行办理登机    ·    穿过离港检查后前往登机口")
  "check":
   if not valid_counter():
    var info=schedule[flight_pick]
    g.notice("请到 "+info[9]+"  "+info[7]+" 区办理 "+info[1]+"    ·    F 重新选航班")
    return
   ticket=flight_pick
   screened=false
   passed=false
   g.sound.cue("ticket")
   var r=schedule[ticket]
   g.notice("已值机    "+r[1]+"   "+r[3]+"    "+r[0]+"    "+r[4]+" 号登机口",4.)
  "bag":drop_bag()
  "control":
   if not in_scanner():
    g.notice("请到安检通道中央核验")
    return
   if ticket>=0 and (t2_here() or schedule[ticket][9]=="T1"):
    screened=true
    g.sound.cue("ticket")
    g.notice("核验通过    前往 "+schedule[ticket][4]+" 号登机口")
   else:g.notice("无需值机    ·    F3 可直接前往登机口")
  "store","coffee":
   if t2_here():
    var shop=clampi(int((absf(xy().y)-12.)/12.),0,3)
    souvenirs|=1<< (shop+2)
    g.sound.cue("ticket")
    g.notice("已取货    "+["热拿铁","旅行护肤套装","香港旅行杂志","免税礼盒"][shop])
    return
   if k=="coffee" and xy().distance_to(Vector2(160.4,12.36))>2.85:
    g.notice("请到店内柜台取货")
    return
   souvenirs|=1 if k=="store" else 2
   g.sound.cue("ticket")
   g.notice("已取货    旅行礼盒" if k=="store" else "已取餐    热拿铁")
  "wc":g.notice("已洗手")
  "retail","gate","east","bus","concourse":
   if ticket<0:selector.open(g,self)
   else:
    var r=schedule[ticket]
    g.notice(r[1]+"   "+r[3]+"   "+r[0]+"   "+r[4]+" 号口   "+r[6])
  _:
   if not k.begins_with("scan"):return
   var code=k.trim_prefix("scan")
   if not day_picks.has(code):
    selector.open(g,self)
    return
   var idx=day_picks[code]
   if idx!=flight_pick:choose(idx)
   passed=true
   g.sound.cue("ticket")
   if int(code)>=511:
    public_hall.bus_trip(code)
    return
   stands.board(self,code)
   if stands.cabin:enter_cabin()
func action():
 if stands.cabin and stands.cabin.inside(local()):
  public_hall.reset_bus()
  stands.prepare(self)
  passed=false
  land(Vector2(151.,0.),h,PI)
  return
 if public_hall and (public_hall.riding or public_hall.remote):
  public_hall.reset_bus()
  land(Vector2(151.,0.),h,PI)
  return
 if apm.active:
  if apm.on_board:apm.request_exit=true
  elif apm.station==0:apm.dest=2
  else:apm.leave(self)
  return
 if t2_here() and not below() and not net.waiting:
  t2_exit()
 elif landside>=0 and terminal_zone()!="station" and not net.waiting:
  # Keep the chosen flight on the outside apron for Q as well as walking.
  t1_exit(landside)
  g.notice("一号客运大楼  ·  "+"ABC"[landside]+" 门  /  机场快线")
 else:super.action()
func use():
 if public_hall and (public_hall.riding or public_hall.remote):return
 if terminal_zone()=="takeoff":return
 if terminal_zone().begins_with("scan"):
  selector.open(g,self)
  return
 if carts.toggle():return
 if terminal_zone()=="station":
  super.use()
  return
 if apm.active:apm.use(self)
 elif terminal_zone() in ["bag","check","express","bridge","transfer","gate","retail","control","east","concourse","bus"]:selector.open(g,self)
 else:interact()
func t1_exit(door:int):
 road_exit(Vector3(-308.1,.08,preload("res://scripts/flights.gd").CURB_Z[door]),PI*.5)

func t2_exit():
 road_exit(Vector3(-363.,.08,25.93),-PI*.5)

func road_exit(point:Vector3,heading:float):
 var field=g.city.airport
 if not is_instance_valid(field):
  g.city.air_traffic(preload("res://scripts/flights.gd").WORLD,g.time,true)
  field=g.city.airport
 g.airport_menu.remember(self)
 field.ground_routes.select(traveller())
 e.back_position=field.to_global(point)
 e.back_yaw=wrapf(field.ROT+heading,-PI,PI)
 e.back_pitch=-.066
 net.clear_path()
 e.leave()
 g.player.reset_physics_interpolation()
 g.city.update_area(g.player.position,true)
 g.scenery.spread(g.player.position,true)
 g.atlas.set_point(Vector2(g.player.position.x,g.player.position.z),g.point_way,true)
 g.notice(field.ground_routes.direction_hint() if point.z> -510. else "越过斑马线向右，沿青色步道返回 T2 / T1",4.)

func walk_out():
 if apm.active or not public_hall or public_hall.riding or carts.active!="" or not g.grounded:return false
 var pos=xy()
 if public_hall.remote:
  if local().z> -522.15 and absf(pos.x-public_hall.destination)<4.:
   road_exit(Vector3(public_hall.destination,.08,-520.),PI)
   return true
  return false
 if absf(local().y-h)>.25 or g.motion.x>=-.05:return false
 if pos.x< -423. and absf(pos.y)<1.85:
  t2_exit()
  return true
 if pos.x<28.1 and pos.x>24.:
  for j in 4:
   if absf(pos.y-public_hall.DOORS[j])<2.:
    var door=[0,1,1,2][j]
    t1_exit(door)
    return true
 return false

var warm_index=-1
var warm_type=-1
func tick(dt:float):
 if trip.active:
  detail=trip.phase+"   /   "+trip.flight_no
  trip.advance(dt)
  return
 if not kai_service.is_empty():
  detail=kai_service[1]+"    /    香港国际   HKG"
  if public_hall.riding:
   public_hall.advance(dt)
   detail="啟德   /   接駁巴士   "+kai_service[4]
  elif not stands.cabin.inside(local()):
   var v=stands.cabin.inverse*local()
   if not public_hall.remote or absf(v.x)>6. or v.z< -8. or v.z>18.:return_kai()
  return
 if walk_out():return
 if flight_pick!=warm_index:
  warm_index=flight_pick
  warm_type=stands.model_id(schedule[flight_pick])
 if warm_type>=0:
  if stands.Cabin.warm_aircraft(b,warm_type):warm_type=-1
 elif not stands.cabin and not apm.active and int(traveller()[4])>=511:
  var coach=gate_at.get(traveller()[4],Vector2.INF)
  if coach.distance_squared_to(xy())<11664.:
   e.prepare_gate(traveller(),"remote",stands.remote_tf(self),stands.model_id(traveller()))
  elif e.staged_cabin:e.release_staged()
 elif not stands.current.is_empty() and not stands.cabin and not apm.active:
  # The active jet and bridge are already assigned. Keep the cap and
  # its collision intact until the usual gate sensor opens the bridge.
  var gate_tf=stands.exits[stands.current]
  if gate_tf.origin.distance_squared_to(local())<11664.:
   e.prepare_gate(traveller(),stands.current,gate_tf,stands.dock_type)
  elif e.staged_cabin:e.release_staged()
 carts.recover(dt)
 if passed:stands.tick(self)
 move_bag(dt)
 if public_hall:public_hall.advance(dt)
 if apron:apron.ops.advance(self,dt)
 if apm.active:
  apm.tick(self,dt)
  if apron:apron.visible=false
  return
 if boards:boards.tick(g.time,flight_pick)
 if lcds:lcds.update()
 var k=terminal_zone()
 # Jetbridges are walk-in. Approaching an active gate aligns its bridge and
 # opens the doorway without asking for E at the counter; walking through
 # the cab never recentres the player. Only E requests a jump to L1.
 if k.begins_with("scan"):
  var auto_code=k.trim_prefix("scan")
  if int(auto_code)<511 and day_picks.has(auto_code):
   if auto_gate!=auto_code or not is_instance_valid(stands.cabin):
    var auto_idx=day_picks[auto_code]
    if auto_idx!=flight_pick:choose(auto_idx)
    passed=true
    auto_gate=auto_code
    stands.board(self,auto_code)
    g.notice("廊桥已对接    "+traveller()[1]+"    沿廊桥直接走入客舱",3.)
 if k=="station":
  if at_surface() and local().z>END-1.16 and g.motion.z>.377 and not net.waiting:
   express_arrival()
   return
  super.tick(dt)
  if e.current!=7:return
  if local().x>=14.6 and local().z>33.5:detail="一号客运大楼   →   Departures"
 else:
  total+=dt
  belt(dt)
  traffic(dt)
  var x=local().x
  detail="一号客运大楼    /    "+("离港大堂" if x<96. else "离港检查" if x<121. else "购物及餐饮" if x<155. else "登机口   25 – 34" if x<590. else "西大堂    41  /  60")
  if k=="east":detail="一号客运大楼    /    东大堂与中央客运廊"
  if below():
   detail="一号客运大楼    /    L5    "+("入境大堂" if x>142. else "行李认领" if x>112. else "海关" if x>102. else "接机大堂 A")
  if k=="sky":detail="天际走廊   /   "+("L9    Sky Bridge" if local().z>=98. else "24     ↑    L9")
  if k=="sky" and local().z>294.:detail="L5    卫星客运廊    /    13 – 21" if local().z>335. else "↓    卫星客运廊    /    Satellite Concourse"
  if t2_here():detail="二号客运大楼    /    "+("智能值机   P – W" if x< -332. else "登机口 301 – 304" if xy().y>72. else "301 – 304 步行    /    305 – 352 乘捷运")
  if k in ["dining","t2meal"]:detail="二号客运大楼    /    美食广场"
  elif t2_here() and k in ["shops","store","coffee"]:detail="二号客运大楼    /    商店街"
  elif t2_here() and below():detail="T2 抵港大堂    /    "+("入境检查" if x> -314. else "行李认领" if x> -369. else "海关" if x> -376. else "接机大堂")
  elif k=="t2kerb":detail="二号客运大楼    /    巴士落客区"
  elif x>2300.:detail="T2 卫星廊    /    305 – 352"
  elif x>1700.:detail="T1 中场客运廊    /    201 – 230"
  elif xy().y< -480.:detail="L4   旅客专车    /    511 – 525"
  elif xy().y< -21. and x>130. and x<172.:detail="东大堂    /    1 – 12"
  elif xy().y>=94. and x<88. and local().y>h+6.15:detail="L7   北翼    /    共用值机"
  elif xy().y>=94. and x<106. and local().y>h+8.95:detail="L8   北翼    /    港式茶餐厅"
  elif x>590.:detail="西大堂    /    40 – 71"
  if public_hall and public_hall.riding:detail="远机位接驳    /    "+("返回候车厅" if public_hall.returning else traveller()[1])
  elif public_hall and public_hall.remote:detail="远机位    /    "+traveller()[3]
  elif stands.cabin and stands.cabin.inside(local()):detail=traveller()[1]+"    /    "+traveller()[3]
  if k=="control" and ticket>=0 and not screened and (t2_here() or schedule[ticket][9]=="T1") and in_scanner() and (x>=112.2 or x<= -270.):
   screened=true
   g.sound.cue("ticket")
   g.notice("核验通过    前往 "+schedule[ticket][4]+" 号登机口")
  if zone_name!=k:
   if k=="check":e.last_visited[str(772085062)]=true
   if k=="claim":g.notice("行李带 5–8    E  领取行李")
   if k=="welcome":g.notice("欢迎来到香港    走上楼梯返回离港层")
   if k=="check":g.notice("离港大堂    F  切换航班    E  办理登机")
   if k=="control" and ticket<0:g.notice("可直接前往登机口    ·    F3 选择本班机登机口")
 zone_name=k
 if reclaim:reclaim.tick(dt,local())
 if reclaim_two:reclaim_two.tick(dt,local()-reclaim_two.position)
 apron_view()

func coffee_shop(s:float):
 var at=p(160.4,0.,17.98)
 block(at+Vector3.UP*2.33,Vector3(9.31,4.682,3.663),"59392c",WOOD)
 panel(at+Vector3(0,3.891,-1.967),9.269,"咖啡   &   烘焙","PACIFIC COFFEE",PI,GOLD,1.12,"432e29")
 for i in 3:
  var pos=at+Vector3((i-1)*2.976,2.48,-1.941)
  box(pos,Vector3(2.81,1.639,.113),BLACK,PANEL)
  text3(["ESPRESSO    38","LATTE    42","TEA    32"][i],pos+Vector3(0,0,-.071),.226,PAPER,PI,2.715)
  strip(pos+Vector3(.0,.742,-.083),Vector3(2.622,.06,.06),"ffda85",2.34)
  lamp(pos+Vector3(0,.6,-1.53),"ffdfac",1.6,4.71)
 block(at+Vector3(.0,.588,-4.411),Vector3(8.21,1.176,1.14),"78482f",WOOD)
 box(at+Vector3(.0,1.214,-4.411),Vector3(8.309,.066,1.232),IVORY,MARBLE)
 for i in 7:post(at+Vector3(-3.146+i*.183,1.372,-4.464),.068,.247,WHITE)
 person("wan",at+Vector3(0.,.0,-2.747),PI)

func baggage_cart(at:Vector3,yaw:float):
 var t=Basis(Vector3.UP,yaw)
 for sign0 in [-1.,1.]:
  var pos=at+t*Vector3(sign0*.246,.0,.0)
  rod(pos+t*Vector3(.0,.178,-.237),pos+t*Vector3(.0,1.003,-.463),.024,SILVER)
  rod(pos+t*Vector3(.0,.168,-.394),pos+t*Vector3(.0,.168,.511),.028,SILVER)
  for d in [-.35,.412]:
   var foot=pos+t*Vector3(.0,.079,d)
   rod(foot-.026*t.x,foot+.026*t.x,.075,"272c31",BASIC)
   rod(foot-.032*t.x,foot+.032*t.x,.036,SILVER)
  box(pos+t*Vector3(.0,.758,-.195),Vector3(.037,.267,.417),"6e8496",METAL,yaw)
 for j in range(-3,4):
  box(at+t*Vector3(.066*j,.198,.006),Vector3(.034,.026,1.044),SILVER,METAL,yaw)
 var tray=at+t*Vector3(.0,.635,-.208)
 box(tray,Vector3(.515,.048,.419),SILVER,METAL,yaw)
 box(tray+t*Vector3(.0,.115,.212),Vector3(.537,.247,.024),"172e5d",PANEL,yaw)
 for j in range(8):
  box(tray+t*Vector3(.0,.029*j,-.209),Vector3(.506,.009,.014),SILVER,METAL,yaw)
 rod(at+t*Vector3(-.317,1.012,-.471),at+t*Vector3(.317,1.012,-.471),.036,"283642")
func finish_arrivals():
 for z in [1.51,41.984]:
  for x in [111.,139.]:
   for k in range(5):baggage_cart(arr(x+.649*k,.0,z),.0 if z<2. else PI)
   lamp(arr(x+1.34,3.93,z),"ffddbe",2.144,6.441)
 for i in 4:
  var z=[5.93,14.193,29.31,37.66][i]
  for side in [-1.,1.]:
   var x=125.+side*6.9
   strip(arr(x,5.197,z),Vector3(4.351,.082,.267),"fff4df",3.772)
   lamp(arr(x,4.478,z),"fff2d7",2.133,6.41,false,.181)
   var pz=z+side*2.714
   if i!=1 and pz<40.:
    person(["lei","lin","chi","wan"][i],arr(x,.0,pz),PI if side>0 else .0)
    baggage_cart(arr(x+.914,.0,pz),-side*.343)
 for z in [7.,13.,30.,36.]:
  for x in [100.4,147.2]:
   strip(arr(x,4.904,z),Vector3(.213,.143,5.975),"ffd5a4",2.716)
   plant(arr(x,.0,z),1.331)
func terminal_dressing():
 for s in [-1.,1.]:
  for k in [0,1,2,3,4]:
   baggage_cart(p(35.+.473*k,.0,s*18.5),-PI*.5)
  for z in [7.97,24.,40.]:
   var v=z*s
   plant(p(48.14,.0,v+3.337*s),1.431)
   for j in range(3):
    baggage_cart(p((97.42 if s>0. else 94.65)+.751*j,.0,v-s*1.822),-.571*s)
   lamp(p(49.,6.5,v),"ffead1",2.484,9.992,false,.223)
  for x in [200.39,215.63]:
   for j in range(16):
    box(p(x,2.118,(11.773+j*.263)*s),Vector3(.112,4.013,.171),"7e5c43",WOOD)
   strip(p(x,3.98,s*13.79),Vector3(.161,.077,4.441),"ffe1b7",2.543)
  # Back of each service core carries an illuminated wayfinding strip.
  for j in range(56):
   box(p(200.875+j*.257,2.102,16.54*s),Vector3(.093,4.084,.108),"927558",WOOD)
  strip(p(208.,3.955,16.604*s),Vector3(14.72,.052,.092),"ffd39f",2.54)
  for x in [192.,227.4,278.8,296.,315.]:
   if s<.0 and x==192.:continue
   if s>.0 and x==315.:continue
   for c in [-1.,1.]:
    var p0=p(x+c*.81,.0,18.37*s)
    post(p0+Vector3.UP*.503,.082,.997,"394146")
    post(p0+Vector3.UP*.05,.373,.099,SILVER)
    post(p0+Vector3.UP*1.022,.621,.102,"927456",WOOD)
    post(p0+Vector3.UP*1.084,.612,.037,"ccae79",WOOD)
    for sign0 in [-1.,1.]:
     var stool=p0+Vector3(.573*sign0,.0,-s*.579)
     post(stool+Vector3.UP*.354,.044,.707,SILVER)
     post(stool+Vector3.UP*.039,.226,.073,BLACK)
     post(stool+Vector3.UP*.711,.223,.121,"364a52",FABRIC)
    if c<.0:
     post(p0+Vector3.UP*1.196,.053,.189,"dbc7ab",PANEL)
     post(p0+Vector3.UP*1.294,.061,.021,WHITE)
   hull(p(x,.516,18.07*s),Vector3(3.,1.014,1.674))
  for j in range(5):
   var x=185.+j*35.453
   if j==2 or j==4:continue
   var c=1. if j%2==0 else -1.
   var pos=p(x,.0,19.368*s)
   person(["lei","lin","chi","wan"][j],pos,-s*.364 if s>0. else PI-.173,false,"chat" if j%2 else "")
   case_at(pos+Vector3(.48*c,.0,.0),j)
 for x in [173.,230.,267.,310.,352.]:
  for s in [-1.,1.]:
   if s<0. and x==173.:continue
   lamp(p(x,5.341,4.361*s),"ffdfba",2.425,9.373,false,.147)
# The north satellite bridge shares the apron model's survey axis. Elevations
# are room-local, aligned to the exterior model's 28 m gallery deck.
const SKY_LEVEL=13.738
func on_sky(q:Vector3)->bool:
 return q.z>=57.14 and q.z<=378.5 and absf(q.x-sky_x(q.z))<(22. if q.z>336. else 10.38) and q.y>h-1.2
func sky_x(z:float)->float:
 return 137.+clampf(z-98.,.0,196.)*.00674
func sky_y(z:float)->float:
 return lerpf(h,SKY_LEVEL,clampf(minf((z-59.)/39.,(336.-z)/42.),0.,1.))
func sky_gallery():
 # Gate 24 and twin flights. A straight line from the retail spine
 # stays clear of counters, seats, signs and the stair partitions.
 var q=p(137.,0.,20.67)
 box(q+Vector3.UP*4.991,Vector3(10.3,1.434,.587),NAVY,PANEL)
 text3("天際走廊   ↑    Sky Bridge",q+Vector3(0,5.245,-.311),.446,GOLD,PI,8.472)
 text3("L9     觀景廊     Observation Deck",q+Vector3(0,4.75,-.311),.286,PAPER,PI,7.637)
 for i in [-1.,1.]:
  var at=q+Vector3(4.952*i,2.263,.0)
  block(at,Vector3(.574,4.61,.772),SILVER,METAL)
  strip(at+Vector3(0,.0,-.419),Vector3(.089,4.424,.044),"ffdfb8",2.719)
  var center=137.+i*2.299
  stairs(center,59.,98.,h,SKY_LEVEL,4.579,true,"707578")
  for dx in [-1.,1.]:
   var x0=center+dx*2.126
   beam(Vector3(x0,h+.097,59.),Vector3(x0,SKY_LEVEL+.097,98.),.044,.029,"efc35e",METAL)
  beam(Vector3(center,h-.381,59.),Vector3(center,SKY_LEVEL-.381,98.),4.684,.537,STEELBLUE,METAL)
  var xwall=137.+5.013*i
  for k in 12:
   var z0=57.15+k*3.418
   var z1=z0+3.418
   var a=Vector3(xwall,sky_y(z0),z0)
   var b0=Vector3(xwall,sky_y(z1),z1)
   var dy=b0.y-a.y
   var mid=(a+b0)*.5
   hull(mid+Vector3.UP*2.448,Vector3(.322,6.429+dy,3.437))
   box(a+Vector3.UP*2.51,Vector3(.255,5.749,.155),SILVER,METAL)
   part(0,mid+Vector3.UP*2.511,Vector3(.119,5.263+dy,3.424),Basis.IDENTITY,"93bac6",GLASS,.0)
   beam(a+Vector3.UP*1.25,b0+Vector3.UP*1.25,.149,.117,STEELBLUE,METAL)
   beam(a+Vector3.UP*5.28,b0+Vector3.UP*5.28,.586,.394,IVORY,PANEL)
   if i<0:
    beam(a+Vector3(5.013,5.516,0),b0+Vector3(5.013,5.516,0),10.725,.274,IVORY,PANEL)
    box(a+Vector3(5.013,5.188,.0),Vector3(10.27,.265,.181),STEELBLUE,METAL)
    strip(a+Vector3(5.013,5.022,.0),Vector3(8.114,.064,.151),"fff0d5",2.61)
    if k%3==0:lamp(a+Vector3(5.013,4.718,0.),"fff0da",2.2,9.88)
 floorplate(132.,142.,57.01,59.07,h,"bbc3c5",false)
 panel(p(137.,4.418,5.284),9.52,"24    ↑    天際走廊","Sky Bridge   /   Observation Deck",PI,GOLD,1.552,NAVY)
 for xx in [132.687,141.313]:
  for z in [5.,10.,15.]:strip(p(xx,.019,z),Vector3(.078,.015,4.92),"ffcf74",1.04)
 # Thin raised edge plinths and upholstered window seats leave the exterior
 # glass unobstructed across the suspended span.
 for k in 28:
  var z=98.+7.*k
  var x=sky_x(z+3.5)
  var high=6.49+3.726*exp(-pow((z-177.)/36.31,2.))+.000126*(z-178.)*(z-178.)
  var at=Vector3(x,SKY_LEVEL,z+3.5)
  floorplate(x-10.19,x+10.19,z,z+7.,SKY_LEVEL,"d1d0c9" if k%2==0 else "c5c8c7",false)
  box(at+Vector3.UP*high,Vector3(21.775,.426,7.049),IVORY,PANEL)
  box(at+Vector3(0,high-.422,-3.459),Vector3(21.111,.583,.344),SILVER,METAL)
  for side in [-1.,1.]:
   var edge=at+Vector3(9.922*side,.0,0)
   block(edge+Vector3.UP*.32,Vector3(.544,.641,7.03),"ced3d4",PANEL)
   hull(edge+Vector3.UP*(high*.5),Vector3(.129,high+1.,7.166))
   box(edge+Vector3.UP*(high*.5),Vector3(.052,high,7.),"b9d2e3",GLASS)
   for dx in [-3.448,.0]:
    box(edge+Vector3(0.,high*.5,dx),Vector3(.241,high,.122),STEELBLUE,METAL)
   for ht in [1.115,3.677,5.612]:box(edge+Vector3(0.,ht,0.),Vector3(.179,.098,7.032),SILVER,METAL)
   rod(edge+Vector3(-side*.42,1.18,-3.51),edge+Vector3(-side*.42,1.18,3.51),.057,STEEL)
   if k%2==0:
    beam(edge+Vector3(-side*.188,.44,-3.45),edge+Vector3(-side*.188,high-.312,3.45),.267,.255,IVORY,PANEL)
   strip(at+Vector3(side*4.171,high-.275,.0),Vector3(.114,.058,6.778),"ffe7c0",2.37)
   box(at+Vector3(side*3.345,.014,0.),Vector3(.122,.014,6.993),STEELBLUE,METAL)
   if k%4==2 or k>24:
    var bench=at+Vector3(5.69*side,.0,.0)
    seats(bench,6,-PI*.5*side,"465761")
    hull(bench+Vector3.UP*.471,Vector3(.908,.94,3.778))
    plant(bench+Vector3(0.,0.,2.614),1.24)
   if k%4==1:
    lamp(at+Vector3(side*5.837,high-1.27,.0),"f8eacf",2.777,12.8)
  if k in [0,6,13,20,25]:
   var mark=at+Vector3.UP*4.323
   for dx in [-2.62,2.62]:rod(mark+Vector3(dx,.0,.0),at+Vector3(dx,high,0),.041,SILVER)
   panel(mark,6.61,"觀景廊   ↑","Observation Deck",PI,GOLD,1.157,NAVY)
   panel(mark+Vector3(.0,.0,.247),6.61,"↑   24    一號客運大樓","Terminal 1   /   Gates 25 – 34",.0,GOLD,1.157,NAVY)
 for s in [-1.,1.]:
  block(Vector3(137.+s*7.51,SKY_LEVEL+3.15,98.091),Vector3(5.,7.36,.283),IVORY,PANEL)
 satellite()

 for sign0 in [-1.,1.]:
  plant(Vector3(137.+6.61*sign0,SKY_LEVEL,100.394),1.369)

func satellite():
 var x=sky_x(294.)
 for side in [-1.,1.]:
  block(Vector3(x+7.53*side,SKY_LEVEL+3.67,294.),Vector3(5.47,8.29,.34),IVORY,PANEL)
  var cx=x+side*2.3
  stairs(cx,294.,336.,SKY_LEVEL,h,4.595,true,"747b7d")
  beam(Vector3(cx,SKY_LEVEL-.39,294.),Vector3(cx,h-.39,336.),4.73,.626,STEELBLUE)
  for k in 12:
   var z=294.+k*3.5
   var a=Vector3(x+side*4.96,sky_y(z),z)
   var end=Vector3(a.x,sky_y(z+3.5),z+3.5)
   beam(a+Vector3.UP*2.65,end+Vector3.UP*2.65,.071,5.68,"b7d8e3",GLASS)
   beam(a+Vector3.UP*.22,end+Vector3.UP*.22,.51,.68,IVORY)
   box(a+Vector3.UP*2.66,Vector3(.27,6.19,.18),STEELBLUE,METAL)
   if side<0.:
    beam(a+Vector3(4.96,5.46,0),end+Vector3(4.96,5.46,0),10.57,.33,IVORY,PANEL)
    strip(a+Vector3(4.96,4.996,0),Vector3(7.48,.056,.197),WARM,2.41)
   hull((a+end)*.5+Vector3.UP*1.98,Vector3(.25,7.8,3.539))
   if k%3==1:lamp(a+Vector3(-side*2.56,3.,0.),"f5eddb",1.63,8.)
 box(Vector3(x,SKY_LEVEL+6.69,294.),Vector3(10.1,2.976,.341),IVORY,PANEL)
 panel(Vector3(x,SKY_LEVEL+3.68,293.74),8.921,"↓   13 – 21    一號客運大樓衛星客運廊","T1 Satellite Concourse   /   L5",PI,GOLD,1.196,NAVY)
 floorplate(x-22.,x+22.,336.,378.,h,"b9bab7")
 box(Vector3(x,h+6.73,357.),Vector3(45.2,.37,43.2),IVORY,PANEL)
 for i in 12:
  var z=336.+i*3.5
  box(Vector3(x,h+6.41,z),Vector3(44.,.321,.242),SILVER,METAL)
  strip(Vector3(x,h+6.24,z),Vector3(43.77,.044,.14),WARM,2.4)
  for side in [-1.,1.]:
   var edge=Vector3(x+22.*side,h,z)
   box(edge+Vector3(0,3.28,1.75),Vector3(.061,6.561,3.52),"aed2da",GLASS)
   box(edge+Vector3.UP*3.28,Vector3(.194,6.6,.139),STEELBLUE,METAL)
   if i%3==1:
    lamp(edge+Vector3(-side*13.,4.66,0),"ffe6c2",3.38,14.65)
    # Keep satellite roof columns outside the 13–21 board row; at 4.68 m
    # inward they stood directly in front of the end gates' flight text.
    post(edge+Vector3(-side*2.45,3.29,0),.37,6.58,IVORY)
    var seat_base=edge-Vector3.BACK*(5.14 if i==10 else 0.)
    seats(seat_base+Vector3(-side*9.4,0.,-.56),8,PI,"33546f")
    seats(seat_base+Vector3(-side*9.4,0.,.56),8,.0,"33546f")
    plant(edge+Vector3(-side*5.31,.0,1.53),1.427)
 for side in [-1.,1.]:
  block(Vector3(x+21.9*side,h+.334,357.),Vector3(.436,.664,42.119),IVORY,PANEL)
  hull(Vector3(x+22.*side,h+3.,357.),Vector3(.282,6.4,42.))
  block(Vector3(x+13.455*side,h+3.38,336.),Vector3(17.16,6.83,.38),IVORY,PANEL)
  panel(Vector3(x+side*8.8,h+3.27,341.),6.22,"13 – 16   ←" if side>0. else "→   17 – 21","登機閘口    Gates",PI,GOLD,1.14,NAVY)
 panel(Vector3(x,h+3.56,337.1),8.861,"↑    天際走廊   /   24 – 80","Sky Bridge    •    Terminal 1",0.,GOLD,1.253,NAVY)
 invisible_proxy=true
 box(Vector3(x,h+.389,378.),Vector3(44.,.781,.492),IVORY,PANEL)
 for j in 12:
  var at=Vector3(x-22.+j*44./12.,h+3.29,378.)
  box(at,Vector3(.167,6.59,.198),STEELBLUE,METAL)
  box(at+Vector3.RIGHT*1.833,Vector3(3.67,6.58,.051),"afd5de",GLASS)
  if j%3==1:plant(at+Vector3(0.,-3.28,-1.28),1.394)
 invisible_proxy=false

# Re-enter with the same session state as a fresh hall. AirportPlaces restores
# a checked-in journey separately when a player comes back via the forecourt.
func new_visit():
 var lobby=public_hall
 lobby.admitted=-1
 lobby.meal=false
 lobby.order_ready=false
 lobby.case_t=.0
 lobby.selected=-1
 if lobby.case_node:lobby.case_node.visible=false
 bag_motion=.0
 bag_accepted=false
 if luggage:luggage.visible=false
 ticket=-1
 passed=false
 screened=false
 entry_ok=false
 case_two=false
 channel_two=""
 claimed=false
 customs=""
 souvenirs=0
 landside=-1
 zone_name=""
 warm_index=-1
 busy=false
 refresh_crowd=.0
 static_eye=Vector3.INF
 var first=schedule.find_custom(func(row):return row[1]=="CX 135")
 choose(maxi(0,first))
 refresh_gates()
 route_mark()
 start=Vector3(.0,top+.033,END-2.291)
 look=.0
 tilt=-.173 if top>h else .037
 if net.arrival:
  start=Vector3(-2.506,.033,-.326)
  look=PI
  tilt=-.026
 elif net.via_walk:
  start=Vector3(half+transfer_dim-2.97,h+.033,36.15)
  look=PI*.5
  tilt=-.061
 gate_state=1 if net.arrival else 0
 detail="机场站    /    一号客运大楼"
 adapt()
