extends Node3D

# Permanent historical airport. Fitted to the dry-mask centre of the peninsula.
const THR=Vector3(2260.,3.697,-3450.)
const D=Vector3(.720833,0.,.693109)
const R=Vector3(-.693109,0.,.720833)
const AXES=Basis(D,Vector3.UP,R)
const LENGTH=3390.
const EXIT=465.
const RADIUS=1850.
const TURN=.818
const FLARE=75.
var rng=RandomNumberGenerator.new()
var batches={}
var hill=preload("res://scripts/hkia_t1/kai_hill.gd").new()
var scene_body=StaticBody3D.new()
var base=BoxMesh.new()

static func at(s,y=.0,w=.0):
 return THR+D*s+Vector3.UP*y+R*w

static func bend(a):
 var tangent=D.rotated(Vector3.UP,a)
 return at(-EXIT)+R*RADIUS-tangent.cross(Vector3.UP)*RADIUS

# Distances refer to the main gear centre, not the nose. KAI R14 is
# vacated by traffic() before the arrival is anywhere near the field.
const EXIT_S=2208.
const TAXI_R=42.
const DOCK_S=672.
const DOCK_W=-207.

static func taxi_length(start,lever):
 return EXIT_S-start+TAXI_R*PI*1.5+EXIT_S-(DOCK_S+TAXI_R)-DOCK_W-3.*TAXI_R-lever

static func taxi_sample(distance,start,lever):
 var d=distance-(EXIT_S-start)
 var p=at(EXIT_S+d)
 var f=D
 if d>=.0:
  var a=minf(PI,d/TAXI_R)
  p=at(EXIT_S+TAXI_R*sin(a),.0,TAXI_R*(cos(a)-1.))
  f=D*cos(a)-R*sin(a)
  d-=PI*TAXI_R
  if d>.0:
   p-=D*d
   d-=EXIT_S-(DOCK_S+TAXI_R)
   if d>.0:
    a=minf(PI*.5,d/TAXI_R)
    p=at(DOCK_S+TAXI_R*(1.-sin(a)),.0,-TAXI_R*(3.-cos(a))-maxf(.0,d-PI*.5*TAXI_R))
    f=-D*cos(a)-R*sin(a)
 return [p+f*lever,f]

static func circuit(start,y):
 var route=start.slice(0,9)
 route.append_array([Vector3(4650,658,0),Vector3(8550,845,1460),Vector3(12100,1080,-2100),
  Vector3(9500,1110,-8590),Vector3(1700,1080,-11300),Vector3(-6900,944,-10800),
  Vector3(-12750,788,-8530),Vector3(-13820,676,-5670),Vector3(-11400,572,-4100)])
 var a=bend(TURN)
 for x in [9000.,6200.,3900.,2150.,900.,370.]:
  route.append(a-D.rotated(Vector3.UP,TURN)*x+Vector3.UP*(y+(.052408*(RADIUS*TURN+EXIT+FLARE+x))))
 for i in range(12,-1,-1):
  var angle=TURN*i/12.
  route.append(bend(angle)+Vector3.UP*(y+.052408*(RADIUS*angle+EXIT+FLARE)))
 for s in [-300.,-100.,FLARE]:
  route.append(at(s,y+.052408*(FLARE-s)))
 return route

func box(p,size,tint,basis=AXES):
 if not batches.has(tint):batches[tint]=[]
 batches[tint].append(Transform3D(basis.scaled_local(size),p))

func bar(s,y,w,l,h,b,color):
 box(at(s,y,w),Vector3(l,h,b),color)

func flush(parent=self):
 for key in batches:
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=base
  mm.instance_count=batches[key].size()
  for i in mm.instance_count:mm.set_instance_transform(i,batches[key][i])
  var mi=MultiMeshInstance3D.new()
  mi.multimesh=mm
  mi.layers=2
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(key)
  mat.roughness=.89
  if key=="647446":
   var turf=ShaderMaterial.new()
   turf.shader=preload("res://shaders/kai_grass.gdshader")
   turf.set_shader_parameter("field",bank.tex("aerial_grass_rock_diff.jpg"))
   turf.set_shader_parameter("weather",bank.tex("flow.png"))
   mi.material_override=turf
  elif key in ["4b5257","858685","797e79","777878","c4c4b9"]:
   var runway=ShaderMaterial.new()
   runway.shader=preload("res://shaders/kai_strip.gdshader")
   runway.set_shader_parameter("aggregate",bank.tex("concrete_wall_003_diff.jpg"))
   runway.set_shader_parameter("noise_map",bank.tex("flow.png"))
   runway.set_shader_parameter("apron",key=="858685")
   runway.set_shader_parameter("inside",key=="c4c4b9")
   runway.set_shader_parameter("tarmac",key!="4b5257")
   runway.set_shader_parameter("base",Color(key))
   mi.material_override=runway
  else:mi.material_override=mat
  if key=="24537688":
   mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   mat.roughness=.16
  if key=="284050":
   mat.metallic=.39
   mat.roughness=.21
   mat.clearcoat_enabled=true
   mat.clearcoat=.68
  if key in ["fff2c2","60b6cb","fc3434"]:
   mat.emission_enabled=true
   mat.emission=Color(key)
   mat.emission_energy_multiplier=1.17
  if key in ["f1efe4","e7bf46","4b5257"]:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(mi)
 batches.clear()

func build(g):
 game=g
 departures.setup(self)
 rng.seed=19980705
 var city=g.city
 add_child(scene_body)
 # Replace the post-1998 skyline on the aerodrome. Restrict
 # the approach skyline with the same elevation transform on roof details.
 for id in city.high_rises:
  var mid=Vector3((id.x+.5)*540.,0,(id.y+.5)*540.)
  var s=(mid-THR).dot(D)
  var w=(mid-THR).dot(R)
  var runway=s> -390. and s<3750. and absf(w)<500.
  var apron=s> -890. and s<1190. and w<350. and w> -1140.
  var low=mid.x> -4250. and mid.x<2650. and absf(mid.z+4200.)<1190.
  if not (runway or apron or low):continue
  var tower=city.high_rises[id]
  for obj in [tower,city.surface_root.get_node_or_null("Crown_%d_%d"%[id.x,id.y])]:
   if not is_instance_valid(obj):continue
   crop(obj,runway or apron or (absf(mid.x-1491.)<560. and absf(mid.z+4410.)<640.),low or (runway and s<600.),city)
 # Reclaimed pavement, seawall, parallel taxiway and exits.
 bar(1695.,-2.7,-12.,3390.,5.22,208.,"797e79")
 bar(1695.,-.054,0.,3390.,.106,60.,"4b5257")
 bar(1695.,-.047,-84.,3390.,.082,23.,"777878")
 var lights=preload("res://scripts/hkia_t1/airfield_lights.gd").new()
 lights.st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for s in [470.,1050.,1680.,2250.,2815.,3350.]:
  bar(s,-.054,-53.,24.,.092,55.,"777878")
  if s==2250.:continue
  bar(s,.012,-53.,.26,.015,62.,"e7bf46")
 bar(1716.,.016,-84.,3348.,.02,.34,"e7bf46")
 for side in [-1,1]:
  bar(1695.,.012,side*29.,3390.,.02,.86,"f1efe4")
  for k in range(0,3390,60):lights.lens(at(k,.2,side*30.),lights.WHITE if k<2790 else lights.AMBER)
  for start in [0,3390]:
   var sign0=1. if start==0 else -1.
   for j in 8:bar(start+sign0*23.,.019,side*(2.8+3.21*j),30.,.023,1.83,"f1efe4")
   bar(start+sign0*339.,.02,side*13.,48.,.026,8.,"f1efe4")
   for j in 5:
    for k in range(3-j/2):bar(start+sign0*(152.+149.*j),.021,side*(10.+k*2.7),22.,.023,1.66,"f1efe4")
 for k in range(120,3280,60):bar(k,.015,0.,29.,.023,.91,"f1efe4")
 # The aircraft and paint share the same main-gear path through both turns.
 bar(2222.,-.05,-47.,108.,.085,64.,"777878")
 for a0 in [0.,PI]:
  var count=36 if a0==.0 else 18
  for j in count:
   var a=(j+.5)*PI/36.
   var center=at(2208.,.045,-42.) if a0==.0 else at(714.,.045,-126.)
   var u=Vector3(cos(a),0.,-sin(a)) if a0==.0 else Vector3(-cos(a),0.,-sin(a))
   var point=center+AXES*(Vector3(sin(a),.0,cos(a)) if a0==.0 else Vector3(-sin(a),.0,cos(a)))*42.
   box(point,Vector3(3.759,.022,.32),"e7bf46",AXES*Basis(u,Vector3.UP,u.cross(Vector3.UP)))
   if j%3==0:lights.lens(point+Vector3.UP*.059,lights.GREEN)
 for k in range(0,3390,15):
  lights.lens(at(k,.073),lights.RED if k>=3090 or (k>=2490 and k%30==0) else lights.WHITE)
  lights.lens(at(k,.09,-84.),lights.GREEN)
  if k%60==0:
   for edge in [-97.,-71.]:lights.lens(at(k,.28,edge),lights.BLUE)
 for side in [-1.,1.]:
  for k in range(150,901,30):
   for j in 3:lights.lens(at(k,.07,side*(9.+j*1.6)),lights.WHITE)
  lights.lens(at(465.+side*2.5,107.3,-302.),lights.RED,1.)
 for k in range(-4,5):lights.lens(at(3389.,.21,k*7.),lights.RED)
 for k in range(-420,750,15):lights.lens(at(k,.15,-105.),lights.GREEN)
 for k in range(-4,5):lights.lens(at(1.,.17,k*6.),lights.GREEN)
 for k in range(0,450,30):
  for j in [-1,0,1]:lights.lens(at(-k,.24,j*3.),lights.WHITE)
 for j in range(1,50):lights.lens(bend(j*TURN/50.)+Vector3.UP*10.,lights.AMBER)
 lights.batch(self,g.bank)
 digits()
 terminal(g)
 perimeter(g)
 hill.build(self,g)
 preload("res://scripts/hkia_t1/kai_blocks.gd").new().build(self,g)
 flush()

func departure_lines():
 var plan=load("res://scripts/hkia_t1/kai_outbound.gd").new()
 # Take the common east loop and runway entry from the actual taxi spline.
 for idx in [0,10]:
  var track=Curve3D.new()
  plan.bake(plan.plan(idx,22.),track)
  var last=track.sample_baked(.0)
  for i in range(3,ceili(track.get_baked_length()),3):
   var next=track.sample_baked(i,true)
   var mid=(last+next)*.5
   var q=coords(mid.x,mid.z)
   var u=(next-last).normalized()
   var frame=Basis(u,Vector3.UP,u.cross(Vector3.UP))
   if q.y< -84.1 or q.x<102.:
    if q.y< -95. or q.x<110.:
     box(mid-Vector3.UP*.031,Vector3(3.5,.046,31.),"777878",frame)
    if idx==10 or q.x<42. or absf(q.y+84.)>.18:
     box(mid+Vector3.UP*.049,Vector3(3.07,.013,.32),"e7bf46",frame)
   last=next
 for idx in 24:
  plan.plan(idx,22.)
  var dir=plan.sign0
  for i in 20:
   var a=(i+.5)*PI/40.
   var p=at(plan.axle.x-dir*39.*(1.-cos(a)),.041,plan.axle.y+plan.run+39.*sin(a))
   box(p,Vector3(.28,.013,3.12),"e7bf46",AXES*Basis(Vector3.UP,-a*dir))

func digits():
 for end in [false,true]:
  var dir=-1. if end else 1.
  var start=3320. if end else 70.
  for j in 2:
   var w=5.*dir*(2*j-1)
   bar(start,.026,w,24.,.034,2.,"f1efe4")
   if j==int(not end):
    for k in [-11.,0.,11.]:bar(start+k,.025,w-dir*3.,2.,.033,6.,"f1efe4")

func terminal(g):
 bar(145.,-2.75,-316.,1220.,5.38,492.,"858685")
 # The east turn peaks at station 778. Reserve the wing sweep too.
 bar(-490.,-2.75,-137.,70.,5.38,140.,"858685")
 bar(795.,-2.75,-201.,80.,5.38,170.,"858685")
 bar(-30.,-2.75,-47.,70.,5.38,64.,"858685")
 departure_lines()
 bar(-90.,16.6,-451.,387.,1.,91.,"d7d6cd")
 bar(346.,16.6,-451.,91.,1.,91.,"d7d6cd")
 # Both extensions connect to the public gallery along the apron.
 for wing in [[-90.,387.],[346.,91.]]:
  solid_bar(wing[0],4.,-466.,wing[1],8.,61.,"c8c6b8")
  bar(wing[0],7.88,-420.,wing[1],.54,32.,"d7d6cd")
  for w in [-431.,-421.,-410.]:bar(wing[0],7.53,w,wing[1],.15,.46,"fff2c2")
 for s in [-283.,391.]:solid_bar(s,8.,-451.,.58,16.,91.,"d7d6cd")
 for s in range(-278,393,12):
  if s>103. and s<300.:continue
  solid_bar(s,3.71,-434.,.64,7.58,.64,"b8b8aa")
  for col in [s,s+6.]:
   if absf(fposmod(col-stand(0)+5.16+35.,70.)-35.)>1.8:bar(col,3.96,-405.,.24,7.98,.33,"b8b8aa")
  if s%48==-278%48:
   signboard(s,4.46,-430.,"登機閘口   •   K01 – K10",9.,.42,true)
 bank=g.bank
 bank.airside()
 panels=preload("res://scripts/interior.gd").new()
 add_child(panels)
 panels.finishes(bank)
 panels.transform=Transform3D(AXES,THR)
 panels.surface.set_shader_parameter("deck",THR.y)
 landside()
 forecourt()
 for i in 30:
  var s=-272.+i*22.
  if s>98. and s<302.:continue
  bar(s,17.,-451.,21.2,1.,99.,"d7d6cd")
  bar(s,17.71,-450.,12.,.46,77.,"b8b8aa")
  bar(s,18.12,-462.,8.,.5,21.,"54646d")
  bar(s,11.9,-496.9,21.93,8.2,1.4,"284050")
  for side in [-1.,1.]:
   for col in range(-9,10,3):
    bar(s+col,11.,-451.+side*49.3,.19,7.,.29,"b8b8aa")
  bar(s,11.9,-404.,21.93,8.2,4.,"284050")

 for j in PARK.size():
  var s=stand(j)
  make_link(j,s)
  for side in [-1.,1.]:
   bar(s+side*35.,.011,-331.,.25,.02,83.,"f1efe4")
   bar(s+side*25.,1.04,-369.,2.,2.12,5.9,"d7d6cd")
   bar(s+side*25.,1.53,-371.,2.06,.73,1.4,"284050")
  for side in [-1.,1.]:
   for k in range(8):bar(s+side*30.,.023,-294.+k*3.,.19,.02,1.63,"cf3027")
   bar(s+side*17.,.03,-270.,24.,.018,.23,"cf3027")
   bar(s+side*4.,.046,-351.,4.73,.021,.28,"e7bf46")
  bar(s+26.,11.,-388.,.39,22.,.39,"46535a")
  bar(s+26.,22.,-388.,6.,.54,.54,"fff2c2")
  bar(s,.021,-323.,.32,.02,72.,"e7bf46")
  for u in range(3):service("carriage",s+14.+u*3.85,-370.)
  service("tractor",s+26.52,-370.)
 for j in 4:
  var mid=477.+j*93.
  bar(mid,11.,-501.,89.,22.,9.,"c8c6b8")
  for dir in [-1.,1.]:bar(mid+dir*43.,11.,-441.,3.,22.,123.,"c8c6b8")
  bar(mid,20.,-381.,88.,4.,2.,"b8b8aa")
  signboard(mid,20.,-379.72,"H A N G A R    0%d    /    飛機維修"%(j+1),37.,1.68,true)
  if j!=0:bar(mid,9.,-381.,83.,18.,2.,"54646d")
  else:
   for u in range(7):
    for side in [-1.,1.]:
     var x=mid+side*39.
     var w=-389.-u*16.
     bar(x,9.9,w,1.1,20.,1.1,"b8b8aa")
     beam_local(Vector3(x,12.,w),Vector3(mid+side*26.,21.,w),.77,"d7d6cd")
     bar(mid+side*22.,19.8,w,21.,.24,.54,"fff2c2")
     for k in range(3):
      bar(mid+side*10.,1.+2.*k,w,3.4,.33,13.,"ae8051")
      bar(mid+side*11.,1.75+2.*k,w,.15,2.,.16,"e7bf46")
    bar(mid,20.6,-389.-u*16.,81.,.81,.48,"54646d")
  for u in range(-4,5):
   if j==0:continue
   var x=477.+j*93.+u*9.
   bar(x,10.,-379.79,.18,18.,.35,"b8b8aa")
   bar(x,11.,-379.51,8.64,2.36,.23,"284050")
   bar(x,19.81,-380.,8.99,.23,3.,"fff2c2")
  bar(477.+j*93.,22.,-442.,92.,1.28,134.,"d7d6cd")
  for k in range(-3,4):bar(477.+j*93.+k*12.,22.73,-447.,3.,.68,100.,"54646d")
 for w in [-224.,-214.,-116.]:
  bar(145.,.02,w,1210.,.025,.33,"f1efe4")
 for j in range(-444,736,12):
  bar(j,.026,-219.,6.,.02,.32,"f1efe4")
 for j in range(-420,737,48):
  bar(j,.022,-105.,20.,.02,.32,"e7bf46")
 for j in 14:
  var s=remote_stand(j)
  bar(s,.027,-166.,.29,.02,86.,"e7bf46")
  bar(s,.03,-198.,11.,.021,.26,"e7bf46")
  for side in [-1.,1.]:
   bar(s+side*38.,.018,-167.,.29,.021,88.,"f1efe4")
   bar(s+side*20.,.019,-124.,34.,.026,.28,"cf3027")
   for i in 9:bar(s+side*37.,.019,-209.+i*3.,.23,.023,1.63,"cf3027")
  var id="R%02d"%(j+1)
  pavement_id(s,-120.,id)
  panels.panel(Vector3(s+30.,1.88,-212.),8.75,id+"    遠機位","REMOTE STAND",PI,"ffce41",1.76,"0b3052")
  for dir in [-1.,1.]:bar(s+30.+dir*3.7,.78,-211.88,.14,1.68,.15,"54646d")
  bar(s+30.,9.,-211.9,.27,18.,.27,"54646d")
  bar(s+30.,18.,-211.9,4.,.41,.39,"fff2c2")
  for k in range(3):service("carriage",s+14.+3.86*k,-201.)
  service("tractor",s+26.52,-201.)
  if j%2==0:service("bus",s-20.,-203.)
  else:service("highlift",s-16.,-201.)
 for j in 10:pavement_id(stand(j),-277.,"K%02d"%(j+1))
 control_tower()
 for i in range(5):
  var s=-380.+260.*i
  for side in [-1,1]:
   var w=-219.+11.4*side
   var x=s+side*10.
   panels.panel(Vector3(x,2.19,w),8.21,"客運大樓   /   遠機位","TERMINAL    •    R01 – R14",side*PI*.5,"ffce41",1.74,"0b3052")
   for dx in [-3.46,3.46]:bar(x,.78,w+dx,.166,1.62,.166,"54646d")
 for j in [470.,1050.,1680.,2250.,2815.,3350.]:
  if j==2250.:continue
  var num=str([38.,470.,1050.,1680.,2250.,2815.,3350.].find(j)+1)
  for sign0 in [-1.,1.]:
   var x=j+sign0*18.
   panels.panel(Vector3(x,.83,-45.),5.72,"13 – 31   |   A"+num,"HOLD",PI*.5*sign0,"ffce41",1.38,"9f1724")
   bar(x,.23,-45.,.19,.43,4.61,"54646d")
 panels.bake()
 for node in panels.get_children():
  if node is GeometryInstance3D:
   node.layers=2
   if node is Label3D:node.visibility_range_end=265.

var panels
func service(key,x,w):
 var vehicle=bank.instance("gse_"+key,self,at(x,.0,w),.0,Vector3.ONE,2)
 vehicle.basis=AXES*Basis(Vector3.UP,PI*.5)
 vehicle.visibility_range_end=1100.

const Field=preload("res://scripts/flights.gd")
# Key, carrier atlas, historical artwork, jumbo scheme. Shared with the departures board.
const PARK=[
 ["b744",3,0,1],["a20n",48,23,0],["a333",8,22,0],["b744",8,3,3],
 ["b77w",0,21,0],["a333",48,23,0],["a333",0,21,0],
 ["b744",8,0,2],["a21n",48,23,0],["a333",48,23,0]]
# Scheme 1 also supplies the 747 geometry for the two bespoke overseas schemes.
const REMOTE=[
 ["b744",91,0,1],["a343",0,0,4],["b77w",10,0,0],["b744",92,0,1],
 ["a333",0,21,0],["b744",3,0,1],["a343",0,0,4],["a20n",48,23,0],
 ["b744",91,0,1],["b77w",10,0,0],["a333",8,22,0],["b744",92,0,1],
 ["a21n",48,23,0],["a343",0,0,4]]
static func remote_stand(i):return -420.+84.*i

func pavement_id(s,w,copy):
 var label=Label3D.new()
 label.text=copy
 label.layers=2
 label.font_size=96
 label.pixel_size=.041
 label.modulate=Color("ffce41")
 label.outline_size=6
 label.transform=Transform3D(AXES*Basis(Vector3.RIGHT,-PI*.5),at(s,.082,w))
 label.visibility_range_end=830.
 add_child(label)
 bar(s,.037,w,9.,.027,5.,"153449")

var bank
var departures=preload("res://scripts/hkia_t1/kai_departures.gd").new()
var hall
var game
var dispatched=-1
var sleeves=[]
var at_gate=-1:
 set(value):
  if at_gate>=0 and at_gate<sleeves.size():sleeves[at_gate].visible=true
  at_gate=value
  if value>=0 and value<sleeves.size():sleeves[value].visible=false

const Bridge=preload("res://scripts/hkia_t1/cabin.gd")
func make_link(j,s):
 var m=departures.rows[j][12]
 var lane=s-Bridge.AXIS
 var rise=Bridge.LEVEL[m]-.31
 var end=-358.+Bridge.DOOR[m]-Bridge.DEPTH
 var run=end+405.
 var tilt=AXES*Basis(Vector3.RIGHT,-atan2(rise,run))
 var center=at(lane,rise*.5,end-run*.5)
 var span=Vector2(run,rise).length()
 for side in [-1.,1.]:
  for part in [[.29,.82,"b8b8aa"],[1.56,1.74,"24537688"],[2.51,.23,"d7d6cd"]]:
   box(center+tilt*Vector3(side*1.5,part[0],0.),Vector3(.09,part[1],span),part[2],tilt)
  for i in 13:
   var z=span*(i/12.-.5)
   box(center+tilt*Vector3(side*1.49,1.45,z),Vector3(.14,2.43,.11),"54646d",tilt)
  for part in [[1.,.064,1.36,"54646d"],[.015,.018,1.23,"e7bf46"],[2.51,.038,1.11,"fff2c2"]]:
   box(center+tilt*Vector3(side*part[2],part[0],0.),Vector3(.085,part[1],span),part[3],tilt)
 box(center-tilt.y*.14,Vector3(3.24,.28,span+.12),"54646d",tilt)
 box(center+tilt.y*2.66,Vector3(3.24,.22,span+.12),"d7d6cd",tilt)
 signboard(lane,2.99,-405.35,"↑   K%02d    登機    Boarding"%(j+1),3.82,.237)
 bar(lane,rise*.5-.12,end-1.,1.1,rise-.32,1.23,"54646d")
 # Parked sleeve gives way to the cabin's walkable L1 assembly.
 var main=batches
 batches={}
 var sleeve=Node3D.new()
 sleeves.append(sleeve)
 add_child(sleeve)
 bar(lane,rise+1.21,end+8.98,3.31,2.97,18.02,"d7d6cd")
 for n in 6:bar(lane,rise+1.42,end+1.45+n*2.93,3.37,1.44,2.77,"284050")
 var reach=Bridge.AXIS-(1.9 if m in [4,5] else 2.99)
 bar(lane+reach*.5,rise+1.22,end+17.,reach,2.74,2.29,"54646d")
 flush(sleeve)
 batches=main

var jets=[]
var outbound
var refreshed=-INF

static func stand(j):return -259.+j*70.

func mount_planes():
 Field.paint_atlas(bank)
 Field.prepare_jumbos(bank)
 for j in PARK.size()+REMOTE.size():
  var i=j-PARK.size()
  var row=PARK[j] if i<0 else REMOTE[i]
  var p=at(stand(j),.02,-358.) if i<0 else at(remote_stand(i),.02,-207.)
  var jet=bank.instance(row[0]+"_2",self,p,.0,Vector3.ONE,2)
  jet.name="KaiStand%02d"%(j+1)
  jet.basis=AXES
  if row[3]:
   jet.material_override=bank.mats.west_airframe
   jet.set_instance_shader_parameter("scheme_id",float(row[3]))
   jet.set_instance_shader_parameter("carrier",float(row[1]))
  else:
   jet.set_instance_shader_parameter("carrier",float(row[1]))
   jet.set_instance_shader_parameter("edition",float(row[2]))
  jet.visibility_range_end=5200.
  jets.append(jet)
 var shop=bank.instance("a333_1",self,at(477.,.02,-389.),.0,Vector3.ONE,2)
 shop.basis=AXES*Basis(Vector3.UP,PI)
 shop.set_instance_shader_parameter("edition",21.)
 shop.visibility_range_end=1600.
 outbound=bank.instance("a333_1",self,THR,.0,Vector3.ONE,2)
 outbound.set_instance_shader_parameter("carrier",.0)
 outbound.set_instance_shader_parameter("edition",21.)
 preload("res://scripts/hkia_t1/aircraft_lights.gd").attach(outbound,2)

func traffic(pos,seconds,protected):
 if pos.distance_squared_to(THR)>34000000.:
  if is_instance_valid(outbound):outbound.visible=false
  return
 if jets.is_empty():mount_planes()
 if not is_instance_valid(hall) and pos.distance_squared_to(at(113.,0.,-457.))<1100000. and is_instance_valid(game.explore):
  for idx in [0,1,2,3,-1]:
   hall=load("res://scripts/hkia_t1/kai_hall.gd").new()
   hall.mount(game,self,idx)
 if is_instance_valid(hall):hall.refresh()
 jets.back().visible=not protected and dispatched!=jets.size()-1
 if dispatched>=0:jets[dispatched].visible=false
 if absf(seconds-refreshed)>.37:
  refreshed=seconds
  for j in jets.size():
   var d=pos.distance_squared_to(jets[j].position)
   var lod=0 if d<60025. else 1 if d<448900. else 2
   if jets[j].get_meta("lod",2)!=lod:
    var key=PARK[j][0] if j<PARK.size() else REMOTE[j-PARK.size()][0]
    jets[j].mesh=bank.model(key+"_"+str(lod))
    jets[j].set_meta("lod",lod)
 # Runway 13 departures only when there is no player clearance on the field.
 var t=fposmod(seconds,153.)
 outbound.visible=not protected and at_gate<0 and t<89.
 if not outbound.visible:return
 var elapsed=maxf(t-5.,.0)
 var roll=minf(53.,elapsed)
 var air=maxf(.0,elapsed-53.)
 var s=117.+.74*roll*roll+78.44*air+.26*air*air
 var altitude=10.*(air-2.3*(1.-exp(-air/2.3)))
 var pitch=.155*smoothstep(49.,55.,elapsed)
 var pose=AXES*Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,pitch)
 outbound.transform=Transform3D(pose,at(s,altitude)+D*31.55+pose.z*31.55)
 outbound.set_instance_shader_parameter("gear",1.-smoothstep(3.,10.,air))
 outbound.set_instance_shader_parameter("presence",smoothstep(.0,4.,t)*(1.-smoothstep(77.,89.,t)))

func control_tower():
 var p=at(465.,.0,-302.)
 var desk=preload("res://scripts/hkia_t1/airfield_lights.gd").new()
 # Use the first tower's deck furnishings, aligned to the new cab.
 desk.deck(self,[p+Vector3.UP*22.6])
 # Splayed control cabin with a recessed illuminated operations gallery.
 for band in [[.0,4.,15.,14.,"d7d6cd"],[4.,6.,14.,13.,"284050"],[6.,43.,7.6,5.4,"d7d6cd"],
  [43.,47.,5.5,10.6,"54646d"],[47.,48.,11.,11.,"d7d6cd"],[48.,51.,10.4,10.4,"284050"],
  [51.,51.5,11.,11.,"fff2c2"],[51.5,53.,10.7,11.1,"b8b8aa"],[53.,58.,11.,13.1,"284050"],
  [58.,59.,14.2,14.2,"d7d6cd"],[59.,61.,12.,8.,"54646d"],[61.,62.,8.,8.,"d7d6cd"]]:
  var base_y=band[0]+(36. if band[0]>=43. else .0)
  var top_y=band[1]+(36. if band[1]>=43. else .0)
  var h=top_y-base_y
  var r=(band[2]+band[3])*.5
  var angle=atan2(band[3]-band[2],h)
  for i in 24:
   var b=AXES*Basis(Vector3.UP,TAU*i/24.)
   var mid=p+Vector3.UP*(base_y+h*.5)+b.z*r
   var material="24537688" if band[0]==53. else band[4]
   box(mid,Vector3(maxf(band[2],band[3])*.267,h/cos(angle)+.02,.42),material,b*Basis(Vector3.RIGHT,angle))
   if band[4]=="284050" or band[0]==6.:
    box(mid+b.z*.23,Vector3(.12,h/cos(angle),.17),"b8b8aa",b*Basis(Vector3.RIGHT,angle))
   if band[0]==53.:
    box(mid+b.z*.17-Vector3.UP*.61,Vector3(2.44,.077,.07),"60b6cb",b)
  if band[0] in [.0,58.,61.]:bar(465.,top_y-.2,-302.,1.74*r,.41,1.74*r,band[4])
 for y in [24.,48.,73.]:
  for i in 24:
   var b=AXES*Basis(Vector3.UP,TAU*i/24.)
   box(p+Vector3.UP*y+b.z*(8.02-y*.029),Vector3(2.1,.28,.49),"60b6cb",b)
 for i in range(-2,3):
  var h=6.+(2-abs(i))*3.
  bar(465.+i*2.5,98.+h*.5,-302.,.24,h,.24,"54646d")
  bar(465.+i*2.5,98.+h,-302.,.42,.52,.42,"fc3434")
 bar(465.,104.,-302.,8.3,.61,.64,"d7d6cd")

# Cut whole connected footprints at the perimeter. Roof and facade
# surfaces split their vertices at UV seams, so weld the XZ keys first.
static func crop(obj,trim,approach,city):
 var mesh=obj.mesh
 var fresh=ArrayMesh.new()
 var links={}
 var removed={}
 var surfaces=[]
 for i in mesh.get_surface_count():
  var arrays=mesh.surface_get_arrays(i)
  var vertices=arrays[Mesh.ARRAY_VERTEX]
  var ids=arrays[Mesh.ARRAY_INDEX]
  var keys=[]
  for v in vertices:
   var k=Vector2i(roundi(v.x*100.),roundi(v.z*100.))
   keys.append(k)
   if trim and not links.has(k):
    links[k]=[]
    if reserved(coords(v.x,v.z)) or city.cleared_for_hill(v.x,v.z):removed[k]=true
  if trim:
   for j in range(0,ids.size(),3):
    for n in 3:
     var a=keys[ids[j+n]]
     var b=keys[ids[j+(n+1)%3]]
     if a!=b:
      links[a].append(b)
      links[b].append(a)
  surfaces.append([arrays,keys])
 var queue=removed.keys()
 while not queue.is_empty():
  for other in links[queue.pop_back()]:
   if not removed.has(other):
    removed[other]=true
    queue.append(other)
 for i in surfaces.size():
  var arrays=surfaces[i][0]
  var keys=surfaces[i][1]
  var vertices=arrays[Mesh.ARRAY_VERTEX]
  var ids=arrays[Mesh.ARRAY_INDEX]
  if trim:
   var keep=PackedInt32Array()
   for j in range(0,ids.size(),3):
    if removed.has(keys[ids[j]]):continue
    keep.append(ids[j])
    keep.append(ids[j+1])
    keep.append(ids[j+2])
   if keep.is_empty():continue
   arrays[Mesh.ARRAY_INDEX]=keep
  if approach:
   # Retain the original shop floors and street walls. Only compress
   # storeys above the local obstacle plane, including rooftop equipment.
   for j in vertices.size():
    var p=vertices[j]
    var lateral=absf(p.z+4285.-.000215*pow(maxf(.0,p.x-540.),2.))
    var limit=clampf((2210.-p.x)*.046+maxf(.0,lateral-165.)*.12,8.,165.)
    if p.y>limit*.78:vertices[j].y=limit*(.78+.22*(1.-exp((.78*limit-p.y)/(.22*limit))))
   arrays[Mesh.ARRAY_VERTEX]=vertices
  fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  fresh.surface_set_material(fresh.get_surface_count()-1,mesh.surface_get_material(i))
 if fresh.get_surface_count():obj.mesh=fresh
 else:obj.visible=false

static func reserved(q):
 return (q.x> -528. and q.x<840. and q.y> -290. and q.y< -35.) or (q.x> -238. and q.x<739. and q.y>=-83. and q.y<278.) or (q.x> -35. and q.x<3420. and absf(q.y)<128.) or (q.x> -495. and q.x<785. and q.y> -597. and q.y< -36.) or (q.x>87. and q.x<313. and q.y> -747. and q.y<=-555.)

static func coords(x,z):
 var off=Vector3(x,0.,z)-THR
 return Vector2(off.dot(D),off.dot(R))

static func site(q):
 return (q.x>=-525. and q.x<=-455. and q.y>=-207. and q.y<=-67.) or (q.x>=750. and q.x<835. and q.y>=-286. and q.y<=-115.) or (q.x>=-227. and q.x<=721. and q.y> -80. and q.y<212.) or (q.x>=0. and q.x<=3390. and q.y>=-116. and q.y<=92.) or (q.x> -465. and q.x<755. and q.y> -562. and q.y< -70.) or (q.x>120. and q.x<280. and q.y>=-710. and q.y<=-562.)

static func floor_at(q):
 if q.y>92. or (q.x<.0 and q.y> -70.):return THR.y-.13
 if q.y< -562.:return lerpf(.08,THR.y-.06,clampf((q.y+686.)/124.,0.,1.))
 return THR.y-(.06 if q.y< -70. else .0)

func solid_bar(s,y,w,l,h,b,color):
 bar(s,y,w,l,h,b,color)
 var shape=CollisionShape3D.new()
 var size=BoxShape3D.new()
 size.size=Vector3(l,h,b)
 shape.shape=size
 shape.transform=Transform3D(AXES,at(s,y,w))
 scene_body.add_child(shape)

func signboard(s,y,w,copy,width,height,reverse=false):
 var label=Label3D.new()
 label.text=copy
 label.font_size=80
 label.pixel_size=height/80.
 label.outline_size=3
 label.modulate=Color("fff1c2")
 label.layers=2
 label.visibility_range_end=490.
 label.transform=Transform3D(AXES*Basis(Vector3.UP,.0 if reverse else PI),at(s,y,w))
 add_child(label)
 bar(s,y,w+(-.13 if reverse else .13),width,height*1.68,.21,"153449")

func landside():
 var ramp=atan2(THR.y-.14,124.)
 box(at(200.,(.08-THR.y-.06)*.5-.16,-624.),Vector3(160.,.32,124.1/cos(ramp)),"c4c4b9",AXES*Basis(Vector3.RIGHT,-ramp))
 bar(200.,.0-THR.y-.076,-698.,160.,.31,24.,"c4c4b9")
 for lane in [180.,220.]:
  for side in [-1.,1.]:
   box(at(lane+side*3.,(.08-THR.y-.06)*.5+4.32,-624.),Vector3(4.,.25,124.1/cos(ramp)),"d7d6cd",AXES*Basis(Vector3.RIGHT,-ramp))
   box(at(lane+side*2.,(.08-THR.y-.06)*.5+4.14,-624.),Vector3(.105,.07,124.1/cos(ramp)),"fff2c2",AXES*Basis(Vector3.RIGHT,-ramp))
  box(at(lane,(.08-THR.y-.06)*.5+4.4,-624.),Vector3(2.,.1,124.1/cos(ramp)),"54646d",AXES*Basis(Vector3.RIGHT,-ramp))
  for j in 13:
   var w=-684.+j*10.
   var y=floor_at(Vector2(lane,w))-THR.y
   for side in [-1,1]:
    solid_bar(lane+side*4.52,y+2.,w,.28,4.45,.28,"54646d")
    if j<12:
     box(at(lane+side*4.52,y+.94,w+5.),Vector3(.11,.11,10.04),"b8b8aa",AXES*Basis(Vector3.RIGHT,-ramp))
    beam_local(Vector3(lane+side*4.52,y+2.63,w),Vector3(lane+side*2.01,y+4.22,w),.18,"d7d6cd")
   bar(lane,y+4.04,w,6.,.12,.28,"f1efe4")
   if j%5==0:
    signboard(lane,y+3.11,w,"↑  啟德機場    Kai Tak Airport",8.6,.39)
    signboard(lane,y+3.11,w+.42,"↑  港鐵    MTR",8.6,.39,true)
  for j in 22:
   bar(lane,.0,-562.+j*3.,6.,.018,1.24,"f1efe4")
 var glass=MeshInstance3D.new()
 var pane=BoxMesh.new()
 pane.size=Vector3(674.,4.62,.12)
 glass.mesh=pane
 glass.layers=2
 glass.transform=Transform3D(AXES,at(54.,5.25,-405.))
 var tint=StandardMaterial3D.new()
 tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 tint.albedo_color=Color(.24,.49,.59,.26)
 glass.material_override=tint
 glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(glass)
 var edge=-283.
 for j in 11:
  var stop=stand(j)-Bridge.AXIS-1.51 if j<10 else 391.
  var mid=(edge+stop)*.5
  solid_bar(mid,.51,-405.,stop-edge,1.14,.3,"284050")
  solid_bar(mid,1.57,-405.,stop-edge,.094,.3,"b8b8aa")
  bar(mid,2.,-405.,stop-edge,1.89,.087,"24537688")
  if j<10:
   for side in [-1.,1.]:
    solid_bar(stop+1.51+side*1.45,1.43,-405.,.12,2.95,.18,"54646d")
  edge=stop+3.02
 for s in [103.,301.]:
  solid_bar(s,3.76,-466.,.42,7.7,61.,"c8c6b8")
  bar(s,14.28,-451.,.62,13.51,91.,"284050")
 for s in [180.,220.]:
  signboard(s,4.24,-432.,"←  K01–K07     巴士 A    R01–R07      |      K08–K10     巴士 B    R08–R14  →",20.,.49)
  signboard(s,4.24,-431.52,"↑   出口    Exit    /    港鐵    MTR",20.,.48,true)
  for dx in [-8.,8.]:bar(s+dx,12.25,-432.,.06,15.3,.06,"54646d")
 for j in PARK.size():
  var center=stand(j)
  bar(center-Bridge.AXIS,3.38,-405.14,4.1,.042,.28,"fff2c2")
 for span in [[135.,62.],[200.,12.],[267.,66.]]:
  solid_bar(span[0],4.92,-496.,span[1],10.,.38,"284050")
 for z in [-496.,-405.]:
  bar(202.,15.1,z,198.,10.6,.45,"284050")
  if z>-460.:bar(202.,8.7,z,198.,2.5,.45,"284050")
  for u in range(104,301,4):
   bar(u,14.47,z,.17,13.,.78,"b8b8aa")
  for y in [10.,14.,18.,20.]:bar(202.,y,z,198.,.18,.88,"d7d6cd")
 for s in [180.,220.]:
  panels.panel(Vector3(s,8.82,-496.6),25.,"↑    離港大堂","DEPARTURES",PI,"ffce41",2.94,"0b3052")
  panels.panel(Vector3(s,8.82,-495.6),25.,"↑    港鐵及地面交通","MTR  /  Ground transport",.0,"ffce41",2.94,"0b3052")
 signboard(200.,15.78,-521.32,"香港啟德機場    HONG KONG   •   KAI TAK",128.,2.92)
 modern_hall()
 route_board()
 for w in [-481.,-467.,-443.,-424.]:
  bar(201.,19.11,w,196.,.24,.68,"fff2c2")
 for w in [-488.,-460.]:
  for s in [180.,220.]:
   signboard(s,4.,w,"↑  值機  /  登機閘口    Gates" if w< -460. else "↑  登機閘口    All gates",10.,.52)
   signboard(s,4.,w+.48,"↑  出口    Exit     /    港鐵   MTR",10.,.48,true)
   for dx in [-4.,4.]:bar(s+dx,12.,w,.06,16.,.06,"54646d")
 for s in [180.,220.]:
  for w in [-490.,-459.,-425.]:
   var light=OmniLight3D.new()
   light.position=at(s,5.,w)
   light.light_color=Color("ffebce")
   light.light_energy=1.05
   light.omni_range=16.
   light.distance_fade_enabled=true
   light.distance_fade_begin=55.
   add_child(light)
 for j in range(108,298,6):
  bar(j,3.5,-405.,.25,7.,.25,"b8b8aa")
 for s in range(-275,386,10):
  var crown=18.9 if s>=103 and s<=301 else 7.49
  for z in [-430.,-418.,-408.]:
   bar(s,crown,z,8.2,.074,.36,"fff2c2")
 for s in range(-265,391,35):
  bar(s,.001,-421.,34.99,.028,.11,"ae8051")
  bar(s,.001,-430.,34.99,.028,.11,"ae8051")
 for s in [180.,220.]:
  for z in range(-489,-418,4):
   bar(s,.004,z,.12,.03,3.9,"ae8051")
 for side in [-1.,1.]:
  for i in range(0,120,12):
   var s=199.+side*(38.+i)
   if s<108. or s>289.:continue
   bar(s,4.,-497.,.37,8.,.36,"d7d6cd")

func route_board():
 var chart=Image.new()
 if chart.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/kai_route.hkd"))!=OK:return
 chart.generate_mipmaps()
 var face=StandardMaterial3D.new()
 face.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 face.albedo_texture=ImageTexture.create_from_image(chart)
 var panel=QuadMesh.new()
 panel.size=Vector2(6.7,4.1)
 panel.material=face
 for s in [143.,257.]:
  var screen=MeshInstance3D.new()
  screen.layers=2
  screen.mesh=panel
  screen.visibility_range_end=180.
  screen.transform=Transform3D(AXES*Basis(Vector3.UP,PI),at(s,2.54,-478.28))
  add_child(screen)
  solid_bar(s,2.52,-478.,6.92,4.36,.49,"153449")
  bar(s,4.78,-478.,6.86,.061,.56,"60b6cb")
  solid_bar(s,.17,-478.,6.97,.48,.68,"54646d")
 for s in [143.,193.,207.,257.]:
  for w in [-491.,-433.]:
   solid_bar(s,.27,w,6.7,.62,1.79,"ae8051")
   bar(s,.53,w,6.25,.34,1.34,"293829")
   for u in range(-5,6):
    var h=rng.randf_range(.38,.91)
    bar(s+u*.52,.67+h*.5,w,.55,h,1.04,"475737")
   for side in [-1.,1.]:
    bar(s,.33,w+side*1.15,6.61,.14,.52,"b7a097")
    for x in [-2.,2.]:bar(s+x,.12,w+side*1.15,.11,.34,.48,"54646d")

func beam_local(a,b,width,color):
 var axis=(b-a).normalized()
 var right=axis.cross(Vector3.UP).normalized()
 var basis=Basis(right,axis,right.cross(axis))
 var mid=(a+b)*.5
 box(at(mid.x,mid.y,mid.z),Vector3(width,a.distance_to(b),width),color,AXES*basis)

func modern_hall():
 # Repeating shallow vaults with longitudinal roof lights and forked columns.
 for bay in 10:
  var center=110.+bay*20.
  for j in range(-6,6):
   var x0=j*10./6.
   var x1=(j+1)*10./6.
   var y0=25.1-.047*x0*x0
   var y1=25.1-.047*x1*x1
   var angle=atan2(y1-y0,x1-x0)
   var mid=Vector3(center+(x0+x1)*.5,(y0+y1)*.5,-451.)
   var length0=Vector2(x1-x0,y1-y0).length()
   box(at(mid.x,mid.y,mid.z),Vector3(length0+.013,.15,90.),"d7d6cd" if absf(x0+.82)>1.7 else "60b6cb",AXES*Basis(Vector3.BACK,angle))
   for w in range(-494,-403,15):
    box(at(mid.x,mid.y-.23,w),Vector3(length0+.02,.32,.25),"b8b8aa",AXES*Basis(Vector3.BACK,angle))
  for side in [-1.,1.]:
   bar(center+side*2.,24.71,-451.,.17,.076,90.,"fff2c2")
  for w in [-483.,-439.]:
   if w< -480. and center in [130.,150.,250.,270.]:continue
   solid_bar(center,6.,w,.94,12.,.94,"b8b8aa")
   for side in [-1.,1.]:
    beam_local(Vector3(center,11.9,w),Vector3(center+side*8.6,21.6,w),.55,"d7d6cd")
    beam_local(Vector3(center,11.9,w),Vector3(center,24.71,w+side*7.),.42,"d7d6cd")
 # Curved arrivals canopy on the forecourt, with a brass soffit.
 for i in 12:
  var z=-520.+i*2.
  var y=13.9+.006*(z+502.)*(z+502.)
  var slope=atan(.012*(z+502.))
  box(at(200.,y,z),Vector3(218.,.29,2.04),"d7d6cd",AXES*Basis(Vector3.RIGHT,-slope))
  bar(200.,y-.2,z,218.,.12,.22,"fff2c2" if i%4==1 else "ae8051")
 for s in range(100,301,20):
  for side in [-1,1]:
   beam_local(Vector3(s+9.,6.,-510.),Vector3(s+9.+side*7.,14.21,-510.),.62,"d7d6cd")
  solid_bar(s+9.,3.05,-510.,.94,6.2,.94,"b8b8aa")
 for j in 63:
  var s=107.+j*3.
  if absf(s-180.)>14. and absf(s-220.)>14.:
   bar(s,5.,-496.31,.115,10.,.25,"b8b8aa")
 for s in [180.,220.]:
  for side in [-1.,1.]:
   solid_bar(s+side*13.,3.52,-496.,.76,7.1,2.1,"b8b8aa")
   bar(s+side*13.,3.52,-497.12,.35,6.91,.11,"60b6cb")
  bar(s,7.14,-496.55,27.4,.5,4.71,"d7d6cd")
  bar(s,6.81,-498.65,26.,.13,.21,"fff2c2")
 for s in [141.,200.,259.]:
  for w in [-470.,-433.]:
   bar(s,5.1,w,8.26,3.52,.42,"153449")
   signboard(s,6.29,w-.29,"離港航班   DEPARTURES",8.18,.46)
   for idx in 4:
    var base=[141.,200.,259.].find(s)*4+(12 if w> -450. else 0)
    var flight=departures.rows[base+idx]
    var copy=flight[0]+"   "+flight[1]+"    香港國際 HKG    "+flight[4]
    signboard(s,5.54-idx*.536,w-.31,copy,8.12,.278)
   for side in [-1.,1.]:bar(s+side*3.28,15.8,w,.091,18.2,.091,"54646d")

# Local airside boundary and adjacent Kowloon street frontage.
func fence(x0,w0,x1,w1):
 var along=w0==w1
 var len0=absf(x1-x0)+absf(w1-w0)
 var count=ceili(len0/5.5)
 var x=(x0+x1)*.5
 var w=(w0+w1)*.5
 solid_bar(x,-1.61,w,len0 if along else .28,3.96,.28 if along else len0,"858685")
 # A single collision strip follows the visible rails.
 var mesh=BoxShape3D.new()
 mesh.size=Vector3(len0 if along else .12,2.23,.12 if along else len0)
 var col=CollisionShape3D.new()
 col.shape=mesh
 col.transform=Transform3D(AXES,at(x,1.41,w))
 scene_body.add_child(col)
 for y in [.51,1.39,2.23,2.48]:bar(x,y,w,len0 if along else .06,.064,.06 if along else len0,"46535a")
 for i in range(count+1):
  var u=float(i)/count
  var s=lerpf(x0,x1,u)
  var z=lerpf(w0,w1,u)
  bar(s,1.47,z,.116,2.39,.116,"54646d")
  if i%12==0:
   bar(s,1.53,z,1.36 if along else .13,.67,.13 if along else 1.36,"cf3027")
   bar(s,1.53,z,.71 if along else .16,.097,.16 if along else .71,"f1efe4")

func perimeter(_g):
 # Keep the public forecourt and the two station approaches outside the fence.
 var path=[[-283.,-490.],[-464.,-490.],[-464.,-205.],[-520.,-205.],[-520.,-44.],[-226.,-44.],[-226.,208.],[717.,208.],[717.,91.],[3389.,91.],[3389.,-115.],[832.,-115.],[832.,-283.],[752.,-283.],[752.,-507.],[391.,-507.],[391.,-488.]]
 for i in range(1,path.size()):fence(path[i-1][0],path[i-1][1],path[i][0],path[i][1])
 bar(247.,-2.057,149.5,948.,3.85,123.,"647446")
 bar(-113.5,-2.063,7.,227.,3.85,169.,"647446")
 bar(407.,-.055,-84.,885.,.059,31.,"777878")
 bar(1695.,-.054,60.,3390.,.055,59.7,"647446")
 bar(1747.,-.049,-51.,3286.,.055,41.2,"647446")
 bar(2112.,-.049,-105.,2556.,.055,20.,"647446")
 for x in [470.,1050.,1680.,2250.,2815.,3350.]:
  bar(x,-.018,-52.,25.,.021,42.,"777878")
 for w in [83.,182.]:
  bar(244.,-.009,w,931.,.1,7.1,"777878")
  for j in range(-211,706,13):bar(j,.054,w,5.3,.025,.18,"f1efe4")
 for s in [-216.,77.,400.,697.]:bar(s,-.01,132.,7.6,.073,103.,"777878")
 for i in 4:
  var s=99.+i*68.
  bar(s,-.027,144.,56.,.11,63.,"858685")
  solid_bar(s,3.74,157.,42.,7.6,28.,"d7d6cd")
  bar(s,7.71,157.,44.,.55,30.,"b8b8aa")
  for j in range(-1,2):
   bar(s+j*12.,2.79,142.83,9.11,5.64,.59,"54646d")
   bar(s+j*12.,4.26,142.46,8.41,.79,.31,"284050")
   bar(s+j*12.,6.26,141.,9.29,.22,4.8,"d7d6cd")
  service("tractor",s-12.,133.)
  service("carriage",s-7.,133.)
 # Local blocks outside the service road. Leave room at street level for pavements.
 bar(233.,.19-THR.y,220.,917.,.27,18.,"777878")
 for j in range(-209,687,10):bar(j,.37-THR.y,220.,4.7,.024,.21,"f1efe4")
 for block in range(11):
  for j in 5:
   var s=-198.+block*82.+j*13.
   var w=247.+rng.randf_range(-1.8,1.8)
   var n=rng.randi_range(4,8)
   var high=3.06*n+3.7
   var col=["d7d6cd","b7a097","b8b8aa","c8c6b8"][rng.randi_range(0,3)]
   solid_bar(s,high*.5-THR.y,w,12.86,high,22.,col)
   bar(s,high-THR.y,w,13.,.48,22.12,"b8b8aa")
   bar(s+2.,high+1.05-THR.y,w+4.,4.9,2.31,5.42,"858685")
   bar(s-3.,high+.64-THR.y,w-3.,3.,1.62,2.7,"54646d")
   bar(s,-1.9,w-11.,11.88,3.3,.42,"284050")
   bar(s,-.13,w-11.87,12.92,.34,2.21,"006b6a" if j%2 else "cf3027")
   for level in n:
    var base_y=2.+3.06*level
    bar(s,base_y,w+11.04,10.86,1.57,.31,"284050")
    bar(s,base_y-.86,w+11.31,11.39,.15,.59,"b8b8aa")
    for dx in [-3.7,.0,3.7]:bar(s+dx,base_y,w+11.14,.39,1.58,.41,col)
    if j in [0,4]:
     for dz in [-6.,-2.,3.,7.]:
      bar(s+(-6.47 if j==0 else 6.47),base_y,w+dz,.14,1.71,1.77,"284050")
    bar(s,base_y,w-11.04,11.58,1.65,.33,"54646d")
    for dx in [-4.,-1.2,2.,4.42]:bar(s+dx,base_y,w-11.24,.29,1.74,.21,col)
    bar(s,base_y-.85,w-11.26,12.13,.16,.51,"b8b8aa")
    bar(s+(-3. if j%2 else 3.),base_y-.62,w-11.61,.83,.68,.74,"d7d6cd")
 # Trees break up the hard edge between the rows of workshops and the city.
 for i in range(-190,686,30):
  bar(i,1.21,229.,.19,9.7,.19,"54646d")
  bar(i,6.06,227.,.16,.14,4.3,"54646d")
  bar(i,5.94,225.4,.51,.14,1.44,"fff2c2")
 for x in [-126.,120.,370.,624.]:
  for j in range(-5,6):bar(x,.401,220.+1.31*j,4.,.04,.57,"f1efe4")
 var grove=MultiMesh.new()
 grove.transform_format=MultiMesh.TRANSFORM_3D
 grove.mesh=bank.model("plane0d")
 grove.instance_count=158
 for i in grove.instance_count:
  var p=at(-210.+i*5.66,-.58,rng.randf_range(190.,202.))
  grove.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.61,1.14)),p))
 var row=MultiMeshInstance3D.new()
 row.multimesh=grove
 row.layers=2
 add_child(row)

func forecourt():
 # Two curbside carriageways, with clear crossings at both MTR exits.
 for center in [-526.,-549.]:
  bar(145.,-.014,center,1210.,.06,12.1,"4b5257")
  for side in [-1.,1.]:
   bar(145.,.038,center+side*5.86,1210.,.034,.17,"e7bf46")
  for x in range(-445,744,9):
   if absf(x-180.)<9. or absf(x-220.)<9.:continue
   bar(x,.035,center,4.6,.028,.12,"f1efe4")
  for x in [-246.,-127.,-24.,56.,128.,262.,370.,504.,656.]:
   service("bus",x+(.0 if center< -540. else 32.),center+2.83)
 for x in [115.,144.,249.,285.]:
  signboard(x,3.84,-537.5,"機場巴士    Airport Bus" if x<200. else "的士    Taxis",10.1,.42)
  for side in [-1.,1.]:solid_bar(x+side*4.8,1.9,-537.5,.11,4.,.11,"54646d")
  bar(x,4.43,-537.5,12.,.18,5.3,"d7d6cd")
  bar(x,4.28,-539.88,11.,.067,.17,"fff2c2")
  solid_bar(x,.31,-537.,7.,.67,.83,"b8b8aa")
 var positions=[]
 for x in range(-444,744,15):
  if absf(x-180.)<12. or absf(x-220.)<12.:continue
  for z in [-559.,-514.,-538.]:
   if z==-538. and x>97 and x<303:continue
   solid_bar(x,.25,z,12.6,.64,3.6,"b8b8aa")
   bar(x,.62,z,12.,.35,3.1,"475737")
   positions.append(at(x,.55,z))
 for x in [139.,159.,200.,241.,261.]:
  for z in range(-675,-566,12):
   var y=floor_at(Vector2(x,z))-THR.y
   box(at(x,y+.11,z),Vector3(13.5,.54,12.),"475737",AXES*Basis(Vector3.RIGHT,-atan2(THR.y-.14,124.)))
   positions.append(at(x,y+.1,z))
 var trees=MultiMesh.new()
 trees.transform_format=MultiMesh.TRANSFORM_3D
 trees.mesh=bank.model("plane0d")
 trees.instance_count=positions.size()
 for j in positions.size():
  trees.set_instance_transform(j,Transform3D(Basis(Vector3.UP,j*2.3).scaled(Vector3.ONE*(.86+.11*(j%4))),positions[j]))
 var grove=MultiMeshInstance3D.new()
 grove.layers=2
 grove.multimesh=trees
 add_child(grove)
