extends RefCounted
# Only a ticket and the signed receipts cross the stream boundary. A clock
# change can rotate a free request but never moves a booked collection.
const ROUTES={
 "MOK":["TAP","FAN"],
 "TST":["LHP","TUM"],
 "CEN":["SUN","TAW","TKO"]
}
const STATIONS={"MOK":"旺角","TST":"尖沙咀","CEN":"中环"}
const PEOPLE={
 "TAP0":["花藝師阿欣","yan","多謝！趕得切佈置今晚婚宴。"],
 "TAP1":["曉琳","lin","媽咪最鍾意雛菊，唔該晒你。"],
 "FAN0":["阿豪","ho","呢袋砂糖橘可以分畀全隊。"],
 "FAN1":["果汁檔阿詠","wing","蘋果加西芹，啱啱好。"],
 "LHP0":["編輯阿志","chi","趕得切把這本手札放上新書架。"],
 "LHP1":["阿欣","yan","寄畀外婆，等佢都睇到海。"],
 "TUM0":["阿偉","wai","牛油準備好喇，就等呢個包！"],
 "TUM1":["麗姐","lin","留畀夜班同事，唔該你。"],
 "SUN0":["阿詠","wing","踩完單車，最想飲呢杯。"],
 "SUN1":["阿日","yat","收工喇，呢杯凍檸茶正呀！"],
 "TAW0":["陳師傅","kwan","唱完戲，飲啖茅根潤一潤。"],
 "TAW1":["阿豪","ho","影咗成日相，啱晒消暑。"],
 "TKO0":["阿雲","wan","個包仲熱㗎，多謝你！"],
 "TKO1":["阿志","chi","等我搵張紙先，流沙會滴落嚟。"]
}
const HOURS=["午市","日落","入夜","夜市"]
const SIDE={"CEN":1.,"MOK":1.,"TST":1.}
var receiver
var guest=""
var bag
var elapsed=.0
var signed=false
var signed_hour=-1
var cancel_for=.0

static func restore(memory,data):
 for id in PEOPLE:
  var key="gift_"+id
  if typeof(data.get(key))==TYPE_BOOL and data[key]:memory[key]=true
 for key in ["parcel","order"]:
  var ticket=data.get(key)
  if ticket is String and PEOPLE.has(ticket):
   memory[key]=ticket
   break

static func city(code):
 for key in ROUTES:
  if code in ROUTES[key]:return key
 return ""

static func destination(g,id):
 var code=city(id.left(3))
 var net=g.explore.metro
 var ref0=net.doors[net.gate_id(int(net.codes[code]))].ref
 return STATIONS[code]+" "+ref0+" 口"

static func current(memory):
 return memory.get("parcel",memory.get("order",""))

static func offer(g,code):
 var book=current(g.districts.memory)
 if book.left(3)==code:return book
 var n=ROUTES[city(code)].find(code)
 return code+str(posmod(g.air.clock_id+n,2))

static func recipient(g,code):
 var book=current(g.districts.memory)
 if city(book.left(3))==code:return book
 var stops=ROUTES[code]
 return offer(g,stops[posmod(g.air.clock_id,stops.size())])

static func goods(g,id):
 return g.districts.Stalls.SITES[id.left(3)][6+int(id.right(1))]

static func total(memory):
 var count=0
 for key in PEOPLE:
  if memory.has("gift_"+key):count+=1
 return count

static func route(g):
 var memory=g.districts.memory
 var id=current(memory)
 if id=="":return ""
 var stop=destination(g,id)+" 交收" if memory.has("parcel") else g.districts.Stalls.SITES[id.left(3)][2]+" 取货"
 return "街坊托带   "+PEOPLE[id][0]+"  ·  "+goods(g,id)+"   →   "+stop

static func request(g,id):
 g.districts.memory.order=id
 g.notice(route(g),4.4)

func cancel(g):
 if cancel_for<=.0:
  cancel_for=4.
  g.notice("再按一次 Z 取消托带，已打包的货物会退回店铺。",3.5)
  return
 g.districts.memory.erase("order")
 g.districts.memory.erase("parcel")
 cancel_for=.0
 g.notice("已取消托带，可以重新接单。",2.)

# Paper bag with a printed band, a receipt and two cord handles. Kept upright
# under the shopper's palm, never parented to a rotating wrist bone.
static func part(parent,at,size,tone,angle=.0):
 var box=MeshInstance3D.new()
 box.mesh=BoxMesh.new()
 box.mesh.size=size
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(tone)
 mat.roughness=.78
 box.material_override=mat
 box.layers=2
 box.position=at
 box.rotation.z=angle
 box.visibility_range_end=26.
 box.visibility_range_end_margin=4.
 parent.add_child(box)

static func decorate(b):
 for side in [-1.,1.]:
  var z=side*.096
  part(b,Vector3(0,.01,side*.108),Vector3(.316,.098,.007),"805039")
  part(b,Vector3(.064,.033,side*.114),Vector3(.11,.115,.005),"fff1c7")
  part(b,Vector3(.064,.059,side*.118),Vector3(.076,.012,.004),"996443")
  for x in [-1.,1.]:
   part(b,Vector3(x*.06,.176,z),Vector3(.012,.126,.012),"704835",x*.27)
  part(b,Vector3(0,.235,z),Vector3(.10,.013,.013),"704835")

func meet(k,g,code,point,heading):
 var side=SIDE[code]
 var offset=Basis(Vector3.UP,heading)*Vector3(side*1.78,0.,-.46)
 k.at(point.x+offset.x-k.origin.x,point.z+offset.z-k.origin.y,heading-side*1.17)
 k.mark(code,0.,0.)
 k.strip(0.,0.,.48,.35,"666260",.009,"contact")
 refresh(g,code)

func refresh(g,code):
 var id=recipient(g,code)
 if guest==id:return
 var k=g.districts.kit
 if is_instance_valid(receiver):receiver.free()
 guest=id
 signed=false
 receiver=preload("res://scripts/human.gd").new()
 k.add_child(receiver)
 receiver.build(PEOPLE[id][1],false)
 receiver.transform=k.frame
 receiver.work("browse",PEOPLE.keys().find(id),.62)
 receiver.animate(.016,.0,false,false,.0)
 bag=MeshInstance3D.new()
 bag.mesh=BoxMesh.new()
 bag.mesh.size=Vector3(.31,.24,.21)
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(g.districts.Stalls.SITES[id.left(3)][8+int(id.right(1))]).lerp(Color("fff0cc"),.42)
 bag.mesh.material=mat
 bag.visible=false
 receiver.add_child(bag)
 decorate(bag)
 for mesh in receiver.find_children("*","MeshInstance3D",true,false):
  mesh.layers=2
  mesh.visibility_range_end=42.
  mesh.visibility_range_end_margin=5.

func reset():
 cancel_for=.0
 signed=false
 if is_instance_valid(bag):bag.visible=false

func tick(g,dt):
 cancel_for=maxf(.0,cancel_for-dt)
 if receiver==null:return
 var d=g.player.position.distance_squared_to(receiver.global_position)
 if d>2500.:return
 elapsed+=dt
 if d>=196. and elapsed<.126:return
 var code=g.districts.active
 if signed and g.air.clock_id!=signed_hour:reset()
 if not signed:refresh(g,code)
 receiver.animate(elapsed,.0,false,false,.0)
 elapsed=.0
 if signed:bag.position=receiver.palm("R")-Vector3.UP*.235

func hint(g):
 var memory=g.districts.memory
 var name0=PEOPLE[guest][0]
 if memory.get("parcel")==guest:return "把"+goods(g,guest)+"交给"+name0
 if current(memory)!="":return route(g)
 if signed:return name0+"  ·  重看签收回条"
 return name0+" 托带"+goods(g,guest)+"  ·  接单"

func serve(g):
 var memory=g.districts.memory
 if memory.get("parcel")==guest:
  memory.erase("parcel")
  var again=memory.has("gift_"+guest)
  memory["gift_"+guest]=true
  signed=true
  signed_hour=g.air.clock_id
  bag.position=receiver.palm("R")-Vector3.UP*.235
  bag.visible=true
  g.notice(PEOPLE[guest][2]+("　再次签收  " if again else "　签收  ")+str(total(memory))+" / "+str(PEOPLE.size()),4.7)
 elif current(memory)!="":g.notice(route(g),4.)
 elif signed:g.notice(PEOPLE[guest][0]+" 已收到"+goods(g,guest)+"    街坊回条 "+str(total(memory))+" / 14",3.5)
 else:request(g,guest)
