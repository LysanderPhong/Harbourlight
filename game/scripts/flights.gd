extends Node3D
const PAINTS={"3U": ["e72b35","fed329",1,"icon",{"wing":"ef2635","eng":"eeefef","tspan":13.0,"tz":8.2,"tarc":2.01,"th":2.23,"tmode":0.0,"nomir":false,"tscale":1.245}],
 "5J": ["fcd116","0099a8",30,"tail",{"wing":"ffd600","eng":"e9eced","tmode":0.0,"nomir":false,"tscale":1.13,"tspan":17.0,"tz":8.2,"tarc":2.0,"th":2.35}],
 "6E": ["18278b","00aeed",42,"icon",{"wing":"1e228c","eng":"161c80","tspan":12.0,"tz":8.2,"tarc":1.9,"th":3.0,"tmode":0.0,"tscale":1.06,"nomir":false}],
 "7C": ["ff5500","008dcc",4,"tail",{"wing":"ff691e","eng":"ff691e","tspan":15.0,"tz":8.2,"tarc":1.94,"th":2.8,"tmode":0.0,"nomir":true,"tscale":1.245}],
 "9G": ["d11b31","ffbe23",42,"tail",{"wing":"cf293d","eng":"f2f3f4","tspan":16,"tz":8.2,"tarc":2.01,"th":1.83,"tmode":0.0,"nomir":false,"tscale":1.19}],
 "AC": ["16181c","d80c22",5,"tail",{"wing":"101215","eng":"14161b","tspan":17.0,"tz":8.2,"tarc":1.8,"th":1.85,"tmode":0.0,"tscale":1.13,"nomir":false}],
 "AF": ["ffffff","172b58",6,"icon",{"wing":"182848","eng":"efefef","tspan":18.0,"tz":8.2,"tarc":1.86,"th":2.2,"tmode":0.0,"tscale":1.05,"nomir":false}],
 "AI": ["ad1034","f5ae32",42,"tail",{"wing":"b30b23","eng":"d30927","tspan":20.0,"tz":8.2,"tarc":1.87,"th":2.15,"tmode":0.0,"tscale":0.86,"nomir":false}],
 "AK": ["e31225","ffffff",41,"tail",{"wing":"e52024","eng":"e52024","tmode":0.0,"nomir":true,"tscale":1.19,"tspan":23.0,"tz":8.2,"tarc":1.0,"th":4.7}],
 "AY": ["ffffff", "0a1841", 0, "icon"],
 "BA": ["112a63", "e3223d", 0, "icon"],
 "BI": ["ffd214","1b1718",42,"mark",{"wing":"ffd223","eng":"ffd223","tspan":17.0,"tz":8.2,"tarc":1.83,"th":2.8,"tmode":0.0,"nomir":false,"tscale":1.19}],
 "BR": ["006b47","f37021",32,"tail",{"wing":"006443","eng":"f5f5f5","tmode":0.0,"nomir":false,"tscale":1.16,"tspan":19.4,"tz":8.2,"tarc":1.88,"th":1.82}],
 "CA": ["ffffff", "112951", 0, "tail"],
 "CI": ["ffffff", "bf6097", 0, "icon"],
 "CX": ["006c67", "ffffff", 0, "tail"],
 "CZ": ["008fd5","003b73",37,"tail",{"wing":"068aca","eng":"eceef1","tmode":0.0,"nomir":false,"tscale":1.24,"tspan":23,"tz":8.2,"tarc":1.89,"th":1.83}],
 "DL": ["142c56","e31d38",5,"icon",{"wing":"132949","eng":"142748","tspan":14.0,"tz":8.2,"tarc":1.92,"th":2.4,"tmode":0.0,"tscale":0.94,"nomir":false}],
 "EK": ["f4f6f8", "d71921", 39, "tail", {"wing":"d71921","eng":"eef1f4","tmode":1.0,"nomir":false,"tscale":1.0,"tspan":18.5,"tz":8.4,"tarc":1.72,"th":2.25}],
 "ET": ["fffadd","119950",42,"tail",{"wing":"177740","eng":"f2f4f5","tspan":16.0,"tz":8.2,"tarc":1.96,"th":2.42,"tmode":0.0,"tscale":0.8,"nomir":false}],
 "EY": ["cbae76","886133",42,"mark",{"wing":"c9a066","eng":"e4d8c1","tspan":16.0,"tz":8.2,"tarc":1.92,"th":2.27,"tmode":0.0,"nomir":true,"tscale":1.05}],
 "FJ": ["fcfcf7","3d291c",42,"icon",{"wing":"242323","eng":"f3f4f4","tspan":16.0,"tz":8.2,"tarc":1.88,"th":2.13,"tmode":0.0,"tscale":1.05,"nomir":false}],
 "FM": ["c41832","f7c983",42,"tail",{"wing":"c31a2d","eng":"f0f0f0","tspan":22,"tz":8.2,"tarc":1.87,"th":1.82,"tmode":0.0,"nomir":false,"tscale":1.19}],
 "GA": ["ffffff","5dd0c4",42,"tail",{"wing":"006a96","eng":"eceff1","tspan":19.0,"tz":8.2,"tarc":2.02,"th":2.06,"tmode":0.0,"nomir":false,"tscale":1.19}],
 "GJ": ["4fc9d6","dd173d",42,"mark",{"wing":"26baca","eng":"23bbd0","tspan":13.0,"tz":8.2,"tarc":2.01,"th":2.23,"tmode":0.0,"tscale":1.05,"nomir":false}],
 "HB": ["00a5b5", "008696", 28, "tail", {"wing":"00a5b5","eng":"f2f4f7","tmode":0.0,"nomir":true,"tscale":0.95,"tspan":26.6,"tz":8.4,"tarc":1.32,"th":2.25}],
 "HO": ["982038","cfaa74",42,"icon",{"wing":"992033","eng":"972040","tspan":14.0,"tz":8.2,"tarc":1.92,"th":2.54,"tmode":0.0,"nomir":false,"tscale":1.05}],
 "HU": ["d41027","fab020",42,"icon",{"wing":"dc1630","eng":"f2f3f6","tspan":22,"tz":8.2,"tarc":1.87,"th":1.82,"tmode":0.0,"tscale":1.05,"nomir":false}],
 "HX": ["c8102e","f2a900",42,"tail",{"wing":"d31128","eng":"edeff0","tmode":0.0,"nomir":false,"tscale":1.19,"tspan":21,"tz":8.2,"tarc":1.88,"th":1.9}],
 "JL": ["ffffff", "cc1429", 0, "tail"],
 "JX": ["493522", "b58555", 0, "icon"],
 "KE": ["9dcfee","00256c",42,"tail",{"wing":"6ebee8","eng":"9fd4f3","tmode":0.0,"nomir":false,"tscale":1.245,"tspan":19.0,"tz":8.2,"tarc":1.87,"th":2.02}],
 "KL": ["ffffff","16477c",42,"tail",{"wing":"00a4de","eng":"f4f6f9","tspan":5.7,"tz":8.2,"tarc":1.95,"th":2.64,"tmode":0.0,"tscale":1.25,"nomir":false}],
 "LH": ["05164d","ffffff",38,"tail",{"wing":"071748","eng":"eceef1","tmode":0.0,"nomir":false,"tscale":1.245,"tspan":15.0,"tz":8.2,"tarc":1.78,"th":2.47}],
 "LJ": ["c4da15","672683",42,"tail",{"wing":"bdd32a","eng":"f1f2f3","tspan":15.0,"tz":8.2,"tarc":1.94,"th":2.1,"tmode":0.0,"nomir":false,"tscale":1.19}],
 "LX": ["e7192c","ffffff",4,"icon",{"wing":"dc1736","eng":"eeeeee","tspan":11.0,"tz":8.2,"tarc":1.96,"th":2.4,"tmode":0.0,"tscale":0.99,"nomir":false}],
 "MH": ["ffffff","103c87",42,"tail",{"wing":"153071","eng":"eeeeee","tspan":15.0,"tz":8.2,"tarc":1.89,"th":2.3,"tmode":0.0,"nomir":false,"tscale":1.19}],
 "MM": ["bd1688","e658b6",42,"mark",{"wing":"b5188b","eng":"c21a94","tspan":15.0,"tz":8.2,"tarc":1.9,"th":3.2,"tmode":0.0,"nomir":true,"tscale":1.17}],
 "MU": ["f4f6f9", "d61926", 0, "tail", {"wing":"f4f6f9","eng":"f2f4f7","tmode":0.0,"nomir":false,"tscale":0.92}],
 "NH": ["003a89", "008ecb", 0, "mark"],
 "NZ": ["151519","ffffff",19,"tail",{"wing":"141417","eng":"15151a","tspan":18.3,"tz":8.2,"tarc":1.95,"th":1.82,"tmode":0.0,"nomir":false,"tscale":0.98}],
 "OD": ["ffffff","ae1245",42,"mark",{"wing":"b01148","eng":"f1f1f2","tspan":13.0,"tz":8.2,"tarc":1.88,"th":2.8,"tmode":0.0,"nomir":true,"tscale":1.05}],
 "OM": ["0a3881","f9c341",42,"tail",{"wing":"153887","eng":"11397a","tspan":11.0,"tz":8.2,"tarc":2.01,"th":2.23,"tmode":0.0,"nomir":false,"tscale":1.19}],
 "OQ": ["074b94","14639a",42,"mark",{"wing":"d41430","eng":"eeeeee","tspan":16.0,"tz":8.2,"tarc":1.9,"th":2.15,"tmode":0.0,"nomir":false,"tscale":1.05}],
 "PG": ["ffffff","164886",3,"tail",{"wing":"104695","eng":"eeeeee","tspan":10.5,"tz":8.2,"tarc":1.9,"th":3.2,"tmode":0.0,"tscale":1.05,"nomir":false}],
 "PR": ["ffffff","1056a6",42,"icon",{"wing":"023675","eng":"f0f0f1","tspan":20.0,"tz":8.2,"tarc":1.87,"th":2.15,"tmode":0.0,"tscale":1.05,"nomir":false}],
 "PX": ["ffffff","dd162a",13,"icon",{"wing":"da1833","eng":"f1f1f2","tspan":14.0,"tz":8.2,"tarc":1.91,"th":2.7,"tmode":0.0,"tscale":1.05,"nomir":false}],
 "QF": ["d40029", "ffffff", 0, "icon"],
 "QR": ["c8c9cc","5c0632",42,"tail",{"wing":"8d1945","eng":"ccced1","tmode":0.0,"nomir":false,"tscale":1.01,"tspan":21.7,"tz":8.2,"tarc":1.84,"th":3.25}],
 "SC": ["122047","d71920",42,"tail",{"wing":"073c8b","eng":"f1f1f1","tspan":16,"tz":8.2,"tarc":1.97,"th":2.55,"tmode":0.0,"nomir":false,"tscale":1.19}],
 "SL": ["ffffff","c11527",42,"tail",{"wing":"d01131","eng":"f1f1f1","tspan":15.0,"tz":8.2,"tarc":1.71,"th":3.2,"tmode":0.0,"tscale":1.19,"nomir":false}],
 "SQ": ["142952", "f9b028", 0, "tail"],
 "SU": ["07387c","e22f30",22,"tail",{"wing":"0f337f","eng":"133382","tspan":15,"tz":8.2,"tarc":1.96,"th":2.05,"tmode":0.0,"tscale":1.19,"nomir":false}],
 "TG": ["4f1c75","d4af37",33,"tail",{"wing":"542178","eng":"f2f2f2","tmode":0.0,"nomir":false,"tscale":1.245,"tspan":10.0,"tz":8.2,"tarc":1.95,"th":2.48}],
 "TK": ["e30824","ffffff",4,"tail",{"wing":"d91c32","eng":"efefef","tspan":21.0,"tz":8.2,"tarc":1.9,"th":2.08,"tmode":0.0,"tscale":1.24,"nomir":false}],
 "TR": ["ffd200","181717",40,"tail",{"wing":"ffd600","eng":"ffd600","tmode":0.0,"nomir":true,"tscale":1.22,"tspan":15.4,"tz":9.1,"tarc":1.0,"th":4.1}],
 "TW": ["ec1b24","82c444",42,"tail",{"wing":"e91221","eng":"f2f2f2","tspan":12.0,"tz":8.2,"tarc":1.47,"th":3.55,"tmode":0.0,"nomir":true,"tscale":1.19}],
 "UA": ["032d96","009cde",34,"tail",{"wing":"1346a7","eng":"133fb4","tmode":0.0,"nomir":false,"tscale":0.69,"tspan":21.0,"tz":8.2,"tarc":1.94,"th":2.39}],
 "UO": ["592c82","00b5e2",29,"tail",{"wing":"00bada","eng":"4d217a","tmode":0.0,"nomir":true,"tscale":1.19,"tspan":21.0,"tz":8.2,"tarc":1.89,"th":2.84}],
 "VJ": ["dc152c","ffd427",26,"tail",{"wing":"e51c29","eng":"e51c29","tspan":22,"tz":9.3,"tarc":1.94,"th":2.22,"tmode":0.0,"tscale":1.05,"nomir":true}],
 "VN": ["00739a","e5bb70",42,"icon",{"wing":"01698b","eng":"01698b","tspan":19.0,"tz":8.2,"tarc":1.81,"th":2.12,"tmode":0.0,"tscale":1.05,"nomir":false}],
 "YP": ["162d55","f77736",4,"tail",{"wing":"14204b","eng":"14204b","tspan":17.0,"tz":8.2,"tarc":1.85,"th":2.38,"tmode":0.0,"nomir":false,"tscale":1.23}],
 "ZE": ["c7103a","ffffff",4,"tail",{"wing":"d31232","eng":"eeeeee","tspan":16.0,"tz":8.2,"tarc":1.75,"th":2.8,"tmode":0.0,"nomir":true,"tscale":1.245}],
 "ZH": ["d71423","e7b052",42,"tail",{"wing":"e41227","eng":"f0f0f1","tspan":16.0,"tz":8.2,"tarc":1.89,"th":2.12,"tmode":0.0,"tscale":1.11,"nomir":false}]}
const OPERATORS=["3U", "5J", "6E", "7C", "9G", "AC", "AF", "AI", "AK", "AY", "BA", "BI", "BR", "CA", "CI", "CX", "CZ", "DL", "EK", "ET", "EY", "FJ", "FM", "GA", "GJ", "HB", "HO", "HU", "HX", "JL", "JX", "KE", "KL", "LH", "LJ", "LX", "MH", "MM", "MU", "NH", "NZ", "OD", "OM", "OQ", "PG", "PR", "PX", "QF", "QR", "SC", "SL", "SQ", "SU", "TG", "TK", "TR", "TW", "UA", "UO", "VJ", "VN", "YP", "ZE", "ZH"]
# Original pool keys identify slots. The last two fields override the
# displayed airframe paint and describe the aircraft in the maintenance row.
var west_paint
var west_glass
const WEST_FLEET={
 "CX":["b744",1,"CA  ·  747-400"],"BR":["b744",3,"CI  ·  747-400  Classic"],
 "CI":["b744",2,"CI  ·  747-400"],"SQ":["a343",6,"LX  ·  A340-300"],
 "UO":["a343",7,"W5  ·  A340-300"],"QR":["a343",5,"LH  ·  Star Alliance"],
 "LH":["a343",4,"LH  ·  A340-300"],"HX":["a388",8,"EK  ·  A380-800"],
 "UA":["a388",9,"NH  ·  A380-800"],"HB":["a388",10,"EY  ·  A380-800"],
 "QF":["b789",11,"EY  ·  787-9  Racing"]}
const RESERVE_STANDS={
 "CX":[2020.,-300.,PI*.5,"a359"],"NH":[2020.,-214.,PI*.5,"b789"],
 "BR":[2020.,-128.,PI*.5,"b789"],"CI":[2020.,-42.,PI*.5,"a359"],
 "SQ":[2020.,44.,PI*.5,"a359"],"UO":[2020.,130.,PI*.5,"a21n"],
 "QR":[2020.,216.,PI*.5,"a359"],"LH":[2020.,302.,PI*.5,"a20n"],
 "HX":[2260.,-300.,PI*.5,"a20n"],"KE":[2260.,-214.,PI*.5,"a333"],
 "UA":[2260.,-128.,PI*.5,"b789"],"JL":[2260.,-42.,PI*.5,"b789"],
 "HB":[2260.,44.,PI*.5,"a20n"],"CA":[2260.,130.,PI*.5,"b77w"],
 "QF":[2260.,216.,PI*.5,"a333"],"5J":[2260.,302.,PI*.5,"a21n"]}
const WORLD=Vector3(-24378.035,3.697,-2173.425)
const ROT=-2.80822572
var ops=preload("res://scripts/hkia_t1/apron_ops.gd").new()
var planes=[]
var bank
var local_flight=false
var timer=0.
var jets=[]
var bridge
var ground_ops=[]
var clearance:Curve3D
var taxi_clock=0.
var last_time=-1.
var traffic_hold=0.
var crossing=Vector3.INF
var road_time=0.
var shadows=[]
var apron_objects
var runway_exit=Curve3D.new()
var lineup=Curve3D.new()
var mobile_shapes=[]
const EQUIPMENT={"tractor":Vector3(2.18,2.03,4.42),"highlift":Vector3(2.58,5.47,8.46),"carriage":Vector3(1.93,1.714,3.19),"bus":Vector3(2.91,2.716,12.38)}
var route=Curve3D.new()
var tick0=0
var last_camera=Vector3.INF
const CURB_Z=[-47.41,25.93,101.12]
var vestibules=[]
var entrance_time=-1.
func ground_centre():
 # Two half-size poles outside entrance B, below the 5.2 m canopy.
 var flags=preload("res://scripts/civic.gd").flags(self,Vector3(-317.184,.0,31.226),-PI*.5)
 flags.scale=Vector3.ONE*.497
 bank.instance("landside",self,Vector3.ZERO,.0,Vector3.ONE,2)
 var barriers=StaticBody3D.new()
 barriers.name="Landside"
 add_child(barriers)
 for c in JSON.parse_string(FileAccess.get_file_as_string("res://world/curb.hkd")):
  equipment(barriers,Transform3D(Basis.IDENTITY,Vector3(c[0],.0,c[1])),Vector3(c[2],c[4],c[3]))
 for z in CURB_Z:
  var pair=[]
  for s in [-1.,1.]:
   var panel=bank.instance("curbdoor",self,Vector3(-304.51,.0,z+s*1.071),.0,Vector3.ONE,2)
   pair.append(panel)
  vestibules.append({"z":z,"pair":pair,"aperture":.0})
func slide_entrances(cam,seconds):
 var dt=clampf(seconds-entrance_time,.0,.119)
 entrance_time=seconds
 for item in vestibules:
  var target=1. if absf(cam.z-item.z)<3.172 and absf(cam.x+304.51)<5.53 else .0
  if is_equal_approx(target,item.aperture):continue
  item.aperture=move_toward(item.aperture,target,dt*(2.77 if target>.0 else 1.521))
  var dist=1.071+1.992*smoothstep(.0,1.,item.aperture)
  item.pair[0].position.z=item.z-dist
  item.pair[1].position.z=item.z+dist
var ground_routes
func terminal_near(pos:Vector3,heading=Vector3.ZERO):
 if local_flight or pos.distance_squared_to(WORLD)>3600000.:return -1
 var p=to_local(pos)
 if ground_routes and absf(p.y)<1.846:
  var gate=ground_routes.near_gate(p,global_basis.inverse()*heading)
  if gate>=0:return gate
 if absf(p.y)>1.846 or p.x< -311.07 or p.x> -303.22:return -1
 var walking=heading!=Vector3.ZERO
 if walking and (p.x< -305.11 or (global_basis.inverse()*heading).x<.31):return -1
 for j in 3:
  if absf(CURB_Z[j]-p.z)<(1.802 if walking else 4.352):return j
 return -1
func terminal_enter(e,j:int):
 var m=e.metro
 var gate=m.gate_id(int(m.codes.AIR))
 if j>=3:
  m.opener(e,gate)
  if e.current!=7 or not e.interior:return
  var t=e.interior
  e.g.airport_menu.restore_trip(e)
  if j==3:
   t.land(Vector2(-415.,0.),t.h,-PI*.5)
   e.g.notice("T2 离港大堂    回到门外沿青色步道可往 T1")
  else:
   var code=ops.GATES[j-4]
   var flight=ground_routes.roster[code][1]
   var idx=t.schedule.find_custom(func(r):return r[1]==flight and r[4]==code)
   if idx<0:return
   t.choose(idx)
   t.passed=true
   t.stands.remote_board(t)
   var hall=t.public_hall
   hall.wait_at_stand()
   hall.bus_return=Vector2(hall.departure,-540.)
   t.land(Vector2(hall.destination,-527.-t.MID),ops.LEVEL,0.)
   e.g.notice(code+"   "+flight+"    沿梯登机    ·    原路退回机坪")
  return
 for i in m.stops[int(m.codes.AIR)].gates:
  if m.doors[i].ref=="ABC"[j]:gate=i
 m.opener(e,gate)
 if not e.interior or e.current!=7:return
 var a=e.interior
 e.g.airport_menu.restore_trip(e)
 e.last_visited[str(772085062)]=true
 a.landside=j
 a.look=-PI*.5
 a.tilt=-.048
 a.start=a.p(36.5,.033,[-25.,25.,105.][j])
 a.position_player()
 e.back_position=to_global(Vector3(-308.091,.071,CURB_Z[j]))
 e.back_yaw=wrapf(ROT+PI*.5,-PI,PI)
 e.back_pitch=-.068
 e.g.notice("T1  ·  "+"ABC"[j]+" 入口     离港大堂   /   Departures")
func assemble(lib,indoor=false,incremental_roads=false):
 for task in assembly(lib,indoor,incremental_roads):task.call()

# Ordered so mesh registration, slot IDs and the road barriers stay
# identical to direct loading. Destination prefetch can pace these steps.
func assembly(lib,indoor,incremental_roads=false):
 var plan=[init_field.bind(lib,indoor),field_lights.bind(lib,indoor),field_ground.bind(lib,indoor),field_paints.bind(lib)]
 for i in range(0,OPERATORS.size(),6):plan.append(reserve_batch.bind(i))
 plan.append(field_vehicles.bind(lib,indoor,incremental_roads))
 var stands=JSON.parse_string(FileAccess.get_file_as_string("res://world/hkia.hkd"))
 for i in range(0,stands.size(),12):plan.append(aircraft_batch.bind(stands.slice(i,i+12),indoor))
 plan.append(field_traffic)
 return plan

func init_field(lib,indoor):
 bank=lib
 local_flight=indoor
 transform=Transform3D(Basis(Vector3.UP,ROT),WORLD) if not indoor else Transform3D(Basis.IDENTITY,Vector3(.0,-14.262,.0))
 lib.airside()
 paint_atlas(lib)

func field_lights(lib,indoor):
 preload("res://scripts/hkia_t1/airfield_lights.gd").new().build(self,lib,indoor)

func field_ground(lib,indoor):
 if not indoor:
  lib.instance("cheklapkok",self,Vector3.ZERO,.0,Vector3.ONE,2)
  lib.instance("terminal_shell",self,Vector3.ZERO,.0,Vector3.ONE,2)
 var tarmac=lib.instance("airside",self,Vector3.ZERO,.0,Vector3.ONE,2)
 tarmac.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if not indoor:lib.instance("north_link",self,Vector3.ZERO,.0,Vector3.ONE,2)
 lib.instance("apron_env",self,Vector3.ZERO,.0,Vector3.ONE,2)
 if not indoor:lib.instance("gatefit",self,Vector3.ZERO,.0,Vector3.ONE,2)
 if not indoor:lib.instance("gate_support",self,Vector3.ZERO,.0,Vector3.ONE,2)
 if not indoor:
  ground_centre()
  apron_objects=StaticBody3D.new()
  apron_objects.name="RampEquipment"
  add_child(apron_objects)
  for col in JSON.parse_string(FileAccess.get_file_as_string("res://world/pier_shapes.hkd")):
   equipment(apron_objects,Transform3D(Basis(Vector3.UP,col[2]),Vector3(col[0],-.051,col[1])),Vector3(col[3],col[4],col[5]))

var special_marks=[]
func field_paints(lib):
 # The carrier pool keeps all liveries available in memory, but only sixteen
 # aircraft are actually parked: two 86 m-pitch rows on the paved Midfield
 # West remote apron west of T1M. The rest stay out of the scene instead of
 # forming the old 64-airframe ring through the runway strips.
 var glazing=StandardMaterial3D.new()
 glazing.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 glazing.albedo_color=Color(.31,.435,.512,.53)
 glazing.metallic=.36
 glazing.roughness=.112
 # The stand, the indoor apron and the flying jet share the current sky.
 west_paint=lib.mats.west_airframe
 west_glass=glazing
 special_marks=prepare_jumbos(lib)

func reserve_batch(first):
 var has_alliance=special_marks[0]
 var has_mahan=special_marks[1]
 for i in range(first,mini(first+6,OPERATORS.size())):
  var code=OPERATORS[i]
  var parked=RESERVE_STANDS.has(code)
  var spec=RESERVE_STANDS.get(code,[])
  var type=str(spec[3]) if parked else ["a359","b77w","a333","b789"][i%4]
  var extra=WEST_FLEET.get(code,[])
  # Keep the original parked aircraft when optional emblems have not been installed.
  if (code=="QR" and not has_alliance) or (code=="UO" and not has_mahan):extra=[]
  var plane0=plane(type if extra.is_empty() else extra[0],paint(code))
  plane0.name="Reserve_"+code
  if not extra.is_empty():
   plane0.material_override=west_paint
   if extra[1]!=11:
    var visor=bank.instance(extra[0]+"_glass",plane0,Vector3.ZERO,.0,Vector3.ONE,2)
    visor.material_override=west_glass
    visor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    visor.visible=false
    plane0.set_meta("visor",visor)
   plane0.set_instance_shader_parameter("scheme_id",float(extra[1]))
   plane0.set_meta("airframe_label",extra[2])
  if parked:
   plane0.position=Vector3(spec[0],0.,spec[1])
   plane0.rotation.y=spec[2]
   plane0.visible=true
  else:
   plane0.position=Vector3(-3000.,0.,2500.)
   plane0.visible=false
  ops.reserve(self,plane0,i)

func field_vehicles(lib,indoor,incremental_roads):
 var parked=JSON.parse_string(FileAccess.get_file_as_string("res://world/ramp.hkd"))
 for k in ["tractor","bus","highlift","carriage"]:
  var list=[]
  for o in parked:
   if k!=o[0] or (indoor and (o[1]>821. or o[1]< -148.)):continue
   list.append(Transform3D(Basis(Vector3.UP,o[3]),Vector3(o[1],-.056,o[2])))
   if not indoor:equipment(apron_objects,list.back(),EQUIPMENT[k])
  if list.is_empty():continue
  var fleet=MultiMesh.new()
  fleet.transform_format=MultiMesh.TRANSFORM_3D
  fleet.mesh=lib.model("gse_"+k)
  fleet.instance_count=list.size()
  for i in list.size():fleet.set_instance_transform(i,list[i])
  var node=MultiMeshInstance3D.new()
  node.layers=2
  node.multimesh=fleet
  add_child(node)
 # The looping service-road convoy is an exterior-only Airside actor. In the
 # interior presentation its route crosses the terminal footprint (including
 # the arrivals hall), where it showed through the floor and read as clipping.
 # T1 interior keeps the parked stand vehicles plus the animated tow tractors
 # and baggage carts managed by apron_ops.
 if not indoor:
  for i in range(18):
   var veh=lib.instance("gse_bus" if i%3==0 else "gse_tractor",self,Vector3.ZERO,.0,Vector3.ONE,2)
   ground_ops.append(veh)
   var body=AnimatableBody3D.new()
   body.sync_to_physics=false
   body.collision_mask=0
   add_child(body)
   equipment(body,Transform3D.IDENTITY,EQUIPMENT.bus if i%3==0 else EQUIPMENT.tractor)
   mobile_shapes.append(body)
 if not indoor:
  ground_routes=preload("res://scripts/hkia_t1/ground_routes.gd").new()
  ground_routes.install(self,incremental_roads)
 if not indoor:bridge=lib.instance("airbridges",self,Vector3.ZERO,.0,Vector3.ONE,2)

func aircraft_batch(stands,indoor):
 for p in stands:
  if indoor and (p[3]< -142. or p[3]>1080.):continue
  var air=plane(p[1],int(p[2]))
  air.name=p[0]
  if p[0]=="S31":air.set_instance_shader_parameter("pheasant",1.)
  air.position=Vector3(p[3],0.,p[4])
  air.rotation.y=p[5]
  if not indoor:
   var obstacle=StaticBody3D.new()
   obstacle.position=air.position
   obstacle.rotation.y=p[5]
   add_child(obstacle)
   for s in [[0.,5.2,31.,5.2,5.4,55.],[-10.,2.87,24.,3.6,3.6,5.],[10.,2.87,24.,3.6,3.6,5.],[.0,1.97,5.5,1.29,3.98,2.],[-5.,1.27,32.,2.,2.6,3.],[5.,1.27,32.,2.,2.6,3.],[-21.,3.32,-6.,1.72,7.,1.78]]:
    var node=CollisionShape3D.new()
    var shape=BoxShape3D.new()
    shape.size=Vector3(s[3],s[4],s[5])
    node.shape=shape
    node.position=Vector3(s[0],s[1],s[2])
    obstacle.add_child(node)

func field_traffic():
 for info in [["a359",0],["b77w",0],["a333",0]]:
  var m=plane(info[0],info[1])
  jets.append(m)
  m.set_instance_shader_parameter("power",.85)
  var silhouette=MeshInstance3D.new()
  var quad=PlaneMesh.new()
  quad.size=Vector2(174.,174.)
  quad.material=bank.roll_material()
  silhouette.mesh=quad
  silhouette.layers=2
  silhouette.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(silhouette)
  shadows.append(silhouette)
 var network=JSON.parse_string(FileAccess.get_file_as_string("res://world/taxilines.hkd"))
 for line in 3:
  var r=[route,runway_exit,lineup][line]
  r.bake_interval=1.114
  for q in network[line]:
   var z=q[1]
   if line==0 and z< -386.:
    # Keep the tug loop clear of the boarding bus and selected remote jet.
    z+=126.*smoothstep(350.,525.,-z)*smoothstep(50.,225.,q[0])
   r.add_point(Vector3(q[0],.0,z))
 apron_stripes()
func apron_stripes():
 var parts=[]
 var edge=[]
 for obj in planes:
  if not str(obj[0].name).begins_with("Reserve_") or not obj[0].visible:continue
  var tr=obj[0].transform
  var limit=41. if obj[1]=="a388" else 39.
  for x in [-limit,limit]:
   edge.append(tr*Transform3D(Basis.from_scale(Vector3(.17,.022,83.)),Vector3(x,.046,31.)))
  parts.append(tr*Transform3D(Basis.from_scale(Vector3(.21,.024,79.)),Vector3(0,.054,33.)))
  parts.append(tr*Transform3D(Basis.from_scale(Vector3(8.,.024,.27)),Vector3(0,.056,5.)))
  for side in [-1.,1.]:
   parts.append(tr*Transform3D(Basis.from_scale(Vector3(.15,.024,14.)),Vector3(side*16.,.058,24.)))
 for rows in [parts,edge]:
  var surf=StandardMaterial3D.new()
  surf.albedo_color=Color("eabf48" if rows==parts else "e4e2d8")
  surf.roughness=.91
  var shape=BoxMesh.new()
  shape.size=Vector3.ONE
  shape.material=surf
  var batch=MultiMesh.new()
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.mesh=shape
  batch.instance_count=rows.size()
  for j in rows.size():batch.set_instance_transform(j,rows[j])
  var node=MultiMeshInstance3D.new()
  node.multimesh=batch
  node.layers=2
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(node)

func equipment(parent:CollisionObject3D,pose:Transform3D,size:Vector3):
 var node=CollisionShape3D.new()
 var shape=BoxShape3D.new()
 shape.size=size
 node.shape=shape
 pose.origin+=Vector3.UP*size.y*.5
 node.transform=pose
 parent.add_child(node)

func imprint(i:int,origin:Vector3,cam:Vector3,yaw:float,pitch:float,opacity=1.,taxi=false):
 var m=shadows[i]
 var sun=Vector3(.829,.236,-.548) if local_flight else Vector3(.971,.228,.073)
 var base=Vector3(-31.,.0,18.) if local_flight else Vector3(-42.,.0,.0)
 var contact=origin-sun*(origin.y/sun.y)
 var d=cam.distance_to(contact)
 var reach=192. if local_flight else bank.sunlight_range
 var fade=smoothstep(reach*.625,reach,d)
 var mix0=bank.mats.ramp.get_shader_parameter("amber")
 var mist=bank.mats.ramp.get_shader_parameter("showers")
 var power=(float(mix0) if mix0!=null else .0)*(1.-.867*(float(mist) if mist!=null else .0))
 var altitude=opacity*(1.-smoothstep(14.,153.,origin.y))
 m.visible=jets[i].visible and power>.02 and fade>.001 and altitude>.0 and d<6410.
 if not m.visible:return
 m.position=contact+base+Vector3.UP*.044
 var index:float
 var limit:int
 var frame_id=135 if local_flight else 0
 if taxi:
  index=90.+clampf((fposmod(yaw,TAU)-PI*.5)*36./PI,.0,36.)
  limit=126
 elif i==0:
  index=72.+6.*clampf(pitch/.181,.0,1.)
  limit=78
 elif i==1:
  index=79.+3.*(1.-clampf(pitch/.064,.0,1.))+clampf((-yaw-PI*.5)/.094,.0,7.)
  limit=89
 else:
  index=fposmod(yaw,TAU)*72./TAU
  limit=71
 var lo=floori(index)
 var hi=lo+1 if lo<limit else (0 if i==2 else limit)
 m.set_instance_shader_parameter("frames",Vector4(frame_id+lo,frame_id+hi,index-lo,fade*power))
 m.set_instance_shader_parameter("attenuation",Vector2(altitude,.018*origin.y))

func plane(key:String,id:int):
 var m=bank.instance(key+"_2",self,Vector3.ZERO,.0,Vector3.ONE,2)
 m.set_instance_shader_parameter("carrier",float(id))
 m.set_instance_shader_parameter("registration",float(planes.size()))
 preload("res://scripts/hkia_t1/aircraft_lights.gd").attach(m,["a359","b77w","a333","b789","a20n","a21n","b744","a343","a388"].find(key))
 planes.append([m,key,2])
 return m
func place(m,origin:Vector3,yaw:float,pitch:float,r:float,alt:float,opacity=1.,landing=false):
 var b=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
 m.transform=Transform3D(b,origin-b.z*r)
 m.set_instance_shader_parameter("aloft",smoothstep(.0,60.,alt))
 m.set_instance_shader_parameter("gear",1. if landing else 1.-smoothstep(22.,107.,alt))
 var lenses=m.get_node_or_null("NavLenses")
 if lenses:
  lenses.set_instance_shader_parameter("flexion",Vector2(smoothstep(.0,60.,alt),0))
  lenses.set_instance_shader_parameter("running",1.)
  lenses.set_instance_shader_parameter("fade",opacity)
 m.set_instance_shader_parameter("presence",opacity)
 m.visible=opacity>.001
# Build the conflict cells once per clearance. Only the moving taxi loop
# needs a rolling hold. The parallel arrival runway exits south of it.
var protected_cells={}
func reserve(path):
 clearance=path
 protected_cells.clear()
 if not path:return
 var inv=global_transform.affine_inverse()
 for d in range(0,int(path.get_baked_length()),8):
  var v=inv*path.sample_baked(d,true)
  var cell=Vector2i(roundi(v.x/20.),roundi(v.z/20.))
  for x in range(-6,7):
   for z in range(-6,7):
    if x*x+z*z<=36:protected_cells[cell+Vector2i(x,z)]=true
 # At handover, stage an already conflicting taxi slot outside the corridor.
 var arc=route.get_baked_length()
 for j in ceili(arc/10.):
  if not conflicts(route.sample_baked(fposmod(164.+taxi_clock*7.42,arc))):break
  taxi_clock-=10./7.42

func conflicts(p):
 return protected_cells.has(Vector2i(roundi(p.x/20.),roundi(p.z/20.)))

func update(eye:Vector3,seconds:float,force=false):
 var cam=to_local(eye)
 if not local_flight:slide_entrances(cam,seconds)
 # Buses and tractors share a constant headway. The markings flare out at
 # the two ends of the service lane to accommodate the turning circle.
 var delta=clampf(seconds-last_time,0.,.25) if last_time>=0. else .0
 if last_time<0.:
  taxi_clock=seconds
  road_time=seconds
 last_time=seconds
 ops.traffic(self,delta)
 var hold=false
 if clearance and crossing.is_finite():
  for i in ground_ops.size():
   if service_pose(i,road_time+2.).origin.distance_to(crossing)<67.:
    hold=true
    break
 if not hold:road_time+=delta
 for i in ground_ops.size():
  var veh=ground_ops[i]
  veh.transform=service_pose(i,road_time)
  if not local_flight:mobile_shapes[i].transform=veh.transform

 # B10 to runway centreline, brake to a stop and wait for clearance.
 # The distance reference is the main landing gear, also used for lift-off.
 var lead=lineup.get_baked_length()
 const TAXI=8.277
 const SLOW=4.6
 const HOLD=3.8
 var inbound=lead/TAXI+SLOW*.5+HOLD
 var t=fposmod(seconds+28.+inbound,138.+inbound)-inbound
 var dist=85.5/74.*clampf(t,.0,37.)**2+maxf(t-37.,.0)*85.5
 var alt=maxf(t-37.,.0)
 var climb=10.8*alt*smoothstep(-1.,7.,alt)
 var start=Vector3(65.+dist,climb,806.31)
 var rotation0=.181*smoothstep(32.1,39.,t)
 var heading0=-PI*.5
 if t<.0:
  var remaining=maxf(.0,-t-HOLD)
  var at=lead-TAXI*(maxf(.0,remaining-SLOW)+.5*minf(remaining,SLOW)**2/SLOW)
  start=lineup.sample_baked(at,true)
  var point=lineup.sample_baked(at+10.,true)-lineup.sample_baked(maxf(.0,at-7.),true)
  heading0=atan2(-point.x,-point.z)
 var phase=smoothstep(.0,8.,t+inbound)*(1.-smoothstep(115.,133.,t))
 place(jets[0],start,heading0,rotation0,33.29,climb,phase)
 if clearance:jets[0].visible=false
 imprint(0,start,cam,heading0,rotation0,phase,t<.0)
 # J4 and then J1 beyond the remote stands. Blend in on final approach.
 var finish=40.692+(runway_exit.get_baked_length()-.15)/11.449
 var u=fposmod(seconds+54.,finish+96.)-96.
 var sink=maxf(.0,-u*3.941)*smoothstep(-.1,4.,-u)
 var decel=clampf(u,.0,40.692)
 var run=72.*minf(.0,u)+72.*decel-.744*decel*decel+maxf(.0,u-40.692)*11.449
 var end=Vector3(1038.+run,sink,-729.69)
 var turn=-PI*.5
 if run>1698.98:
  var at=run-1698.98
  end=runway_exit.sample_baked(at,true)
  var point=runway_exit.sample_baked(at+6.,true)-runway_exit.sample_baked(maxf(.0,at-5.),true)
  turn=lerp_angle(-PI*.5,atan2(-point.x,-point.z),smoothstep(.0,12.,at))
 var flare=.064*(1.-smoothstep(.6,4.1,u))
 var visibility=smoothstep(-96.,-79.,u)*(1.-smoothstep(finish-7.8,finish,u))
 place(jets[1],end,turn,flare,37.11,sink,visibility,true)
 imprint(1,end,cam,turn,flare,visibility)
 var arc=route.get_baked_length()
 var test_point=route.sample_baked(fposmod(164.+(taxi_clock+4.)*7.42,arc))
 var yielding=clearance and crossing.is_finite() and test_point.distance_to(crossing)<134.
 if clearance:
  # A 4 s braking lookahead plus intermediate samples prevent skipping a
  # narrow reserved cell. Re-open as soon as the aircraft clears the runway.
  if crossing.y<100.:
   for lead_s in [1.,2.,3.,4.]:
    if conflicts(route.sample_baked(fposmod(164.+(taxi_clock+lead_s)*7.42,arc))):yielding=true
 traffic_hold=move_toward(traffic_hold,1. if yielding else .0,delta*.55)
 taxi_clock+=delta*(1.-traffic_hold)
 var q=fposmod(164.+taxi_clock*7.42,arc)
 var pp=route.sample_baked(q,false)
 var front=route.sample_baked(fposmod(q+16.,arc),true)
 var back=route.sample_baked(fposmod(q-9.,arc),true)
 var heading=(front-back).normalized()
 var dir=atan2(-heading.x,-heading.z)
 place(jets[2],pp,dir,.0,26.2,.0)
 imprint(2,pp,cam,dir,.0)

 tick0+=1
 if not force and tick0%9!=0 and last_camera.distance_squared_to(cam)<92.:return
 last_camera=cam
 for item in planes:
  var m=item[0]
  var r=cam.distance_to(m.position+m.basis.z*31.)
  var lod=0 if r<183. else 1 if r<532. else 2
  if lod!=item[2]:
   m.mesh=bank.model(item[1]+"_"+str(lod))
   if m.has_meta("visor"):
    m.get_meta("visor").visible=lod==0
    m.set_instance_shader_parameter("open_glass",1. if lod==0 else .0)
   item[2]=lod
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if r<413. else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Distances are in metres. Radius exceeds the wheelbase of a 12 m bus.
func service_pose(i:int,seconds:float)->Transform3D:
 const WEST=55.
 const EAST=578.
 const LINE=EAST-WEST
 const R=9.862
 const HALF=LINE+PI*R
 var z0=(-1.171 if i%2==0 else 72.465)
 var arc=fposmod(seconds*4.96+float(i/2)*2.*HALF/9.+(45. if i%2==0 else 207.),2.*HALF)
 var axis=1. if arc<HALF else -1.
 var q=fposmod(arc,HALF)
 var p=Vector3((WEST+EAST)*.5,-.056,z0)
 var yaw=axis*PI*.5
 if q<LINE:
  var dist=minf(q,LINE-q)
  var w=clampf(dist/34.,.0,1.)
  var lateral=lerpf(R,2.033,smoothstep(.0,1.,w))
  var slope=(2.033-R)*6.*w*(1.-w)/34.*(1. if q<LINE*.5 else -1.)
  p.x+=axis*(q-LINE*.5)
  p.z+=axis*lateral
  yaw-=atan(slope)
 else:
  var ang=(q-LINE)/R
  p.x+=axis*(LINE*.5+sin(ang)*R)
  p.z+=axis*cos(ang)*R
  yaw+=ang
 return Transform3D(Basis(Vector3.UP,yaw),p)

static func paint(code):
 return {"CX":0,"JL":1,"NH":11,"BA":2,"CA":3,"MU":4,"QF":5,"AY":6,"CI":8,"SQ":10,"JX":9}.get(code,20+OPERATORS.find(code))

# Curated livery layers. A source checkout reads the raw PNG via FileAccess;
# an exported PCK exposes the imported lossless Texture2D instead (the .png
# source itself is not packed once Godot has an .import descriptor). Try both
# before giving up so editor previews and the shipped package look identical.
static func livery_image(folder:String,code:String)->Image:
 var path="res://art/"+folder+"/"+code+".png"
 if FileAccess.file_exists(path):
  var data=FileAccess.get_file_as_bytes(path)
  if not data.is_empty():
   var img=Image.new()
   if img.load_png_from_buffer(data)==OK:return img
 if ResourceLoader.exists(path):
  var tex=load(path)
  if tex is Texture2D:
   var ti:Image=tex.get_image()
   if ti!=null and not ti.is_empty():
    if ti.is_compressed():ti.decompress()
    ti.convert(Image.FORMAT_RGBA8)
    return ti
 return null

static func paint_atlas(lib):
 if not lib.mats.aero.get_shader_parameter("operating_logos"):
  for brand in ["CI","BR"]:
   lib.mats.aero.set_shader_parameter("word_"+brand.to_lower(),load("res://art/checkin/"+brand+".png"))
  var insert=Image.new()
  if insert.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/seat_insert.hkd"))==OK:
   insert.generate_mipmaps()
   lib.mats.upholstery.set_shader_parameter("inserts",ImageTexture.create_from_image(insert))
  var covers=Image.new()
  if covers.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/covers.hkd"))==OK:
   covers.generate_mipmaps()
   lib.mats.upholstery.set_shader_parameter("cover",ImageTexture.create_from_image(covers))
  var sheet=Image.new()
  if sheet.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/festival.hkd"))==OK:
   sheet.generate_mipmaps()
   var ink=ImageTexture.create_from_image(sheet)
   for key in ["aero","aero_nb"]:
    if lib.mats.has(key):lib.mats[key].set_shader_parameter("festival_ink",ink)
  var fins=Image.create(2048,2048,false,Image.FORMAT_RGBA8)
  var atlas=Image.create(6144,1536,false,Image.FORMAT_RGBA8)
  for i in OPERATORS.size():
   var code=OPERATORS[i]
   var config=PAINTS[code]
   var extra:Dictionary=config[4] if config.size()>4 else {}
   var icon=load("res://art/checkin/"+code+".png").get_image()
   if icon.is_compressed():icon.decompress()
   icon.convert(Image.FORMAT_RGBA8)
   var tile=Vector2i(i%8,i/8)*256
   var decal:Image=livery_image("livery_tails",code)
   if decal!=null and not decal.is_empty():
    decal.convert(Image.FORMAT_RGBA8)
    decal.resize(244,240,Image.INTERPOLATE_LANCZOS)
    fins.blit_rect(decal,Rect2i(Vector2i.ZERO,decal.get_size()),tile+Vector2i(6,10))
   else:
    decal=icon.duplicate()
    if config[3]!="mark":
     decal=Image.new()
     # Raw vector data travels as .hkd because Godot imports .svg as a texture.
     var svg=FileAccess.get_file_as_string("res://art/fleet910_raw/"+code+".svg.hkd")
     if svg.find("17.36 2.618")!=-1 or svg.find("17.605 2.566")!=-1:
      var p0=svg.find("<path")
      var p1=svg.find("/>",p0)
      if p0!=-1 and p1!=-1: svg=svg.substr(0,p0)+svg.substr(p1+2)
     # 7C/TR raw STARLUX files were removed during the livery audit; fall back
     # cleanly instead of passing an empty buffer to the SVG decoder.
     if svg.is_empty() or decal.load_svg_from_string(svg,10.)!=OK:decal=icon.duplicate()
    else:
     var crop={"FM":[.78,1.],"GJ":[0.,.29],"HB":[0.,.17],"HX":[0.,.21],"OM":[0.,.44],"OQ":[0.,.27],"SU":[.67,1.],"YP":[0.,.106],"TR":[.25,.75],"AK":[.11,.89]}.get(code,[0.,1.])
     decal=icon.get_region(Rect2i(int(crop[0]*icon.get_width()),0,maxi(1,int((crop[1]-crop[0])*icon.get_width())),icon.get_height()))
    decal.convert(Image.FORMAT_RGBA8)
    var area=decal.get_used_rect()
    if area.has_area():decal=decal.get_region(area)
    var scale1=200./maxi(decal.get_height(),decal.get_width())
    decal.resize(maxi(1,int(decal.get_width()*scale1)),maxi(1,int(decal.get_height()*scale1)),Image.INTERPOLATE_LANCZOS)
    fins.blit_rect(decal,Rect2i(Vector2i.ZERO,decal.get_size()),tile+Vector2i(128-decal.get_width()/2,130-decal.get_height()/2))
   fins.fill_rect(Rect2i(tile,Vector2i(6,6)),Color(config[0]))
   fins.fill_rect(Rect2i(tile+Vector2i(8,0),Vector2i(6,6)),Color(config[1]))
   fins.fill_rect(Rect2i(tile+Vector2i(16,0),Vector2i(6,6)),Color(.0,.0,.0,config[2]/255.))
   fins.fill_rect(Rect2i(tile+Vector2i(24,0),Vector2i(6,6)),Color(.0,.0,.0,1. if config[3]=="tail" else .0))
   if extra.has("wing"):
    var wc=Color(extra["wing"])
    fins.fill_rect(Rect2i(tile+Vector2i(32,0),Vector2i(6,6)),Color(wc.r,wc.g,wc.b,1.))
   if extra.has("eng"):
    var ec=Color(extra["eng"])
    fins.fill_rect(Rect2i(tile+Vector2i(40,0),Vector2i(6,6)),Color(ec.r,ec.g,ec.b,1.))
   if extra.has("tmode"):
    var tmode=float(extra["tmode"])
    var nomir=1. if extra.get("nomir",false) else 0.
    var tscale=clampf((float(extra.get("tscale",0.85))-0.55)/0.70,0.,1.)
    fins.fill_rect(Rect2i(tile+Vector2i(48,0),Vector2i(6,6)),Color(tmode,nomir,tscale,1.))
   if extra.has("tspan"):
    var sr=clampf(float(extra["tspan"])/36.,0.,1.)
    var sg=clampf(float(extra.get("tz",8.))/24.,0.,1.)
    var sb=clampf((float(extra.get("tarc",2.045))-1.)/1.6,0.,1.)
    var sa=clampf((float(extra.get("th",2.41))-1.4)/3.4,0.03,1.)
    fins.fill_rect(Rect2i(tile+Vector2i(56,0),Vector2i(6,6)),Color(sr,sg,sb,sa))
   var title_img:Image
   if code=="CZ":
    # Keep the vector lettering separate from the check-in logo.
    title_img=Image.new()
    var svg=FileAccess.get_file_as_string("res://art/livery_titles/CZ_wordmark.svg.hkd")
    if title_img.load_svg_from_string(svg,2.)!=OK:title_img=null
   else:title_img=livery_image("livery_titles",code)
   if title_img!=null and not title_img.is_empty():
    title_img.convert(Image.FORMAT_RGBA8)
    title_img.resize(752,180,Image.INTERPOLATE_LANCZOS)
    atlas.blit_rect(title_img,Rect2i(Vector2i.ZERO,title_img.get_size()),Vector2i(768*(i%8)+8,192*(i/8)+6))
   else:
    var scale0=minf(744./icon.get_width(),180./icon.get_height())
    icon.resize(maxi(1,int(icon.get_width()*scale0)),maxi(1,int(icon.get_height()*scale0)),Image.INTERPOLATE_LANCZOS)
    atlas.blit_rect(icon,Rect2i(Vector2i.ZERO,icon.get_size()),Vector2i(768*(i%8)+384-icon.get_width()/2,192*(i/8)+96-icon.get_height()/2))
  fins.generate_mipmaps()
  lib.mats.aero.set_shader_parameter("fleet_fins",ImageTexture.create_from_image(fins))
  for key in ["EK_calligraphy","EK_arabic"]:
   var motif=livery_image("fleet910_raw",key)
   if motif!=null:
    motif.generate_mipmaps()
    lib.mats.aero.set_shader_parameter(key,ImageTexture.create_from_image(motif))
  atlas.generate_mipmaps()
  lib.mats.aero.set_shader_parameter("operating_logos",ImageTexture.create_from_image(atlas))
  # Narrowbody family shader (A320neo/A321neo) reads the same runtime atlases;
  # its carrier ids resolve curated paint() codes back to the OPERATORS slot.
  if lib.mats.has("aero_nb"):
   for atlas_key in ["fleet_fins","operating_logos"]:
    var atlas_tex=lib.mats.aero.get_shader_parameter(atlas_key)
    if atlas_tex!=null:lib.mats.aero_nb.set_shader_parameter(atlas_key,atlas_tex)

static func prepare_jumbos(lib):
 var west=lib.mats.west_airframe
 if west.get_shader_parameter("heritage"):
  return [west.get_shader_parameter("alliance")!=null,west.get_shader_parameter("mahan")!=null]
 for k in ["ca_titles","airchina","tails","pacific","operating_logos","fleet_fins","EK_arabic","EK_calligraphy","emblems"]:
  west.set_shader_parameter(k,lib.mats.aero.get_shader_parameter(k))
 var alliance=Image.new()
 var alliance_path="res://art/livery_titles/alliance.svg.hkd"
 var has_alliance=FileAccess.file_exists(alliance_path) and alliance.load_svg_from_string(FileAccess.get_file_as_string(alliance_path),24.)==OK
 if has_alliance:
  alliance.generate_mipmaps()
  west.set_shader_parameter("alliance",ImageTexture.create_from_image(alliance))
 var mahan=Image.new()
 var mahan_path="res://art/livery_titles/mahan.png.hkd"
 var has_mahan=FileAccess.file_exists(mahan_path) and mahan.load_png_from_buffer(FileAccess.get_file_as_bytes(mahan_path))==OK
 if has_mahan:
  mahan.resize(1929,657,Image.INTERPOLATE_LANCZOS)
  mahan.generate_mipmaps()
  west.set_shader_parameter("mahan",ImageTexture.create_from_image(mahan))
 var ocean=Image.new()
 if ocean.load_svg_from_string(FileAccess.get_file_as_string("res://art/livery_titles/ocean.svg.hkd"))==OK:
  ocean.generate_mipmaps()
  west.set_shader_parameter("ocean",ImageTexture.create_from_image(ocean))
 var lettering=Image.new()
 var data=FileAccess.get_file_as_string("res://art/livery_titles/heritage.svg.hkd")
 if lettering.load_svg_from_string(data,1.)==OK:
  lettering.generate_mipmaps()
  west.set_shader_parameter("heritage",ImageTexture.create_from_image(lettering))
 var jumbo=Image.new()
 if jumbo.load_svg_from_string(FileAccess.get_file_as_string("res://art/livery_titles/kai_jumbo.svg.hkd"))==OK:
  jumbo.generate_mipmaps()
  west.set_shader_parameter("kai_jumbo",ImageTexture.create_from_image(jumbo))
 var sheet=Image.new()
 if sheet.load_svg_from_string(FileAccess.get_file_as_string("res://art/livery_titles/kai.svg.hkd"))==OK:
  sheet.generate_mipmaps()
  var atlas=ImageTexture.create_from_image(sheet)
  for m in [lib.mats.aero,lib.mats.aero_nb]:
   m.set_shader_parameter("kai_sheet",atlas)
   m.set_shader_parameter("kai_heritage",lib.mats.west_airframe.get_shader_parameter("heritage"))
   m.set_shader_parameter("kai_brush",lib.mats.aero.get_shader_parameter("tails"))
  lib.mats.west_airframe.set_shader_parameter("kai_sheet",atlas)
 return [has_alliance,has_mahan]
