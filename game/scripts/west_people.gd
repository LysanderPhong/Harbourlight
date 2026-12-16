extends "res://scripts/west_market.gd"
const MODELS=["yan","ho","lin","wai","chi","cho","wan","kwan","yat","wing","ming","lei"]
const LOUNGE=Vector3(-44.441,B3,-57.024)
const MARKS=["維港","西九","中環","尖沙咀"]
const CITIES=["Victoria Harbour","West Kowloon","Central","Tsim Sha Tsui"]
var doors_seen=[]
var aisles=[]
var way_icons=[]
var mobile_pass=[]
var boarding=[]
var check_signs=[]
var exit_spot=[]

func arrival_service(p:Vector3,yaw:float,w:float,k:int):
 var a=Basis(Vector3.UP,yaw)
 var c=ENAMEL if k!=2 else "0a5759"
 var base=p-a.z*2.193
 var zh=["旅客服務中心","售票處","行李服務"][k]
 var en=["Customer Service","Tickets","Baggage Services"][k]
 block(base+Vector3.UP*2.313,Vector3(w,4.649,.317),c,PANEL,yaw)
 box(base+a*Vector3(.0,1.871,.194),Vector3(w-.287,2.881,.17),"ad7247",WOOD,yaw)
 for j in range(-23,24):
  var x=j*w/48.
  box(base+a*Vector3(x,1.889,.286),Vector3(.064,2.967,.085),"c49769",WOOD,yaw)
 box(base+a*Vector3(.0,4.443,1.69),Vector3(w+.13,.358,3.45),GLINT,METAL,yaw)
 panel(base+a*Vector3(.0,3.843,3.411),w+.22,zh,en,yaw,JADE if k==2 else AMBER,1.177,c)
 strip(base+a*Vector3(.0,4.191,1.896),Vector3(w-.217,.147,.323),PAPER,2.575,yaw)
 for s in [-1.,1.]:
  var pt=base+a*Vector3(s*(w*.5-.18),2.169,1.449)
  block(pt,Vector3(.332,4.416,3.488),SILVER,METAL,yaw)
  strip(pt+a.z*1.756,Vector3(.047,4.353,.088),WARM,1.922,yaw)
 var wells=maxi(2,int(w/2.911))
 var span=(w-.779)/wells
 block(p+Vector3.UP*.513,Vector3(w-.731,1.027,.971),c,PANEL,yaw)
 box(p+Vector3.UP*1.044,Vector3(w-.649,.092,1.11),SHELL,MARBLE,yaw)
 strip(p+a*Vector3(.0,.894,.502),Vector3(w-.885,.054,.082),WARM,1.632,yaw)
 box(p+a*Vector3(.0,.132,.515),Vector3(w-.686,.223,.09),BLADE,METAL,yaw)
 for i in wells:
  var h=p+a.x*((i+.5-wells*.5)*span)
  var coin=h+a*Vector3(.0,2.561,.112)
  box(coin,Vector3(1.317,.356,.136),"0a1c28",BASIC,yaw,.623)
  text3("%02d"%(1+i+4*k),coin+a.z*.082,.247,AMBER,yaw,1.261)
  for s in [-1.,1.]:
   rod(coin+a.x*.517*s,coin+a.x*.517*s+Vector3.UP*1.699,.012,BLACK)
  if i<wells-1:
   box(h+a*Vector3(span*.5,1.468,.0),Vector3(.047,.886,.948),"a5bebe",GLASS,yaw)
  monitor(h+a*Vector3(.449,1.111,.0),yaw+PI,.47)
  magazines(h+a*Vector3(-.702,1.104,.203),yaw+.046,2)
  if i%2==0 or k==1:
   visitor(MODELS[(i+4*k+3)%12],h-a.z*.943,yaw,"host",i+3)
   if i==0:
    visitor(MODELS[(i+4*k+1)%12],h+a.z*1.069,yaw+PI,"chat",i+2)
    suitcase(h+a*Vector3(.579,.0,1.188),yaw+.312,i+3)
  lamp(h+a*Vector3(.0,3.442,-.664),PAPER,2.971,6.815,false,.04)
 ticket_counters.append([p,yaw,w,k])

func waiting_entrance():
 var a=Basis(Vector3.UP,PI*.5)
 var p=LOUNGE
 var w=8.443
 var h=4.241
 block(p-a.z*1.682+Vector3.UP*2.24,Vector3(w,4.48,.283),"785138",WOOD,PI*.5)
 box(p+Vector3.UP*h,Vector3(w+.213,.321,4.134),GLINT,METAL,PI*.5)
 panel(p+a*Vector3(.0,3.411,1.972),w,"候 車 室","Waiting Lounge",PI*.5,AUREATE,1.275,"192729")
 for s in [-1.,1.]:
  var mid=p+a*Vector3(s*2.764,1.548,1.273)
  block(mid,Vector3(3.027,3.311,.602),"ac774b",WOOD,PI*.5)
  poster(mid+a.z*.431,PI*.5,1.72,2.233,1 if s<0 else 3,"香港","HONG KONG",true)
  strip(mid+a*Vector3(-s*1.51,.0,.343),Vector3(.062,3.046,.076),WARM,2.031,PI*.5)
  box(p+a*Vector3(s*.613,1.492,-.903),Vector3(1.206,3.038,.102),"455e65",GLASS,PI*.5)
  rod(p+a*Vector3(s*.16,.838,-.782),p+a*Vector3(s*.16,1.648,-.782),.032,BRASS)
  plant(p+a*Vector3(s*3.977,.0,2.631),1.17,"424f55")
 strip(p+a*Vector3(.0,4.064,.14),Vector3(7.937,.053,.171),WARM,2.237,PI*.5)
 lamp(p+a*Vector3(.0,3.155,1.172),PAPER,4.71,7.131,false,.044)

func archive_wall(p:Vector3,w:float,angle:float,point:int,nn=1):
 var a=Basis(Vector3.UP,angle)
 var h=5.577
 var xh=w*.5
 var card_w=w/nn
 var depth=.303
 var c=p+Vector3.UP*(h*.5)
 block(c,Vector3(w,h,.297),"c1bfbd",PANEL,angle)
 box(p+a*Vector3(.0,.253,.173),Vector3(w,.489,.171),STEEL,METAL,angle)
 strip(p+a*Vector3(.0,.571,.212),Vector3(w,.067,.112),WARM,1.381,angle)
 for j in nn:
  var x=card_w*(j+.5)-xh
  var key=posmod(j+point,4)
  var v=c+a.x*x
  for s in [-1.,1.]:
   var frame=v+a*Vector3(s*(card_w*.5-.686),.0,.164)
   box(frame,Vector3(.542,h,.365),BLADE,METAL,angle)
   strip(frame+a.z*.203,Vector3(.071,h,.036),PAPER,1.643,angle)
  var wid=minf(card_w-2.347,6.91)
  poster(v+a*Vector3(.0,.0,.311),angle,wid,3.701,key,MARKS[key],CITIES[key])
  lamp(v+a*Vector3(.0,1.53,1.917),LIGHT,1.18,6.337,false,.048)

func services():
 for s in [-1.,1.]:
  archive_wall(Vector3(18.1*s,B1,42.42),19.4,PI,0 if s>0. else 2,2)
  archive_wall(Vector3(46.759*s,B1,42.42),13.174,PI,1 if s>0. else 3)
  archive_wall(Vector3(12.61*s,B3,4.994),9.698,PI,0 if s>0. else 1)
  archive_wall(Vector3(45.376*s,B3,4.994),15.683,PI,1 if s>0. else 2,2)
  archive_wall(Vector3(39.941*s,B2,18.183),26.731,PI,2 if s<0. else 0,3)
  for j in 2:
   var p=Vector3(s*(39.41+7.631*j),B2,-1.829)
   seats(p,8,.0,"355765")
   seats(p+Vector3(0.,.0,-1.029),8,PI,"355765")
   visitor(MODELS[posmod(int(4*s)+j,12)],p+Vector3(.927,.0,.039),.0,"book",1,true)
   suitcase(p+Vector3(.147,.0,.73),-.13,5+j)
  var v=Vector3(s*28.15,B3+1.32,-15.864)
  panel(v,8.574,"↑   票務大堂     /     綠化廣場","Ticketing    /    Green Plaza",.0,JADE,1.052)
  # Keep the head of the stairs clear of queues.
  for z in [-12.473,-34.524]:
   for x in [-18.427,18.427]:
    if signf(x)!=s:continue
    var pt=Vector3(x,B3,z)
    box(pt+Vector3.UP*1.477,Vector3(1.514,2.953,.229),BLADE,METAL)
    hull(pt+Vector3.UP*1.477,Vector3(1.529,3.12,.452))
    poster(pt+Vector3(.0,1.718,.183),.0,1.372,2.352,1 if s<0 else 0,"香港","HONG KONG",true)
    poster(pt+Vector3(.0,1.718,-.183),PI,1.372,2.352,3 if s<0 else 2,"香港","HONG KONG",true)
    box(pt+Vector3.UP*.152,Vector3(1.677,.298,.517),CHARCOAL,METAL)
  var x=s*11.76
  hanger(Vector3(x,B3+3.396,-11.292),7.331,1.113,arch_y(x,-11.292),"←   免稅店     /     餐飲   →","Duty Free     •     Dining",JADE)
  panel(Vector3(s*27.17,B1+3.598,21.176),7.41,"↑    出口    /    綠化廣場","Exit    /    Green Plaza",PI,JADE,1.261)
  # Under the escalators, continuous backing removes direct views into
  # the sky below ground level.
  box(Vector3(s*30.728,B3+2.659,6.076),Vector3(46.6,5.432,.453),SHELL,PANEL)
  strip(Vector3(s*30.728,B3+4.996,5.781),Vector3(46.55,.08,.286),LIGHT,1.779)
  for i in 3:
   var x3=s*(18.81+i*13.67)
   lamp(Vector3(x3,B3+4.369,1.638),PAPER,3.343,9.377,false,.026)
 arrival_service(Vector3(-47.858,B2,-32.724),PI*.5,14.864,2)
 arrival_service(Vector3(-47.858,B2,-15.627),PI*.5,13.301,0)
 arrival_service(Vector3(12.516,G,81.638),PI,8.28,0)
 arrival_service(Vector3(-12.516,G,81.638),PI,8.17,1)
 arrival_service(Vector3(-32.942,B1,25.623),.0,9.477,1)
 arrival_service(Vector3(32.942,B1,25.623),.0,9.477,0)
 arrival_service(Vector3(22.812,B3,.231),PI,9.157,0)
 arrival_service(Vector3(-22.813,B3,.231),PI,9.173,1)
 archive_wall(Vector3(-53.21,B3,-57.261),9.517,PI*.5,0)
 archive_wall(Vector3(53.324,B3,-56.771),13.824,-PI*.5,1)
 for side in [-1.,1.]:
  for k in 3:
   var x=side*(9.374+17.613*k)
   archive_wall(Vector3(x,B3,-98.192),17.37,.0,posmod(k+int(side),4),2)
 waiting_entrance()
 hanger(Vector3(-28.564,B3+3.361,-54.156),7.692,1.141,arch_y(-28.564,-54.156),"←   候車室","Waiting Lounge",AUREATE)
 hanger(Vector3(-41.479,B3+3.362,-53.988),5.273,1.063,arch_y(-41.479,-53.988),"候車室    ←","Waiting Lounge",AUREATE)
 panel(Vector3(.0,B3+1.31,.342),11.823,"↑   抵港大堂     /     綠化廣場","Arrivals    /    Green Plaza",.0,JADE,1.199)
 panel(Vector3(.0,B1+3.629,21.255),9.042,"↑   綠化廣場     /     出口","Green Plaza    /    Exit",PI,JADE,1.44)
 panel(Vector3(.0,B1+3.951,40.461),9.427,"↓    離港大堂     B3","Departures     /     High Speed Rail",.0,AMBER,1.327)
 # Place ticket barriers on all island approaches without obstructing the
 # main direction of travel.
 for i in ISLANDS.size():
  var x=ISLANDS[i]
  if absf(x)<1.:continue
  turnstile(Vector3(x,B3,-61.28),5,1.395,STEEL,SILVER,false)
  var pair=PAIRS[i]
  var sign0=Vector3(x,9.693,-65.847)
  panel(sign0,6.939,"↑    離港大堂","Departures",PI,JADE,1.106)
  for sign1 in [-1.,1.]:
   var pos=Vector3(x+sign1*4.939,B3,-59.822)
   strip(pos+Vector3.UP*.853,Vector3(.022,1.587,.522),WARM,.831)
   block(pos+Vector3.UP*.867,Vector3(.917,1.73,.644),ENAMEL,METAL)
   var no=str(pair[0] if sign1<0. else pair[1])
   text3(no,pos+Vector3(.0,1.244,.336),.517,AMBER,.0,.835)
   text3("月台",pos+Vector3(.0,.729,.336),.242,PAPER,.0,.835)
   text3("Platform",pos+Vector3(.0,.439,.336),.132,GLINT,.0,.83)
   strip(pos+Vector3.UP*1.747,Vector3(.954,.077,.67),JADE,1.557)
 var railpos=Vector3(.0,B3,-61.28)
 turnstile(railpos,5,1.395,STEEL,SILVER,false)
 panel(Vector3(.0,9.693,-65.847),6.939,"↑    離港大堂","Departures",PI,JADE,1.106)

func passengers():
 # Long paths follow the actual landings. Lane A leaves on the left and
 # lane B arrives on the right. Intermediate control points clear handrails.
 var mainpath=[]
 for d in [-1.,1.]:
  var stops=[[.871,G,78.137],[.87,G,56.],[.84,B1,42.],[.74,B1,19.],[.74,B3,-7.],[1.711,B3,-15.],[1.732,B3,-53.8],[1.391,B3,-57.324],[1.395,B3,-65.046],[.633,B3,-67.],[.653,B4,-80.19],[1.481,B4,-88.93],[1.37,B4,-102.17]]
  if d>0:stops.reverse()
  for point in stops:mainpath.append(Vector3(point[0]*d,point[1]+.018,point[2]))
 for i in 19:
  var model=MODELS[posmod(i*5+1,12)]
  circulate(model,mainpath,fposmod(i*.052632+.016*sin(5.632*i),1.),1.232+(i%4)*.037,(i%3)+1)
 var trips=[[[4.13,G,80.71],[4.13,G,56.],[4.13,B1,42.],[4.13,B1,29.41],[6.541,B1,28.2],[8.476,B1,28.43],[8.536,B1,34.11],[6.157,B1,36.19],[6.42,B1,42.],[6.42,G,56.],[8.57,G,61.44],[8.465,G,75.768],[5.613,G,80.462]],
  [[15.784,B3,-11.061],[18.682,B3,-8.791],[26.184,B3,-8.567],[30.56,B3,-9.37],[31.433,B3,-13.471],[31.531,B3,-19.854],[33.028,B3,-22.117],[34.181,B3,-21.566],[34.976,B3,-13.265],[32.015,B3,-7.463],[28.513,B3,-4.185],[16.151,B3,-5.783],[12.923,B3,-9.664],[6.413,B3,-19.788],[5.311,B3,-38.164],[4.116,B3,-53.314],[4.921,B3,-55.988],[9.87,B3,-56.166],[12.212,B3,-54.713],[12.468,B3,-39.468],[15.214,B3,-31.011],[17.323,B3,-24.645],[18.767,B3,-19.831],[15.631,B3,-15.862]],
  [[38.515,B2,-5.417],[38.52,B2,-47.31],[41.717,B2,-50.712],[46.427,B2,-51.017],[46.434,B2,-47.621],[39.36,B2,-45.227],[39.986,B2,-8.372],[41.01,B2,-5.656]],
  [[20.654,G,60.237],[20.165,G,76.818],[23.842,G,78.416],[27.266,G,76.053],[29.073,G,72.422],[28.832,G,67.332],[24.488,G,59.614]],
  [[5.91,B3,-13.314],[5.727,B3,-28.122],[7.546,B3,-31.982],[8.272,B3,-35.106],[7.818,B3,-39.831],[4.606,B3,-41.612],[3.411,B3,-38.453],[3.446,B3,-22.763],[3.311,B3,-13.134],[4.104,B3,-11.622]]]
 for side in [-1.,1.]:
  for i in trips.size():
   var route=[]
   for xyz in trips[i]:route.append(Vector3(side*xyz[0],xyz[1]+.019,xyz[2]))
   if side<0:route.reverse()
   var n=[5,8,3,3,4][i]
   for j in n:
    var k=posmod(int(side)*3+i*7+j*5,12)
    circulate(MODELS[k],route,fposmod(.1465*i+(j+.31+.179*sin(j*13.111+i))/n+.072*side,1.),1.182+(k%4)*.093,k%4+1)
  for j in range(4):
   var x=side*(8.628+(-1.467 if j%2 else 1.467))
   for back in [0,1]:
    var z=-40.485-4.41*j-back*.958
    var p=Vector3(x+.626*(j%3-1),B3+.013,z)
    visitor(MODELS[posmod(3*j+int(3*side)+back,12)],p,PI*back,["chat","article","book","news"][posmod(j+back,4)],j,true)
    if j%2==back:suitcase(p+Vector3(.497*side,.0,.641*(1.-2*back)),side*.479,j+back)
  for j in range(7):
   var x=side*28.2
   var z=-33.113-4.11*(j%2)-.945*(j%3%2)
   var p=Vector3(x+(j-3.5)*.626,B3+.006,z)
   var face=PI*(j%3%2)
   visitor(MODELS[posmod(5*j+int(4*side),12)],p,face,["article","book","chat","news"][j%4],j%6,true)
   if j%3==0:suitcase(p+Vector3(-.187,.0,.823),side*.179,j)
  for j in 3:
   var at=Vector3(side*(7.342+.855*j),B1,34.641+.59*j)
   visitor(MODELS[posmod(5*j+int(3*side)+1,12)],at,PI+side*(.26-j*.367),"chat" if j!=1 else "",j)
   if j>0:suitcase(at+Vector3(.469*side,.0,.469),side*.239,j+3)
  for k in 2:
   var point=Vector3(side*(6.574+1.681*k+.611*side),B3,-21.476-.557*k+1.311*side)
   visitor(MODELS[posmod(int(side)*3+k*5+1,12)],point,PI+.199*side,"",k+1)
   suitcase(point+Vector3(.461*side,.0,.296),side*.419,k+1)

func close_to_lounge(q:Vector3):
 var gap=q-LOUNGE
 return absf(gap.z)<2.115 and absf(gap.y)<1.411 and gap.x<3.674 and gap.x> -1.215

func customer_desk(q:Vector3):
 for item in ticket_counters:
  var v=Basis(Vector3.UP,item[1]).inverse()*(q-item[0])
  if absf(v.y)<1.223 and absf(v.x)<item[2]*.5 and absf(v.z)<3.027:return item[3]
 if absf(q.y-B1)<1.12 and absf(absf(q.x)-13.)<4.351 and absf(q.z-23.19)<3.06:return 1
 return -1
