extends "res://scripts/hospitality.gd"
# 9.6 x 8.9 m gross. The bedroom, utility room, entrance and loggia
# share a service spine. The sitting and dining rooms exchange sides
# between a balcony lounge and a window-side dining banquette.
const Linen=preload("res://scripts/linen.gd")
const H=2.81
const X=4.8
const Z=4.45
const SCHEMES=[
 ["376156","a46e43","deb875","f4ebd6","864434"],
 ["994939","663f32","be8d5b","eedfca","3f666a"],
 ["315778","845034","c39969","ede9dc","b6784b"],
 ["857248","684430","c79d6b","f5e5ce","42594e"]]
var plan=0
var floor_no=2
var tower=0
var shade
var wood
var cane
var plaster
var accent
var sun
var panorama
var lamp_mode=0
var initial=[]
var day_open=true
var curtains=[]
var channels=[]
var cycle=0
var tea=null
var door_z=.0
var eat_z=.0
var sit_z=.0
var watered=false
var serving=false

func build():
 tower=posmod(int(e.building_data[5])-920083801,4)
 floor_no=maxi(2,int(e.estate_level))
 plan=posmod(tower+floor_no,2)
 var pal=SCHEMES[posmod(3*tower+floor_no-2,4)]
 shade=pal[0]
 wood=pal[1]
 cane=pal[2]
 plaster=pal[3]
 accent=pal[4]
 start=Vector3(.686,.039,3.38)
 door_z=-.023 if not plan else -2.258
 sit_z=-1.057 if not plan else 2.122
 eat_z=2.518 if not plan else -1.357
 look=-.141
 tilt=-.082
 radius=36.
 bevel_panels=true
 deck(.0,Vector4(4.,3.8,H,.31),"fce7cb")
 surface.set_shader_parameter("hall",b.tex("apart_r.png"))
 detail=str(floor_no)+"樓    /    "+("露台客廳" if not plan else "窗邊飯廳")
 shell()
 arrival()
 veranda()
 bedroom()
 washroom()
 kitchen()
 dining()
 sitting()
 view()
 sun=daylight()
 sun.rotation=Basis.looking_at(Vector3(.513,-.337,.94).normalized(),Vector3.UP).get_euler()
 for l in lights:initial.append(l.light_energy)
 adapt()

func shell():
 box(Vector3(.0,-.081,.0),Vector3(2.*X,.162,2.*Z),cane,WOOD)
 box(Vector3(.0,H+.089,.0),Vector3(2.*X,.178,2.*Z),plaster,PANEL)
 for x in [-X,X]:
  block(Vector3(x,H*.5,.0),Vector3(.161,H,2.*Z),plaster,PANEL)
  box(Vector3(x*.981,.069,.0),Vector3(.058,.138,2.*Z-.14),wood,WOOD)
 block(Vector3(.0,H*.5,Z),Vector3(2.*X,H,.172),plaster,PANEL)
 box(Vector3(.0,.064,Z-.116),Vector3(2.*X-.17,.128,.067),wood,WOOD)
 # A pocket door at a different end of the bedroom on each plan.
 partition(-1.094,-Z,.829,door_z)
 partition(-2.493,.829,Z,2.105)
 block(Vector3(-2.948,H*.5,.829),Vector3(3.704,H,.141),plaster,PANEL)
 box(Vector3(-2.945,.077,.744),Vector3(3.702,.15,.032),wood,WOOD)
 for x in [-4.61,-1.086,4.61]:
  box(Vector3(x,H*.5,-Z+.112),Vector3(.24,H,.224),plaster,PANEL)
 box(Vector3(0.,H-.17,-Z+.119),Vector3(9.51,.34,.25),plaster,PANEL)
 box(Vector3(0.,.173,-Z+.112),Vector3(9.51,.346,.242),"958775",TILE)
 # Keep the camera and jump capsule behind the outer balustrade.
 hull(Vector3(0.,H*.5,-Z+.136),Vector3(9.57,H,.12))
 for x in [-1.013,4.625]:
  box(Vector3(x,H-.115,.61),Vector3(.24,.23,7.0),plaster,PANEL)
  strip(Vector3(x+(.126 if x<0. else -.126),H-.158,.61),Vector3(.018,.044,6.94),"ffd19a",1.62)

func partition(x,lo,hi,opening):
 for side in [-1.,1.]:
  var p=lo if side<0 else hi
  var q=opening+side*.678
  var z=(p+q)*.5
  block(Vector3(x,H*.5,z),Vector3(.152,H,absf(q-p)),plaster,PANEL)
  box(Vector3(x,.072,z),Vector3(.194,.144,absf(q-p)),wood,WOOD)
  box(Vector3(x,1.163,q),Vector3(.214,2.326,.061),wood,WOOD)
 block(Vector3(x,2.585,opening),Vector3(.162,.45,1.373),plaster,PANEL)
 box(Vector3(x,2.333,opening),Vector3(.209,.071,1.421),wood,WOOD)
 var sign0=-1. if opening< -1. or x< -2. else 1.
 var panel=Vector3(x,1.145,opening-sign0*1.248)
 box(panel,Vector3(.201,2.283,1.31),cane,WOOD)
 for j in range(-4,5):
  box(panel+Vector3(.0,.0,.136*j),Vector3(.211,2.141,.016),wood,WOOD)
 box(panel+Vector3(.0,-.163,.532*sign0),Vector3(.228,.173,.058),BRASS,METAL)

func arrival():
 var x=.715
 box(Vector3(x,1.134,Z-.12),Vector3(1.246,2.268,.10),wood,WOOD)
 for s in [-1.,1.]:
  box(Vector3(x+s*.636,1.156,Z-.131),Vector3(.078,2.312,.156),"564236",WOOD)
 box(Vector3(x,2.308,Z-.128),Vector3(1.362,.074,.147),"564236",WOOD)
 box(Vector3(x+.46,.986,Z-.19),Vector3(.082,.32,.047),BLACK,METAL)
 box(Vector3(x+.386,1.,Z-.229),Vector3(.183,.033,.056),BRASS,METAL)
 box(Vector3(x,1.709,Z-.178),Vector3(.393,.393,.018),"aa251d",PANEL)
 text3("福",Vector3(x,1.691,Z-.19),.245,"efc676",PI,.362,false,_mtr_font(true))
 box(Vector3(x,.009,3.872),Vector3(1.329,.018,.78),shade,FABRIC)
 # Shoe bench, open cubbies, keys and an umbrella crock.
 var c=Vector3(2.36,.0,4.132)
 block(c+Vector3.UP*.238,Vector3(1.396,.476,.393),wood,WOOD)
 box(c+Vector3.UP*.505,Vector3(1.429,.084,.424),shade,FABRIC)
 for j in [-1.,1.]:
  var cubby=c+Vector3(j*.33,.229,-.196)
  box(cubby,Vector3(.61,.336,.021),"342820",PANEL)
  for s in [-1.,1.]:
   part(2,cubby+Vector3(s*.097,-.118,-.038),Vector3(.157,.112,.267),Basis.IDENTITY,PAPER if j<0 else accent,FABRIC,.0)
  rod(c+Vector3(j*.237,1.661,.194),c+Vector3(j*.237,1.661,.037),.024,BRASS)
 post(c+Vector3(.907,.311,-.036),.148,.622,shade,MARBLE)
 for j in 3:
  var top=c+Vector3(.749+.148*j,1.029,-.014*j)
  rod(c+Vector3(.90,.19,.0),top,.034,[accent,CHARCOAL,"e4b74d"][j],FABRIC)
  rod(top,top+Vector3.UP*.129,.017,wood)
 post(Vector3(x,H-.049,3.319),.096,.064,BRASS)
 post(Vector3(x,H-.087,3.319),.075,.018,PAPER,PANEL,2.13)
 lamp(Vector3(.73,2.45,3.018),"ffdcab",.94,4.026)

func veranda():
 # The left stacking panel and right fixed light leave a 2 m opening.
 box(Vector3(1.81,.009,-3.686),Vector3(5.807,.017,1.455),"b49c88",TILE)
 var z=-2.961
 for pair in [[-.68,.63],[3.04,3.258]]:
  var x=pair[0]
  var span=pair[1]
  block(Vector3(x,1.209,z),Vector3(span,2.392,.036),"b6c7c8",GLASS)
  for side in [-.5,.5]:
   box(Vector3(x+span*side,1.209,z),Vector3(.064,2.416,.102),"3d4647",METAL)
  if x>0:box(Vector3(x,1.209,z),Vector3(.064,2.416,.102),"3d4647",METAL)
 for y in [.032,2.413]:box(Vector3(1.813,y,z),Vector3(5.871,.061,.13),CHARCOAL,METAL)
 box(Vector3(1.813,2.62,z),Vector3(5.87,.382,.223),plaster,PANEL)
 for i in 37:
  box(Vector3(-.96+i*.154,.731,-4.18),Vector3(.026,.773,.029),CHARCOAL,METAL)
 box(Vector3(1.875,1.129,-4.18),Vector3(5.71,.062,.087),"354249",METAL)
 for i in 3:plant(Vector3(3.13+.53*i,.013,-3.863),[.72,.9,1.17][i],["9b5737",PAPER,shade][i])
 plant(Vector3(-.667,.013,-3.854),1.01,"af623e")
 for j in 2:
  var x=3.42+j*.539
  rod(Vector3(x,H,-3.631),Vector3(x,2.23,-3.631),.011,SILVER)
 rod(Vector3(2.831,2.23,-3.631),Vector3(4.529,2.23,-3.631),.018,SILVER)
 for i in 2:
  var p=Vector3(3.134+i*.634,1.94,-3.631)
  box(p,Vector3(.494,.581,.037),PAPER if i==0 else shade,FABRIC)
  for j in 3:box(p-Vector3.UP*(.196+j*.027),Vector3(.491,.014,.042),accent,FABRIC)
 if not publish_surfaces and DisplayServer.get_name()!="headless":
  for side in [-1.,1.]:
   Linen.add(self,Linen.drape(),Vector3(1.821+side*2.419,.0,-2.745),Basis.from_scale(Vector3(.59,.749,.745)),"f2e3c8",cane,3)

func bedroom():
 var a=.0 if not plan else PI*.5
 var tf=Transform3D(Basis(Vector3.UP,a),Vector3(-3.419,.0,-1.731) if not plan else Vector3(-3.172,.0,-.676))
 var p=tf.origin
 block(p+Vector3.UP*.249,Vector3(2.202,.479,1.568),wood,WOOD,a)
 box(tf*Vector3(-1.179,.62,.0),Vector3(.117,1.24,1.883),shade,FABRIC,a)
 hull(p+Vector3.UP*.569,Vector3(2.209,.286,1.639),a)
 if not publish_surfaces:
  Linen.pillow(self,p+Vector3.UP*.516,Vector3(2.193,.314,1.574),tf.basis,"ede2cb",cane)
  Linen.add(self,Linen.cloth(1.551),p-Vector3.UP*.085,tf.basis.scaled_local(Vector3(.96,1.,1.)),"f5ede0",accent,1)
  for i in [-1.,1.]:
   Linen.pillow(self,tf*Vector3(-.844,.81,i*.376),Vector3(.484,.283,.705),tf.basis*Basis(Vector3.BACK,-.669),"f8eddd",shade)
   Linen.pillow(self,tf*Vector3(-.631,.855,i*.337),Vector3(.357,.177,.437),tf.basis*Basis(Vector3.BACK,-.95),shade,cane)
 var side=1. if not plan else -1.
 var n=tf*Vector3(-.863,.0,1.146*side)
 block(n+Vector3.UP*.27,Vector3(.49,.54,.49),wood,WOOD)
 post(n+Vector3.UP*.596,.104,.112,BRASS)
 post(n+Vector3.UP*.753,.021,.349,BRASS)
 post(n+Vector3.UP*.957,.154,.209,"f4d79e",FABRIC,1.44)
 lamp(n+Vector3.UP*1.11,"ffc578",1.09,2.937)
 # A proper deep sill at the bedroom window, with a built-in reading seat.
 block(Vector3(-2.94,.239,-3.999),Vector3(3.454,.478,.644),wood,WOOD)
 box(Vector3(-2.941,.489,-4.014),Vector3(3.421,.055,.664),"efe1ca",MARBLE)
 box(Vector3(-3.058,.557,-4.026),Vector3(2.114,.109,.612),shade,FABRIC)
 magazines(Vector3(-1.714,.521,-3.913),.161)
 box(Vector3(-2.939,1.573,-4.264),Vector3(3.274,2.111,.026),"b4cbce",GLASS)
 for i in 4:box(Vector3(-4.539+i*1.07,1.521,-4.228),Vector3(.058,2.13,.084),CHARCOAL,METAL)
 for y in [.621,1.283,2.486]:box(Vector3(-2.934,y,-4.226),Vector3(3.3,.051,.076),CHARCOAL,METAL)
 if not publish_surfaces and DisplayServer.get_name()!="headless":
  for direction in [-1.,1.]:
   var cloth=Linen.add(self,Linen.drape(),Vector3(-2.939+1.394*direction,.602,-3.998),Basis.from_scale(Vector3(.467,.549,.761)),plaster,shade,3)
   curtains.append([cloth,direction])
 var wardrobe=Vector3(-3.463,1.302,.443) if not plan else Vector3(-4.407,1.302,-2.943)
 var length=2.157 if not plan else 1.34
 var yaw=PI if not plan else PI*.5
 var frame=Transform3D(Basis(Vector3.UP,yaw),wardrobe)
 block(wardrobe,Vector3(length,2.604,.555),wood,WOOD,yaw)
 for i in 3:
  var c=frame*Vector3((i-1)*length/3.,.0,.29)
  box(c,Vector3(length/3.-.016,2.497,.029),cane if i!=1 else "dfd5c1",WOOD,yaw)
  box(c+frame.basis*Vector3(.13,-.18,.029),Vector3(.022,.452,.032),BRASS,METAL,yaw)
 post(Vector3(-2.868,H-.04,-1.791),.287,.087,wood,WOOD)
 post(Vector3(-2.868,H-.092,-1.791),.26,.026,PAPER,PANEL,2.05)
 lamp(Vector3(-2.763,2.483,-1.787),"ffe3bf",1.233,4.477)

func washroom():
 box(Vector3(-3.628,.008,2.632),Vector3(2.16,.016,3.446),"736d62",TILE)
 box(Vector3(-4.704,1.34,2.627),Vector3(.043,2.671,3.411),shade,TILE)
 var sink=Vector3(-4.413,.0,2.272)
 block(sink+Vector3.UP*.428,Vector3(.57,.821,.936),wood,WOOD)
 box(sink+Vector3.UP*.865,Vector3(.611,.061,.983),"e8e3d2",MARBLE)
 post(sink+Vector3.UP*.946,.211,.121,WHITE,MARBLE)
 post(sink+Vector3(-.124,1.067,.21),.019,.337,SILVER)
 box(sink+Vector3(-.09,1.227,.154),Vector3(.051,.039,.159),SILVER,METAL)
 box(sink+Vector3(-.25,1.663,.0),Vector3(.057,.824,.867),"9da9a7",METAL)
 strip(sink+Vector3(-.224,2.156,.0),Vector3(.058,.038,.864),PAPER,2.1)
 block(Vector3(-4.214,1.111,3.263),Vector3(.931,2.208,.041),"c0d7d7",GLASS)
 rod(Vector3(-4.473,1.129,4.287),Vector3(-4.473,2.303,4.287),.024,SILVER)
 rod(Vector3(-4.473,2.303,4.287),Vector3(-4.473,2.303,3.946),.024,SILVER)
 post(Vector3(-4.473,2.29,3.946),.137,.034,SILVER)
 block(Vector3(-3.537,.39,1.035),Vector3(.456,.762,.249),WHITE,MARBLE)
 post(Vector3(-3.537,.274,1.337),.197,.51,WHITE,MARBLE)
 hull(Vector3(-3.537,.263,1.331),Vector3(.424,.52,.424))
 post(Vector3(-3.537,.514,1.337),.201,.034,plaster,MARBLE)
 strip(Vector3(-3.723,H-.038,2.772),Vector3(.736,.051,.135),PAPER,2.)
 lamp(Vector3(-3.716,2.5,2.516),"f2faff",1.387,3.463)

func kitchen():
 var tf=Transform3D(Basis(Vector3.UP,PI),Vector3(-1.183,.0,4.031))
 var center=tf.origin
 block(center+Vector3.UP*.429,Vector3(2.364,.858,.653),wood,WOOD)
 box(center+Vector3.UP*.89,Vector3(2.401,.063,.692),"efdecb",MARBLE)
 for n in 4:
  var x=(n-1.5)*.589
  box(tf*Vector3(x,.457,.338),Vector3(.571,.763,.031),shade,WOOD)
  box(tf*Vector3(x,.752,.366),Vector3(.236,.026,.029),BRASS,METAL)
  box(tf*Vector3(x,2.109,-.109),Vector3(.577,.754,.428),cane,WOOD)
  box(tf*Vector3(x,1.796,.11),Vector3(.209,.021,.031),BRASS,METAL)
  for j in 4:
   for k in 6:
    box(tf*Vector3(x+(j-1.5)*.147,1.001+k*.146,-.299),Vector3(.143,.141,.024),"87a89c" if (n+j+k)%4 else "a4b8a8",TILE)
 strip(tf*Vector3(.0,1.723,.082),Vector3(2.304,.029,.057),"ffefc9",2.)
 box(tf*Vector3(-.742,.932,.0),Vector3(.607,.025,.391),SILVER,METAL)
 box(tf*Vector3(-.742,.947,.0),Vector3(.541,.01,.343),"4d575c",METAL)
 var tap=tf*Vector3(-.771,.935,-.245)
 rod(tap,tap+Vector3.UP*.282,.023,SILVER)
 rod(tap+Vector3.UP*.282,tap+Vector3(.0,.282,-.174),.021,SILVER)
 box(tf*Vector3(.587,.933,.0),Vector3(.867,.021,.46),BLACK,METAL)
 for s in [-1.,1.]:
  var p=tf*Vector3(.587+.221*s,.947,.0)
  post(p,.158,.024,"334148",METAL)
  if s<0:continue
  post(p+Vector3.UP*.101,.129,.178,"a94c38",METAL)
  post(p+Vector3.UP*.195,.141,.019,BRASS)
  post(p+Vector3.UP*.223,.04,.039,wood,WOOD)
 if plan:
  var bar=Vector3(-.795,.0,1.806)
  block(bar+Vector3.UP*.457,Vector3(.627,.913,1.844),shade,WOOD)
  box(bar+Vector3.UP*.947,Vector3(.697,.066,1.882),"dfc8a5",MARBLE)
  for j in 3:
   var pos=bar+Vector3(.0,.988,.49*(j-1))
   post(pos+Vector3.UP*.108,.117,.216,["ead9b5","a54c2c","5b6741"][j],MARBLE)
   post(pos+Vector3.UP*.221,.105,.021,wood,WOOD)
  strip(bar+Vector3.UP*2.365,Vector3(.091,.045,1.864),"ffebc7",1.844)
  for x in [-.66,.66]:rod(bar+Vector3(.0,2.365,x),bar+Vector3(.0,H,x),.014,BLACK)
 lamp(center+Vector3(.0,2.436,-.879),"ffe6bf",1.05,3.01)

func dining():
 var c=Vector3(3.027,.0,eat_z)
 # Cantonese bamboo baskets and individual place settings.
 if not plan:
  post(c+Vector3.UP*.753,.668,.073,cane,WOOD)
  post(c+Vector3.UP*.37,.133,.736,wood,WOOD)
  post(c+Vector3.UP*.054,.361,.072,BRASS)
  hull(c+Vector3.UP*.389,Vector3(1.167,.778,1.167))
 else:
  block(c+Vector3.UP*.746,Vector3(.907,.08,1.427),wood,WOOD)
  for side in [-1.,1.]:box(c+Vector3(.0,.364,.493*side),Vector3(.572,.728,.076),cane,WOOD)
 for side in [-1.,1.]:
  var reach=1.041 if not plan else .891
  var back=c+Vector3(side*reach,.0,.0)
  if plan and side>0:
   salon(back+Vector3(.288,.0,.0),-PI*.5,2,shade,wood)
  else:
   var n=2 if plan else 1
   for i in n:
    var base=back+Vector3(.0,.0,(i-.5*(n-1))*.711)
    for s in [-1.,1.]:
     for t in [-1.,1.]:
      box(base+Vector3(s*.192,.23,t*.178),Vector3(.035,.449,.033),wood,WOOD)
    box(base+Vector3.UP*.466,Vector3(.47,.084,.463),accent,FABRIC)
    box(base+Vector3(side*.201,.699,.0),Vector3(.056,.431,.466),cane,WOOD)
    hull(base+Vector3.UP*.434,Vector3(.45,.866,.45))
  var p=c+Vector3(side*(.43 if not plan else .31),.804,.0)
  post(p,.122,.021,WHITE,MARBLE)
  post(p+Vector3.UP*.054,.083,.092,WHITE,MARBLE)
  post(p+Vector3.UP*.101,.069,.01,"dcc49d",PANEL)
  for k in 2:
   var start0=p+Vector3(.0,.006,.151+k*.025)
   rod(start0-Vector3.RIGHT*.11,start0+Vector3.RIGHT*.11,.006,"653929",WOOD)
 for j in 3:
  post(c+Vector3.UP*(.841+.096*j),.164,.098,"d09c5f",WOOD)
  post(c+Vector3.UP*(.866+.096*j),.167,.018,"a36840",WOOD)
 post(c+Vector3.UP*1.095,.17,.031,cane,WOOD)
 for j in range(-4,5):box(c+Vector3(.0,1.114,j*.033),Vector3(.302-.008*j*j,.008,.016),"bd8240",WOOD)
 # Layered paper pendant. The lampshade follows the profile of a lantern.
 var center=c+Vector3.UP*2.024
 rod(center,center+Vector3.UP*(H-2.024),.009,CHARCOAL)
 for j in range(-6,7):
  var span=.292-.0041*j*j
  post(center+Vector3.UP*(.029*j),span,.03,"ffd89f",FABRIC,1.51)
  post(center+Vector3.UP*(.029*j+.013),span+.002,.004,"c68d54",WOOD)
 lamp(center-Vector3.UP*.226,"ffcb8d",1.693,3.872,true)
 # Two framed relief prints of the mountain ridge behind Yuen Long.
 for s in [-1.,1.]:
  var tf=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(4.659,1.629,eat_z+s*.438))
  box(tf.origin,Vector3(.061,1.096,.714),wood,WOOD)
  box(tf*Vector3(.0,.0,.034),Vector3(.02,1.024,.642),PAPER,PANEL)
  for k in 11:
   var high=.352+.163*sin(k*.382+s*.612)+.069*sin(k*1.17+s)
   box(tf*Vector3((k-5)*.047,-.39+high*.5,.047),Vector3(.006,high,.048),shade,PANEL)
   var low=.139+.082*sin(k*.524+s)
   box(tf*Vector3((k-5)*.047,-.39+low*.5,.053),Vector3(.006,low,.048),cane,PANEL)
  part(2,tf*Vector3(-.106,.225,.058),Vector3(.151,.151,.009),tf.basis,"bd5d36",PANEL,.0)

func sitting():
 var p=Vector3(2.01,.0,sit_z)
 var c=p+Vector3.RIGHT*1.031
 box(c+Vector3.UP*.012,Vector3(3.031,.022,2.938),"c5ab84",FABRIC)
 for n in range(-10,11):
  var z=n*.128
  box(c+Vector3(.0,.026,z),Vector3(2.977,.006,.014),accent if n%4 else shade,FABRIC)
 for s in [-1.,1.]:
  for j in 3:box(c+Vector3(1.361*s,.028,j*.039*s+1.34*s),Vector3(.192,.006,.028),shade,FABRIC)
 salon(p,PI*.5,3,shade,wood)
 table_low(c+Vector3.RIGHT*.202,.796,"e2ca9e")
 var side=p+Vector3(.0,.0,1.424 if not plan else -1.446)
 lantern_post(side,.85)
 var wall=Vector3(4.502,.0,sit_z)
 block(wall+Vector3.UP*.261,Vector3(.422,.518,2.731),wood,WOOD)
 for j in 5:
  var at=wall+Vector3(-.218,.273,(j-2)*.53)
  box(at,Vector3(.022,.414,.519),cane if j%2 else wood,WOOD)
  box(at+Vector3(-.021,.124,.0),Vector3(.025,.018,.102),BRASS,METAL)
 for side0 in [-1.,1.]:
  for k in 6:
   box(wall+Vector3(.157,H*.5,(.989+.071*k)*side0),Vector3(.094,H,.042),cane,WOOD)
  var speaker=wall+Vector3(.0,.745,.948*side0)
  box(speaker,Vector3(.201,.451,.233),BLACK,METAL)
  for i in 2:
   part(1,speaker+Vector3(-.103,.101-i*.192,.0),Vector3(.143,.023,.143),Basis(Vector3.BACK,PI*.5),"48403a",FABRIC,.0)
 strip(wall+Vector3(.155,2.259,.0),Vector3(.129,.031,1.844),"ffd89b",1.92)
 box(wall+Vector3(.137,1.39,.0),Vector3(.081,.933,1.631),"0e151a",METAL)
 if not publish_surfaces and DisplayServer.get_name()!="headless":
  for n in 3:
   var screen=preload("res://scripts/display_finish.gd").lcd(self,wall+Vector3(.092,1.394,.0),-PI*.5,1.59,.899,10,n,0,.0,true)
   screen.visible=n==0
   channels.append(screen)
 lamp(wall+Vector3(-.56,1.934,.0),"ffcf97",.759,2.946)
 # A domestic split unit and its louvres above the balcony track.
 var ac=Vector3(3.397,2.601,-2.683)
 box(ac,Vector3(1.175,.304,.323),"f5f3e8",PANEL)
 for j in 4:box(ac+Vector3(.0,-.099+j*.013,.163),Vector3(.968,.009,.022),"617278",METAL)
 strip(ac+Vector3(.521,.014,.168),Vector3(.022,.009,.012),JADE,1.317)
 for k in [-1.,1.]:
  var light=c+Vector3(.0,H-.082,.88*k)
  post(light,.112,.112,BRASS)
  post(light-Vector3.UP*.061,.093,.019,PAPER,PANEL,2.017)
 lamp(c+Vector3.UP*2.335,"ffe7c1",1.393,4.826)
 plant(Vector3(4.159,.0,.431 if plan else 1.066),1.348,wood)

func view():
 if publish_surfaces or DisplayServer.get_name()=="headless":return
 var quad=MeshInstance3D.new()
 quad.mesh=QuadMesh.new()
 quad.mesh.size=Vector2(2.*X,H+.02)
 quad.mesh.center_offset=Vector3(.0,H*.5,-Z)
 quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 quad.layers=2
 panorama=ShaderMaterial.new()
 panorama.shader=preload("res://shaders/threshold.gdshader")
 panorama.set_shader_parameter("upper",Vector3(X,H,Z))
 panorama.set_shader_parameter("lower",Vector3(-X,.0,-Z))
 panorama.set_shader_parameter("patina",b.tex("flow.png"))
 panorama.set_shader_parameter("panorama",b.tex("apart_r.png"))
 quad.material_override=panorama
 add_child(quad)
 var pane=preload("res://scripts/threshold.gd").new()
 e.room.add_child(pane)
 pane.build(e,12,panorama,[H,-1])
 if pane.running:
  # Use the street layers here. The generic distant skyline excludes
  # suburban housing, park trees, surface furnishings and nearby trams.
  pane.window.cull_mask=1|2
  pane.centre=e.estate_window
  pane.front_axis=Basis(Vector3.UP,e.estate_yaw)
  pane.lateral_scale=1.
  pane.elevated=true
  pane.waterside=false
 e.threshold=pane
 g.air.threshold=pane

func adapt():
 super.adapt()
 mood(.988)
 g.air.env.ambient_light_energy=.388
 g.air.env.ambient_light_color=Color("d7dfe1")
 sun.light_color=Color("ffe2b7")
 sun.light_energy=[1.089,2.227,.367,.0][g.air.clock_id]*(1.-.756*g.air.showers)
 if panorama:panorama.set_shader_parameter("night",g.air.night)

func fit(p:Vector3):
 return Vector3(clampf(p.x,-4.514,4.514),clampf(p.y,.207,H-.17),clampf(p.z,-4.109,4.172))

func tick(dt:float):
 total+=dt
 for entry in curtains:
  var span=.869 if not day_open else 1.394
  var width=1.754 if not day_open else .467
  var cloth=entry[0]
  cloth.position.x=move_toward(cloth.position.x,-2.939+span*entry[1],dt*1.04)
  cloth.scale.x=move_toward(cloth.scale.x,width,dt*2.441)
 for k in lights.size():
  lights[k].light_energy=move_toward(lights[k].light_energy,initial[k]*(.17 if lamp_mode else 1.),dt*3.3)

func action():
 lamp_mode=1-lamp_mode
 g.sound.cue("click",-8.)
 g.notice("晚间小灯" if lamp_mode else "明亮灯光")

func area():
 var p=local()
 if p.x< -1.08 and p.z<.829:return 1
 if p.z< -2.94:return 2
 if p.x< -2.49:return 0
 if p.z>1.12 and p.x<.178:return 3
 return 4 if absf(p.z-sit_z)<1.672 else 0

func label()->String:return "回到楼下"

func hints()->String:
 var act=["切换灯光","合上窗帘" if day_open else "拉开窗帘","浇花","倒茶","电视换台"][area()]
 return "F  "+act+"    ·    Q  "+("明亮灯光" if lamp_mode else "晚间小灯")

func use():
 match area():
  1:
   day_open=not day_open
   g.sound.cue("door",-12.)
  2:
   g.notice("泥土还是湿的，稍后再浇。" if watered else "给露台的薄荷浇了水。")
   watered=true
  3:
   if not serving:
    tea=Node3D.new()
    add_child(tea)
    tea.position=Vector3(-1.172,.923,3.951)
    for j in 2:
     var node=MeshInstance3D.new()
     node.mesh=CylinderMesh.new()
     node.mesh.top_radius=.055 if j==0 else .047
     node.mesh.bottom_radius=.033
     node.mesh.height=.087 if j==0 else .006
     var porcelain=StandardMaterial3D.new()
     porcelain.albedo_color=Color(PAPER if j==0 else "874119")
     node.mesh.material=porcelain
     node.layers=2
     node.position.y=.044 if j==0 else .088
     tea.add_child(node)
   g.notice("茶已倒好，在灶台上。" if not serving else "灶台上还有热茶。")
   serving=true
  4:
   cycle=(cycle+1)%3
   for k in channels.size():channels[k].visible=k==cycle
   g.sound.cue("click",-8.)
  _:action()
