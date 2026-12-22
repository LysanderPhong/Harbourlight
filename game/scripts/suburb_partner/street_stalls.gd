extends RefCounted

# Offsets in the station entrance frame, measured from the default exit.
# x, z, stall, trade, sign colour, vendor, two samples, accent colours
const SITES={
 "TAP":[-3.65,12.6,"大埔墟 • 花舍","flower","824947","yan","洋桔梗","小雛菊","eba3ac","fff3bc"],
 "SUN":[-3.55,13.,"欣澳 • 海風冰室","drink","196b75","ho","鹹檸七","凍檸茶","b9d861","b77031"],
 "LHP":[3.2,9.,"康城 • 海畔書攤","book","284563","lin","海岸手札","潮汐明信片","64baba","e68e64"],
 "FAN":[-3.5,14.,"粉嶺 • 鮮果檔","fruit","35694c","wai","砂糖橘","青蘋果","f79136","99ba57"],
 "TKO":[-3.45,7.4,"將軍澳 • 蒸味","steam","80392d","kwan","叉燒包","流沙包","fff1d1","ffca67"],
 "TAW":[-3.6,13.,"大圍 • 涼茶","drink","415c3f","wan","竹蔗茅根","夏枯草","d69b43","83482e"],
 "TUM":[-3.6,10.,"屯門 • 麵包車","bake","93422b","lei","菠蘿包","雞尾包","edac4d","c4853b"]
}
const CREAM="fff0cc"
const DARK="293238"
const Errands=preload("res://scripts/suburb_partner/errands.gd")
var errands=Errands.new()
var neighbour=preload("res://scripts/suburb_partner/market_hour.gd").new()
var board
var board_key=""
var packing=false
var site
var code=""
var counter:Transform3D
var vendor
var tray
var choice=-1
var wait=.0
var elapsed=.0

func build(k,g,id,place,heading):
 code=id
 site=SITES[id]
 var offset=Basis(Vector3.UP,heading)*Vector3(site[0],0,site[1])
 k.at(place.x+offset.x-k.origin.x,place.z+offset.z-k.origin.y,heading-signf(site[0])*PI*.5)
 counter=k.global_transform*k.frame
 var color=site[4]
 k.strip(0.,-.04,2.29,1.58,"464543",.009,"contact")
 k.mark(code,0.,1.23)
 # The collision covers the rear working area too. Keep the serving side clear.
 k.block(k.frame.translated_local(Vector3(0,.62,-.055)),Vector3(2.24,1.39,1.55))
 k.box(0,.49,.36,2.24,.81,.76,color,false,"metal")
 k.box(0,.921,.36,2.32,.073,.84,"a9794b",false,"wood")
 k.box(0,.141,.36,2.25,.07,.79,DARK,false,"metal")
 for j in 22:k.box((j-10.5)*.098,.516,.746,.066,.59,.021,"bd9469",false,"wood")
 for x in [-1.055,1.055]:
  k.post(x,-.754,2.59,.046,DARK)
  k.post(x,.265,2.59,.036,DARK)
  for z in [.166,.59]:
   k.bar(Vector3(x-.061,.105,z),Vector3(x+.061,.105,z),.106,DARK)
  k.bar(Vector3(x,-.01,-.75),Vector3(x,.67,.2),.037,DARK)
 k.box(0,1.13,-.736,2.18,1.81,.07,color)
 for y in [1.17,1.62,2.03]:
  k.box(0,y,-.62,2.16,.05,.238,"94673f",false,"wood")
  for j in 9:
   var x=(j-4)*.219
   if site[3]=="book":
    k.box(x,y+.171,-.63,.168,.29,.088,[CREAM,color,site[8],site[9]][j%4])
    k.box(x,y+.215,-.58,.121,.026,.009,DARK)
   elif site[3]=="flower":
    if j%2:continue
    k.bar(Vector3(x,y+.025,-.61),Vector3(x,y+.17,-.61),.083,"b37658")
    for n in 3:
     var sprig=Vector3(x+(n-1)*.093,y+.292+.05*cos(j+n),-.608)
     k.bar(Vector3(x,y+.14,-.61),sprig,.025,"558a47")
     k.add("fruit",k.frame.translated_local(sprig).scaled_local(Vector3.ONE*.116),site[8+(j/2+n)%2],45)
   elif site[3] in ["bake","fruit"]:
    if j%3!=1:continue
    k.box(x,y+.076,-.61,.596,.099,.228,"c48953",false,"wood")
    k.box(x,y+.132,-.498,.596,.024,.014,"754128")
    for n in 3:
     var size0=Vector3(.178,.177,.165) if site[3]=="fruit" else Vector3(.166,.105,.146)
     k.add("fruit",k.frame.translated_local(Vector3(x+(n-1)*.18,y+.119+size0.y*.5,-.612)).scaled_local(size0),site[8+j%2],45)
   elif site[3]=="steam":
    if j%2:continue
    for n in (2 if j==4 else 3):
     var base=Vector3(x,y+.025+n*.105,-.61)
     k.bar(base,base+Vector3.UP*.1,.156,"ca9140","disc",45)
     k.bar(base,base+Vector3.UP*.015,.158,"86542e","disc",45)
   else:
    var tint=site[8+j%2] if j%3 else color
    k.bar(Vector3(x,y+.026,-.613),Vector3(x,y+.226,-.613),.063,tint,"disc",45)
    k.bar(Vector3(x,y+.087,-.613),Vector3(x,y+.155,-.613),.065,CREAM,"disc",45)
    k.bar(Vector3(x,y+.226,-.613),Vector3(x,y+.26,-.613),.045,DARK)
 k.box(0,2.354,.32,2.42,.468,.16,color)
 k.words(0,2.355,.406,site[2],.209,CREAM)
 for i in 13:
  var x=(i-6)*.2
  var stripe=color if i%2==0 else CREAM
  if site[3] in ["book","steam"]:stripe=color if i not in [1,11] else "d8a05e"
  if code=="TAW":stripe="334739" if i%3 else color
  k.box(x,2.642,.103,.201,.094,2.075,stripe)
  k.box(x,2.52,1.097,.2,.166,.047,stripe)
  k.bar(Vector3(x-.098,2.532,1.1),Vector3(x+.098,2.532,1.1),.076,stripe)
 k.box(0,2.579,.69,2.16,.03,.048,"ffe4ac",false,"lit")
 k.light(0,2.12,.73,3.4,.67,"ffe3bc")
 for side in 2:
  var x=-.724+side*1.448
  k.box(x,.651,.776,.768,.273,.046,DARK)
  k.words(x,.65,.802,site[6+side],.126)
  stock(k,x,site[8+side],side)
 k.box(0,.44,.775,.512,.42,.043,color)
 # A small paper docket on the front edge, readable without a menu.
 k.box(0,.642,.791,.644,.481,.041,"cb9955",false,"wood")
 k.box(0,.642,.816,.598,.449,.015,"fff4d7")
 k.box(0,.817,.828,.338,.055,.015,"a14231",false,"metal")
 k.words(0,.652,.833,"",.083,DARK)
 board=k.get_child(-1)
 board.line_spacing=7
 board.visibility_range_end=17.
 docket(g)
 # A small hanging trade sign faces each approach along the pavement.
 for direction in [-1.,1.]:
  k.bar(Vector3(direction*1.055,2.31,.26),Vector3(direction*1.055,2.31,1.04),.023,DARK)
  for z in [.63,.96]:
   k.bar(Vector3(direction*1.055,2.3,z),Vector3(direction*1.055,2.16,z),.009,CREAM)
  k.box(direction*1.055,1.91,.795,.061,.51,.454,color)
  k.box(direction*1.055,1.69,.795,.071,.037,.464,"e2b471")
  var letter={"book":"書","steam":"蒸","bake":"包","drink":"茶" if code=="TAW" else "冰","fruit":"果","flower":"花"}[site[3]]
  for face in [-1.,1.]:
   k.words(direction*1.055+face*.035,1.94,.795,letter,.27,CREAM,face*PI*.5)
 vendor=preload("res://scripts/human.gd").new()
 k.add_child(vendor)
 vendor.build(site[5],false)
 vendor.transform=k.frame.translated_local(Vector3(0,0,-.33))
 vendor.position.y=k.ground(vendor.position)
 vendor.work("chef" if site[3] in ["steam","bake"] else "till",SITES.keys().find(code),.53)
 for mesh in vendor.find_children("*","MeshInstance3D",true,false):
  mesh.layers=2
  mesh.visibility_range_end=58.
  mesh.visibility_range_end_margin=7.
 vendor.animate(.016,.0,false,false,.0)
 tray=MeshInstance3D.new()
 tray.mesh=BoxMesh.new()
 tray.mesh.size=Vector3(.31,.24,.21)
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(CREAM)
 tray.mesh.material=mat
 tray.layers=2
 tray.visible=false
 tray.transform=k.frame.translated_local(Vector3(0,1.08,.6))
 k.add_child(tray)
 Errands.decorate(tray)
 neighbour.build(k,g,self)
 if id in ["SUN","TAP","TAW","TKO"]:
  preload("res://scripts/suburb_partner/forecourt.gd").new().build(k,g,id,place,heading)

func docket(g):
 var book=Errands.current(g.districts.memory)
 var cache=book+str(g.air.clock_id)+str(g.districts.memory.has("parcel"))
 if board_key==cache:return
 board_key=cache
 var id=Errands.offer(g,code)
 var title=Errands.HOURS[posmod(g.air.clock_id,4)]+"托帶"
 if book!="":
  id=book
  title="送貨中" if g.districts.memory.has("parcel") else "留 貨"
 board.text=title+"\n"+Errands.goods(g,id)+"\n"+Errands.STATIONS[Errands.city(id.left(3))]+"站"

func middle(g):
 return absf((counter.affine_inverse()*g.player.position).x)<.26

func stock(k,x,tint,side):
 var style=site[3]
 if style=="flower":
  k.bar(Vector3(x,.956,.42),Vector3(x,1.25,.42),.174,"92a2a1","disc")
  for i in 13:
   var a=2.4*i
   var p=Vector3(x+.21*cos(a),1.49+.124*sin(a*.56),.42+.14*sin(a))
   k.bar(Vector3(x,1.146,.42),p,.009,"548353")
   for j in 5:
    var petal=p+Vector3(.045*cos(j*TAU/5.),.047*sin(j*TAU/5.),0)
    k.add("fruit",k.frame.translated_local(petal).scaled_local(Vector3(.068,.068,.052)),tint,44)
   k.add("fruit",k.frame.translated_local(p+Vector3.BACK*.032).scaled_local(Vector3.ONE*.061),"edb24e",44)
 elif style=="drink":
  for j in 3:
   var p=Vector3(x+(j-1)*.175,.958,.49)
   k.bar(p,p+Vector3.UP*.219,.072,tint,"disc")
   k.bar(p+Vector3.UP*.219,p+Vector3.UP*.236,.078,CREAM)
   k.bar(p+Vector3.UP*.235,p+Vector3(.033,.36,.0),.008,"bd4640")
 elif style=="book":
  for i in 7:
   k.box(x,.98+i*.042,.428,.475,.04,.322,CREAM,false,"coat",.042*sin(i))
   k.box(x,1.+i*.042,.428,.479,.008,.328,tint,false,"coat",.042*sin(i))
  k.box(x,1.418,.273,.44,.33,.062,tint)
  k.words(x,1.418,.307,"暮 港",.092,DARK)
 else:
  if style=="steam":
   for j in 3:
    var p=Vector3(x,.958+.104*j,.4)
    k.bar(p,p+Vector3.UP*.1,.305,"cd9550","disc")
    k.bar(p,p+Vector3.UP*.021,.307,"996541","disc")
  else:
   k.box(x,1.,.4,.65,.084,.575,"935835",false,"wood")
   for z in [.12,.68]:k.box(x,1.067,z,.65,.075,.035,"d6af74",false,"wood")
  for i in (5 if style=="steam" else 9):
   var p=Vector3(x+(i%3-1)*.183,1.135,.21+floori(i/3.)*.178)
   if style=="steam":p=Vector3(x+.159*sin(i*TAU/5.),1.325,.4+.159*cos(i*TAU/5.))
   var size=Vector3(.164,.152,.165) if style=="fruit" else Vector3(.17,.125,.157)
   k.add("fruit",k.frame.translated_local(p).scaled_local(size),tint,65)
   if style=="fruit":k.bar(p+Vector3.UP*.06,p+Vector3(.027,.099,0),.008,"524827")
   if style=="bake":
    for j in 3:k.bar(p+Vector3(-.041,.054,.029*j-.029),p+Vector3(.041,.054,.029*j-.029),.007,"ffe5a1")

func reset_order():
 packing=false
 choice=-1
 wait=.0
 tray.visible=false

func tick(g,dt):
 errands.tick(g,dt)
 neighbour.tick(g,dt,self)
 if choice>=0 and wait>0.:
  wait=maxf(.0,wait-dt)
  tray.visible=wait==0.
 var d=g.player.position.distance_squared_to(counter.origin)
 if d>4225.:return
 if d<484.:docket(g)
 elapsed+=dt
 if d<324. or elapsed>.115:
  vendor.animate(elapsed,.0,false,false,.0)
  elapsed=.0

func side_at(g):
 return int((counter.affine_inverse()*g.player.position).x>0.)

func nearby(g):
 if neighbour.close(g,self):return true
 var q=counter.affine_inverse()*g.player.position
 return absf(q.y)<1.2 and absf(q.x)<1.49 and q.z>.63 and q.z<2.42

func hint(g):
 var m=g.districts.memory
 if neighbour.close(g,self):return neighbour.hint(g,self)
 if neighbour.state==neighbour.PICKED:return "把"+site[6+neighbour.item]+"交给旁边的街坊"
 if choice<0 and neighbour.state==neighbour.ASK:
  return "替街坊取"+site[6+neighbour.item]+"  ·  "+("右边" if neighbour.item else "左边")
 if choice<0:
  if middle(g):
   if errands.cancel_for>0.:return "再按取消托带"
   if m.get("order","").left(3)==code:
    return "取消托带  ·  移到"+("左侧" if m.order.ends_with("0") else "右侧")+"取"+Errands.goods(g,m.order)
   if Errands.current(m)!="":return "取消托带  ·  "+Errands.route(g)
   var id=Errands.offer(g,code)
   return "接托带  "+Errands.goods(g,id)+" → "+Errands.destination(g,id)+"  ·  左右自选"
  if m.get("order","").left(3)==code:
   var left=m.order.ends_with("0")
   return "替"+Errands.PEOPLE[m.order][0]+"取"+Errands.goods(g,m.order)+("  ·  左边" if left else "  ·  右边")
  return "选"+site[6+side_at(g)]+"  ·  移到中间看托带"
 if packing:return "店主正在打包" if wait>0. else "取货送往"+Errands.destination(g,m.order)
 if wait>0.:return "店主正在准备"+site[6+choice]
 return "取走"+site[6+choice]+"，盖旅行印章"

func serve(g,memory):
 if neighbour.close(g,self):
  neighbour.talk(g,self)
  return
 if neighbour.state==neighbour.PICKED or (neighbour.state==neighbour.ASK and choice<0 and (middle(g) or side_at(g)!=neighbour.item)):
  g.notice(hint(g),2.5)
  return
 if choice<0:
  if middle(g):
   if Errands.current(memory)!="":errands.cancel(g)
   else:Errands.request(g,Errands.offer(g,code))
   docket(g)
   return
  errands.cancel_for=.0
  var delivery=memory.get("order","")
  if delivery.left(3)==code:
   if int(delivery.right(1))!=side_at(g):
    g.notice("揀錯喇！要"+Errands.goods(g,delivery)+("，去左邊。" if delivery.ends_with("0") else "，去右邊。"),2.5)
    return
   packing=true
  choice=side_at(g)
  tray.mesh.material.albedo_color=Color(site[8+choice]).lerp(Color(CREAM),.42)
  wait=1.35
  g.notice("「唔該，等一等。」    "+site[6+choice],1.3)
 elif wait>0.:
  g.notice("正在打包，稍等一下。",.86)
 else:
  var id=code+str(choice)
  if neighbour.state==neighbour.ASK:
   neighbour.state=neighbour.PICKED
   reset_order()
   g.notice(hint(g),3.)
   return
  var known=memory.has(id)
  memory[id]=true
  if packing:
   memory.erase("order")
   memory.parcel=id
   g.notice("已盖章    "+Errands.route(g),5.)
   reset_order()
   docket(g)
   return
  var count=0
  for key in SITES:
   if memory.has(key+"0") or memory.has(key+"1"):count+=1
  var label="再訪" if known else "蓋印"
  g.notice(label+"  ·  "+site[2]+"    "+site[6+choice]+"    街角小店  "+str(count)+" / "+str(SITES.size()),3.8)
  g.districts.press.sample(g,self,choice)
  reset_order()
