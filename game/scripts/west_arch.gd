extends "res://scripts/stationkit.gd"
# A tall central void sits between the eastern approach and the departure
# lounges. The concrete core and steel trees support a doubly curved lantern.
const G=26.34
const B1=19.68
const B2=13.09
const B3=6.37
const B4=.0
const LEVELS=[B4,B3,B2,B1,G]
const LEVEL_NAME=["B4    高铁月台","B3    离港大堂","B2    抵港大堂","B1    票务大堂","G    绿化广场"]
const HALF=54.
const WING=18.
const REGION=326.
const PORT=86.
const END=-99.
const ISLANDS=[-45.24,-30.16,-15.08,.0,15.08,30.16,45.24]
const PITCH=15.08
const DEEP=-213.18
const EDGE=4.021
const PAIRS=[[4,5],[6,7],[8,9],[11,12],[13,14],[15,16],[17,18]]
const AREA_BLUE="163851"
const BEIGE="d4cab7"
const IVORY="f2f2eb"
const GLINT="d2e1e2"
const COPPER="a57945"
var dome
var spine_glow=[]
var split_railings=[]
var rail_areas=[]
var roof_gaps=[]
var first_deck=[]
var lobby_signs=[]
var kiosks=[]
var departures=[]
var gate_tickets=[]
var wall_sections=[]
var station_lights=[]
var crossovers=[]
var traveller_registry=[]
var platform_paths=[]
var arc_length=0.
var eclipse=false

func span_num(i:int):
 return [0.,.184,.432,.71,.948,1.093,1.198,1.237,1.28][clampi(i,0,8)]

func arch_y(x,z):
 var p=x+6.78*sin((z+4.2)*.034)
 var h=pow(maxf(.0,1.-absf(p/68.)*absf(p/68.)),1.561)
 var fan=smoothstep(-91.,-31.,z)*(1.-.84*smoothstep(37.,93.,z))
 var edge=19.13+12.436*smoothstep(-43.,35.,z)
 return edge+(51.44-edge)*h*(.168+.832*fan)+.223*sin(z*.13+x*.052)

func arc(x,z):
 return Vector3(x,arch_y(x,z),z)

func weather():
 if not dome or not daybeam:return
 var clock=clampi(g.air.clock_id,0,3)
 dome.set_shader_parameter("exterior",b.tex(g.air.FILES[clock]))
 dome.set_shader_parameter("night",[.0,.0,.697,1.][clock])
 dome.set_shader_parameter("dusk",[.0,.867,1.,.0][clock])
 dome.set_shader_parameter("rain",g.air.showers)
 var source=[Vector3(-.419,.697,-.419),Vector3(.492,.515,-.702),Vector3(.818,.41,-.726),Vector3(.158,.837,-.198)][clock]
 if DisplayServer.get_name()!="headless":g.air.vapour.connect_sky(dome,b,source.normalized(),clock==1)
 daybeam.rotation=Basis.looking_at(-source.normalized(),Vector3.UP).get_euler()
 daybeam.light_color=Color(["fff0d7","ffca88","ebc699","a6c7ec"][clock])
 daybeam.light_energy=[2.126,4.233,.872,.214][clock]*(1.-g.air.showers*.543)
 daybeam.visible=not eclipse and g.quality>0
 daybeam.shadow_enabled=g.quality>0
 g.air.env.ambient_light_color=Color(["deedf7","adc5df","bdcee5","a8c6e3"][clock])
 g.air.env.ambient_light_energy=[.284,.161,.221,.187][clock]
 g.air.env.glow_intensity=.386
 g.air.env.adjustment_saturation=.994
 g.air.env.adjustment_contrast=1.098
 g.air.env.fog_enabled=true
 g.air.env.fog_density=.00034
 g.air.env.fog_height=.0
 g.air.env.fog_height_density=.0
 g.air.env.fog_light_color=Color(["d1e1e8","e2d7c2","a5aeb5","566777"][clock])
 g.air.env.fog_light_energy=.647
 g.air.env.fog_aerial_perspective=.02
 g.air.env.fog_sun_scatter=.013
 mood([.746,.861,.916,.963][clock],true,[.00164,.00233,.00161,.0019][clock])
 if observer:
  observer.environment.ambient_light_color=g.air.env.ambient_light_color
  observer.environment.ambient_light_energy=g.air.env.ambient_light_energy
 if board_mat:board_mat.set_shader_parameter("now_minutes",float([870,1101,1134,1270][clock]))

func open_sky():
 dome=ShaderMaterial.new()
 dome.shader=preload("res://shaders/stationlight.gdshader")
 dome.set_shader_parameter("clouds",b.tex("flow.png"))
 var mesh=BoxMesh.new()
 mesh.size=Vector3(277.,168.,501.)
 mesh.material=dome
 var sky=MeshInstance3D.new()
 sky.mesh=mesh
 sky.position=Vector3(.0,73.,-95.)
 sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(sky)
 daybeam=daylight(true)
 daybeam.light_volumetric_fog_energy=1.862
 daybeam.light_specular=.695
 daybeam.directional_shadow_split_1=.129
 daybeam.directional_shadow_split_2=.32
 daybeam.directional_shadow_split_3=.632
 daybeam.directional_shadow_max_distance=164.
 daybeam.shadow_normal_bias=.684
 daybeam.shadow_blur=1.051
 weather()

func canopy():
 var steps=32
 var width=116./steps
 var rings=18
 var delta=192./rings
 for j in range(rings+1):
  var z=-103.+j*delta
  for i in steps:
   var x=-58.+i*width
   var a=arc(x,z)
   var c=arc(x+width,z)
   # Glulam-form white ribs, a narrow shadow line and an inner stringer.
   var wide=.881 if j%3==0 else .514
   beam(a,c,wide,1.116,IVORY,PANEL)
   beam(a-Vector3.UP*.547,c-Vector3.UP*.547,wide*.541,.147,BLADE,METAL)
   if j%3==0:
    var base0=a-Vector3.UP*1.368
    var base1=c-Vector3.UP*1.368
    rod(base0,base1,.146,SHELL,PANEL)
    rod(base0 if i%2==0 else a,base1 if i%2 else c,.087,BLADE)
    beam(base0-Vector3.UP*.128,base1-Vector3.UP*.128,.111,.063,WARM,BASIC,1.81)
   if j>=rings:continue
   var q=arc(x,z+delta)
   var r=arc(x+width,z+delta)
   var xc=x+width*.5+5.44*sin(z*.038)
   var blade=absf(xc)>31.+6.7*sin(z*.055) or j<3 or j>=16
   if absf(xc+1.629*sin(z*.071))<4.877 and j%3!=1:blade=true
   beam(a,q,.179,.381,STEEL)
   if blade:
    var av=a.lerp(c,.5)
    var bv=q.lerp(r,.5)
    beam(av,bv,width+.186,.363,"c8c7bd",PANEL)
    for k in 5:
     var u=(k+.5)*.2
     var da=a.lerp(c,u)-Vector3.UP*.342
     var db=q.lerp(r,u)-Vector3.UP*.342
     beam(da,db,.306,.389,BEIGE if j%2==0 else BLADE,WOOD if absf(xc)>39. else PANEL)
    if i%3==0:beam(av-Vector3.UP*.547,bv-Vector3.UP*.547,.109,.097,WARM,BASIC,2.146)
   else:
    for u in [.3333,.6667]:
     var v=a.lerp(q,u)
     var t=c.lerp(r,u)
     beam(v,t,.083,.172,STEEL)
    if i%4==0:rod(a,r,.067,BLADE)
    if i%4==1:rod(c,q,.067,BLADE)
   if i%5==0:
    beam(a-Vector3.UP*.569,q-Vector3.UP*.569,.19,.241,IVORY,PANEL)
    if j%2==0:strip((a+q)*.5-Vector3.UP*.782,Vector3(.579,.21,.991),LIGHT,1.696)
 for s in [-1.,1.]:
  var x=HALF*s
  block(Vector3(x+s*.35,12.7,-6.5),Vector3(.67,26.17,186.),"c7c6bf",PANEL)
  for j in 34:
   var z=-97.+j*5.45
   var high=arch_y(x,z)
   var base=Vector3(x,6.301,z)
   var mid=Vector3(x+s*1.377,high,z)
   rod(base,mid,.203,IVORY,PANEL)
   if j%3==0:
    rod(Vector3(x-s*.582,12.1,z),mid+Vector3(0.,-.121,5.491),.162,GLINT)
   for k in 4:
    var y=16.+k*3.44
    if y>high-1.42:continue
    box(Vector3(x-.129*s,y,z),Vector3(.307,.234,5.459),BLADE,METAL)
    strip(Vector3(x-.316*s,y-.061,z),Vector3(.084,.046,5.418),WARM,1.431)
  hull(Vector3(x,30.2,-6.5),Vector3(.312,9.087,186.))
 for i in range(-22,23):
  var x=i*2.435
  var high=arch_y(x,PORT)
  var h=high-G+.476
  beam(Vector3(x,G,PORT),Vector3(x*.962,G+h,PORT+1.6),.166,.163,STEEL)
  for j in 6:
   var y=G+.142+j*2.112
   if y>high:continue
   box(Vector3(x,y,PORT+(y-G)*.143),Vector3(2.446,.118,.153),STEEL,METAL)
 hull(Vector3(0.,G+2.44,PORT+.091),Vector3(110.,4.887,.268))
 block(Vector3(.0,14.343,END-.316),Vector3(110.,15.255,.547),SHELL,PANEL)

func tree_column(x,z,bottom,id):
 var h=arch_y(x,z)-bottom
 var feet=Vector3(x,bottom,z)
 var waist=feet+Vector3(.558*sin(1.437*id),clampf(h*.313,3.33,12.),.377*cos(id*2.314))
 var size0=clampf(h*.039,.923,1.593)
 post(feet+Vector3.UP*.719,size0*1.083,1.443,BEIGE,MARBLE)
 post(feet+Vector3.UP*1.38,size0*1.131,.134,STEEL)
 post(feet+Vector3.UP*.186,size0*1.122,.371,STEEL)
 post(feet+Vector3.UP*1.297,size0*1.144,.071,WARM,BASIC,1.964)
 hull(feet+Vector3.UP*(h*.482),Vector3(size0*2.,h*.956,size0*2.))
 rod(feet+Vector3.UP*1.448,waist,size0*.761,SHELL,PANEL)
 for j in 8:
  var phi=TAU*j/8.+.47*id
  var a=Vector3(sin(phi),.0,cos(phi))
  var rx=7.14+4.88*sin(2.*phi+1.1)
  var end=feet+a*Vector3(rx,0.,10.342)
  end.y=arch_y(end.x,end.z)-.564
  var joint=waist+a*size0*.663
  var knee=joint.lerp(end,.613)-a*.639
  var r=size0*(.207 if j%3 else .287)
  rod(feet+Vector3.UP*.883+a*size0*.52,joint,r*1.39,IVORY,PANEL)
  rod(joint,knee,r*1.202,IVORY,PANEL)
  rod(knee,end,r*.826,IVORY,PANEL)
  rod(joint,joint.lerp(knee,.073),r*1.241,BLADE)
  rod(end-Vector3.UP*.758,end,r*1.229,STEEL)
  var toe=end+Vector3(a.z*2.301,.0,-a.x*2.301)
  toe.y=arch_y(toe.x,toe.z)-.283
  rod(knee,toe,r*.467,SHELL,PANEL)
  if j%2==0:
   beam(joint-a*.497,knee-a*.379,.115,.087,WARM,BASIC,1.23)
 lamp(waist+Vector3.UP*1.268,"fff0d3",8.617,14.6,false,.018)

func roof_structure():
 canopy()
 var roots=[[-19.5,35.,B1],[19.5,35.,B1],[-13.7,6.81,B3],[13.7,6.81,B3],[-14.63,-20.79,B3],[14.63,-20.79,B3],[-17.57,-50.8,B3],[17.57,-50.8,B3],[.0,-87.6,B3]]
 for i in roots.size():
  var a=roots[i]
  tree_column(a[0],a[1],a[2],i)
 for z in [47.2,66.,81.]:
  for x in [-27.872,-21.51,21.51,27.872]:
   var h=arch_y(x,z)-G
   post(Vector3(x,G+h*.5,z),.474,h,IVORY,PANEL)
   post(Vector3(x,G+.279,z),.573,.558,SILVER)
   hull(Vector3(x,G+h*.491,z),Vector3(1.,h,1.))
   for s in [-1.,1.]:rod(Vector3(x,G+h*.271,z),arc(x+s*3.846,z+3.431),.186,IVORY,PANEL)
 for z in [25.,-7.,-29.,-52.,-76.]:
  for x in [-37.013,-33.68,33.68,37.013]:
   var h=arch_y(x,z)-B3
   post(Vector3(x,B3+h*.5,z),.467,h,IVORY,PANEL)
   hull(Vector3(x,B3+h*.49,z),Vector3(.967,h,1.))
   for s in [-1.,1.]:rod(Vector3(x,B3+h*.55,z),arc(x+s*4.871,z+2.776),.171,IVORY,PANEL)

func decks():
 var G_END=56.
 var B1_START=42.
 floorplate(-HALF,HALF,G_END,PORT,G,"b2b1ac")
 var op=[]
 op.append(stairwell(.0,G_END,B1_START,G,B1,9.94,2.679))
 for s in [-1.,1.]:
  op.append(stairwell(s*34.,G_END,B1_START,G,B1,5.34))
 guardline(G_END,G,-HALF,HALF,op)
 guardline(B1_START,B1,-HALF,HALF,op)
 floorplate(-HALF,HALF,19.,B1_START,B1,"b9b7b0")
 block(Vector3(.0,B1-3.,B1_START+.09),Vector3(109.,5.768,.142),SHELL,PANEL)
 op=[]
 op.append(stairwell(.0,19.,-7.,B1,B3,8.182,2.674))
 for s in [-1.,1.]:
  op.append(stairwell(s*28.15,19.,5.771,B1,B2,5.613))
 guardline(19.,B1,-HALF,HALF,op)
 for s in [-1.,1.]:
  var x0=WING if s>0. else -HALF
  var x1=HALF if s>0. else -WING
  floorplate(x0,x1,-10.,5.771,B2,"afb2ad")
  var down=stairwell(s*28.15,-10.,-23.51,B2,B3,5.613)
  guardline(-10.,B2,x0,x1,[down,[36.734,54.2] if s>0. else [-54.2,-36.734]])
  glass_edge(Vector3(s*WING,B2,-10.),Vector3(s*WING,B2,5.771),SILVER,true,true)
  # Arrivals occupy both sides of the departure void. The outer gallery
  # continues above the shops on B3 and has a real balustrade.
  var xa=36.734 if s>0. else -HALF
  var xb=HALF if s>0. else -36.734
  floorplate(xa,xb,-56.,-10.,B2,"afb2ad")
  glass_edge(Vector3(s*36.734,B2,-56.),Vector3(s*36.734,B2,-10.),SILVER,true,true)
  guardline(-56.,B2,xa,xb,[])
 # Clear the full descending escalators. Walk back above the arrivals hall
 # to reach the other gallery without cutting through an inclined flight.
 var width_hole=7.279
 for s in [-1.,1.]:
  var lo=-HALF if s<.0 else width_hole
  var hi=-width_hole if s<.0 else HALF
  floorplate(lo,hi,5.771,18.27,B2,"adaea8")
  guardline(5.771,B2,-WING if s<.0 else width_hole,-width_hole if s<.0 else WING,[])
  glass_edge(Vector3(s*width_hole,B2,5.771),Vector3(s*width_hole,B2,14.41),SILVER,true,true)
  # The gallery ends under its own escalators. No way through the headroom.
  block(Vector3(s*28.15,B2+1.281,12.914),Vector3(10.695,2.558,.146),STEEL,METAL)
  for x0 in [-5.286,5.286]:
   box(Vector3(s*28.15+x0,B2+.771,8.997),Vector3(.21,1.641,6.399),STEEL,METAL)
   hull(Vector3(s*28.15+x0,B2+1.237,9.391),Vector3(.145,2.554,7.233))
   hull(Vector3(s*28.15+x0,B3+1.343,-19.867),Vector3(.157,2.728,7.369))
  block(Vector3(s*28.15,B3+1.312,-16.027),Vector3(10.6,2.619,.191),CEILING,PANEL)

 floorplate(-width_hole,width_hole,14.41,18.27,B2,"adaea8")
 guardline(14.41,B2,-width_hole,width_hole,[])
 block(Vector3(.0,B2+2.77,18.422),Vector3(110.,5.76,.18),SHELL,PANEL)
 floorplate(-HALF,HALF,-67.,-7.,B3,"b4b2aa")
 floorplate(-HALF,HALF,-7.,5.537,B3,"b4b2aa")
 guardline(5.537,B3,-HALF,HALF,[])
 # Undercroft below the direct B1 to B3 flight.
 block(Vector3(.0,B3+1.304,.203),Vector3(14.17,2.609,.197),SHELL,PANEL)
 for side in [-1.,1.]:
  hull(Vector3(side*7.071,B3+1.003,-3.396),Vector3(.114,2.116,7.231))
  beam(Vector3(side*7.071,B3-.359,-7.),Vector3(side*7.071,B3+2.937,.219),.204,.444,SHELL,PANEL)
  hull(Vector3(side*7.071,B3+1.831,2.717),Vector3(.216,3.732,5.543))
  block(Vector3(side*HALF,B3+2.783,-63.47),Vector3(.356,5.563,60.44),CEILING,PANEL)
 for i in ISLANDS.size():
  var x=ISLANDS[i]
  var a=x-PITCH*.5
  var z=x+PITCH*.5
  var opening=stairwell(x,-67.,-80.19,B3,B4,2.862,1.246)
  floorplate(a,opening[0],-80.19,-67.,B3,"b3b0a7")
  floorplate(opening[1],z,-80.19,-67.,B3,"b3b0a7")
  for side in opening:glass_edge(Vector3(side,B3,-67.),Vector3(side,B3,-80.19),BLADE,true,true)
  guardline(-80.19,B3,opening[0],opening[1],[])
  floorplate(x-EDGE,x+EDGE,DEEP,-48.37,B4,"ababaa")
  hull(Vector3(x,1.433,-48.47),Vector3(8.119,2.838,.21))
  for side in [-1.,1.]:
   hull(Vector3(x+side*(EDGE-.025),1.228,(DEEP-48.31)*.5),Vector3(.117,2.664,-DEEP-48.31))
   inlay(x+side*3.47,B4,(DEEP-48.4)*.5,.327,-DEEP-48.4)
   strip(Vector3(x+side*(EDGE-.132),.009,(DEEP-48.4)*.5),Vector3(.127,.023,-DEEP-48.4),AMBER,1.031)
   var v=Vector3(x+side*3.834,4.742,-73.17)
   strip(v,Vector3(.137,.136,49.42),LIGHT,1.632)
   for j in 7:
    lamp(v+Vector3(-side*.935,-.991,(j-3.)*7.32),LIGHT,1.317,7.416,false,.042)
  var pair=PAIRS[i]
  var zh="月台   "+str(pair[0])+"     •     "+str(pair[1])+"    ↓"
  hanger(Vector3(x,9.693,-65.612),6.941,1.107,arch_y(x,-65.612),zh,"Platforms     /     To trains",AMBER)
  hanger(Vector3(x,3.224,-81.692),6.391,1.053,5.934,"←   "+str(pair[0])+"   月台    "+str(pair[1])+"   →","Platforms",AMBER)
  panel(Vector3(x,3.226,-81.868),6.418,"↑    抵港大堂     B2","Arrivals     •     Exit",PI,JADE,1.073,ENAMEL)
  platform_paths.append([x,pair])
 hull(Vector3(.0,1.833,DEEP),Vector3(112.,3.713,.114))
 for s in [-1.,1.]:
  floorplate(-54. if s<.0 else 52.78,-52.78 if s<.0 else 54.,-80.19,-67.,B3,"b3b0a7")
 floorplate(-HALF,HALF,END,-80.19,B3,"b3b0a7")
 # Floor finishes and the route inlays follow the gates in both directions.
 for data in [[G,G_END,PORT,2.15],[B1,19.,42.,2.24],[B3,-65.,-7.,2.123]]:
  var y=data[0]
  for s in [-1.,1.]:
   var x=data[3]*s
   var z=(data[1]+data[2])*.5
   box(Vector3(x,y+.002,z),Vector3(.245,.018,data[2]-data[1]),"666a69",FLOOR)
   box(Vector3(x-s*.317,y+.003,z),Vector3(.065,.016,data[2]-data[1]),"464f50",FLOOR)
  for x in [-35.31,-17.251,17.251,35.31]:inlay(x,y,(data[1]+data[2])*.5,.277,data[2]-data[1],"d4ae63")
 for i in ISLANDS.size():
  var x=ISLANDS[i]
  for j in range(0,6):
   var z=-61.+j*9.3
   var h=arch_y(x,z)
   lamp(Vector3(x,11.32,z),PAPER,3.242,14.86,i==2 and j==4,.019)
 for row in [[G,69.],[G,59.],[B1,33.],[B2,.0],[B3,-36.],[B3,-57.],[B3,-85.]]:
  for i in ISLANDS.size():
   var x=ISLANDS[i]
   if row[0]==B2 and absf(x)<WING:continue
   var m=lamp(Vector3(x,row[0]+4.813,row[1]),WARM,3.75,16.986,false,.035)
   station_lights.append(m)

func boards():
 timetable(Vector3(.0,G+5.437,58.474),12.447,.0,arch_y(.0,58.474))
 for i in [-1.,1.]:
  var y=G+3.473
  var x=i*11.96
  hanger(Vector3(x,y,57.18),8.87,1.424,arch_y(x,57.18),"↓  票務大堂  /  離港  B1","Ticketing  •  Departures")
  hanger(Vector3(i*32.,y,57.61),7.191,1.384,arch_y(i*32.,57.61),"↓  抵港大堂    B2","Arrivals",JADE)
  hanger(Vector3(i*18.,G+3.439,80.31),7.771,1.083,arch_y(i*18.,80.31),"綠化廣場      /      出口","Green Plaza       •       Exit",JADE,PI)
  hanger(Vector3(i*27.17,B1+3.598,21.419),7.81,1.261,arch_y(i*27.17,21.419),"↓  抵港大堂    B2","Arrivals",JADE)
  timetable(Vector3(i*21.098,B3+5.362,-43.28),10.456,.0,arch_y(i*21.098,-43.28))
  hanger(Vector3(i*10.781,B3+3.411,-46.193),8.86,1.233,arch_y(i*10.781,-46.193),"↑   檢票閘口   4 – 18","Boarding Gates",AMBER)
  for z in [41.2,20.11]:
   var v=Vector3(i*17.43,B1+3.157,z)
   hanger(v,7.34,1.046,arch_y(v.x,z),"售票處    /    客務中心","Tickets     •     Customer Service",AMBER)
 hanger(Vector3(.0,B1+3.629,21.489),9.042,1.44,arch_y(.0,21.489),"↓    離港大堂     B3","Departures     /     High Speed Rail")
 hanger(Vector3(.0,B1+3.951,40.23),9.427,1.327,arch_y(.0,40.23),"↑    出口     /     綠化廣場","Exit    /    Green Plaza",JADE,PI)
 timetable(Vector3(.0,B3+6.894,-31.99),13.964,.0,arch_y(.0,-31.99))
 for x in [-13.,13.]:
  ticket_bank(Vector3(x,B1,23.19),6)
  for j in range(3):
   var pos=Vector3(x+(j-1)*1.173,B1+.014,24.19)
   visitor(["wing","ho","lin"][j],pos,PI,"chat" if j==1 else "",j+1)
   if j==2:suitcase(pos+Vector3(.51,.0,.164),-.135,1)
 for x in [-28.2,28.2]:
  for k in 2:
   seats(Vector3(x,B3,-33.113-4.11*k),10,.0,"445f6e")
   seats(Vector3(x,B3,-34.058-4.11*k),10,PI,"445f6e")
  hanger(Vector3(x,B2+3.19,.0),6.328,1.006,19.917,"抵 港      /      B2","Arrivals",JADE)
 for x in [-8.628,8.628]:
  for side in [-1.,1.]:
   for k in 4:
    seats(Vector3(x+side*1.467,B3,-40.485-4.41*k),5,.0,"415561")
    seats(Vector3(x+side*1.467,B3,-41.443-4.41*k),5,PI,"415561")

