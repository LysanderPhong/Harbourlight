extends "res://scripts/interior.gd"
# Terminal joinery is in runway coordinates. Keep the two 8 m paths from
# the station and the entire cross-concourse in front of the gates open.
const OAK="bb895c"
const PECAN="69402f"
const TEAL="13545a"
const PORCELAIN="ece6d9"
const LIT="ffe8b7"
const DARK="192e38"
# The local surface shader repurposes the unused brick slot for paper cartons.
const CARTON=9
const Display=preload("res://scripts/display_finish.gd")
var gallery

func install(k,hall):
 gallery=hall
 g=k.game
 e=g.explore
 k.add_child(self)
 annex=true
 transform=Transform3D(k.AXES,k.at(0.,-.049,0.))
 body=StaticBody3D.new()
 body.collision_mask=0
 add_child(body)
 b=g.bank
 surface=k.terminal_finish.material
 paving()
 atrium()
 amenities()
 for j in 4:island([125.,158.,242.,275.][j],j)
 for s in [180.,220.]:ribs(s)
 for j in 10:departure(k.stand(j),j)
 for s in [122.,278.]:coach(s)
 for j in 6:storefront([-232.,-129.,-24.,62.,329.,373.][j],j)
 for s in [113.,288.]:garden(Vector3(s,0.,-478.),1.3)
 for s in [143.,257.]:garden(Vector3(s,0.,-459.),1.17)
 for light in lights:
  light.distance_fade_enabled=true
  light.distance_fade_begin=20.
  light.distance_fade_length=13.
 bake()
 for node in get_children():
  if node is Label3D:
   node.layers=2
   node.visibility_range_end=82.
   node.visibility_range_end_margin=12.
  elif node is MultiMeshInstance3D:
   node.visibility_range_end=204.
   node.visibility_range_end_margin=35.

func paving():
 # Stone galleries, dark reveals and brass wayfinding inlays.
 for s in [180.,220.]:
  box(Vector3(s,.004,-463.),Vector3(8.,.012,65.9),"b8b5aa",FLOOR)
  for side in [-1.,1.]:
   box(Vector3(s+side*4.24,.014,-463.),Vector3(.48,.018,65.9),"394d56",MARBLE)
   for u in [3.92,4.58]:box(Vector3(s+side*u,.023,-463.),Vector3(.047,.018,65.9),BRASS,METAL)
   for j in 16:
    box(Vector3(s+side*4.24,.029,-493.+4.*j),Vector3(.46,.012,.11),BRASS,METAL)
  for j in 14:
   box(Vector3(s,.013,-493.+j*4.5),Vector3(7.75,.006,.027),"737e7d",METAL)
 for s in [125.,158.,242.,275.]:
  box(Vector3(s,.003,-464.),Vector3(17.,.012,33.6),"676a65",MARBLE)
  for side in [-1.,1.]:
   box(Vector3(s+side*8.35,.016,-464.),Vector3(.095,.012,33.55),BRASS,METAL)
 for z in [-428.7,-422.3]:
  box(Vector3(54.,.02,z),Vector3(668.,.024,.19),"394956",MARBLE)
  box(Vector3(54.,.034,z+.15),Vector3(668.,.009,.038),BRASS,METAL)

func ribs(s):
 # Suspended timber fins follow a shallow wave between the skylights.
 for bay in 4:
  var z=-486.+bay*18.
  for j in 28:
   var p=Vector3(s,9.8+.9*cos(.223*j+bay*.47),z+(j-13.5)*.636)
   box(p,Vector3(13.4+.9*cos(.3*j),.334,.139),OAK if j%3 else "af7a4b",WOOD)
   if j%7==2:
    strip(p+Vector3.DOWN*.18,Vector3(12.95,.042,.113),LIT,1.83)
    for side in [-1.,1.]:
     var a=p+Vector3.RIGHT*side*5.
     rod(a,Vector3(a.x,23.55,a.z),.026,DARK)
 for x in [s-10.,s+10.]:
  for z in [-483.,-439.]:
   box(Vector3(x,1.19,z),Vector3(1.19,2.49,1.19),DARK,MARBLE)
   for j in 4:
    var axis=Basis(Vector3.UP,j*PI*.5)
    for n in 7:
     var a=Vector3(x,5.61,z)+axis*Vector3((n-3)*.145,.0,.596)
     box(a,Vector3(.099,6.23,.106),OAK,WOOD,j*PI*.5)
    strip(Vector3(x,2.475,z)+axis.z*.588,Vector3(1.26,.059,.06),LIT,1.3,j*PI*.5)
   for y in [2.41,8.77]:box(Vector3(x,y,z),Vector3(1.29,.137,1.29),BRASS,METAL)

func island(s,j):
 var top=Vector3(s,3.37,-464.)
 box(top,Vector3(6.81,.44,32.26),PECAN,WOOD)
 for d in [-1.,1.]:
  strip(top+Vector3(3.38*d,-.135,0.),Vector3(.061,.089,32.24),LIT,2.01)
  box(top+Vector3(3.26*d,-.28,0.),Vector3(.3,.1,32.21),BRASS,METAL)
  for n in 13:
   box(top+Vector3(d*(2.77+n*.23),.48+.016*n*n,.0),Vector3(.119,.26,31.99),OAK if n%2 else "b58159",WOOD)
  var end=Vector3(s,0.,-464.+d*16.37)
  var face=PI if d<0. else .0
  block(end+Vector3.UP*1.91,Vector3(4.37,3.82,1.09),TEAL,PANEL)
  box(end+Vector3.UP*4.04,Vector3(4.51,.38,1.22),BRASS,METAL)
  gallery.site.signs.mount(gallery.site,"ABCD"[j],s,1.97,end.z+d*.557,4.25,d>0.)
  for z0 in [-1.,1.]:
   box(end+Vector3(z0*2.146,1.91,d*.552),Vector3(.042,3.8,.042),BRASS,METAL)
  for side in [-1.,1.]:
   plant(end+Vector3(side*3.,0.,.0),1.34,"cabea5")
   var pin=end+Vector3(side*1.81,4.61,0.)
   rod(pin,pin+Vector3.UP*16.,.038,SILVER)
  var flag=end+Vector3.UP*6.05
  box(flag,Vector3(5.29,1.74,.32),DARK,PANEL)
  strip(flag+Vector3.DOWN*.854,Vector3(5.29,.076,.35),"63cfbf",1.52)
  if gallery.signs:gallery.signs.mount(self,"row"+str(j),flag+Vector3(0.,0.,d*.177),face,5.16,1.59)
 for side in [-1.,1.]:
  for n in 4:
   var pos=Vector3(s+side*5.86,.0,-475.+n*7.2)
   if absf(pos.x-151.2)<1. and absf(pos.z+464.)<2.:continue
   gallery.person(["yan","chi","lei","ho"][(j+n)%4],gallery.to_local(to_global(pos)),PI*.5*side)
   gallery.case_at(gallery.to_local(to_global(pos+Vector3(.42*side,0.,.47))),j+n)
  lamp(Vector3(s+side*4.,4.41,-464.),"ffe3b9",1.44,12.)

func garden(pos,scale0):
 var a=pos
 var r=2.04*scale0
 hull(a+Vector3.UP*.38,Vector3(r*1.87,.84,r*1.87))
 post(a+Vector3.UP*.26,r,.52,DARK,MARBLE)
 post(a+Vector3.UP*.49,r+.046,.038,BRASS)
 post(a+Vector3.UP*.59,r-.42,.38,PECAN,WOOD)
 for i in 16:
  var yaw=i*TAU/16.
  var b0=Basis(Vector3.UP,yaw)
  box(a+b0.z*(r-.12)+Vector3.UP*.57,Vector3(r*.364,.13,.46),OAK,WOOD,yaw)
  if i%3==1:plant(a+b0.z*(r-.88)+Vector3.UP*.56,1.2,"6a6856")
 plant(a+Vector3.UP*.67,2.65*scale0,DARK)

func atrium():
 # Central information rotunda, suspended concentric light rings.
 var origin=Vector3(200.,.0,-461.)
 for sector in 48:
  var angle=sector*TAU/48.
  var axis=Basis(Vector3.UP,angle)
  for j in 3:
   var radius=6.3+j*2.19
   var p=origin+axis.z*radius+Vector3.UP*(8.3+1.49*j)
   box(p,Vector3(radius*.134,.4,.42),BRASS,METAL,angle)
   strip(p+Vector3.DOWN*.18,Vector3(radius*.134,.128,.436),LIT,1.67,angle)
   if sector%8==0:rod(p,p+Vector3.UP*10.,.025,DARK)
  if sector not in [10,11,12,13,14,34,35,36,37,38]:
   var pos=origin+axis.z*5.
   block(pos+Vector3.UP*.516,Vector3(.675,1.032,1.09),OAK,WOOD,angle)
   box(pos+Vector3.UP*1.04,Vector3(.706,.091,1.21),PORCELAIN,MARBLE,angle)
   strip(pos+Vector3.UP*.17+axis.z*.55,Vector3(.73,.036,.055),LIT,1.34,angle)
 garden(origin,1.22)
 for side in [-1.,1.]:
  var yaw=PI if side<0. else .0
  var p=origin+Vector3(.0,3.72,side*4.84)
  box(p,Vector3(6.79,1.34,.185),DARK,METAL)
  gallery.site.signs.mount(gallery.site,"info",p.x,p.y-.049,p.z+side*.099,6.63,side>0.)
  for dx in [-2.76,2.76]:rod(p+Vector3.RIGHT*dx,p+Vector3(dx,5.,0.),.03,BRASS)
  for y in [-.65,.65]:box(p+Vector3.UP*y,Vector3(6.81,.033,.19),BRASS,METAL)
  for dx in [-1.42,1.42]:
   Display.monitor(self,origin+Vector3(dx,1.41,side*4.77),yaw,.72,.43)
   gallery.person("lei" if dx>0 else "chi",gallery.to_local(to_global(origin+Vector3(dx,.0,side*3.72))),yaw)
  lamp(p+Vector3.DOWN*.72,"ffe6be",1.22,8.)
func departure(x,j):
 var pos=Vector3(x,5.82,-413.2)
 box(pos,Vector3(17.24,.32,9.74),DARK,METAL)
 for k in 31:
  var p=pos+Vector3((k-15)*.554,-.235,0.)
  box(p,Vector3(.239,.21,9.52),OAK,WOOD)
  if k%5==0:strip(p+Vector3.DOWN*.119,Vector3(.092,.032,8.95),LIT,1.93)
 for side in [-1.,1.]:
  for z in [-4.31,4.31]:
   var h0=15. if x>103. and x<300. else 1.94
   rod(pos+Vector3(side*7.68,.0,z),pos+Vector3(side*7.68,h0,z),.069,SILVER)
  box(pos+Vector3(.0,-.035,side*4.87),Vector3(17.35,.39,.125),BRASS,METAL)
  strip(pos+Vector3(.0,-.26,side*4.87),Vector3(17.37,.056,.14),LIT,1.49)
  plant(Vector3(x+side*7.4,.0,-416.2),1.59,"c8c2b4")
  if x+side*24.<-281. or x+side*24.>387.:continue
  var pod=Vector3(x+side*24.,.0,-413.3)
  if absf(pod.x-180.)<6. or absf(pod.x-220.)<6.:continue
  box(pod+Vector3.UP*.011,Vector3(6.7,.024,11.6),"37575b" if j%2 else "3f4956",FABRIC)
  for d in [-1.,1.]:
   seats(pod+Vector3(d*1.55,.0,.0),5,-PI*.5*d,"885844" if j%2 else "446764",true)
  post(pod+Vector3.UP*.245,.18,.49,BRASS)
  post(pod+Vector3.UP*.5,.62,.075,PORCELAIN,MARBLE)
  plant(pod+Vector3.FORWARD*3.72,1.56,"aa926c")
  var lamp_pos=pod+Vector3.UP*3.35
  for j0 in 3:
   var t=lamp_pos+Vector3(0.,.28*cos(2.*j0),(j0-1)*1.81)
   rod(t,Vector3(t.x,7.81 if pod.x<103. or pod.x>300. else 20.,t.z),.023,DARK)
   post(t,.59,.28,OAK,WOOD)
   post(t+Vector3.DOWN*.14,.563,.062,LIT,PANEL,1.91)

func coach(x):
 var p=Vector3(x,.0,-426.)
 box(p+Vector3.UP*5.12,Vector3(13.14,.51,4.48),TEAL,PANEL)
 strip(p+Vector3(0.,4.89,-2.22),Vector3(13.21,.092,.099),LIT,2.)
 for side in [-1.,1.]:
  block(p+Vector3(6.*side,2.44,.0),Vector3(.49,4.92,1.59),OAK,WOOD)
  plant(p+Vector3(5.25*side,.0,-1.33),1.38,PORCELAIN)
  var lane=p+Vector3(3.57*side,.0,-3.)
  for z in [-1.85,.0,1.85]:
   post(lane+Vector3(0.,.48,z),.041,.959,BRASS)
   post(lane+Vector3(0.,.04,z),.184,.08,CHARCOAL)
  box(lane+Vector3.UP*.845,Vector3(.036,.094,3.69),TEAL,FABRIC)
  for j in 3:
   var pad=lane+Vector3(0.,.0,.0)+Vector3(side*(5.48+2.68*j),.0,-1.)
   if pad.x<105.:continue
   seats(pad,4,PI*.5*side,"56616b")
 for j in 22:
  box(p+Vector3((j-10.5)*.55,4.83,.0),Vector3(.21,.15,4.28),OAK,WOOD)
 lamp(p+Vector3(0.,4.,-.6),"ffebd1",1.8,9.)

func storefront(s,j):
 var p=Vector3(s,.0,-433.84)
 var tone=[TEAL,PECAN,DARK,"7b4536","3b5140","284859"][j]
 var titles=["海港茶記","啟德書舍","九龍冰室","旅人烘焙","香江手信","候機小館"]
 var english=["HARBOUR TEA","KAI TAK BOOKS","KOWLOON CAFE","BREAD & BUTTER","HONG KONG GIFTS","GATE HOUSE"]
 box(p+Vector3.UP*2.94,Vector3(19.21,5.91,1.4),tone,PANEL)
 box(p+Vector3(0.,4.51,2.13),Vector3(19.44,.343,4.54),OAK,WOOD)
 strip(p+Vector3(0.,4.3,4.38),Vector3(19.5,.069,.134),LIT,1.98)
 text3(titles[j]+"     "+english[j],p+Vector3(0.,5.27,.72),.618,LIT,.0,17.68)
 for x in [-8.91,-6.,-3.,0.,3.,6.,8.91]:
  box(p+Vector3(x,2.21,1.),Vector3(.191,4.42,.628),BRASS,METAL)
  if absf(x)>8.:continue
  var q=p+Vector3(x,0.,1.)
  for i in 4:
   var a=q+Vector3.UP*(1.1+.591*i)
   box(a,Vector3(2.82,.088,.582),OAK,WOOD)
   strip(a+Vector3(0.,-.045,.243),Vector3(2.69,.021,.052),LIT,1.09)
   box(a+Vector3(0.,.012,.295),Vector3(2.82,.024,.017),BRASS,METAL)
   for n in 6:
    var h0=.227+.094*((i+j+n)%3)
    var width=.231+.031*posmod(i+j*2+n*3,4)
    var tint=[PORCELAIN,"bd8342","954237","34625e","323e57"][posmod(i*7+j+n,5)]
    box(a+Vector3((n-2.5)*.398,h0*.5+.044,.032),Vector3(width,h0,.359),tint,CARTON)
  post(q+Vector3(.0,3.82,1.8),.414,.241,BRASS)
  post(q+Vector3(.0,3.68,1.8),.381,.059,LIT,PANEL,1.56)
 block(p+Vector3(.0,.54,3.9),Vector3(13.74,1.08,1.14),tone,PANEL)
 box(p+Vector3(.0,1.14,3.9),Vector3(13.91,.124,1.23),PORCELAIN,MARBLE)
 for i in 64:box(p+Vector3((i-31.5)*.21,.588,4.49),Vector3(.092,.932,.05),OAK,WOOD)
 box(p+Vector3(.0,.066,4.492),Vector3(13.73,.13,.032),DARK,METAL)
 box(p+Vector3(.0,.138,4.516),Vector3(13.73,.019,.044),BRASS,METAL)
 strip(p+Vector3(.0,1.064,4.528),Vector3(13.64,.019,.042),LIT,.78)
 for side in [-1.,1.]:
  Display.monitor(self,p+Vector3(side*4.,1.53,3.98),.0,.684,.377)
  plant(p+Vector3(side*8.,.0,3.84),1.39,"77746b")
  gallery.person("ho" if side<0. else "yan",gallery.to_local(to_global(p+Vector3(side*3.,.0,2.88))),.0)
  lamp(p+Vector3(side*4.51,3.76,2.84),"ffe6c7",1.94,8.)

func amenities():
 # Luggage trolley bays and self-service desks outside the two entrance lanes.
 for s in [161.,239.]:
  var p=Vector3(s,.0,-488.)
  box(p,Vector3(5.12,.055,2.7),"485968",FABRIC)
  for side in [-1.,1.]:
   var base=p+Vector3(side*2.48,.0,.0)
   for z in [-1.18,1.18]:post(base+Vector3(0.,.52,z),.054,1.04,BRASS)
   rod(base+Vector3(.0,1.04,-1.18),base+Vector3(.0,1.04,1.18),.054,BRASS)
  hull(p+Vector3.UP*.49,Vector3(5.,1.,2.57))
  for j in 6:
   gallery.baggage_cart(gallery.to_local(to_global(p+Vector3((j-2.5)*.71,.052,.0))),PI)
  for side in [-1.,1.]:
   var a=p+Vector3(2.4*side,0.,1.26)
   post(a+Vector3.UP*1.16,.049,2.32,SILVER)
  panel(p+Vector3(.0,2.11,1.26),4.87,"行李手推車","Baggage trolleys",PI,BRASS,.8,DARK)
 # Reading nooks and a carved wall band between concession bays.
 for x in [-267.,-195.,-162.,-92.,-58.,12.,94.,353.]:
  var pos=Vector3(x,.0,-434.)
  box(pos+Vector3.UP*3.5,Vector3(15.67,6.98,.24),DARK,PANEL)
  for j in 47:
   var h0=3.24+1.45*cos(j*.165)+.52*sin(j*.42)
   var p=pos+Vector3(.323*(j-23),2.94+.67*sin(j*.167),.23)
   box(p,Vector3(.19,h0,.19),OAK,WOOD)
   strip(p+Vector3.UP*(h0*.5),Vector3(.192,.079,.192),LIT,1.62)
  for side in [-1.,1.]:
   seats(pos+Vector3(side*2.55,.0,1.08),6,.0,TEAL,true)
   plant(pos+Vector3(side*6.,.0,1.12),1.6,"958568")
  box(pos+Vector3(0.,6.83,1.83),Vector3(16.,.21,4.09),BRASS,METAL)
  strip(pos+Vector3(0.,6.69,3.78),Vector3(16.,.051,.132),LIT,2.14)
