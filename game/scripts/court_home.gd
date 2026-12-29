extends "res://scripts/hospitality.gd"
# Local -Z is the view towards the street. Only this exterior plane uses
# a viewport. The terrace, balcony screen and furniture all share the room.
const Linen=preload("res://scripts/linen.gd")
const Screen=preload("res://shaders/lcd054.gdshader")
const SIZES=[Vector3(8.2,5.72,7.),Vector3(3.12,2.66,3.21),Vector3(4.68,3.18,4.42)]
const THEMES=[
 ["694331","c09a67","355954","b65a32","e9dfca"],
 ["58392d","c19b78","953f35","446461","f5e5cd"],
 ["594438","ae815d","2d4f6a","be8655","ece8e0"],
 ["764f33","d5ad7a","7d7646","9f4e41","f1e2ce"],
 ["573c37","bd8c60","574257","af7452","f1e4ce"]]
var plan=0
var seed0=0
var floor_no=2
var hw=0.
var hd=0.
var high=0.
var walnut
var oak
var tone
var accent
var lime
var sun
var panorama
var tv
var channel=0
var glow=[]
var dim=false
var shutters=[]
var closed=false
var tea_at=Vector3.ZERO
var teacup=null
var drying=null
var lowered=false
var moving_props=true
var canvas=[]
var painting=0
var watered=false

# Linen tessellation is deterministic, shared by all addresses and much
# more expensive than setting up the apartment. Populate the existing
# static mesh cache once, off the door interaction path.
const BED_WIDTH=[1.944,1.199,1.544]
static func prepare(bank):
 Linen.cushion()
 Linen.drape()
 for width in BED_WIDTH:Linen.cloth(width)
 if DisplayServer.get_name()=="headless":return
 # Warm only resources used on initial entry. The bank owns these
 # textures, so revisiting, changing floors and switching time share them.
 var sample=preload("res://scripts/interior.gd").new()
 sample.finishes(bank)
 sample.free()
 for file in ["apart_r.png","flow.png","numerals054.png","viewplate0.png"]:
  bank.tex(file)

func build():
 plan=clampi(e.estate_plan,0,2)
 floor_no=int(e.estate_level)
 seed0=absi(int(e.building_data[5]))
 var size0=SIZES[plan]
 hw=size0.x
 hd=size0.z
 high=size0.y
 var decor=THEMES[posmod(seed0+floor_no*3,THEMES.size())]
 walnut=decor[0]
 oak=decor[1]
 tone=decor[2]
 accent=decor[3]
 lime=decor[4]
 radius=41.
 bevel_panels=true
 surface.set_shader_parameter("hall",b.tex("apart_r.png"))
 deck(.0,Vector4(4.14,3.91,minf(high,3.6),.34),"f4e3cc")
 detail=["花園大宅   ·   迎風庭院","小戶之家   ·   窗台茶座","城市畫室   ·   版畫工房"][plan]
 if floor_no>=2:detail=str(floor_no)+"樓    /    "+detail
 start=Vector3([.474,-.28,.596][plan],.039,hd-.921)
 look=[-.246,.152,.183][plan]
 tilt=-.086
 envelope()
 match plan:
  0:villa()
  1:compact()
  2:studio()
 street_view()
 sun=daylight()
 sun.rotation=Basis.looking_at(Vector3([.354,.172,-.173][plan],-.423,.956).normalized(),Vector3.UP).get_euler()
 for l in lights:glow.append(l.light_energy)
 adapt()

func envelope():
 box(Vector3(0,-.112,0),Vector3(hw*2.,.224,hd*2.),"dbcdaf" if plan==0 else "b59069",MARBLE if plan==0 else WOOD)
 box(Vector3(0,high+.12,0),Vector3(hw*2.,.24,hd*2.),lime,PANEL)
 for side in [-1.,1.]:
  block(Vector3(side*hw,high*.5,.0),Vector3(.162,high,hd*2.),lime,PANEL)
  box(Vector3(side*(hw-.092),.067,.0),Vector3(.048,.132,hd*2.),walnut,WOOD)
 block(Vector3(.0,high*.5,hd),Vector3(hw*2.,high,.159),lime,PANEL)
 box(Vector3(.0,.062,hd-.105),Vector3(hw*2.,.124,.058),walnut,WOOD)
 # Camera / capsule limit matches the outer safety barrier.
 hull(Vector3(.0,high*.5,-hd+.094),Vector3(hw*2.,high,.125))
 var d=Vector3(start.x,.0,hd-.114)
 var wide=1.486 if plan==0 else 1.059
 box(d+Vector3.UP*1.145,Vector3(wide,2.29,.09),walnut,WOOD)
 for s in [-1.,1.]:
  box(d+Vector3(s*wide*.5,1.161,0),Vector3(.083,2.322,.159),CHARCOAL,METAL)
 box(d+Vector3.UP*2.316,Vector3(wide+.082,.083,.159),CHARCOAL,METAL)
 for i in range(1,8):box(d+Vector3(0,.279*i,-.047),Vector3(wide-.054,.014,.016),oak,WOOD)
 box(d+Vector3(wide*.344,.994,-.088),Vector3(.084,.434,.055),BLACK,METAL)
 box(d+Vector3(wide*.344,1.01,-.119),Vector3(.043,.274,.055),BRASS,METAL)
 box(d+Vector3(.0,.011,-.457),Vector3(wide+.157,.019,.767),tone,FABRIC)
 if plan!=0:
  box(d+Vector3(.0,1.584,-.061),Vector3(.318,.318,.017),"9f2e21",PANEL)
  text3("福",d+Vector3(.0,1.565,-.075),.21,"f7ce74",PI,.297,false,_mtr_font(true))

func pier(x,a,b0,z,h,yaw=false):
 var p=Vector3(x,h*.5,(a+b0)*.5)
 var sz=Vector3(.147,h,b0-a)
 if yaw:
  p=Vector3((a+b0)*.5,h*.5,z)
  sz=Vector3(b0-a,h,.147)
 block(p,sz,lime,PANEL)
 box(Vector3(p.x,.071,p.z),Vector3(sz.x+.036,.142,sz.z+.036),walnut,WOOD)

func passage(x,a,b0,c,h,w=1.23,across=false):
 # Full-width lintel, continuous skirting, actual opening between solids.
 var basis=Basis(Vector3.UP,PI*.5 if across else .0)
 var frame=Transform3D(basis,Vector3(c,.0,x) if across else Vector3(x,.0,c))
 for sign0 in [-1.,1.]:
  var edge=c+sign0*w*.5
  var lo=a if sign0<0. else edge
  var hi=edge if sign0<0. else b0
  if hi>lo: pier(x,lo,hi,x,h,across)
  box(frame*Vector3(.0,1.128,sign0*w*.5),abs_basis(across,.248,2.256,.054),walnut,WOOD)
 block(frame*Vector3(.0,(2.26+h)*.5,.0),abs_basis(across,.153,h-2.26,w+.021),lime,PANEL)
 box(frame*Vector3(.0,2.253,.0),abs_basis(across,.247,.074,w+.09),walnut,WOOD)

func abs_basis(across,w,h,d):
 return Vector3(d,h,w) if across else Vector3(w,h,d)

func glazing(a,b0,z,base,top,n):
 var span=(b0-a)/float(n)
 for i in n:
  var x=a+(i+.5)*span
  block(Vector3(x,(top+base)*.5,z),Vector3(span-.023,top-base,.026),"cbd9d8",GLASS)
 for j in n+1:box(Vector3(a+span*j,(top+base)*.5,z),Vector3(.058,top-base,.103),CHARCOAL,METAL)
 for y in [top,base]:box(Vector3((a+b0)*.5,y,z),Vector3(b0-a+.054,.055,.097),CHARCOAL,METAL)

func drapes(center,z,y,w,h):
 var span=w*.5
 var half_fold=minf(.46,.179*span)
 rod(Vector3(center-span,y+h-.008,z),Vector3(center+span,y+h-.008,z),.022,BRASS)
 if publish_surfaces or DisplayServer.get_name()=="headless":return
 for side in [-1.,1.]:
  var p=Vector3(center+side*(span-half_fold),y,z)
  var cloth=Linen.add(self,Linen.drape(),p,Basis.from_scale(Vector3(half_fold*1.73,h/3.53,.823)),"ebd9bb",tone,3)
  shutters.append([cloth,p.x,cloth.scale.x,center+side*span*.49,span*1.04])

func pendant(x,z,height,drop,diam=.61):
 var v=Vector3(x,height-drop,z)
 rod(v,Vector3(x,height,z),.011,CHARCOAL)
 post(Vector3(x,height-.034,z),.077,.061,BRASS)
 var r=diam*.5
 for j in range(-4,5):
  var rad=r*(1.-.031*j*j)
  post(v+Vector3.UP*r*j*.155,rad,.158*r,"ffe3b1",FABRIC,1.57)
  post(v+Vector3.UP*r*(j+.41)*.155,rad+.003,.008,oak,WOOD)
 post(v+Vector3.UP*r*.688,.068,.065,BRASS)
 lamp(v-Vector3.UP*(r*.719+.094),"ffdbab",1.424,3.88)

func wash(bx,bz,w,d,h):
 # Shower on the back wall with open entry. Vanity and cistern on the sides.
 var v=Vector3(bx,.0,bz)
 var s=1. if plan!=1 else -1.
 box(v+Vector3.UP*.012,Vector3(w-.151,.021,d-.155),"737776",TILE)
 var wall=v+Vector3(-s*(w*.5-.107),.0,-d*.091)
 box(wall+Vector3(0,1.318,d*.091),Vector3(.049,2.603,d-.167),tone,TILE)
 var sink=wall+Vector3(s*.289,.0,.0)
 block(sink+Vector3.UP*.438,Vector3(.522,.843,.779),walnut,WOOD)
 box(sink+Vector3.UP*.89,Vector3(.561,.069,.812),PAPER,MARBLE)
 post(sink+Vector3.UP*.956,.181,.098,PAPER,MARBLE)
 post(sink+Vector3(-.179*s,1.047,.186),.019,.264,SILVER)
 rod(sink+Vector3(-.179*s,1.179,.186),sink+Vector3(-.052*s,1.179,.053),.019,SILVER)
 box(wall+Vector3(s*.047,1.637,0),Vector3(.069,.893,.746),"a6bdc1",METAL)
 strip(wall+Vector3(s*.087,2.104,0),Vector3(.081,.029,.749),PAPER,2.307)
 var shower=v+Vector3(.0,.0,d*.5-.154)
 block(shower+Vector3(-s*(w*.5-.593),1.136,-.782),Vector3(.981,2.236,.038),"c1d4d4",GLASS)
 var tap=shower+Vector3(-s*(w*.5-.612),2.199,.0)
 rod(tap-Vector3.UP*1.114,tap,.021,SILVER)
 rod(tap,tap-Vector3.BACK*.41,.021,SILVER)
 post(tap-Vector3.BACK*.41,.145,.04,SILVER)
 var wc=v+Vector3(s*(w*.5-.579),.0,-d*.5+.254)
 if plan==1:wc=Vector3(bx-.063,.0,bz-d*.5+.254)
 block(wc+Vector3.UP*.382,Vector3(.436,.712,.246),PAPER,MARBLE)
 post(wc+Vector3(0,.266,.279),.193,.478,WHITE,MARBLE)
 post(wc+Vector3(0,.524,.279),.204,.037,lime,MARBLE)
 hull(wc+Vector3(0,.266,.279),Vector3(.406,.528,.406))
 strip(v+Vector3.UP*(h-.044),Vector3(.544,.054,.282),WHITE,2.034)
 lamp(v+Vector3.UP*(h-.257),"fff1e4",1.649,4.165)

func bed_at(v,yaw,width,height):
 var t=Transform3D(Basis(Vector3.UP,yaw),v)
 block(v+Vector3.UP*.232,Vector3(2.124,.461,width),walnut,WOOD,yaw)
 hull(v+Vector3.UP*.538,Vector3(2.165,.342,width),yaw)
 var pad=width+.138
 box(t*Vector3(-1.113,.587,.0),Vector3(.123,1.176,pad),oak,WOOD,yaw)
 for k in 7:
  box(t*Vector3(-1.032,.75,(k-3)*pad/7.),Vector3(.09,.758,pad*.14),tone,FABRIC,yaw)
 if not publish_surfaces:
  Linen.pillow(self,v+Vector3.UP*.512,Vector3(2.131,.312,width),t.basis,"efe7d6",oak)
  Linen.add(self,Linen.cloth(width),v-Vector3.UP*.091,t.basis,"f1e9d6",tone,1)
  for s in [-1.,1.]:
   Linen.pillow(self,t*Vector3(-.812,.808,s*width*.233),Vector3(.437,.268,width*.428),t.basis*Basis(Vector3.BACK,-.664),"fff0dd",oak)
   Linen.pillow(self,t*Vector3(-.617,.824,s*width*.21),Vector3(.331,.193,width*.329),t.basis*Basis(Vector3.BACK,-.851),tone,oak)
 if plan!=1:
  for s in [-1.,1.]:
   var base=t*Vector3(-.804,.0,s*(width*.5+.346))
   block(base+Vector3.UP*.261,Vector3(.489,.522,.489),oak,WOOD)
   post(base+Vector3.UP*.562,.113,.076,BRASS)
   post(base+Vector3.UP*.736,.016,.32,BRASS)
   post(base+Vector3.UP*.964,.164,.249,"fcdcae",FABRIC,1.622)
   lamp(base+Vector3.UP*1.093,"ffc082",.75,2.506)
 lamp(v+Vector3.UP*(height-.343),"ffe1bd",1.235,4.53)
 post(v+Vector3.UP*(height-.058),.242,.091,BRASS)
 post(v+Vector3.UP*(height-.109),.223,.025,WHITE,PANEL,1.986)

func wardrobe(p,width,yaw,h):
 var frame=Transform3D(Basis(Vector3.UP,yaw),p)
 block(p+Vector3.UP*h*.5,Vector3(width,h,.574),walnut,WOOD,yaw)
 var n=maxi(2,roundi(width/.523))
 for j in n:
  var x=(j-(n-1)*.5)*width/n
  box(frame*Vector3(x,h*.5,.303),Vector3(width/n-.013,h-.096,.043),oak if j!=1 else lime,WOOD,yaw)
  box(frame*Vector3(x+.137,1.028,.342),Vector3(.017,.416,.039),BRASS,METAL,yaw)

func galley(x,z,width):
 # Furnish the wall from floor to cornice, with the worktop kept clear
 # in the centre so a poured cup can be put down without clipping the hob.
 var p=Vector3(x,.0,z)
 var n=maxi(3,roundi(width/.561))
 block(p+Vector3.UP*.434,Vector3(width,.868,.658),walnut,WOOD)
 box(p+Vector3.UP*.902,Vector3(width+.018,.072,.682),"f2e0c3",MARBLE)
 for i in n:
  var c=p+Vector3.RIGHT*(i-(n-1)*.5)*width/n
  box(c+Vector3(0,.458,-.344),Vector3(width/n-.012,.78,.032),tone,WOOD)
  box(c+Vector3(0,.785,-.373),Vector3(.209,.017,.028),BRASS,METAL)
  box(c+Vector3(0,2.091,.103),Vector3(width/n-.009,.709,.439),oak,WOOD)
  box(c+Vector3(0,1.807,-.124),Vector3(.229,.018,.031),BRASS,METAL)
  for k in 3:
   for j in 4:
    box(c+Vector3((k-1)*width/(3*n),1.037+.196*j,.298),Vector3(width/(3*n)-.005,.193,.022),["9eb6a8","819887","b2c4b8"][(j*k+i+seed0)%3],TILE)
 strip(p+Vector3(0,1.72,-.092),Vector3(width-.054,.032,.046),"ffdda7",2.22)
 var tap=p+Vector3(width*.273,.951,.0)
 box(tap,Vector3(.597,.023,.387),SILVER,METAL)
 box(tap+Vector3.UP*.017,Vector3(.536,.012,.314),"474e4b",METAL)
 rod(tap+Vector3.BACK*.244,tap+Vector3(0,.291,.244),.023,SILVER)
 rod(tap+Vector3(0,.291,.244),tap+Vector3(0,.291,.024),.021,SILVER)
 var hob=p+Vector3(-width*.27,.953,0)
 box(hob,Vector3(.732,.029,.431),BLACK,METAL)
 for sign0 in [-1.,1.]:post(hob+Vector3(.179*sign0,.024,0),.151,.019,"465156",METAL)
 var kettle=hob+Vector3(-.179,.033,0)
 post(kettle+Vector3.UP*.109,.123,.218,accent,METAL)
 post(kettle+Vector3.UP*.227,.126,.029,"e6c999",METAL)
 post(kettle+Vector3.UP*.263,.038,.051,walnut,WOOD)
 rod(kettle+Vector3(.113,.162,0),kettle+Vector3(.244,.254,0),.03,accent)
 tea_at=p+Vector3(.032,.939,-.134)
 lamp(p+Vector3(0,2.355,-.687),"fff4e0",1.274,3.58)

func runner(v,w,d,c):
 box(v+Vector3.UP*.016,Vector3(w,.026,d),c,FABRIC)
 for edge in [-1.,1.]:
  for j in 3:
   box(v+Vector3((w*.5-.073-j*.06)*edge,.032,0),Vector3(.023,.006,d-.144),tone,FABRIC)
   box(v+Vector3(0,.032,(d*.5-.073-j*.06)*edge),Vector3(w-.144,.006,.023),tone,FABRIC)
 for k in range(-4,5):
  var len0=d*(.094+.017*cos(k)+.031*sin(k*1.44))
  box(v+Vector3(w*.083*k,.032,d*.361-len0*.5),Vector3(.1,.006,len0),accent,FABRIC)

func spindle(p,theta):
 var f=Transform3D(Basis(Vector3.UP,theta),p)
 for s in [-1.,1.]:
  for t in [-1.,1.]:
   rod(f*Vector3(s*.181,.032,t*.197),f*Vector3(.144*s,.424,t*.166),.021,walnut,WOOD)
  rod(f*Vector3(s*.191,.394,-.177),f*Vector3(s*.208,.828,-.202),.026,walnut,WOOD)
 box(f*Vector3(.0,.453,0),Vector3(.456,.102,.465),tone,FABRIC,theta)
 box(f*Vector3(.0,.814,-.204),Vector3(.467,.128,.085),oak,WOOD,theta)
 for i in 5:box(f*Vector3((i-2)*.064,.646,-.191),Vector3(.021,.311,.019),oak,WOOD,theta)
 hull(f*Vector3(.0,.427,.0),Vector3(.451,.854,.451),theta)

func dining(p,width,n):
 block(p+Vector3.UP*.74,Vector3(width,.088,.996),oak,WOOD)
 hull(p+Vector3.UP*.334,Vector3(width-.229,.657,.798))
 for s in [-1.,1.]:
  box(p+Vector3((width*.5-.196)*s,.351,0),Vector3(.141,.702,.773),walnut,WOOD)
  for i in n:
   var x=(i-(n-1)*.5)*width/n
   spindle(p+Vector3(x,0,.814*s),PI if s>0 else .0)
   var place=p+Vector3(x,.786,.314*s)
   box(place+Vector3.UP*.009,Vector3(.503,.016,.331),tone,FABRIC)
   post(place+Vector3.UP*.031,.124,.022,PAPER,MARBLE)
   post(place+Vector3.UP*.083,.084,.094,WHITE,MARBLE)
   post(place+Vector3.UP*.133,.071,.006,"cab18d",MARBLE)
   for j in 2:box(place+Vector3(.163+j*.027,.023,.0),Vector3(.008,.011,.228),BRASS,METAL)
   post(place+Vector3(-.169,.085,-.116*s),.034,.137,"d6e5e1",GLASS)
 bouquet(p+Vector3.UP*.786)

func bouquet(p):
 post(p+Vector3.UP*.131,.104,.259,accent,MARBLE)
 post(p+Vector3.UP*.282,.063,.064,accent,MARBLE)
 for j in 9:
  var phi=j*2.42
  var q=p+Vector3(cos(phi)*.229,.624+.121*cos(phi*2.11),sin(phi)*.176)
  rod(p+Vector3.UP*.223,q,.007,"445334",WOOD)
  var bloom=Basis(Vector3.UP,-phi)*Basis(Vector3.BACK,-.52)
  var petal=["d89660","e8ba7b","eaefdb"][j%3]
  for k in 5:
   var face=bloom*Basis(Vector3.UP,TAU*k/5.)*Basis(Vector3.BACK,.462)
   part(2,q+face.x*.034,Vector3(.081,.026,.061),face,petal,FABRIC,.0)
  part(2,q+bloom.y*.014,Vector3(.051,.044,.051),bloom,"d6a646",FABRIC,.0)
  part(2,q.lerp(p+Vector3.UP*.215,.34),Vector3(.188,.047,.071),Basis(Vector3.UP,-phi)*Basis(Vector3.BACK,.694),"65794b",FABRIC,.0)

func print_at(v,yaw,width,height,leaf=0):
 # Relief serigraph. Stacked rolling ridges and a rising sun.
 var f=Transform3D(Basis(Vector3.UP,yaw),v)
 box(v,Vector3(width,height,.091),walnut,WOOD,yaw)
 box(f*Vector3(0,0,.047),Vector3(width-.069,height-.068,.023),"eadcbd",PANEL,yaw)
 if not leaf:
  part(1,f*Vector3(width*.191,height*.187,.069),Vector3(height*.217,.014,height*.217),f.basis*Basis(Vector3.RIGHT,PI*.5),"bc5233",PANEL,.0)
 for j in 2:
  for k in 47:
   var u=k/47.
   var h=(.418+.106*sin((u+leaf)*6.87+seed0%5-j*2.)+.041*cos((u+leaf)*11.332-j*.811)-.145*j)*height
   box(f*Vector3((u-.489)*width*.83,h*.5-height*.396,.081+.017*j),Vector3(width*.01794,h,.017),tone if not j else oak,PANEL,yaw)

func media(stem,theta,w):
 var f=Transform3D(Basis(Vector3.UP,theta),stem)
 var h=w*.562
 box(stem,Vector3(w+.044,h+.04,.071),BLACK,METAL,theta)
 if not publish_surfaces and DisplayServer.get_name()!="headless":
  var panel=MeshInstance3D.new()
  panel.mesh=QuadMesh.new()
  panel.mesh.size=Vector2(w,h)
  panel.transform=f.translated_local(Vector3(.0,.0,.039))
  panel.layers=2
  panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  tv=ShaderMaterial.new()
  tv.shader=Screen
  tv.set_shader_parameter("resolution",Vector2(1152.,648.))
  tv.set_shader_parameter("reflection",b.tex("apart_r.png"))
  tv.set_shader_parameter("numerals",b.tex("numerals054.png"))
  tv.set_shader_parameter("reflectivity",.326)
  tv.set_shader_parameter("intensity",1.066)
  tv.set_shader_parameter("tile",Vector4(0.,0.,1.,1.))
  tv.set_shader_parameter("data_sheet",b.tex("viewplate0.png"))
  panel.material_override=tv
  add_child(panel)
 strip(f*Vector3(.341*w,-h*.5-.013,.039),Vector3(.026,.01,.012),JADE,1.28,theta)

func books(p,yaw,w,h,n):
 var f=Transform3D(Basis(Vector3.UP,yaw),p)
 block(f*Vector3(0,h*.5,-.143),Vector3(w,h,.061),walnut,WOOD,yaw)
 hull(f*Vector3(0,h*.5,0),Vector3(w,h,.344),yaw)
 for s in [-1.,1.]:box(f*Vector3(s*w*.5,h*.5,0),Vector3(.036,h,.355),walnut,WOOD,yaw)
 for j in n+1:
  var y=h*j/n
  box(f*Vector3(0,y,.0),Vector3(w,.041,.348),oak,WOOD,yaw)
  if not j:continue
  var count0=roundi(w/.063)
  for i in range(1,count0-1):
   if (i>count0*.354 and i<count0*.703 and j%2==0) or ((i+j)%14==1):continue
   var x=float(i)/count0*w-w*.5
   var bh=minf(h/n-.055,.224+.058*sin(i*2.354+j))
   var ink=[tone,"c78c52",lime,accent,"d6b18b","657775"][(i*j+i+j+seed0)%6]
   box(f*Vector3(x,y-h/n+.021+bh*.5,.037),Vector3(w/count0-.004,bh,.235),ink,PANEL,yaw)
   box(f*Vector3(x,y-h/n+.064,.156),Vector3(w/count0-.014,.012,.007),BRASS,METAL,yaw)
  if j==n:strip(f*Vector3(0,y-.027,.124),Vector3(w-.017,.015,.043),"ffd091",1.507,yaw)

func halo(x,z,y,r,slant):
 var f=Transform3D(Basis(Vector3.BACK,slant),Vector3(x,y,z))
 for i in 48:
  var a=TAU*i/48.
  var b0=TAU*(i+1)/48.
  var u=f*Vector3(sin(a)*r,.0,cos(a)*r)
  var v=f*Vector3(sin(b0)*r,.0,cos(b0)*r)
  beam(u,v,.041,.076,BRASS)
  beam(u-Vector3.UP*.045,v-Vector3.UP*.045,.034,.023,"ffe5b5",PANEL,2.264)
  if i%16==0:rod(u,Vector3(u.x,high,u.z),.006,CHARCOAL)



func villa():
 # A single-height private wing brackets the full-height living and dining court.
 var low=2.91
 passage(1.724,-8.2,-5.175,-6.642,low,1.133,true)
 pier(0,-5.175,-2.678,1.724,low,true)
 passage(-2.678,-3.76,1.724,.286,low,1.467)
 pier(-5.175,1.724,7.,0,low)
 pier(0,-2.678,-.879,1.724,low,true)
 passage(-.879,1.724,7.,3.845,low,1.633)
 for r in [Vector3(-5.439,-1.018,5.522),Vector3(-4.539,4.362,7.322)]:
  box(Vector3(r.x,low+.089,r.y),Vector3(r.z,.178,5.483 if r.y<0 else 5.276),lime,PANEL)
 # Fluted walnut over the stepped service volume. Narrow brass reveal at the soffit.
 for pair in [[-2.678,-1.018,5.483],[-.879,4.362,5.276]]:
  var p=Vector3(pair[0],4.332,pair[1])
  box(p,Vector3(.188,2.811,pair[2]),walnut,WOOD)
  for j in 35:box(p+Vector3(.114,0,(j-17)*pair[2]/35.),Vector3(.081,2.779,.034),oak,WOOD)
  strip(p+Vector3(.157,-1.408,0),Vector3(.041,.042,pair[2]),"ffdc99",1.94)
 box(Vector3(-1.761,4.335,1.724),Vector3(1.834,2.788,.167),walnut,WOOD)
 box(Vector3(-5.44,4.31,-3.76),Vector3(5.53,2.827,.21),walnut,WOOD)
 for k in 13:box(Vector3(-2.233+k*.822,high-.111,1.625),Vector3(.163,.222,10.766),walnut,WOOD)
 for side in [-1.,1.]:
  strip(Vector3(2.826+side*5.145,high-.264,1.625),Vector3(.023,.047,10.694),"ffdcaa",2.157)
 glazing(-8.09,-2.701,-3.76,.022,low,4)
 glazing(-2.628,-1.257,-3.76,.022,2.91,1)
 glazing(1.344,8.14,-3.76,.022,2.91,4)
 glazing(-2.635,8.14,-3.76,2.938,high,6)
 box(Vector3(2.743,2.91,-3.76),Vector3(10.85,.127,.164),CHARCOAL,METAL)
 drapes(-5.377,-3.559,.017,5.258,2.744)
 # Sleeping room and ensuite.
 bed_at(Vector3(-6.894,.0,-1.036),.0,BED_WIDTH[0],low)
 runner(Vector3(-6.213,0,-1.041),3.381,3.714,"c7aa81")
 wardrobe(Vector3(-4.348,.0,1.335),2.643,PI,2.642)
 print_at(Vector3(-8.061,1.95,-1.04),PI*.5,2.161,1.091)
 plant(Vector3(-3.388,0,-2.602),1.001,oak)
 wash(-6.687,4.362,3.025,5.276,low)
 # U-shaped back kitchen with a continuous clear way around the central island.
 galley(-3.02,6.573,4.019)
 block(Vector3(-4.761,.448,3.883),Vector3(.634,.886,3.891),tone,WOOD)
 box(Vector3(-4.761,.924,3.883),Vector3(.692,.07,3.926),PAPER,MARBLE)
 for i in 4:
  var a=Vector3(-4.757,.963,2.696+i*.389)
  post(a+Vector3.UP*.134,.127,.268,[PAPER,oak,tone,accent][i],MARBLE)
  post(a+Vector3.UP*.283,.135,.027,walnut,WOOD)
 block(Vector3(-2.872,.462,3.83),Vector3(.916,.918,1.941),walnut,WOOD)
 box(Vector3(-2.872,.954,3.83),Vector3(.969,.076,1.994),PAPER,MARBLE)
 var tray=Vector3(-2.866,.996,3.424)
 post(tray+Vector3.UP*.024,.26,.048,oak,WOOD)
 for i in 6:
  var phi=i*TAU/6.
  part(2,tray+Vector3(.153*cos(phi),.116,.153*sin(phi)),Vector3(.133,.142,.133),Basis.IDENTITY,["d19b43","9c3625","93a75c"][i%3],PANEL,.0)
 cups(Vector3(-2.82,.996,4.245))
 pendant(-2.83,3.72,low,.623,.418)
 # Garden lounge and the adjoining six-seat dining space.
 runner(Vector3(4.688,.0,-.81),5.188,4.287,"c1a581")
 salon(Vector3(3.132,.0,-.813),PI*.5,4,tone,oak)
 salon(Vector3(5.94,.0,1.031),PI,2,lime,walnut)
 table_low(Vector3(4.856,.0,-.885),1.329,"dcc9ae")
 lantern_post(Vector3(3.119,0,.989),1.273)
 media(Vector3(7.898,1.528,-.823),-PI*.5,2.459)
 box(Vector3(7.972,1.642,-.823),Vector3(.058,3.284,3.137),"9b897a",MARBLE)
 block(Vector3(7.79,.31,-.823),Vector3(.591,.603,3.151),walnut,WOOD)
 for j in 6:box(Vector3(7.48,.296,-.823+(j-2.5)*.514),Vector3(.031,.463,.496),oak,WOOD)
 for j in [-1.,1.]:books(Vector3(7.835,.0,-.823+j*2.04),-PI*.5,.939,3.264,7)
 halo(4.762,-.817,3.78,1.541,.23)
 halo(4.762,-.817,3.39,.963,-.336)
 lamp(Vector3(4.762,2.96,-.817),"ffdfba",3.259,6.119,true)
 dining(Vector3(4.39,0,4.469),3.031,3)
 for i in 3:pendant(3.314+i*1.055,4.479,high,3.108+.159*i,.624)
 print_at(Vector3(4.339,1.711,6.842),PI,3.319,1.693)
 plant(Vector3(7.417,0,5.877),1.984,"a47952")
 block(Vector3(1.526,.496,5.772),Vector3(.386,.982,1.68),walnut,WOOD)
 magazines(Vector3(1.518,.987,5.259),-.114,3)
 post(Vector3(1.507,1.018,6.257),.137,.062,BRASS)
 lamp(Vector3(.49,2.441,5.804),"ffdeb2",1.611,4.72)
 garden()

func garden():
 # Continue the roof to the upper edge of the off-axis street projection.
 # The beam line and soffit hide the top seam even viewed from the garden.
 for i in 14:box(Vector3(-2.293+i*.777,high-.105,-5.375),Vector3(.119,.211,3.253),walnut,WOOD)
 box(Vector3(2.743,high-.165,-6.924),Vector3(10.924,.33,.141),oak,WOOD)
 strip(Vector3(2.743,high-.316,-6.84),Vector3(10.896,.024,.033),"ffddab",1.34)
 # Deep covered loggia, slatted trellis, planted edge with inset path lights.
 box(Vector3(.0,.008,-5.366),Vector3(16.199,.016,3.148),"a37d55",WOOD)
 for j in 18:box(Vector3(.0,.017,-3.894-j*.173),Vector3(16.179,.003,.011),walnut,WOOD)
 for j in 12:box(Vector3(-7.938,2.923,-3.997-j*.247),Vector3(.331,.104,.093),walnut,WOOD)
 for j in 21:box(Vector3(-8.037,1.445,-3.888-j*.139),Vector3(.113,2.89,.049),oak,WOOD)
 box(Vector3(-5.434,2.973,-5.382),Vector3(5.521,.182,3.25),walnut,WOOD)
 for x in [-7.935,-2.974]:
  block(Vector3(x,1.488,-6.596),Vector3(.176,2.908,.191),walnut,WOOD)
  strip(Vector3(x,.498,-6.49),Vector3(.112,.176,.024),"ffcc81",1.903)
 block(Vector3(.0,.304,-6.803),Vector3(16.188,.606,.273),"c9b797",MARBLE)
 box(Vector3(.0,.623,-6.802),Vector3(16.2,.053,.304),oak,WOOD)
 for i in 21:box(Vector3((i-10)*.782,.867,-6.817),Vector3(.031,.443,.042),CHARCOAL,METAL)
 box(Vector3(.0,1.103,-6.802),Vector3(16.199,.047,.058),CHARCOAL,METAL)
 salon(Vector3(-5.429,.021,-5.986),.0,3,lime,walnut)
 table_low(Vector3(-5.419,.021,-4.847),.794,"d2ba86",false)
 for i in 6:
  plant(Vector3(7.471-i*.886,.021,-6.095),.825+.33*sin(i*2.42),[walnut,tone,lime][i%3])
 for pos in [Vector3(-7.387,0,-5.431),Vector3(-2.206,0,-5.975),Vector3(7.416,0,-4.731)]:
  plant(pos,1.767,"82664a")
 lamp(Vector3(-5.35,2.697,-5.45),"ffda94",1.318,4.566)

func compact():
 # Split between a family room with a folding table and a sliding sleep bay.
 var split=.414
 passage(split,-hd,.378,-.617,high,1.068)
 pier(0,split,hw,.378,high,true)
 passage(split,.378,hd,1.65,high,1.074)
 wash(1.767,1.794,2.706,2.832,high)
 box(Vector3(.0,.334,-3.096),Vector3(6.1,.668,.213),lime,TILE)
 box(Vector3(.0,2.541,-3.091),Vector3(6.1,.234,.227),lime,PANEL)
 glazing(-3.042,.375,-3.091,.668,2.43,3)
 glazing(.432,3.028,-3.091,.668,2.43,3)
 for y in [.932,1.185]:box(Vector3(0,y,-3.026),Vector3(6.04,.026,.032),SILVER,METAL)
 drapes(1.729,-2.895,.667,2.541,1.799)
 bed_at(Vector3(1.807,.0,-1.938),PI,BED_WIDTH[1],high)
 wardrobe(Vector3(1.977,.0,-.036),1.925,PI,2.445)
 print_at(Vector3(2.966,1.864,-1.899),-PI*.5,1.023,.708)
 # Front-load washer, tiled return and compact, single-wall hob.
 galley(-1.564,2.795,1.736)
 block(Vector3(-2.718,.445,2.807),Vector3(.591,.885,.618),"f6f4ec",METAL)
 for j in 3:
  var r=.463-.055*j
  part(1,Vector3(-2.718,.424,2.489-.016*j),Vector3(r,.026,r),Basis(Vector3.RIGHT,PI*.5),[SILVER,CHARCOAL,"335066"][j],METAL,.0)
 box(Vector3(-2.712,.788,2.478),Vector3(.487,.091,.015),CHARCOAL,METAL)
 strip(Vector3(-2.891,.793,2.46),Vector3(.061,.013,.017),JADE,1.514)
 # Wall-hung leaf, stools and a small ceramic tea service.
 block(Vector3(-2.698,.752,.827),Vector3(.673,.067,1.202),oak,WOOD)
 for z in [.394,1.268]:
  rod(Vector3(-3.01,.184,z),Vector3(-2.386,.72,z),.027,walnut,WOOD)
  var p=Vector3(-1.998,0,z)
  post(p+Vector3.UP*.453,.168,.068,accent,FABRIC)
  post(p+Vector3.UP*.217,.044,.433,walnut,WOOD)
  post(p+Vector3.UP*.034,.137,.063,BRASS)
  hull(p+Vector3.UP*.247,Vector3(.342,.486,.342))
 cups(Vector3(-2.615,.791,1.154))
 magazines(Vector3(-2.658,.79,.558),-.08)
 print_at(Vector3(-2.966,1.563,.884),PI*.5,.858,.723)
 pendant(-2.448,.829,high,.574,.345)
 runner(Vector3(-1.656,0,-1.35),2.305,2.128,"d7b779")
 salon(Vector3(-2.493,.0,-1.201),PI*.5,2,tone,oak)
 table_low(Vector3(-1.474,.0,-1.316),.644,"ddc39f")
 media(Vector3(.268,1.442,-2.091),-PI*.5,1.171)
 block(Vector3(.118,.279,-2.075),Vector3(.413,.556,1.218),walnut,WOOD)
 block(Vector3(-1.492,.289,-2.83),Vector3(2.812,.578,.386),oak,WOOD)
 box(Vector3(-1.498,.615,-2.833),Vector3(2.33,.082,.391),accent,FABRIC)
 plant(Vector3(-2.679,.678,-2.833),.552,"ae6f46")
 post(Vector3(-1.317,2.595,-.785),.215,.091,PAPER,PANEL,1.981)
 lamp(Vector3(-1.317,2.384,-.785),"fff1da",1.38,4.102)
 # Pulley-driven drying rail. It remains above the built-in window seat.
 drying=Node3D.new()
 add_child(drying)
 drying.position=Vector3(-1.517,2.412,-2.615)
 prop(drying,Vector3.ZERO,Vector3(1.89,.026,.031),SILVER,METAL)
 for j in 3:
  var x=(j-1)*.556
  prop(drying,Vector3(x,-.226,0),Vector3(.437,.501,.033),[PAPER,accent,tone][j],FABRIC)
  for k in 3:prop(drying,Vector3(x,-.359-k*.031,.0),Vector3(.447,.011,.036),oak,FABRIC)
 for x in [-2.339,-.719]:rod(Vector3(x,high,-2.615),Vector3(x,1.687,-2.615),.008,CHARCOAL)

func studio():
 # Studio and living room span the façade. A glazed sleeping alcove and
 # the independent wet room occupy opposing corners by the entrance.
 passage(1.279,.462,hd,1.589,high,1.211)
 passage(-2.483,1.711,hd,2.639,high,1.092)
 pier(0,-hw,-2.483,1.711,high,true)
 wash(-3.581,3.064,2.197,2.709,high)
 block(Vector3(2.964,.632,.462),Vector3(3.365,1.264,.16),walnut,WOOD)
 glazing(1.289,4.582,.462,1.279,high,5)
 drapes(2.954,.656,1.212,3.259,1.903)
 bed_at(Vector3(2.983,.0,3.064),PI*.5,BED_WIDTH[2],high)
 print_at(Vector3(2.965,1.885,4.262),PI,1.418,.998)
 wardrobe(Vector3(4.271,.0,1.38),1.232,-PI*.5,2.64)
 galley(-1.324,4.001,2.069)
 block(Vector3(.0,.183,-4.299),Vector3(9.2,.366,.244),walnut,WOOD)
 glazing(-4.581,4.581,-4.303,.388,3.056,9)
 for y in [1.021,2.527]:box(Vector3(0,y,-4.237),Vector3(9.111,.036,.04),CHARCOAL,METAL)
 for i in 9:box(Vector3(-4.091+i*1.022,3.087,0),Vector3(.092,.186,8.711),walnut,WOOD)
 for z in [-2.7,1.19]:
  box(Vector3(.0,2.902,z),Vector3(9.2,.084,.074),CHARCOAL,METAL)
  for i in 7:
   var p=Vector3((i-3)*1.376,2.769,z)
   post(p,.069,.204,CHARCOAL)
   post(p-Vector3.UP*.109,.048,.018,PAPER,PANEL,2.552)
 runner(Vector3(-2.818,.0,-1.355),3.168,3.317,"bfa482")
 salon(Vector3(-1.705,0,-1.179),-PI*.5,3,tone,walnut)
 table_low(Vector3(-2.85,0,-1.282),.97,"c9c4b1")
 lantern_post(Vector3(-1.708,0,.336),1.093)
 media(Vector3(-4.428,1.442,-1.428),PI*.5,1.596)
 block(Vector3(-4.392,.26,-1.428),Vector3(.383,.486,1.954),walnut,WOOD)
 for z in [-3.011,.157]:books(Vector3(-4.319,.0,z),PI*.5,1.166,2.548,6)
 plant(Vector3(-1.84,.0,-3.403),1.114,accent)
 print_at(Vector3(-3.48,1.507,1.547),PI,1.491,.967)
 lamp(Vector3(-2.779,2.365,-1.077),"ffdfb7",1.646,4.67)
 # Daylit print bench, swatch library, cutting mat and rollers.
 var desk=Vector3(2.068,.0,-1.168)
 block(desk+Vector3.UP*.824,Vector3(1.992,.095,.951),oak,WOOD)
 for sign0 in [-1.,1.]:
  for z0 in [-.369,.369]:
   rod(desk+Vector3(sign0*.864,.027,z0),desk+Vector3(sign0*.737,.805,z0),.032,walnut,WOOD)
 hull(desk+Vector3.UP*.387,Vector3(1.796,.773,.791))
 box(desk+Vector3.UP*.885,Vector3(1.582,.018,.676),"315847",PANEL)
 for i in 13:box(desk+Vector3((i-6)*.117,.898,0),Vector3(.004,.005,.673),"beaa68",PANEL)
 for j in 6:box(desk+Vector3(0,.898,(j-2.5)*.117),Vector3(1.579,.005,.004),"beaa68",PANEL)
 for j in 6:
  var p=desk+Vector3((j-2.5)*.124,.91,.052)
  box(p,Vector3(.116,.024,.309),THEMES[j%5][(j+seed0)%4],FABRIC,-.096)
 magazines(desk+Vector3(-.671,.901,-.04),.061,4)
 cups(desk+Vector3(.632,.904,.171))
 spindle(desk+Vector3(.0,.0,.819),PI)
 strip(Vector3(2.076,2.222,-1.19),Vector3(1.873,.043,.089),"ffeac7",2.)
 for j in [-1.,1.]:rod(Vector3(2.076+.673*j,2.222,-1.19),Vector3(2.076+.673*j,high,-1.19),.009,BLACK)
 books(Vector3(4.341,.0,-.537),-PI*.5,1.592,2.413,6)
 for i in 3:print_at(Vector3(4.528,1.692,-1.833-.796*i),-PI*.5,.722,1.172,1-i)
 easel(Vector3(1.936,.0,-3.319))
 lamp(Vector3(2.35,2.377,-2.028),"fff0db",1.97,4.816,true)

func easel(p):
 for s in [-1.,1.]:
  rod(p+Vector3(s*.499,.026,.242),p+Vector3(s*.192,2.084,-.109),.043,walnut,WOOD)
 rod(p+Vector3(0,.021,-.622),p+Vector3(0,1.941,.0),.042,walnut,WOOD)
 box(p+Vector3.UP*2.193,Vector3(.068,.893,.052),walnut,WOOD)
 box(p+Vector3(0,.825,.186),Vector3(1.34,.102,.264),oak,WOOD)
 box(p+Vector3(0,1.593,.163),Vector3(1.233,1.449,.061),walnut,WOOD)
 hull(p+Vector3.UP*1.017,Vector3(1.295,2.034,.677))
 if publish_surfaces or DisplayServer.get_name()=="headless":return
 for i in 3:
  var art=Node3D.new()
  art.position=p+Vector3(0,1.601,.202)
  add_child(art)
  var pal=THEMES[(i+seed0)%5]
  prop(art,Vector3.ZERO,Vector3(1.183,1.381,.023),pal[4],PANEL)
  for k in 3:
   var patch=Vector3((k-1)*.217,.148-.109*k,.016+.007*k)
   var item=prop(art,patch,Vector3(.461,.618,.013),pal[(k+i)%4],PANEL)
   item.rotation.z=i*.371-k*.743
  art.visible=i==0
  canvas.append(art)

# Only articulated items use independent nodes. All static surfaces are batched.
static var form={}
func prop(root,pt,sz,col,finish):
 var id=[sz,col,finish]
 if not form.has(id):
  var shape=BoxMesh.new()
  shape.size=sz
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(col)
  m.roughness=.82 if finish==FABRIC else .396
  m.metallic=.76 if finish==METAL else .0
  shape.material=m
  form[id]=shape
 var piece=MeshInstance3D.new()
 piece.mesh=form[id]
 piece.layers=2
 piece.position=pt
 root.add_child(piece)
 return piece

# Keep the original window camera, street layers, material and resolution.
# The generic threshold only tests the camera's back plane. Test the four
# side planes against the entire window quad, including its frame. A missed
# draw while looking away must force an immediate refresh when looking back.
class CourtWindow:
 extends "res://scripts/threshold.gd"

 static func in_view(camera:Transform3D,centre0:Vector3,size0:Vector2,tangent:float,aspect0:float)->bool:
  var eye_to_pane=centre0-camera.origin
  var xf=camera.basis
  var ahead=-xf.z
  for n in [ahead*tangent*aspect0+xf.x,ahead*tangent*aspect0-xf.x,ahead*tangent+xf.y,ahead*tangent-xf.y]:
   var reach=absf(n.x)*size0.x+absf(n.y)*size0.y
   if n.dot(eye_to_pane)+reach<-.15:return false
  return true

 func update(force=false):
  if not force and running and g.air.indoors:
   var lens=g.cam
   if lens.projection==Camera3D.PROJECTION_PERSPECTIVE and lens.keep_aspect==Camera3D.KEEP_HEIGHT:
    var viewport=lens.get_viewport().get_visible_rect().size
    var pose=lens.get_global_transform_interpolated() if lens.is_physics_interpolated_and_enabled() else lens.global_transform
    var mid=explore.ORIGIN+Vector3(.0,half.y,-boundary)
    if not in_view(pose,mid,half,tan(deg_to_rad(lens.fov)*.5),viewport.x/maxf(1.,viewport.y)):
     last_update=-10
     return
  super.update(force)

func street_view():
 if publish_surfaces or DisplayServer.get_name()=="headless":return
 var quad=MeshInstance3D.new()
 quad.mesh=QuadMesh.new()
 quad.mesh.size=Vector2(2.*hw,high+.02)
 quad.mesh.center_offset=Vector3(.0,high*.5,-hd)
 quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 quad.layers=2
 panorama=ShaderMaterial.new()
 panorama.shader=preload("res://shaders/threshold.gdshader")
 panorama.set_shader_parameter("upper",Vector3(hw,high,hd))
 panorama.set_shader_parameter("lower",Vector3(-hw,.0,-hd))
 panorama.set_shader_parameter("patina",b.tex("flow.png"))
 panorama.set_shader_parameter("panorama",b.tex("apart_r.png"))
 quad.material_override=panorama
 add_child(quad)
 var pane=CourtWindow.new()
 e.room.add_child(pane)
 pane.build(e,12,panorama,[high,-1])
 if pane.running:
  # Use the street layers here. The generic distant skyline excludes
  # suburban housing, park trees, surface furnishings and nearby trams.
  pane.window.cull_mask=1|2
  pane.centre=e.estate_window
  pane.front_axis=Basis(Vector3.UP,e.estate_yaw)
  pane.lateral_scale=1.
  pane.elevated=plan!=0 or floor_no>1
  pane.waterside=false
 e.threshold=pane
 g.air.threshold=pane


func adapt():
 super.adapt()
 mood(.991)
 g.air.env.ambient_light_energy=.391
 g.air.env.ambient_light_color=Color("dce5e7")
 sun.light_color=Color("ffe7c7")
 sun.light_energy=[1.214,2.331,.423,.0][g.air.clock_id]*(1.-.751*g.air.showers)
 if panorama:panorama.set_shader_parameter("night",g.air.night)

func fit(p:Vector3):
 var roof=high
 if plan==0 and (p.x< -2.66 or p.x< -.873 and p.z>1.724):roof=2.9
 return Vector3(clampf(p.x,-hw+.244,hw-.244),clampf(p.y,.202,roof-.167),clampf(p.z,-hd+.263,hd-.226))

func tick(dt:float):
 total+=dt
 if tv and zone()==4:
  var drift=.026+.023*sin(total*.213)
  tv.set_shader_parameter("tile",Vector4(drift,drift,1.-2.*drift,1.-2.*drift))
 # Settled fittings must not dirty transforms and light lists every frame.
 if not moving_props:return
 moving_props=false
 for sh in shutters:
  var x=sh[3 if closed else 1]
  var width=sh[4 if closed else 2]
  if not is_equal_approx(sh[0].position.x,x):
   sh[0].position.x=move_toward(sh[0].position.x,x,dt*1.24)
   moving_props=true
  if not is_equal_approx(sh[0].scale.x,width):
   sh[0].scale.x=move_toward(sh[0].scale.x,width,dt*2.463)
   moving_props=true
 if drying:
  var y=1.687 if lowered else 2.412
  if not is_equal_approx(drying.position.y,y):
   drying.position.y=move_toward(drying.position.y,y,dt*.936)
   moving_props=true
 for i in lights.size():
  var power=glow[i]*(.166 if dim else 1.)
  if is_equal_approx(lights[i].light_energy,power):continue
  lights[i].light_energy=move_toward(lights[i].light_energy,power,dt*3.26)
  moving_props=true

func action():
 dim=not dim
 moving_props=true
 g.sound.cue("click",-9.)
 g.notice("柔光模式" if dim else "明亮模式")

func zone():
 var p=local()
 if plan==0:
  if p.z< -3.76:return 3
  if p.x< -2.66 and p.z<1.724:return 1
  if p.x< -.864 and p.x> -5.17 and p.z>1.73:return 2
  if p.z<1.84 and p.x> -.81:return 4
 elif plan==1:
  if p.x>.409 and p.z<.371:return 1
  if p.x<.184 and p.z>1.41:return 2
  if p.x<.294 and p.z< -1.857:return 5
  if p.x<.37 and p.z<.65:return 4
 else:
  if p.x>1.279 and p.z>.461:return 1
  if p.x> -2.482 and p.x<.278 and p.z>2.291:return 2
  if p.x>.241 and p.z<.421:return 6
  if p.x<=.241 and p.z<1.491:return 4
 return 0

func label()->String:return "走出花园" if plan==0 else "回到楼下"
func hints()->String:
 var verb=["切换灯光","拉开窗帘" if closed else "合上窗帘","冲一杯茶","浇花","电视换台","升起晾衣架" if lowered else "放下晾衣架","换一幅画"][zone()]
 return "F  "+verb+"    ·    Q  "+("明亮模式" if dim else "柔光模式")

func use():
 match zone():
  1:
   closed=not closed
   moving_props=true
   g.sound.cue("door",-12.)
  2:
   if teacup:
    g.notice("茶已沏好，在灶台上。")
    return
   teacup=Node3D.new()
   add_child(teacup)
   teacup.position=tea_at
   for i in 3:
    var cup=MeshInstance3D.new()
    cup.mesh=CylinderMesh.new()
    cup.mesh.top_radius=[.091,.057,.048][i]
    cup.mesh.bottom_radius=[.067,.038,.047][i]
    cup.mesh.height=[.016,.081,.003][i]
    var mat=StandardMaterial3D.new()
    mat.albedo_color=Color(PAPER if i!=2 else "864c21")
    cup.mesh.material=mat
    cup.position.y=[.008,.056,.098][i]
    cup.layers=2
    teacup.add_child(cup)
   g.notice("刚沏了一杯热茶。")
  3:
   g.notice("泥土还是湿的。" if watered else "庭院的香草浇过水了。")
   watered=true
  4:
   channel=(channel+1)%6
   if tv:tv.set_shader_parameter("data_sheet",b.tex("viewplate"+str(channel)+".png"))
   g.sound.cue("click",-9.)
  5:
   lowered=not lowered
   moving_props=true
   g.sound.cue("click",-11.)
  6:
   painting=(painting+1)%3
   for i in canvas.size():canvas[i].visible=i==painting
   g.notice(["版画   ·   翠峰","版画   ·   石澳","版画   ·   西环"][painting])
  _:action()
