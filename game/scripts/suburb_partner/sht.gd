extends RefCounted
const LEAF="236357"
const BRICK="b56649"
const CREAM="f9e2bc"
const BLUE="31596a"
const A=-.6

func build(b):
 b.crosswalk(11.8,9.,.928,22.68,24,[Vector3.ONE*13.451,Vector3.ONE*13.451])
 b.signboard(-2.,3.55,-.1,"沙田站   A4   ↑","SHA TIN   /   荔枝園",BRICK,"新城市廣場  ↗")
 b.signboard(24.8,14.2,-2.30,"新城市廣場   ↗","NEW TOWN PLAZA",BRICK,"沙田站  A4    ↗")
 b.signboard(15.2,26.2,-2.26,"公園方向    ↖","花蔭步道   /   PARK",LEAF,"沙田站   ↖")
 b.signboard(32.1,5.9,-.66,"巴士總站  ↗","BUS TERMINUS",BLUE,"沙田站    ↑")
 b.at(25.77,21.28,-2.21)
 b.box(0,4.99,0,16.8,1.36,.6,"6e3427")
 b.words(0,5.,.326,"新 城 市 廣 場       NEW TOWN PLAZA",.584)
 b.box(0,4.26,0,16.78,.09,.62,"ffd499",false,"lit")
 for i in 16:b.box(i-7.5,6.73,0,.31,2.12,.52,CREAM,false,"stone")
 b.canopy(36.6,-2,-2.21,2,BLUE)
 b.seat(36.6,-2,-2.2)
 b.signboard(42,-9,-.74,"巴士總站   ↑","SHA TIN STATION",BLUE,"新城市廣場    ↑")
 bridge(b)
 # Roadside lower route. Keep the existing tree wells and lamp columns.
 for i in 5:
  var p=Vector2(15,28)+Vector2(sin(A),cos(A))*(10.+i*12.)+Vector2(cos(A),-sin(A))*3.87
  b.garden(p.x,p.y,.966,"plane0" if i%2 else "plane1",.83)
  if i%2:
   b.seat(p.x-2.1,p.y+3.,.97)
 b.signboard(-1.5,55,2.44,"花蔭步道   ↑","PARK WALK   /   沙田",LEAF,"新城市廣場   ↑")
 b.signboard(-40,112,2.44,"休憩處  ↑","REST GARDEN",LEAF,"沙田站   A4   ↑")
 b.path(Vector2(-65,145),Vector2(-77,170),3.6,"cdac90",LEAF)
 b.path(Vector2(-77,170),Vector2(-71,185),3.6,"cdac90",LEAF)
 b.path(Vector2(-71,185),Vector2(-47,192),3.6,"cdac90",LEAF)
 b.signboard(-62,144,2.56,"花蔭小園   ↑","REST GARDEN",LEAF,"上層連廊   ↗")
 b.signboard(-60,187,-1.95,"沙田公園  ↗","城門河方向   /   RIVERSIDE",LEAF,"沙田站    ↗")
 b.signboard(-43,191,-1.92,"往城門河   ↗","SHING MUN RIVER",LEAF,"花蔭步道    ↑")
 b.garden(-70,165,-.66)
 b.garden(-81,168,.92,"plane1")
 b.garden(-74,188,-.4,"plane1")
 b.garden(-67,189,-.4,"plane0")
 b.garden(-58,193,-.4,"plane1")
 b.garden(-52,194,-.4,"plane0")
 b.seat(-62,191,2.85)
 b.seat(-55,192,2.85)
 # Seven sections follow the bank and slope on the park approach.
 b.crosswalk(-32.59,192.,1.388,9.88,12,[
  Vector3(8.5148,8.4149,8.3215),Vector3(8.4129,8.3075,8.2054),
  Vector3(8.3143,8.2001,8.0904),Vector3(8.2158,8.0962,7.983),
  Vector3(8.1317,8.0121,7.8959),Vector3(8.0477,7.9282,7.8092),
  Vector3(7.9638,7.8443,7.7247)])
 b.path(Vector2(-24.1,192),Vector2(-23,207),2.32,"dfb698",LEAF)
 # Interrupt the pavers where service traffic crosses the path.
 b.path(Vector2(-23,207),Vector2(-21.6,212.43),2.32,"dfb698",LEAF)
 b.path(Vector2(-19.85,219.4),Vector2(-17.43,228.8),2.32,"dfb698",LEAF)
 b.path(Vector2(-16.25,235.8),Vector2(-7,272),2.32,"dfb698",LEAF)
 b.signboard(-20.46,210,-1.31,"往沙田公園","SHA TIN PARK",LEAF,"花蔭步道   ↑")
 b.signboard(-10.5,266,1.84,"往城門河","RIVERSIDE",LEAF,"沙田站   ↑")
 bikes(b)
 rest(b)

func bridge(b):
 b.at(15.8,28,A)
 var span=142.
 var step=2.
 var profile=[]
 var end=b.ground(b.frame*Vector3(0,0,span))-.079
 for i in 72:
  var t=i*step
  var y=13.38+minf(1.,t/36.)*.97
  if t>=70.:y=lerpf(14.35,end,(t-70.)/72.)
  profile.append(y)
 b.decks.append([b.frame.affine_inverse(),span,step,profile])
 for i in 71:
  var t=i*step
  var y=profile[i]+.082-b.frame.origin.y
  var dy=profile[i+1]-profile[i]
  var pitch=Basis(Vector3.RIGHT,-atan2(dy,step))
  var mid=Vector3(0,y+.5*dy,t+1.)
  var len=Vector2(step,dy).length()+.008
  var floor_tr=b.frame*Transform3D(pitch,mid-pitch.y*.116)
  var size=Vector3(3.82,.232,len)
  b.add("tile",Transform3D(floor_tr.basis.scaled_local(size),floor_tr.origin),"eedebe",300)
  b.block(floor_tr,size)
  for s in [-1,1]:
   var a=Vector3(s*1.84,y,t)
   var c=Vector3(s*1.84,y+dy,t+step)
   var tr=b.frame*Transform3D(pitch,(a+c)*.5+Vector3.UP*.51)
   var rail=Vector3(.08,1.08,len)
   b.add("glass",Transform3D(tr.basis.scaled_local(rail),tr.origin),"81bdc1")
   b.block(tr,rail)
   b.bar(a+Vector3.UP*1.09,c+Vector3.UP*1.09,.061,"c6955c")
   b.bar(a,c,.083,LEAF)
   b.box(a.x,y+.53,t,.083,1.15,.083,LEAF,false,"metal")
   b.bar(Vector3(s*1.52,y+.012,t),Vector3(s*1.52,y+.012+dy,t+step),.024,BRICK)
  if i%3==0:
   var loc=b.frame*Vector3(0,0,t)
   var gap=y+b.frame.origin.y-b.ground(loc)
   if gap>.24:
    b.post(0,t,y-.17,.31,"b6aaa0")
    b.box(0,y-.32,t,3.47,.26,.39,BRICK)
   if i<27 or i in [39,42,45,48]:
    for s in [-1,1]:
     b.box(s*1.78,y+1.62,t,.137,3.28,.137,LEAF,false,"metal")
     b.bar(Vector3(s*1.78,y+2.3,t),Vector3(s*.95,y+3.08,t),.061,LEAF)
    b.box(0,y+3.15,t,4.19,.18,.19,LEAF)
  if i<24 or i>=39 and i<48:
   var roof=b.frame*Transform3D(pitch,mid+Vector3.UP*3.3)
   b.add("glass",Transform3D(roof.basis.scaled_local(Vector3(4.14,.095,len)),roof.origin),"9ed3d6")
   for j in 5:
    b.box(0,y+3.24+dy*j*.2,t+j*.4,4.18,.073,.14,"b86d48",false,"wood")
   for s in [-1,1]:
    b.bar(Vector3(s*2.,y+3.37,t),Vector3(s*2.,y+3.37+dy,t+step),.092,LEAF)
  if i in [0,21,42]:
   b.box(0,y+2.71,t,3.34,.65,.12,LEAF)
   b.words(0,y+2.71,t-.071,"沙田  •  花蔭步道    ↑" if i==0 else "休憩處    REST GARDEN   ↑",.215,CREAM,PI)
   b.words(0,y+2.71,t+.071,"沙田站   A4    ↑",.227)
   b.box(0,y+3.03,t+.17,2.9,.052,.071,"ffdaab",false,"lit")
   b.light(0,y+2.61,t+1.,4.,1.4)

func bikes(b):
 b.at(-71,174,-1.23)
 b.strip(0,0,7.,3.,"b89165",.016,"tile")
 for i in 6:
  var x=i*1.07-2.6
  for z in [-.6,.6]:b.post(x,z,.82,.036,"87918c")
  b.bar(Vector3(x,.82,-.6),Vector3(x,.82,.6),.036,"87918c")
  if i in [1,4]:continue
  x+=.19
  var y=b.ground(b.frame*Vector3(x,0,0))-b.frame.origin.y
  var a=Vector3(x,y+.335,-.54)
  var c=Vector3(x,y+.335,.54)
  var seat=Vector3(x,y+.94,-.21)
  var stem=Vector3(x,y+.97,.405)
  var crank=Vector3(x,y+.29,-.07)
  var color=[BRICK,LEAF,"e1af48","539fa4",BLUE,"b83636"][i]
  for ctr in [a,c]:
   for j in 18:
    var f=Vector3(0,cos(j*TAU/18.),sin(j*TAU/18.))*.325
    var h=Vector3(0,cos((j+1)*TAU/18.),sin((j+1)*TAU/18.))*.325
    b.bar(ctr+f,ctr+h,.025,"212b2b","pipe",60)
    if j%2==0:b.bar(ctr,ctr+f,.005,"d9dbd7","pipe",45)
  for pair in [[a,seat],[a,crank],[crank,seat],[crank,stem],[c,stem],[stem,seat]]:
   b.bar(pair[0],pair[1],.025,color)
  b.box(x,seat.y,-.21,.19,.085,.31,"32231e")
  b.box(x,stem.y,.405,.57,.038,.06,"272c2c")
 b.block(b.frame*Transform3D(Basis.IDENTITY,Vector3(0,.48,0)),Vector3(6.,1.,1.68))

func rest(b):
 b.garden(-82.85,180.25,.98,"plane1",1.1)
 b.garden(-78,183,.98,"plane0",1.02)
 b.seat(-80.8,177.6,1.13)
 b.mark("SHT",0,1.1)
 b.signboard(-80.6,181.,1.11,"沙田  •  花蔭小園","SHA TIN   /   REST GARDEN",LEAF,"往沙田站    ↗")
 b.light(0,2.33,1.6,4.,1.2)
