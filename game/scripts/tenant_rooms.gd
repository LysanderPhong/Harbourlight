extends "res://scripts/shop_interior.gd"
# Address-specific tenant plans. Retain the original fitted stores at their
# flagship addresses and fit shorter, wider or split plans to other leases.
const FOOD=["goldenpan","tea","coastline","wingnoodle"]
const RETAIL=["yaulei24","cheongshing","sunny","seagull","hophings"]
const COLOURS=["d67739","464f63","c8a166","609385","e4d4aa","8c3432","4d7467","ab785f","545769"]
var title=""
var shop=""
var width=.0
var depth=.0
var layout=0
var edge=1.
var split_z=.0
var passage=.0
var aisle=.0
var reading=Vector3.ZERO
var service=Vector3.ZERO
var stops=[]
var ink="482f25"

static func lease(e,s,door)->bool:
 var k=s.name_key
 if k not in FOOD and k not in RETAIL and k!="peninsula":return false
 var id=s.tag
 if id<0 or not e.city.fronts.has(id):return false
 var front=e.city.fronts[id]
 var u=e.city.units
 var branch_id=location(id,u)
 # Originals remain available for the promenade and the original city strip.
 if id<u.SHOP_BASE and (branch_id==0 or s.promenade.any(func(a):return int(a[1])==id)):return false
 var node=new()
 e.room.add_child(node)
 node.draw_plan(e,s,door,front)
 return true

func draw_plan(scene,s,door,front):
 e=scene
 g=e.g
 b=e.b
 shop=s.name_key
 title=s.plan.title.get_slice(" · ",0)
 branch=location(s.tag,e.city.units)
 var local_id=posmod((s.tag>>2)^s.tag^(s.tag>>9),23)
 scheme=FITS[STORES[shop][branch]]
 trim=scheme[2]
 glow=scheme[6]
 ink="253331" if branch==1 else "5e3626" if branch==2 else "2e3742"
 # Front width and depth are measured along the shop's own axes. Do not use
 # the diagonal of a tower footprint as the frontage of an individual lease.
 var reach=0.
 var axis=Vector2(sin(front[3]),cos(front[3]))
 var origin=Vector2(front[1],front[2])
 if e.building_data.size()>6:
  var xy=e.building_data[6]
  for i in range(0,xy.size()-1,2):
   reach=maxf(reach,(origin-Vector2(xy[i],xy[i+1])).dot(axis))
 if reach<3.:reach=s.size.z*2.
 width=clampf(front[4]*.49,2.74,6.8)
 depth=clampf(.482*reach,3.43,8.35)
 roof=clampf(minf(front[6],s.size.y+.46),2.96,4.31)
 layout=0 if width<3.37 else 1 if depth>1.46*width else 2
 edge=-1. if (local_id+branch)%2 else 1.
 split_z=-depth+clampf(depth*.736,2.58,4.65)
 passage=.0 if layout==0 else edge*(.94 if layout==1 else 1.51)
 aisle=1.66 if layout==0 else 2.12
 if shop in ["wingnoodle","yaulei24","coastline","cheongshing","sunny"]:
  passage=.0
 elif shop=="tea":
  aisle=2.04
 elif shop=="peninsula":
  aisle=1.66 if layout==0 else 1.83
 span=Vector3(width,roof,depth)
 s.size=span
 s.plan=s.plan.duplicate(true)
 s.plan.size=[width,roof,depth]
 s.plan.start=[.0,.051,depth-1.12,.0]
 name="Fit_"+shop+"_"+str(branch)
 body=StaticBody3D.new()
 body.collision_layer=1
 body.collision_mask=0
 add_child(body)
 finishes(b)
 deck(.0,Vector4(2.64,2.8,roof,.58),glow)
 surface.set_shader_parameter("hall",door.get_shader_parameter("panorama"))
 s.room_shader.set_shader_parameter("shop_scheme",scheme[0])
 door.set_shader_parameter("upper",span)
 door.set_shader_parameter("lower",Vector3(-width,0,-depth))
 e.threshold=preload("res://scripts/threshold.gd").new()
 e.room.add_child(e.threshold)
 e.threshold.build(e,e.current,door,s.plan.window)
 g.air.threshold=e.threshold
 portal(door,s.plan.window[0])
 shell()
 if shop in FOOD:eatery()
 elif shop=="peninsula":bookshop(s)
 else:market()
 if s.plan.has("seat"):
  var eye=reading+Vector3(0.,.461,.673)
  if shop=="peninsula":eye=reading+Vector3(0.,.602,.455)
  s.plan.seat=[eye.x,eye.y,eye.z,reading.x,reading.y+.064,reading.z,47.5]
 stops=[Vector3(0.,.05,depth-1.12),Vector3(0.,.05,split_z+.86),Vector3(passage,.05,split_z+.86),Vector3(passage,.05,split_z-.85),Vector3(0.,.05,split_z-.85)]
 bake()

func portal(mat,h):
 var pane=MeshInstance3D.new()
 var quad=QuadMesh.new()
 quad.size=Vector2(2.*width,h)
 quad.center_offset=Vector3(0.,h*.5,depth)
 quad.material=mat
 pane.layers=2
 pane.mesh=quad
 pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(pane)
 hull(Vector3(0.,roof*.5,depth+.05),Vector3(width*2.,roof,.1))
 box(Vector3(0.,(roof+h)*.5,depth),Vector3(width*2.,maxf(.02,roof-h),.12),ink,WOOD)
 for x in [-width+.085,-.914,.914,width-.085]:
  box(Vector3(x,h*.5,depth-.061),Vector3(.098,h,.092),ink,METAL)
  box(Vector3(x,h*.5,depth-.119),Vector3(.023,h,.025),BRASS,METAL)
 for x in [-.12,.12]:
  post(Vector3(x,1.134,depth-.118),.016,.53,BRASS)

func shell():
 var shop_floor=WOOD if shop=="peninsula" or shop=="coastline" else TILE if layout==0 else MARBLE
 block(Vector3(0.,-.097,0.),Vector3(width*2.,.19,depth*2.),scheme[1],shop_floor)
 block(Vector3(0.,roof+.08,0.),Vector3(width*2.,.16,depth*2.),scheme[4],PANEL)
 block(Vector3(0.,roof*.5,-depth-.075),Vector3(width*2.,roof,.15),scheme[3],BRICK if layout==0 else PANEL)
 for d in [-1.,1.]:
  block(Vector3(d*(width+.08),roof*.5,0.),Vector3(.16,roof,depth*2.),scheme[3],TILE if shop in FOOD else PANEL)
  box(Vector3(d*(width-.07),.624,0.),Vector3(.14,1.24,depth*2.),ink,WOOD)
  box(Vector3(d*(width-.073),1.27,0.),Vector3(.165,.036,depth*2.),BRASS,METAL)
  var left=-width if d<0 else passage+aisle*.5
  var right=passage-aisle*.5 if d<0 else width
  var mid=(left+right)*.5
  var length=right-left
  partition(left,right,mid,length,d)
  var beam_x=d*(width-.43)
  box(Vector3(beam_x,roof-.135,0.),Vector3(.873,.269,depth*2.),ink,WOOD)
  strip(Vector3(beam_x-d*.325,roof-.275,0.),Vector3(.063,.02,depth*2.),glow,1.55)
 lintel()
 var n=ceili(depth*.94)
 for i in n:
  var z=-depth+(i+.5)*2.*depth/n
  for j in [-1.,1.]:
   var at=Vector3(j*width*.52,roof-.057,z)
   if shop in FOOD or shop=="peninsula":
    box(at,Vector3(width*.83,.111,.082),ink,WOOD)
    if absf(z-split_z)>.41:lantern(at.x,z,.452,.172)
   else:
    box(at,Vector3(.212,.083,depth*1.71/n),CHARCOAL,METAL)
    strip(at-Vector3.UP*.052,Vector3(.164,.021,depth*1.64/n),glow,2.14)
 for z in [-depth+1.47,split_z+1.24,depth-1.74]:
  var bright=lamp(Vector3(0.,roof-.48,z),glow,1.382,width+2.6,false,.076)
  e.interior_lights.append(bright)
 var rug=Vector3(0.,.005,depth-.55)
 box(rug,Vector3(1.92,.01,.917),ink,FABRIC)
 for x in 16:box(rug+Vector3((x-7.5)*.11,.006,0.),Vector3(.026,.002,.91),CHARCOAL,FABRIC)

func counter(d,title1):
 var z=depth-1.94
 var x=d*(width-1.307)
 var rot=-d*PI*.5
 service=Vector3(x,1.,z)
 block(Vector3(x,.481,z),Vector3(.675,.96,2.18),ink,WOOD)
 for i in 20:
  box(Vector3(x-d*.355,.498,z+(i-9.5)*.106),Vector3(.042,.842,.068),trim,WOOD)
 box(Vector3(x,1.003,z),Vector3(.813,.101,2.29),scheme[3],MARBLE)
 strip(Vector3(x-d*.382,.934,z),Vector3(.052,.033,2.193),glow,1.72)
 box(Vector3(x,1.091,z+.42),Vector3(.413,.071,.426),CHARCOAL,METAL)
 post(Vector3(x,1.19,z+.42),.048,.234,CHARCOAL)
 box(Vector3(x,1.354,z+.42),Vector3(.069,.326,.431),BLACK,METAL)
 strip(Vector3(x-d*.037,1.354,z+.42),Vector3(.009,.275,.381),"76aa9b",.85)
 text3("HK$ 28.00",Vector3(x-d*.056,1.354,z+.42),.053,PAPER,rot,.358)
 for i in 5:
  box(Vector3(x,1.159,z-.317-i*.095),Vector3(.164,.226,.082),COLOURS[i],PANEL)
 var fascia=Vector3(x,roof-.294,z)
 box(fascia,Vector3(.837,.573,2.551),trim,WOOD)
 text3(title1,fascia+Vector3(0.,0.,1.282),.181,PAPER,0.,.772,true,MTR_SUNG_BASE)
 text3(title,fascia-Vector3(d*.425,.0,0.),.19,PAPER,rot,2.32,true,MTR_SUNG_BASE)
 strip(fascia-Vector3(0.,.292,.0),Vector3(.737,.019,2.38),glow,1.43)
 person("yan" if branch==1 else "ho",Vector3(d*(width-.504),.0,z),rot)

func display_stack(at,rot,length,category,tiers=5):
 var axis=Basis(Vector3.UP,rot)
 var unit=.386 if category=="book" else .329
 var h=.213+tiers*unit
 block(at+Vector3.UP*(h*.5),Vector3(length,h,.401),ink,WOOD,rot)
 for dx in [-1.,1.]:
  box(at+axis*Vector3(dx*(length-.045)*.5,h*.5,.18),Vector3(.046,h,.35),trim,WOOD,rot)
 box(at+Vector3.UP*(h+.017),Vector3(length+.045,.071,.654),trim,WOOD,rot)
 var cols=maxi(4,floori((length-.124)/(.072 if category=="book" else .139)))
 for row in tiers:
  var y=.15+row*unit
  var shelf=at+axis*Vector3(0,y,.241)
  box(shelf,Vector3(length,.041,.242),"ad825c",WOOD,rot)
  box(shelf+axis*Vector3(0.,0.,.128),Vector3(length-.04,.042,.015),BRASS,METAL,rot)
  if row%2==0:strip(shelf+axis*Vector3(0.,unit-.028,.074),Vector3(length-.141,.017,.041),glow,1.327,rot)
  var step=(length-.134)/cols
  for j in cols:
   var i=posmod((j*11+roundi(7.*sin(j*64.79-row)) if category=="book" else j/3)*17+row*3+int(absf(at.x*31.+at.z*12.)),COLOURS.size())
   var x=(j-(cols-1.)*.5)*step
   var item=shelf+axis*Vector3(x,.023,.037)
   var tall=.288+.042*sin(j*7.42+row) if category=="book" else .175+.054*sin(i)
   var front=item+axis*Vector3(0.,tall*.562,.065)
   if category=="bottle":
    post(item+Vector3.UP*.097,.052,.191,COLOURS[i],METAL)
    post(item+Vector3.UP*.211,.031,.061,CHARCOAL)
    post(item+Vector3.UP*.089,.053,.067,"ebe4c3",PANEL)
   else:
    box(item+Vector3.UP*tall*.5,Vector3(step*.923,tall,.127),COLOURS[i],PANEL,rot)
    box(front,Vector3(step*.746,.032,.004),PAPER,PANEL,rot)
    box(front+Vector3.UP*.051,Vector3(step*.52,.009,.005),BRASS,METAL,rot)
   if j%5==0 and category!="book":
    box(shelf+axis*Vector3(x,-.008,.141),Vector3(.111,.066,.018),"fce5b8",PANEL,rot)
    strip(shelf+axis*Vector3(x,.011,.153),Vector3(.103,.009,.005),"ac4534",.57,rot)

func back_bar(sub,category):
 var pieces=maxi(2,roundi((width*2.-.6)/1.461))
 var step=(2.*width-.58)/pieces
 for i in pieces:
  display_stack(Vector3((i-(pieces-1)*.5)*step,0.,-depth+.229),.0,step-.016,category,5)
 box(Vector3(0.,2.364,-depth+.204),Vector3(width*1.88,.44,.411),trim,WOOD)
 text3(sub,Vector3(0.,2.36,-depth+.416),.193,glow,.0,width*1.69,true,MTR_SUNG_BASE)
 strip(Vector3(0.,2.123,-depth+.36),Vector3(width*1.79,.028,.077),glow,1.44)

func island(at,dessert):
 block(at+Vector3.UP*.381,Vector3(.989,.76,1.866),ink,WOOD)
 box(at+Vector3.UP*.787,Vector3(1.142,.083,2.),scheme[3],MARBLE)
 for k in 3:
  var origin=at+Vector3(0.,.861,(k-1)*.64)
  box(origin,Vector3(1.021,.065,.609),"aa7646",WOOD)
  for d in [-1.,1.]:box(origin+Vector3(0.,.063,d*.3),Vector3(1.04,.108,.025),ink,WOOD)
  for j in 6:
   for i in 3:
    var p=origin+Vector3((j-2.5)*.157,.109,(i-1)*.167)
    if dessert:
     post(p-Vector3.UP*.036,.065,.043,"b67336",BASIC)
     post(p-Vector3.UP*.012,.058,.02,"ffcc45",BASIC)
    else:
     part(2,p,Vector3(.151,.159,.15),Basis.IDENTITY,["e28825","829c4a","a8452a"][k],BASIC,.0)
     post(p+Vector3.UP*.08,.011,.02,"46502e")
 if dessert:
  for x in [-.514,.514]:
   for z in [-.948,.948]:
    post(at+Vector3(x,1.088,z),.012,.573,BRASS)
  box(at+Vector3.UP*1.377,Vector3(1.109,.018,1.99),WHITE,GLASS)
  hull(at+Vector3.UP*1.06,Vector3(1.103,.534,1.94))

func market():
 var fresh=shop in ["sunny","seagull"]
 counter(edge,"收 銀")
 back_bar("今日限定   /   SMALL BATCH" if fresh else "凍飲 · 果汁 · 鮮奶      CHILLED", "bottle")
 var rows=maxi(2,floori((depth-split_z-.4)/1.58))
 var dist=(depth-split_z-.48)/rows
 for i in rows:
  var z=split_z+.24+(i+.5)*dist
  display_stack(Vector3(-edge*(width-.364),.0,z),edge*PI*.5,dist-.016,"pack" if fresh or i%2 else "bottle",4+i%2)
 if layout==0 or fresh:
  island(Vector3(-edge*maxf(1.12,width*.42),.0,depth-1.93),shop=="seagull")
 else:
  var longway=depth-split_z-3.05
  for i in maxi(1,roundi(longway/2.14)):
   var step=longway/maxi(1,roundi(longway/2.14))
   var z=split_z+1.47+step*(i+.5)
   if width>4.64:
    display_stack(Vector3(edge*1.44,0.,z),-edge*PI*.5,step-.065,"pack",3)
   display_stack(Vector3(-edge*1.17,0.,z),edge*PI*.5,step-.065,"pack",3)
   display_stack(Vector3(-edge*1.62,0.,z),-edge*PI*.5,step-.065,"pack",3)
 if depth>5.5:island(Vector3(edge*(width-1.133),.0,-depth+1.882),false)

func booth(at,bench=true):
 var nx=-1. if at.x<0 else 1.
 block(at+Vector3.UP*.372,Vector3(1.35,.746,.839),"825d40",WOOD)
 box(at+Vector3.UP*.766,Vector3(1.407,.05,.905),scheme[1],MARBLE)
 for s in [-1.,1.]:
  var seat=at+Vector3(0.,0.,s*.724)
  if bench:
   block(seat+Vector3.UP*.244,Vector3(1.39,.476,.414),trim,FABRIC)
   block(seat+Vector3(0.,.649,.205*s),Vector3(1.39,.84,.131),trim,FABRIC)
   for j in 7:box(seat+Vector3((j-3)*.189,.832,.134*s),Vector3(.178,.401,.066),trim,FABRIC)
  else:
   block(seat+Vector3.UP*.232,Vector3(.523,.462,.404),ink,WOOD)
   box(seat+Vector3(0.,.68,s*.19),Vector3(.481,.453,.074),trim,FABRIC)
  var cup=at+Vector3(.449*s,.86,.181*s)
  post(cup,.061,.128,"f2e1c5",BASIC)
  post(cup+Vector3.UP*.066,.048,.008,"603823",BASIC)
 var plate=at+Vector3(0.,.807,0.)
 post(plate,.235,.031,PAPER,BASIC)
 if shop=="goldenpan":
  part(2,plate+Vector3.UP*.057,Vector3(.252,.113,.281),Basis.IDENTITY,"fff1cd",BASIC,.0)
  for j in 5:box(plate+Vector3(-.126+.055*j,.094,.01),Vector3(.05,.059,.182),"a74528",BASIC,.17)
  post(plate+Vector3(.105,.136,.041),.092,.02,PAPER,BASIC)
  post(plate+Vector3(.105,.153,.041),.044,.025,"f69c20",BASIC)
 elif shop=="wingnoodle":
  post(plate+Vector3.UP*.075,.171,.133,WHITE,BASIC)
  post(plate+Vector3.UP*.142,.16,.004,"bf8436",BASIC)
  for j in 5:part(2,plate+Vector3(.092*cos(j*1.22),.144,.092*sin(j*1.22)),Vector3(.069,.052,.068),Basis.IDENTITY,"ead0a2",BASIC,.0)
 else:
  post(plate+Vector3.UP*.082,.089,.136,trim,BASIC)
  post(plate+Vector3.UP*.153,.077,.009,"8d5032",BASIC)
  post(plate+Vector3.UP*.16,.057,.005,"ead5a2",BASIC)
 for j in [0.,.021]:
  var a=plate+Vector3(nx*(.26+j),.0,.0)
  rod(a-Vector3.FORWARD*.15,a+Vector3.FORWARD*.15,.006,ink,WOOD)
 return plate

func eatery():
 counter(edge,"落 單")
 var rear_z=-depth+(depth+split_z)*.5
 reading=booth(Vector3(-edge*(width-1.018),0.,rear_z),shop!="coastline")
 booth(Vector3(edge*(width-1.018),0.,rear_z),false)
 var front_z=depth-1.284
 booth(Vector3(-edge*(width-1.017),0.,front_z))
 if front_z-split_z>3.26:
  var pos=Vector3(-edge*(width-1.017),0.,front_z-2.111)
  booth(pos,shop!="coastline")
  person("yan" if branch!=1 else "ho",pos+Vector3(0.,0.,-.724),.0,true).work("dine",0,.0)
 if width>4.1 and depth>5.:booth(Vector3(edge*(width-1.06),0.,split_z+1.466))
 var poster=Vector3(0.,1.681,-depth+.077)
 box(poster,Vector3(width*1.61,1.21,.121),ink,WOOD)
 box(poster+Vector3.UP*.0+Vector3.BACK*.064,Vector3(width*1.53,1.128,.035),trim,PANEL)
 text3(title,poster+Vector3(0.,.134,.085),.43,PAPER,.0,width*1.32,true,MTR_SUNG_BASE)
 text3("堂 食    •    外 賣",poster+Vector3(0.,-.273,.085),.139,"f2d497")
 plant(Vector3(0.,.0,-depth+.44),.75,trim)

func bookshop(s):
 counter(edge,"結 賬")
 back_bar("香港書房      LOCAL WRITING","book")
 var rows=ceili((depth-split_z-.46)/1.94)
 var step=(depth-split_z-.46)/rows
 for i in rows:
  display_stack(Vector3(-edge*(width-.372),0.,split_z+.23+step*(i+.5)),edge*PI*.5,step-.04,"book",5)
 for j in (2 if depth>5.8 else 1):
  var z=depth-1.911-j*2.248
  display_stack(Vector3(-edge*1.287,.0,z),edge*PI*.5,1.846,"book",2)
 var desk=Vector3(-edge*(width-1.02),.0,-depth+1.402)
 block(desk+Vector3.UP*.383,Vector3(1.542,.766,.691),ink,WOOD)
 box(desk+Vector3.UP*.777,Vector3(1.597,.052,.75),"b28a63",WOOD)
 block(desk+Vector3(.0,.249,.689),Vector3(.53,.498,.479),trim,FABRIC)
 box(desk+Vector3(.0,.717,.901),Vector3(.564,.563,.076),ink,WOOD)
 var source=b.model(shop)
 var idx=source.surface_find_by_name("storyleaf")
 if idx>=0:
  var page=MeshInstance3D.new()
  var book=ArrayMesh.new()
  book.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source.surface_get_arrays(idx))
  book.surface_set_material(0,s.page_shader)
  page.mesh=book
  page.layers=2
  page.rotation.y=PI
  page.position=desk+Vector3(2.731,.009,6.454)
  add_child(page)
 reading=desk+Vector3.UP*.803
 var lamp_base=desk+Vector3(-edge*.535,.803,.0)
 post(lamp_base+Vector3.UP*.148,.019,.296,BRASS)
 post(lamp_base+Vector3.UP*.361,.123,.183,glow,FABRIC,.61)

func partition(left,right,mid,length,d):
 if shop in ["sunny","wingnoodle","coastline"]:return
 if shop=="peninsula":
  # The wall of books flanking each side of the arched opening is structural.
  var sets=ceili(length/1.63)
  for i in sets:
   var x=left+length*(i+.5)/sets
   display_stack(Vector3(x,.0,split_z-.023),0.,length/sets-.029,"book",5)
  return
 if shop in ["yaulei24","cheongshing","hophings","seagull"]:
  # T-end cap for each gondola. Long stores have two parallel ways through.
  if shop=="yaulei24" and d==edge:return
  if shop=="cheongshing" and width>3.53 and d==-edge:
   length-=1.361
   mid-=d*.68
  if shop=="seagull":
   display_stack(Vector3(mid,.0,split_z),.0,length-.022,"pack",4)
  else:
   display_stack(Vector3(mid,.0,split_z),.0,length-.022,"pack" if d<0 else "bottle",2+(1 if shop=="hophings" else 0))
  return
 # Windowed partitions face the sales floor. Each return has a full-height
 # end post and a sill that can be felt with the player capsule.
 block(Vector3(mid,.529,split_z),Vector3(length,1.058,.16),trim,WOOD)
 box(Vector3(mid,1.101,split_z),Vector3(length,.079,.253),ink,WOOD)
 hull(Vector3(mid,1.7,split_z),Vector3(length,1.32,.138))
 box(Vector3(mid,1.685,split_z),Vector3(length,1.15,.04),WHITE,GLASS)
 var n=ceili(length/(.213 if shop=='tea' else .63))
 for i in n+1:
  box(Vector3(left+length*i/n,1.702,split_z),Vector3(.048,1.21,.126),ink,WOOD)
 for h in [1.27,2.175]:
  box(Vector3(mid,h,split_z),Vector3(length,.047,.142),BRASS,METAL)
 box(Vector3(passage+d*aisle*.5,1.163,split_z),Vector3(.124,2.326,.204),ink,WOOD)

 if shop=="goldenpan" and length>1.94:
  for k in 3:
   var x=mid+(k-1)*.596
   var p=Vector3(x,1.749,split_z+.136)
   box(p,Vector3(.532,.736,.044),["853a2b","decfa5","296459"][k],PANEL)
   var tone=ink if k==1 else PAPER
   text3(["茶 餐","奶 茶","咖 啡"][k],p+Vector3(0.,.16,.028),.106,tone,.0,.43,true,MTR_SUNG_BASE)
   box(p+Vector3(0.,.0,.029),Vector3(.361,.008,.007),tone,BASIC)
   text3(["$42","$18","$20"][k],p+Vector3(0.,-.154,.028),.12,tone,.0,.43)
func lintel():
 if shop=="peninsula" or shop=="tea":
  var r=aisle*.5
  var base=1.894
  # Solid jamb, brass reveal and a recessed wood arch over the opening.
  for d in [-1.,1.]:
   block(Vector3(passage+d*r,base*.5,split_z),Vector3(.135,base,.46),ink,WOOD)
   box(Vector3(passage+d*r,base*.5,split_z+.23),Vector3(.033,base,.016),BRASS,METAL)
  var n=32
  for i in n:
   var a=PI*i/n
   var b1=PI*(i+1)/n
   var p=Vector3(passage+cos(a)*r,base+sin(a)*r,split_z)
   var q=Vector3(passage+cos(b1)*r,base+sin(b1)*r,split_z)
   beam(p,q,.466,.149,ink,WOOD)
   rod(p+Vector3.BACK*.233,q+Vector3.BACK*.233,.014,BRASS)
  if shop=="tea":
   for d in [-1.,1.]:
    var center=(passage+d*(width+r))*.5
    box(Vector3(center,2.293,split_z),Vector3(width-d*passage-r,.132,.297),ink,WOOD)
  return
 if shop in ["sunny","seagull"]:
  var n=ceilf(2.*width/.235)
  var step=width*2./n
  for i in int(n):
   var x=-width+(i+.5)*step
   var c=trim if i%2 else PAPER
   beam(Vector3(x,2.592,split_z+.565),Vector3(x,2.837,split_z-.14),step,.043,c,FABRIC)
   box(Vector3(x,2.475,split_z+.554),Vector3(step,.231,.043),c,FABRIC)
   part(2,Vector3(x,2.368,split_z+.554),Vector3(step,.182,.046),Basis.IDENTITY,c,FABRIC,.0)
  for d in [-1.,1.]:
   rod(Vector3(d*(width-.03),2.61,split_z+.56),Vector3(d*(width-.03),2.81,split_z-.14),.036,BRASS)
  return
 if shop=="wingnoodle":
  # Open pass with a short curtain only over the ordering side.
  var center=edge*(width-1.216)
  rod(Vector3(center-1.2,2.858,split_z),Vector3(center+1.2,2.858,split_z),.036,BRASS)
  for d in [-1.,1.]:post(Vector3(center+d*.994,(roof+2.858)*.5,split_z),.012,roof-2.858,BRASS)
  for i in 4:
   var p=Vector3(center+(i-1.5)*.552,2.481,split_z)
   box(p,Vector3(.54,.751,.035),"802e27",FABRIC)
   text3("榕記麵家"[i],p+Vector3.BACK*.021,.311,PAPER,.0,.43,true,MTR_SUNG_BASE)
  return
 if shop=="coastline" or shop in RETAIL:return
 block(Vector3(0.,(2.265+2.758)*.5,split_z),Vector3(2.*width,2.758-2.265,.231),ink,WOOD)
 var label="雅  座"
 text3(label,Vector3(passage,2.521,split_z+.118),.241,glow,0.,aisle, true,MTR_SUNG_BASE)
 strip(Vector3(0.,2.28,split_z+.119),Vector3(width*2.,.021,.018),glow,1.48)
