extends "res://scripts/interior.gd"
# Shop plans carry baked irradiance, windows, staff positions and collisions.
# The joinery is fitted to each plan. Reassign every cached finish on entry.
const FITS={
 # paving, body, inset, walls, soffit, wood stain, lamp
 "jade":[1,"ddcfac","236151","e5e1bf","e0dccb",Vector3(.72,.81,.67),"fff4da"],
 "ferry":[2,"d9d4bc","335b74","bacfd3","eee7d4",Vector3(.64,.82,.98),"edf6ff"],
 "clay":[3,"d9bd8c","934231","dbc199","b78459",Vector3(.89,.72,.59),"ffdfac"],
 "walnut":[4,"754731","225350","b39970","685447",Vector3(.72,.69,.63),"ffdfa6"],
 "ink":[5,"999998","3b5462","677885","384853",Vector3(.41,.53,.72),"e7f1ff"],
 "rose":[1,"f0d4af","a44932","e3ba99","f1dcbf",Vector3(1.,.76,.69),"ffe5bd"],
 "linen":[5,"c8bdab","607357","d7d0b4","c5c3a8",Vector3(.86,.91,.84),"fff7db"],
 "ruby":[4,"714736","772630","563d39","4c3d38",Vector3(.65,.55,.53),"ffce8e"],
 "mica":[2,"dad0ab","688177","dcdabd","e7e7db",Vector3(.85,.91,.92),"fff5e1"],
 "indigo":[4,"825033","30416b","494b60","313042",Vector3(.53,.56,.76),"f3eaff"]
}
# First venue, coastal branch, market branch, other street addresses.
const STORES={
 "goldenpan":["jade","ferry","clay","rose"],
 "wingnoodle":["clay","mica","jade","rose"],
 "coastline":["ferry","linen","walnut","mica"],
 "tea":["walnut","mica","clay","linen"],
 "altitude":["ruby","ink","indigo","walnut"],
 "sunny":["jade","mica","rose","clay"],
 "hophings":["clay","ferry","jade","mica"],
 "seagull":["rose","mica","clay","jade"],
 "cheongshing":["mica","ferry","linen","jade"],
 "yaulei24":["linen","mica","ferry","jade"],
 "cosmovinyl":["indigo","ink","ruby","walnut"],
 "dayframe":["ink","linen","indigo","ferry"],
 "peninsula":["walnut","ferry","ruby","linen"],
 "hourglass":["linen","ink","walnut","mica"],
 "southwind":["jade","ferry","clay","rose"],
 "wharfcafe":["ferry","mica","walnut","jade"],
 "provision":["mica","ferry","clay","jade"],
 "bookseller":["walnut","linen","indigo","ferry"]
}
var branch=0
var scheme=[]
var span:Vector3
var roof=.0
var trim=""
var glow=""

static func location(tag:int,units)->int:
 if tag>=units.SHOP_BASE and tag<units.MARKET:return 1
 if tag>=units.MARKET and tag<units.BASE:return 2
 # Mix the low and high digits: the two low bits already determine trade
 # for many old addresses. The appearance must survive a save and a restart.
 return posmod((tag>>2)^(tag>>11)^(tag>>17),4)

static func furnish(scene,slug,material,bounds):
 if not STORES.has(slug):return
 var node=new()
 scene.room.add_child(node)
 node.fit_shop(scene,slug,material,bounds)

func fit_shop(scene,slug,mat,bounds):
 e=scene
 g=e.g
 b=e.b
 span=bounds
 roof=span.y
 branch=location(e.suites.tag,e.city.units)
 scheme=FITS[STORES[slug][branch]]
 trim=scheme[2]
 glow=scheme[6]
 name="Fit_"+slug+"_"+str(branch)
 mat.set_shader_parameter("shop_scheme",scheme[0])
 for i in 4:
  mat.set_shader_parameter(["shop_base","shop_accent","shop_wall","shop_ceiling"][i],Color(scheme[1+i]))
 mat.set_shader_parameter("shop_stain",scheme[5])
 for light in e.interior_lights:
  light.light_color=light.light_color.lerp(Color(glow),.64)
  light.light_energy*=.91 if scheme[0]==4 else .976
 finishes(b)
 deck(.0,Vector4(3.,3.1,roof,.5),glow)
 surface.set_shader_parameter("hall",mat.get_shader_parameter("panorama"))
 match slug:
  "goldenpan":diner()
  "wingnoodle":banners(.02,1.28,["雲","吞","麵"])
  "tea":tea_house()
  "sunny":banners(.0,1.25,["時","令","鮮","果"])
  "coastline":sails()
  "peninsula","bookseller":library(slug=="peninsula")
  "seagull":bakery()
  "cosmovinyl":sound_room()
  "altitude":dining()
  "cheongshing","yaulei24","provision","hophings":grocer(slug)
  "dayframe","hourglass":gallery(slug=="hourglass")
  "southwind","wharfcafe":saloon()
 bake()

func lantern(x,z,drop,r):
 var y=roof-drop
 post(Vector3(x,roof-drop*.5,z),.009,drop,BLACK)
 post(Vector3(x,roof-.03,z),.072,.068,trim)
 var p=Vector3(x,y,z)
 part(2,p,Vector3(2.*r,2.36*r,2.*r),Basis.IDENTITY,glow,BASIC,1.43)
 for i in range(-3,4):
  post(p+Vector3.UP*i*r*.297,r*sqrt(1.-pow(i*.248,2.))+.005,.008,"a9703a",WOOD)
 for s in [-1.,1.]:
  post(p+Vector3.UP*s*r*1.075,r*.49,.057,trim,WOOD)
  post(p+Vector3.UP*s*r*.998,r*.58,.014,BRASS)
 for i in 8:
  var axis=Vector3(sin(i*PI*.25),0,cos(i*PI*.25))
  for j in range(-2,2):
   var a=j*.53
   var end=a+.53
   var p1=p+(axis*cos(a)+Vector3.UP*1.18*sin(a))*r
   var p2=p+(axis*cos(end)+Vector3.UP*1.18*sin(end))*r
   rod(p1,p2,.006,"af7139",WOOD)

func banners(x,z,words):
 var half=words.size()*.16
 var bottom=maxf(2.32,roof-.688)
 var y=bottom+.489
 for s in [-1.,1.]:
  var point=Vector3(x+s*half,y,z)
  rod(point,point+Vector3.UP*(roof-y),.011,BRASS)
 rod(Vector3(x-half-.127,y,z),Vector3(x+half+.127,y,z),.025,"674330",WOOD)
 for i in words.size():
  var center=Vector3(x-half+.16+i*.32,y-.24,z)
  box(center,Vector3(.305,.49,.018),trim,FABRIC)
  for s in [-1.,1.]:
   var angle=0. if s>0 else PI
   box(center+Vector3(0,-.203,s*.011),Vector3(.3,.017,.005),"edcf93")
   text3(words[i if s>0 else words.size()-1-i],center+Vector3(0,0,s*.015),.212,PAPER,angle,.27)

func diner():
 if branch==2:
  banners(0.,.0,["金","海","茶","餐","廳"])
 else:
  for z in [-1.85,.0,1.43]:
   for i in [-1.,1.]:
    var x=i*.74
    if branch==1:
     var center=Vector3(x,roof-.19,z)
     box(center,Vector3(.39,.34,.37),trim,METAL)
     strip(center-Vector3.UP*.179,Vector3(.342,.028,.322),glow,1.82)
    else:lantern(x,z,.47,.178)
 for z in [-1.84,1.45]:
  for s in [-1.,1.]:
   box(Vector3(s*2.25,roof-.061,z),Vector3(3.03,.118,.079),trim,WOOD)
   strip(Vector3(s*2.25,roof-.13,z),Vector3(2.81,.018,.032),glow,1.33)

func tea_house():
 for z in [-2.56,.892]:
  for s in [-1.,1.]:
   var x=s*1.12
   for j in 4:
    box(Vector3(x+s*.104*j,roof-.083,z),Vector3(.057,.165,1.28),"70412b",WOOD)
   lantern(x+s*.152,z,.49,.148)
 if branch==2:banners(0.,2.24,["茗","香"])

func sails():
 # Successive timber ribs with a brass fillet follow the two ceiling tracks.
 for z in [-2.79,-.996,1.36,2.92]:
  for i in range(-6,7):
   var x=i*.155
   var dy=.15+.27*(.5+.5*cos(i*.53+z*.67))
   if branch==1:dy=.401-.247*absf(i/6.)
   if branch==2:dy=.18+.26*absf(i/6.)
   box(Vector3(x,roof-dy*.5,z),Vector3(.079,dy,.218),trim if branch!=2 else "91583a",WOOD)
   strip(Vector3(x,roof-dy-.009,z),Vector3(.075,.019,.207),glow,1.22)

func library(small):
 var width=1.44 if small else 1.25
 for j in 5:
  var z=-3.72+1.83*j
  if not small and j==2:continue
  if branch==1 or branch==3:
   for n in range(-4,5):
    box(Vector3(n*.262,roof-.116,z),Vector3(.152,.219,.772),"92643f",WOOD)
   strip(Vector3(0,roof-.241,z),Vector3(2.64,.041,.065),glow,1.54)
  else:
   for side in [-1.,1.]:
    var edge=Vector3(width*side,roof-.11,z)
    rod(edge,edge+Vector3.UP*.114,.037,BRASS)
    var p=edge-Vector3.UP*.612
    beam(edge,p,.125,.12,"603b27",WOOD)
    beam(p,edge-Vector3.RIGHT*side*.527,.113,.118,"ac8852",WOOD)
    beam(p-Vector3.RIGHT*.073*side,p-Vector3.RIGHT*.728*side+Vector3.UP*.64,.039,.052,BRASS)
   box(Vector3(0,roof-.105,z),Vector3(width*2.+.18,.209,.138),"643b26",WOOD)
   lantern(0.,z,.51,.21)
   if j%2==0:lamp(Vector3(0.,roof-.8,z),glow,.59,2.81)

func bakery():
 for side in [-1.,1.]:
  var x=side*.92
  for j in 4:
   var z=-2.8+j*1.65
   box(Vector3(x,roof-.061,z),Vector3(.53,.119,1.588),"956341",WOOD)
   for k in 5:
    box(Vector3(x+side*(k-2)*.105,roof-.138,z),Vector3(.033,.051,1.6),trim,WOOD)
   strip(Vector3(x,roof-.171,z),Vector3(.043,.025,1.28),glow,1.53)
 if branch==2:banners(.0,.73,["裕","記","餅","家"])

func sound_room():
 # Diffusers vary in depth along the two sides of the listening aisle.
 for s in [-1.,1.]:
  for j in range(-19,20):
   var z=.217*j
   var h=.105+.256*pow(sin(j*.764+s),2.)
   var x=s*(1.16+.063*sin(j*.51))
   box(Vector3(x,roof-h*.5,z),Vector3(.614,h,.189),"795039" if j%3 else trim,WOOD)
   if j%3==0:
    strip(Vector3(x,roof-h-.009,z),Vector3(.48,.019,.04),glow,1.27)
 for z in [-2.73,.0,1.8]:
  post(Vector3(0,roof-.166,z),.014,.342,BRASS)
  post(Vector3(0,roof-.35,z),.443,.057,"161b21")
  post(Vector3(0,roof-.383,z),.413,.024,glow,BASIC,1.13)
  post(Vector3(0,roof-.405,z),.373,.019,"1e2733")
  post(Vector3(0,roof-.416,z),.141,.018,trim,BASIC,.47)

func dining():
 # A series of recessed bronze and light coves either side of the track.
 for s in [-1.,1.]:
  for j in range(7):
   var x=s*(.69+.274*j)
   var h=.242+.15*cos(j*.609)
   box(Vector3(x,roof-h*.5,0),Vector3(.181,h,span.z*1.81),trim if j%2 else "986944",WOOD)
   if j%2==1:strip(Vector3(x,roof-h-.014,0),Vector3(.043,.027,span.z*1.803),glow,1.62)

func gallery(tall):
 # Suspended folded ribbons. Keep the central track lights uncovered.
 for s in [-1.,1.]:
  for i in range(29):
   var z=-4.85+.345*i
   var wave=sin(z*.827+branch)
   var x=s*(1.62+.38*wave)
   var h=(.944 if tall else .48)+.263*cos(z*1.14+s)
   var pos=Vector3(x,roof-h,z)
   rod(pos,Vector3(x,roof,z),.006,BRASS)
   var dir=Basis(Vector3.UP,s*.314*wave)*Basis(Vector3.FORWARD,s*.535*wave)
   part(0,pos,Vector3(.975,.061,.296),dir,"c19351" if i%4==0 else trim,METAL,.057)
   part(0,pos-dir.y*.037,Vector3(.964,.017,.059),dir,glow,BASIC,1.22)

func grocer(slug):
 if slug=="hophings":
  banners(.0,.36,["合","興"])
  return
 var half=1.23 if slug=="yaulei24" else 2.16
 for side in [-1.,1.]:
  var x=side*(span.x-.579)
  var z=.0
  box(Vector3(x,roof-.072,z),Vector3(.732,.147,span.z*1.93),trim,METAL)
  strip(Vector3(x-side*.367,roof-.121,z),Vector3(.033,.042,span.z*1.93),glow,1.32)
  if slug=="yaulei24":continue
  for i in range(4):
   var p=Vector3(side*half,roof-.097,span.z*(.33*i-.5))
   box(p,Vector3(.254,.193,span.z*.312),trim,PANEL)
   strip(p-Vector3.UP*.1,Vector3(.105,.013,span.z*.297),glow,1.68)

func saloon():
 if branch==2:
  banners(0.,1.69,["歡","迎","光","臨"])
  for z in [-2.41,2.12]:
   for s in [-1.,1.]:lantern(s*1.62,z,.927,.264)
 else:
  for z in [-2.057,1.59]:
   for s in [-1.,1.]:
    for k in range(5):
     var y=roof-.054-k*.058
     box(Vector3(s*(2.46+.18*k),y,z),Vector3(.123,.078,2.126),trim,WOOD)
    strip(Vector3(s*3.18,roof-.34,z),Vector3(.061,.061,2.073),glow,1.62)
