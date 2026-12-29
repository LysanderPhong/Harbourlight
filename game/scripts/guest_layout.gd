extends "res://scripts/hospitality.gd"
# Bay widths, door setbacks and return corridors are indexed separately.
# The Peninsula keeps its original geometry and baked chart order.
const Decor=preload("res://scripts/floor_interiors.gd")
const Linen=preload("res://scripts/linen.gd")
const BAYS=[[-11.2,-4.95,3.3,13.02],[-11.2,-4.2,3.45,13.02],[-11.2,-4.7,4.25,13.02],[-11.2,-4.,4.1,13.02]]
const SETBACKS=[[-.98,.18,-.28],[.08,-1.3,.2],[.78,-.36,-.98],[-.4,-.15,.8]]
var scheme=-1
var edges=[-11.2,-5.,3.18,13.02]
var axes=[-8.1,-.91,8.1]
var fronts=[.0,.0,.0]
var rear=4.311
var timber0=""
var stone0=""
var decor
var lift_x=.0
var lift_z=.0

func floor_plan(h):
 edges=BAYS[scheme]
 fronts=SETBACKS[scheme]
 rear=[4.68,7.67,5.83,5.62][scheme]
 lift_x=[.0,.0,9.35,-8.2][scheme]
 lift_z=3.86 if scheme==1 else rear-.1
 start=Vector3(lift_x,.046,lift_z-.96)
 bevel_panels=true
 timber0=["725946","414342","836d5a","49392d"][scheme]
 stone0=["dbc8a8","d4c6b6","bea487","c9c0af"][scheme]
 var accent=Decor.INKS[(h.home+3*scheme+scheme/2)%6]
 deck(.0,Vector4(4.05,4.47,3.71,.68),"f4d7b1")
 var d=rear+12.
 block(Vector3(.91,-.119,rear-.5*d),Vector3(24.44,.238,d),["a88061","725447","927560","b89a73"][scheme],WOOD)
 box(Vector3(.91,3.616,rear-.5*d),Vector3(24.44,.144,d),"e3dace",PANEL)
 block(Vector3(.91,1.78,rear),Vector3(24.42,3.56,.18),stone0 if scheme in [1,2] else timber0,PANEL if scheme in [1,2] else WOOD)
 for x in [edges[0],edges[3]]:
  block(Vector3(x,1.8,rear-.5*d),Vector3(.16,3.6,d),stone0,PANEL)
 for j in 2:
  var end=maxf(fronts[j],fronts[j+1])+.11
  block(Vector3(edges[j+1],1.78,end*.5-6.),Vector3(.18,3.56,12.+end),stone0,PANEL)
 var entry_width=[.0,.24,-.24,.16][scheme]
 for i in 3:axes[i]=.5*(edges[i]+edges[i+1])+entry_width*(1. if i%2==0 else -1.)
 if not publish_surfaces and DisplayServer.get_name()!="headless":
  decor=Decor.new()
  decor.attach(self)
 # The clear cross aisles are kept at least 1.8 m wide, including the
 # approach around the island lift. Alcove floors stop at their own portals.
 var mid=2.06 if scheme!=2 else 2.29
 box(Vector3(.91,.012,mid),Vector3(24.07,.024,2.26),accent,FABRIC)
 for side in [-1.,1.]:
  for k in 2:box(Vector3(.91,.026,mid+side*(.95+.07*k)),Vector3(24.,.004,.024),"d8bf90",FABRIC)
 for i in 3:
  var z=fronts[i]
  box(Vector3(axes[i],.007,(z+mid)*.5),Vector3(1.83,.014,mid-z),stone0,MARBLE)
  for s in [-1.,1.]:
   box(Vector3(axes[i]+s*.94,1.77,z+.14),Vector3(.176,3.54,.126),timber0,WOOD)
   strip(Vector3(axes[i]+s*.855,1.666,z+.207),Vector3(.018,3.28,.019),"ffd89e",1.39)
  h.bedroom(i)
 # Framed end walls terminate the sightline at each bend.
 for side in [-1.,1.]:
  var wx=edges[0]+.106 if side<0. else edges[-1]-.106
  box(Vector3(wx,1.711,mid),Vector3(.04,2.197,1.535),timber0,WOOD)
  box(Vector3(wx-side*.032,1.711,mid),Vector3(.031,2.039,1.402),accent,FABRIC)
  text3(str(e.hotel.floor_number),Vector3(wx-side*.066,1.851,mid),.512,"f2cc96",-side*PI*.5,1.12,true,_mtr_font(false,false))
  text3("G U E S T     F L O O R",Vector3(wx-side*.067,1.354,mid),.087,WHITE,-side*PI*.5,1.112,false)
 for i in 7:
  var x=-9.9+i*3.58
  lamp(Vector3(x,3.02,mid),"ffe1bd",1.41,4.91)
  post(Vector3(x,3.47,mid),.142,.14,BRASS)
  post(Vector3(x,3.39,mid),.108,.024,"fff0ce",BASIC,1.78)
  if scheme in [0,3]:
   for j in 3:
    box(Vector3(x+(j-1)*.16,3.445,mid),Vector3(.072,.207,3.61),timber0,WOOD)
  else:
   for j in [-1.,1.]:strip(Vector3(x,3.48,mid+j*.919),Vector3(3.54,.042,.035),"ffdca9",1.48)
 if scheme==1:
  block(Vector3(.0,1.774,4.79),Vector3(3.74,3.548,1.86),timber0,WOOD)
  for s in [-1.,1.]:
   stone_screen(s*3.83,5.81,1.93)
   lamp(Vector3(2.6*s,2.85,6.1),"ffdcaa",1.44,4.91)
  box(Vector3(.0,.021,6.65),Vector3(9.03,.04,1.486),accent,FABRIC)
  if decor:decor.wall_print(Vector3(.0,1.83,5.728),.0,3.13,1.37,1,h.home)
 elif scheme==2:
  # Offset vestibule opens into a tea lounge, with two slatted returns.
  stone_screen(-6.13,4.41,2.28)
  stone_screen(5.39,4.41,2.28)
  salon(Vector3(.0,.0,5.15),PI,4,accent,timber0)
  block(Vector3(.0,.24,4.04),Vector3(1.73,.48,.62),stone0,MARBLE)
  magazines(Vector3(-.53,.486,4.04))
  cups(Vector3(.536,.492,4.04))
  if decor:decor.ceiling_light(Vector3(.0,3.542,4.04),1,accent)
 elif scheme==3:
  # A lending library forms two reading bays behind the circulation spine.
  for x in [-3.27,3.39,9.11]:
   bookcase(x,rear-.321)
   salon(Vector3(x-1.63,.0,rear-1.09),-.75,1,accent,timber0)
   plant(Vector3(x+1.75,.0,rear-.78),1.27)
   lamp(Vector3(x,2.68,rear-.95),"ffddaa",.97,3.6)
 else:
  for x in [-7.,6.83]:
   salon(Vector3(x,.0,rear-.78),PI,3,accent,timber0)
   if decor:decor.wall_print(Vector3(x,1.97,rear-.107),PI,3.64,1.32,scheme+h.home%4,h.home)
   lamp(Vector3(x,3.04,rear-1.02),"ffdab5",1.03,3.66)
 for s in [-1.,1.]:
  var x=lift_x+s*.534
  box(Vector3(x,1.254,lift_z-.036),Vector3(1.06,2.51,.065),"a89478",METAL)
  box(Vector3(lift_x+s*1.096,1.287,lift_z-.059),Vector3(.064,2.575,.094),BRASS,METAL)
  strip(Vector3(lift_x+s*1.14,1.287,lift_z-.084),Vector3(.019,2.56,.027),"ffe5ba",1.61)
 text3("%d    /    LOBBY   ↓"%e.hotel.floor_number,Vector3(lift_x,2.862,lift_z-.114),.202,PAPER,PI,2.46)
 lamp(Vector3(lift_x,2.86,lift_z-.73),"ffdbaf",1.23,3.73)
 if decor:decor.bake()

func stone_screen(x,z,width):
 block(Vector3(x,.279,z),Vector3(width,.558,.361),stone0,MARBLE)
 hull(Vector3(x,2.,z),Vector3(width,2.92,.115))
 for j in 15:
  box(Vector3(x+(j-7)*(width-.12)/14.,2.045,z),Vector3(.064,2.98,.093),timber0,WOOD,.341)
 strip(Vector3(x,.55,z-.153),Vector3(width,.014,.044),"ffd893",1.33)

func bookcase(x,z):
 block(Vector3(x,1.343,z),Vector3(2.071,2.686,.41),timber0,WOOD)
 for row in 5:
  var y=.324+row*.457
  box(Vector3(x,y,z-.22),Vector3(2.1,.038,.297),stone0,WOOD)
  for j in 26:
   if j in [6,17] or (row%2==1 and j>21):continue
   var height=.207+.135*absf(sin(j*4.51+row+x))
   var loc=Vector3(x-.933+j*.074,y+.019+height*.5,z-.276)
   box(loc,Vector3(.066,height,.131),["51372d","274247","e3cfb4","634b33","797766"][posmod(j*3+row*2,5)],PANEL)
   if j%3==0:box(loc+Vector3(.0,height*.28,-.067),Vector3(.065,.013,.004),BRASS,METAL)
  if row%2==1:magazines(Vector3(x+.836,y+.019,z-.273),.0,5)
  strip(Vector3(x,y-.015,z-.369),Vector3(2.063,.021,.018),"ffe3bc",1.11)

func furnish(h,i,a,right,family):
 var tone=Decor.INKS[(family+scheme*2)%6]
 var type=3 if scheme==0 and i==0 else posmod(scheme+i,3)
 var mirror=type==1
 var flank=right if mirror else a
 var sign0=-1. if mirror else 1.
 var facing=PI if mirror else .0
 var wash_z=fronts[i]-1.59
 # Wet room and drinks pantry are on opposite returns in the entrance.
 var bath=flank+sign0*1.021
 block(Vector3(bath,1.47,wash_z-1.282),Vector3(2.045,2.94,.119),stone0,MARBLE)
 block(Vector3(flank+sign0*2.018,1.31,wash_z-.61),Vector3(.085,2.62,1.284),"abc8c8",GLASS)
 var sink=Vector3(flank+sign0*.361,.461,wash_z+.32)
 block(sink,Vector3(.703,.922,1.73),timber0,WOOD)
 box(sink+Vector3.UP*.482,Vector3(.744,.045,1.798),"e3ddd3",MARBLE)
 post(sink+Vector3.UP*.552,.221,.129,WHITE,MARBLE)
 box(Vector3(flank+sign0*.068,1.754,sink.z),Vector3(.076,1.329,1.71),"9db3c2",METAL)
 for s in [-1.,1.]:
  strip(Vector3(flank+sign0*.111,1.747,sink.z+s*.815),Vector3(.021,1.318,.044),"fff2de",1.64)
 rod(sink+Vector3(-sign0*.232,.863,.0),sink+Vector3(sign0*.038,.863,.0),.02,BRASS)
 rod(sink+Vector3(sign0*.038,.863,.0),sink+Vector3(sign0*.038,.778,.0),.021,BRASS)
 var shower=Vector3(bath+sign0*.339,2.365,wash_z-1.179)
 rod(shower,shower-Vector3.UP*1.451,.023,BRASS)
 rod(shower,shower+Vector3.BACK*.492,.019,BRASS)
 post(shower+Vector3.BACK*.492,.167,.034,BRASS)
 for k in 3:
  var flask=sink+Vector3(sign0*.097,.588,k*.116-.692)
  post(flask,.037,.166,["365355","956a55","ced0c1"][k],METAL)
  post(flask+Vector3.UP*.103,.019,.042,BRASS)
  if not publish_surfaces:Linen.pillow(self,sink+Vector3(.0,.558+k*.093,.558),Vector3(.465,.101,.392),Basis.IDENTITY,WHITE,"d8c8ad")
 var bar=Vector3((a if mirror else right)-sign0*.401,.42,wash_z+.16)
 block(bar,Vector3(.783,.84,1.863),timber0,WOOD)
 box(bar+Vector3.UP*.446,Vector3(.812,.052,1.928),stone0,MARBLE)
 for k in 5:
  box(bar+Vector3(-sign0*.401,-.016,k*.35-.694),Vector3(.028,.671,.319),tone,PANEL)
  box(bar+Vector3(-sign0*.431,.207,k*.35-.694),Vector3(.057,.021,.164),BRASS,METAL)
 cups(bar+Vector3(.0,.482,.312),facing)
 cups(bar+Vector3(.0,.482,.598),facing)
 block(bar+Vector3(.0,.69,-.496),Vector3(.429,.431,.358),"2c3032",METAL)
 strip(bar+Vector3(-sign0*.22,.809,-.497),Vector3(.008,.015,.253),"ccefe8",.64)
 # A freestanding headboard faces the windows on the third plan. The
 # others set the sleeping area on opposite side walls along the bay.
 var across=type==2
 var center_z=-5.612+fronts[i]*.49
 var back=Vector3(flank+.194*sign0,.0,center_z)
 if across:
  back=Vector3(a+(2.463 if i==1 else 2.079),.0,fronts[i]-3.32)
  facing=PI*.5
 elif type==3:
  # A two-sided gallery divider shelters the reading table behind the bed.
  back=Vector3(a+2.12,.0,-7.383)
  facing=-PI*.5
  for k in 6:
   box(back+Vector3((k-2.5)*.527,1.668,-.107),Vector3(.479,3.286,.046),timber0,WOOD)
  if decor:decor.wall_print(back+Vector3(.0,1.762,-.141),PI,2.912,1.252,4,h.home)
 var frame=Basis(Vector3.UP,facing)
 var beds=2 if i==1 else 1
 var span=4.05 if beds==2 else 3.607
 block(back+Vector3.UP*1.217,Vector3(.162,2.434,span),tone,FABRIC,facing)
 box(back+frame*Vector3(.013,2.938,.0),Vector3(.163,.982,span),timber0,WOOD,facing)
 strip(back+frame*Vector3(.1,2.456,.0),Vector3(.04,.029,span),"ffda94",1.59,facing)
 for k in 12:
  var q=back+frame*Vector3(.09,1.31,(k-5.5)*(span-.08)/12.)
  box(q,Vector3(.093,2.033,(span-.15)/12.),tone,FABRIC,facing)
 if decor:decor.wall_print(back+frame*Vector3(.102,2.931,.0),facing+PI*.5,span-.18,.809,(scheme+i)%5,h.home*3+i)
 var rug=back+frame*Vector3(1.832,.017,.0)
 box(rug,Vector3(3.49,.034,span+.117),Decor.RUGS[family],FABRIC,facing)
 for s in [-1.,1.]:
  for k in 3:box(rug+frame*Vector3(.0,.021,s*(span*.5-.051*k)),Vector3(3.46,.005,.02),tone,FABRIC,facing)
  var side=back+frame*Vector3(.514,.27,s*(span*.5-.243))
  block(side,Vector3(.638,.541,.415),timber0,WOOD,facing)
  post(side+Vector3.UP*.526,.019,.506,BRASS)
  post(side+Vector3.UP*.812,.162,.236,"ffe4b7",FABRIC,1.05)
  for dy in [.688,.935]:post(side+Vector3.UP*dy,.164,.014,BRASS)
 for k in beds:
  var origin=back+frame*Vector3(1.338,.0,(k-(beds-1)*.5)*1.766)
  var bw=1.283 if beds==2 else 2.049
  block(origin+Vector3.UP*.201,Vector3(2.318,.351,bw-.101),timber0,WOOD,facing)
  box(origin+Vector3.UP*.361,Vector3(2.318,.077,bw),tone,FABRIC,facing)
  hull(origin+Vector3.UP*.562,Vector3(2.395,.42,bw+.073),facing)
  if not publish_surfaces:
   Linen.pillow(self,origin+Vector3.UP*.519,Vector3(2.32,.346,bw-.048),frame,"efede3","d9d3c6")
   var first=get_child_count()
   Linen.dress(self,origin,bw,tone)
   var rotate=Transform3D(frame,origin-frame*origin)
   for k0 in range(first,get_child_count()):
    var child=get_child(k0)
    child.transform=rotate*child.transform
 # Slatted media wall and an inset stone console.
 var media=Vector3(bar.x,1.52,center_z)
 block(media-Vector3.UP*1.213,Vector3(.727,.613,2.64),stone0,MARBLE)
 for k in 21:
  box(media+Vector3(sign0*.296,.381,(k-10)*.137),Vector3(.117,3.23,.083),timber0,WOOD)
 box(media+Vector3(sign0*.191,.0,.0),Vector3(.116,1.106,1.923),BLACK,METAL)
 var screen=media+Vector3(sign0*.128,.0,.0)
 var angle=-PI*.5*sign0
 var panel_axis=Basis(Vector3.UP,angle)
 preload("res://scripts/display_finish.gd").lcd(self,screen,angle,1.889,1.076,4,i)
 # The legacy atlas advertises 1201–1203. Replace its fixed guest strip
 # with the live room number and its actual booked category.
 var band=screen+panel_axis*Vector3(-.487,-.131,.008)
 box(band,Vector3(.821,.102,.008),"0f2437",BASIC,angle,.26)
 text3("Room  %d    /    %s"%[e.hotel.room_number(i),e.hotel.ENGLISH[i]],band+panel_axis.z*.009,.045,"ffda9d",angle,.739,true,_mtr_font(false,false))
 var clock=screen+panel_axis*Vector3(.767,.391,.008)
 box(clock,Vector3(.198,.086,.008),"0f2437",BASIC,angle,.27)
 text3("HK  ·  %dF"%e.hotel.floor_number,clock+panel_axis.z*.01,.041,PAPER,angle,.169,true,_mtr_font(false,false))
 magazines(media+Vector3(.0,-.903,.716))
 var window_end=a if mirror else right
 var table=Vector3(window_end-2.384*sign0,.0,-9.485)
 salon(Vector3(window_end-1.096*sign0,.0,-9.46),-PI*.5*sign0,2,tone,timber0)
 hull(table+Vector3.UP*.221,Vector3(.75,.442,.75))
 post(table+Vector3.UP*.213,.082,.398,BRASS)
 post(table+Vector3.UP*.029,.264,.058,BRASS)
 post(table+Vector3.UP*.427,.404,.058,stone0,MARBLE)
 if not publish_surfaces:h.service.register(self,i,table+Vector3.UP*.456,e.hotel.room_number(i))
 if decor:decor.ceiling_light(table+Vector3.UP*3.54,type,tone)
 if i==2:
  # Split sitting area and a window bath with a stone rim and floor mixer.
  var at=Vector3(flank+sign0*1.887,.311,-9.618)
  block(at,Vector3(2.218,.622,1.213),WHITE,MARBLE)
  box(at+Vector3.UP*.315,Vector3(1.944,.032,.968),"71a1a4",GLASS)
  post(at+Vector3(sign0*1.26,.181,.0),.033,.984,BRASS)
  rod(at+Vector3(sign0*1.26,.664,.0),at+Vector3(sign0*.858,.664,.0),.032,BRASS)
  stone_screen(flank+sign0*2.197,-8.083,3.79)
  salon(Vector3(window_end-3.645*sign0,.0,-9.45),PI*.5*sign0,1,stone0,timber0)
 else:
  var desk=Vector3(flank+.591*sign0,.368,-9.006)
  block(desk,Vector3(.91,.736,1.68),timber0,WOOD)
  magazines(desk+Vector3.UP*.372)
  if decor:
   decor.wall_print(Vector3(flank+sign0*.034,1.787,-8.92),sign0*PI*.5,1.524,1.025,(scheme+i+2)%5,h.home+i+53)
  salon(Vector3(flank+1.713*sign0,.0,-9.273),PI*.5*sign0,1,tone,timber0)
  plant(Vector3(flank+.798*sign0,.0,-10.488),1.066)
 for z in [fronts[i]-1.381,-5.39,-9.251]:
  var px=axes[i]+(.415 if across else .0)
  h.room_lamps[i].append(lamp(Vector3(px,3.008,z),"ffdeb8",1.087,5.42,z==-5.39))
  post(Vector3(px,3.466,z),.149,.11,"ffe4c1",METAL,1.27)
 lamp(back+frame*Vector3(1.483,2.851,.0),"ffd197",.787,3.99)
 lamp(table+Vector3.UP*2.347,"ffdcaf",.642,3.42)
