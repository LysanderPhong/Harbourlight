extends Node3D
## HKIA T2 • metres, front +Z. Call build on the main thread.
## Shared ArrayMesh per variant. Treat the cached surfaces as immutable.

const SHELL = 0
const METAL = 1
const DISPLAY = 2
const GLASS = 3
const IVORY = Color("eeede7")
const PEARL = Color("d4dade")
const STEEL = Color("aab9c3")
const GOLD = Color("cdbba1")
const ALLOY = Color("647680")
const RUBBER = Color("222b33")
const BLACK = Color("101c26")
const INK = Color("122e4c")
const BLUE = Color("2476ac")
const ICE = Color("8aeaff")
const MINT = Color("59ffbf")
const AMBER = Color("ffb54c")
const RED = Color("db3e39")
const CLEAR = Color("85dce94c")
const SIDE = Basis(Vector3.UP, PI / 2)
const FLAT = Basis(Vector3.RIGHT, -PI / 2)
static var _models:Dictionary = {}
var _part:MeshInstance3D
var _buffers:Array[Batch] = []
var _frame := Transform3D.IDENTITY

func build(kind:String):
 if kind != "bag" and kind != "security":
  push_error("T2 equipment expects bag or security")
  return
 if not _models.has(kind):
  for i in 4:
   _buffers.append(Batch.new())
  if kind == "bag":
   _bag()
  else:
   _security()
  var model := ArrayMesh.new()
  for i in 4:
   _buffers[i].commit(model, i)
  _models[kind] = model
  _buffers.clear()
 if not is_instance_valid(_part):
  _part = MeshInstance3D.new()
  _part.name = "T2Equipment"
  _part.layers = 2
  add_child(_part)
 _part.mesh = _models[kind]

class Batch:
 var points := PackedVector3Array()
 var normals := PackedVector3Array()
 var colors := PackedColorArray()
 var indices := PackedInt32Array()

 func vertex(p:Vector3,n:Vector3,c:Color):
  points.append(p)
  normals.append(n)
  colors.append(c)

 # Arguments are CCW seen from outside. Godot wants clockwise triangles.
 func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color):
  var normal := (b-a).cross(c-a).normalized()
  var k := points.size()
  for p in [a,b,c,d]:
   vertex(p,normal,tint)
  link(k,k+1,k+2,k+3)

 func link(a:int,b:int,c:int,d:int):
  indices.append_array(PackedInt32Array([a,c,b,a,d,c]))

 func commit(mesh:ArrayMesh,slot:int):
  var data := []
  data.resize(Mesh.ARRAY_MAX)
  data[Mesh.ARRAY_VERTEX] = points
  data[Mesh.ARRAY_NORMAL] = normals
  data[Mesh.ARRAY_COLOR] = colors
  data[Mesh.ARRAY_INDEX] = indices
  var material := StandardMaterial3D.new()
  material.vertex_color_use_as_albedo = true
  material.vertex_color_is_srgb = true
  material.roughness = .42
  if slot == METAL:
   material.metallic = .65
   material.roughness = .29
  elif slot == DISPLAY:
   material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
  elif slot == GLASS:
   material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
   material.cull_mode = BaseMaterial3D.CULL_DISABLED
   material.roughness = .12
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
  mesh.surface_set_material(mesh.get_surface_count()-1,material)

# Local XY outline, counterclockwise from the upper right.
func _outline(w:float,h:float,r:float,steps:int=3) -> PackedVector3Array:
 var ring := PackedVector3Array()
 var dx := w*.5-r
 var dy := h*.5-r
 for i in 4:
  var corner := Vector3(dx if i==0 or i==3 else -dx,dy if i<2 else -dy,0)
  for j in steps+1:
   var a := (i+float(j)/steps)*PI*.5
   var p := corner + Vector3(cos(a),sin(a),0)*r
   if ring.is_empty() or (p.distance_squared_to(ring[-1])>1e-10 and p.distance_squared_to(ring[0])>1e-10):
    ring.append(p)
 return ring

# Rounded extrusion. Independent cap normals and an indexed, smooth perimeter.
func _p(x:float,y:float,z:float,w:float,h:float,d:float,c:Color,slot:int=SHELL,r:float=0.,rot:Basis=Basis.IDENTITY):
 var batch:Batch = _buffers[slot]
 var xf := _frame * Transform3D(rot,Vector3(x,y,z))
 var u := xf.basis.x*w*.5
 var v := xf.basis.y*h*.5
 var t := xf.basis.z*d*.5
 var p := xf.origin
 if r<=0.:
  for axis in [[u,v,t],[v,t,u],[t,u,v]]:
   var a:Vector3 = axis[0]
   var b:Vector3 = axis[1]
   var f:Vector3 = axis[2]
   batch.quad(p+f-a-b,p+f+a-b,p+f+a+b,p+f-a+b,c)
   batch.quad(p-f-a+b,p-f+a+b,p-f+a-b,p-f-a-b,c)
  return
 r = minf(r,minf(w,h)*.5)
 var ring := _outline(w,h,r)
 var start := batch.points.size()
 var dx := w*.5-r
 var dy := h*.5-r
 for q in ring:
  var n := xf.basis*(q-Vector3(clampf(q.x,-dx,dx),clampf(q.y,-dy,dy),0)).normalized()
  var a := xf*q
  batch.vertex(a+t,xf.basis.z,c)
  batch.vertex(a-t,-xf.basis.z,c)
  batch.vertex(a+t,n,c)
  batch.vertex(a-t,n,c)
 for i in ring.size():
  var k := start+4*i
  var j := start+4*((i+1)%ring.size())
  batch.link(k+3,j+3,j+2,k+2)
  if i>0 and i<ring.size()-1:
   batch.indices.append_array(PackedInt32Array([start,j,k,start+1,k+1,j+1]))

func _pane(x:float,y:float,z:float,w:float,h:float,rot:Basis=Basis.IDENTITY,tint:Color=CLEAR):
 var p := Vector3(x,y,z)
 var u := rot.x*w*.5
 var v := rot.y*h*.5
 _buffers[GLASS].quad(p-u-v,p+u-v,p+u+v,p-u+v,tint)

func _roller(x:float,y:float,z:float,length:float,diam:float,cap:bool=false):
 # The deck and side rails conceal the underside and axle ends.
 var batch:Batch = _buffers[METAL]
 var k := batch.points.size()
 var axis := Vector3.RIGHT*length*.5
 for i in 9:
  var angle := (i-4)*PI*.165
  var n := Vector3(0,cos(angle),sin(angle))
  var p := Vector3(x,y,z)+n*diam*.5
  batch.vertex(p-axis,n,STEEL)
  batch.vertex(p+axis,n,STEEL)
  if i>0:
   batch.link(k-2,k,k+1,k-1)
  k+=2
 if cap:
  var start := batch.points.size()
  for i in 9:
   batch.vertex(batch.points[start-18+2*i],Vector3.LEFT,ALLOY)
   if i>=2:
    batch.indices.append_array(PackedInt32Array([start,start+i-1,start+i]))

func _stroke(a:Vector2,b:Vector2,z:float,weight:float,c:Color):
 var m := (a+b)*.5
 _p(m.x,m.y,z,a.distance_to(b)+weight*.36,weight,.001,c,DISPLAY,0.,Basis(Vector3.BACK,(b-a).angle()))

func _arrow(x:float,y:float,z:float,s:float,angle:float,c:Color):
 var origin := Vector2(x,y)
 var end := origin+Vector2(0,.45*s).rotated(angle)
 for a in [Vector2(0,-.5),Vector2(-.37,.07),Vector2(.37,.07)]:
  _stroke(origin+(a*s).rotated(angle),end,z,s*.13,c)

func _case_icon(x:float,y:float,z:float,s:float,c:Color,dark:Color):
 _p(x,y+.46*s,z,.36*s,.22*s,.002,c,DISPLAY,.045*s)
 _p(x,y+.45*s,z+.002,.23*s,.12*s,.001,dark,DISPLAY)
 _p(x,y,z+.003,.96*s,.76*s,.002,c,DISPLAY,.1*s)
 for side in [-1.,1.]:
  _p(x+side*.307*s,y,z+.005,.032*s,.76*s,.001,dark,DISPLAY)
 _arrow(x,y,z+.006,s*.55,PI,dark)

func _camera(x:float,y:float,z:float):
 _p(x,y,z,.117,.032,.009,BLACK,SHELL,.016)
 _p(x,y,z+.006,.024,.024,.005,ALLOY,METAL,.012)
 _p(x,y,z+.01,.016,.016,.004,INK,DISPLAY,.008)
 _p(x-.003,y+.003,z+.013,.005,.005,.002,ICE,DISPLAY,.0025)
 _p(x+.037,y,z+.006,.006,.006,.004,MINT,DISPLAY,.003)

func _stop(x:float,y:float,z:float):
 _p(x,y,z,.086,.086,.014,AMBER,SHELL,.043)
 _p(x,y,z+.011,.048,.048,.022,RUBBER,SHELL,.024)
 _p(x,y,z+.029,.061,.061,.026,RED,SHELL,.03)


func _bag():
 # Ultra-low weigh deck, with an exposed roller bed after the optical gate.
 _p(.25,.059,0,1.26,.118,2.88,ALLOY,METAL,.025)
 _p(.25,.122,0,1.22,.06,2.83,BLACK)
 _p(.19,.156,.427,1.02,.042,1.842,RUBBER)
 for i in 11:
  _roller(.19,.15,-.535-i*.081,1.023,.069)
 _roller(.19,.144,1.376,1.026,.068)
 for x in [-.34,.72]:
  _p(x,.146,0,.038,.075,2.8,STEEL,METAL,.008)
  _p(x,.185,.41,.013,.003,1.88,PEARL)
 for z in [-.46,.12,1.19]:
  _p(.19,.178,z,1.006,.002,.012,ALLOY)
 for x in [-.255,.635]:
  for z in [.18,1.13]:
   _p(x,.18,z,.065,.003,.014,AMBER)
   _p(x+(.026 if x<0 else -.026),.18,z+(.027 if z<1 else -.027),.013,.003,.068,AMBER)
 _frame = Transform3D(FLAT,Vector3(.19,.18,.66))
 _case_icon(0,0,0,.31,ALLOY,RUBBER)
 _frame = Transform3D.IDENTITY
 # Cantilevered touch console and tag printer.
 _p(-.615,.05,.351,.482,.1,1.45,ALLOY,METAL,.018)
 _p(-.615,.525,.29,.448,.92,1.352,STEEL,METAL,.054)
 _p(-.615,.507,.989,.416,.88,.062,PEARL,SHELL,.05)
 _p(-.615,.817,1.026,.349,.168,.049,ALLOY,METAL,.024)
 _p(-.615,.845,1.054,.275,.029,.011,BLACK,SHELL,.01)
 _p(-.615,.839,1.099,.187,.003,.088,IVORY,SHELL,0.,Basis(Vector3.RIGHT,.25))
 for i in 14:
  _p(-.677+i*.006,.831,1.134,.002 if i%3 else .004,.002,.017,BLACK,SHELL,0.,Basis(Vector3.RIGHT,.25))
 _p(-.615,.767,1.055,.116,.006,.01,MINT,DISPLAY)
 for i in 6:
  _p(-.615,.193+i*.022,1.022,.237,.008,.006,ALLOY,METAL)
 _p(-.411,.53,1.004,.027,.83,.032,BLACK)
 for i in 28:
  _p(-.41,.18+i*.026,1.022,.017,.016,.008,ICE,DISPLAY)
 _p(-.565,.991,.349,.614,.103,1.53,ALLOY,METAL,.031)
 _p(-.565,1.046,.37,.63,.034,1.584,IVORY,SHELL,.014)
 _p(-.565,1.017,1.127,.573,.018,.032,ICE,DISPLAY)
 _p(-.565,1.184,.321,.59,.28,1.153,RUBBER,SHELL,.045)
 for side in [-1.,1.]:
  var x:float = -.565+side*.296
  _p(x,1.179,.32,.922,.167,.008,ALLOY,METAL,.033,SIDE)
  for j in 7:
   _p(x+side*.005,1.182,.053+.033*j,.007,.089,.014,RUBBER)
  _p(x+side*.006,1.172,.565,.008,.01,.253,ICE,DISPLAY)
 _frame = Transform3D(Basis(Vector3.RIGHT,-.47),Vector3(-.561,1.244,.993))
 _p(0,0,0,.638,.437,.085,BLACK,SHELL,.036)
 _p(0,0,.043,.61,.407,.009,RUBBER,SHELL,.023)
 _p(0,-.014,.051,.551,.321,.008,INK,DISPLAY,.009)
 _camera(0,.175,.049)
 _p(0,.104,.056,.55,.066,.002,BLUE,DISPLAY)
 for i in 3:
  _p(-.061+i*.061,.104,.059,.019,.019,.002,MINT if i==0 else ICE,DISPLAY,.01)
  if i<2:_p(-.03+i*.061,.104,.059,.039,.003,.002,ICE,DISPLAY)
 _case_icon(-.127,-.052,.06,.157,IVORY,INK)
 _p(.112,-.056,.059,.167,.119,.004,MINT,DISPLAY,.024)
 _arrow(.112,-.056,.064,.075,-PI*.5,INK)
 _frame = Transform3D.IDENTITY
 # A continuous black optical crossbar ties the two uprights together.
 for x in [-.387,.781]:
  _p(x,.764,-.578,.157,1.302,.488,STEEL,METAL,.048)
  _p(x,.715,-.32,.149,1.129,.041,BLACK,SHELL,.027)
  _p(x,.762,-.296,.023,.989,.011,ICE,DISPLAY,.009)
  var edge:float = x+(.081 if x<0 else -.081)
  _p(edge,.731,-.57,.012,1.037,.155,RUBBER)
  _p(edge+(.008 if x<0 else -.008),.731,-.57,.007,.958,.018,ICE,DISPLAY)
 _p(-.005,1.365,-.557,1.75,.209,.568,BLACK,SHELL,.058)
 _p(-.005,1.468,-.557,1.75,.036,.574,STEEL,METAL,.015)
 _p(.193,1.262,-.537,.976,.014,.221,ICE,DISPLAY)
 _p(.193,1.289,-.27,1.003,.014,.012,STEEL,METAL)
 _camera(.193,1.384,-.266)
 _p(.576,1.387,-.268,.112,.022,.014,MINT,DISPLAY,.01)
 _wing()
 _pane(.771,.507,.547,1.657,.659,SIDE)
 _p(-.358,.284,1.42,.021,.295,.027,STEEL,METAL,.008)
 _pane(.19,.288,1.421,1.107,.274)
 _p(.19,.425,1.421,1.11,.01,.012,STEEL,METAL)
 _p(.19,.153,1.421,1.116,.024,.02,ICE,DISPLAY)
 _p(.765,.464,1.385,.188,.763,.055,INK,SHELL,.035)
 _case_icon(.765,.619,1.419,.165,ICE,INK)
 _p(.765,.234,1.419,.126,.019,.008,MINT,DISPLAY,.009)

func _wing():
 # Swept white wing with a constant-thickness illuminated underside.
 var path := [Vector2(-.29,1.29),Vector2(-.1,1.278),Vector2(.04,1.247),Vector2(.19,1.18),Vector2(.54,1.003),Vector2(.685,.951),Vector2(.82,.928),Vector2(1.319,.928),Vector2(1.39,.928),Vector2(1.428,.928)]
 for j in 3:
  var c:Color = [IVORY,ICE,RUBBER][j]
  var slot:int = [SHELL,DISPLAY,SHELL][j]
  var batch:Batch = _buffers[slot]
  var last:Array = []
  for i in path.size():
   var width:float = [.121,.112,.099][j]
   if i==8:width-=.012
   if i==9:width-=.046
   var x := .758
   var y:float = path[i].y-[0.,.044,.063][j]
   var dy:float = [.044,.019,.038][j]
   var z:float = path[i].x
   var row := [Vector3(x-width,y,z),Vector3(x+width,y,z),Vector3(x+width,y-dy,z),Vector3(x-width,y-dy,z)]
   if i==0:
    batch.quad(row[0],row[1],row[2],row[3],c)
   else:
    for k in 4:
     var n := (k+1)%4
     batch.quad(last[k],row[k],row[n],last[n],c)
   last=row
  batch.quad(last[3],last[2],last[1],last[0],c)


func _security():
 # At least 1.25 m clear between the side panels. The scanner sits beside a
 # narrower section of the conveyor, ahead of the CT cabinet.
 _portal()
 _p(-1.36025,.08,.22,1.0265,.16,.135,STEEL,METAL,.022)
 _pane(-1.351,.979,.22,.985,1.658)
 _p(-1.83625,.912,.22,.0745,1.824,.078,ALLOY,METAL,.022)
 _p(-1.35625,1.815,.22,1.0345,.029,.045,STEEL,METAL,.013)
 for y in [1.015,1.07]:
  _p(-1.335,y,.222,.925,.024,.004,IVORY)
 # Exposed return rack and stainless upper deck.
 _p(1.375,.052,0,.92,.104,7.80,ALLOY,METAL,.023)
 _p(1.375,.208,0,.97,.271,7.84,IVORY,SHELL,.038)
 _p(1.375,.49,-1.542,.967,.382,4.753,IVORY)
 _p(1.375,.509,3.845,.97,.337,.146,IVORY)
 _p(1.804,.509,2.302,.108,.337,2.947,PEARL)
 _p(1.375,.344,2.31,.922,.035,2.918,RUBBER)
 for i in 32:
  var z := .888+i*.091
  _roller(1.358,.38,z,.891,.076,true)
 for z in [1.34,3.282]:
  _tray(1.353,.418,z)
 for z in [1.337,2.31,3.283]:
  _p(.888,.227,z,.294,.068,.014,ALLOY,METAL,.033,SIDE)
  _p(.878,.227,z,.257,.043,.012,MINT if z<3 else AMBER,DISPLAY,.021,SIDE)
 _p(1.375,.723,0,.968,.101,7.852,STEEL,METAL,.018)
 _p(1.375,.778,0,.935,.027,7.81,BLACK)
 for x in [.917,1.833]:
  _p(x,.813,0,.052,.095,7.834,STEEL,METAL,.012)
  _p(x,.862,0,.036,.006,7.815,PEARL)
 for end in [-1.,1.]:
  _p(1.375,.817,end*3.89,.898,.086,.052,STEEL,METAL,.018)
  _p(1.375,.613,end*3.921,.283,.063,.011,ALLOY,METAL,.029)
  _p(1.375,.613,end*3.929,.245,.038,.009,MINT,DISPLAY,.018)
 for i in 81:
  var z := 3.8-i*.095
  if z>-.498 or z< -2.39:
   _roller(1.375,.827,z,.86,.075)
 _p(1.375,.816,-1.433,.854,.094,1.945,RUBBER)
 for z in [3.235,1.725,-3.211]:
  _tray(1.375,.865,z)
 _ct()
 # Split glass side guards leave the loading and collection positions open.
 for x in [.935,1.815]:
  for z in [-2.804,-.031]:
   _pane(x,1.129,z,.81,.54,SIDE)
   _p(x,1.399,z,.013,.014,.811,STEEL,METAL)
   for dz in [-.32,.32]:
    _p(x,.89,z+dz,.043,.086,.067,ALLOY,METAL,.009)
 _p(1.735,1.317,2.457,.043,.91,.081,ALLOY,METAL,.014)
 _frame = Transform3D(Basis(Vector3.UP,-.72)*Basis(Vector3.RIGHT,-.16),Vector3(1.663,1.627,2.497))
 _p(0,0,0,.431,.314,.045,RUBBER,SHELL,.023)
 _p(0,0,.024,.388,.274,.008,INK,DISPLAY,.009)
 _case_icon(-.075,.004,.029,.146,ICE,INK)
 _arrow(.093,.005,.031,.115,0.,MINT)
 _frame = Transform3D.IDENTITY

func _portal():
 for s in [-1.,1.]:
  var x:float = .751*s
  _p(x,1.23,.23,.215,2.46,1.067,IVORY,SHELL,.044)
  _p(x,1.214,.774,.218,2.428,.093,GOLD,METAL,.033)
  _p(x,1.214,-.315,.218,2.428,.093,GOLD,METAL,.033)
  _p(x,.041,.23,.221,.082,1.147,ALLOY,METAL)
  for z in [.823,-.364]:
   _p(.663*s,1.164,z,.019,2.328,.009,MINT,DISPLAY,.008)
  _p(.643*s,1.162,.23,.005,2.204,.931,Color("e9f6ff"),DISPLAY)
  _frame = Transform3D(Basis(Vector3.UP,-s*PI*.5),Vector3(.639*s,1.134,.233))
  _person(0,0,1.758,Color("92acbd"),Color("e9f6ff"))
  _frame = Transform3D.IDENTITY
 _p(0,2.419,.23,1.716,.188,1.065,IVORY,SHELL,.089)
 _p(0,2.323,.23,1.278,.017,.974,Color.WHITE,DISPLAY)
 for z in [.775,-.315]:
  _p(0,2.408,z,1.718,.214,.098,GOLD,METAL,.084)
  _p(0,2.327,z+(.052 if z>0 else -.052),1.338,.021,.008,MINT,DISPLAY,.009)
 _p(0,2.406,.834,.369,.09,.024,BLACK,SHELL,.044)
 for x in [-.086,0.,.086]:
  _p(x,2.407,.849,.042,.042,.012,ALLOY,METAL,.021)
  _p(x,2.407,.857,.024,.024,.005,INK,DISPLAY,.012)
 _p(-.747,1.68,.831,.149,.282,.035,BLACK,SHELL,.029)
 _frame = Transform3D(Basis.IDENTITY,Vector3(-.747,1.68,.85))
 _arrow(0,0,.002,.146,0.,MINT)
 _frame = Transform3D.IDENTITY
 _p(.794,1.496,.851,.303,.479,.067,BLACK,SHELL,.022)
 _p(.794,1.496,.887,.27,.439,.008,Color("cbe5fc"),DISPLAY,.007)
 for i in 2:
  var px := .729+i*.131
  _p(px,1.56,.894,.12,.265,.004,BLUE,DISPLAY,.006)
  _frame = Transform3D(Basis.IDENTITY,Vector3(px,1.559,.898))
  _person(0,0,.219,IVORY,BLUE)
  _frame = Transform3D.IDENTITY
  _p(px,1.345,.895,.09,.061,.004,MINT if i==0 else STEEL,DISPLAY,.009)
 _stroke(Vector2(.706,1.345),Vector2(.722,1.329),.899,.007,INK)
 _stroke(Vector2(.722,1.329),Vector2(.751,1.36),.899,.007,INK)
 for sign_x in [-1.,1.]:
  _stroke(Vector2(.86-.014*sign_x,1.331),Vector2(.86+.014*sign_x,1.359),.899,.007,INK)
 _stop(.75,1.067,.825)

func _person(x:float,y:float,s:float,c:Color,bg:Color):
 _p(x,y+s*.413,.002,s*.112,s*.147,.002,c,DISPLAY,s*.056)
 _p(x,y+s*.413,.004,s*.09,s*.125,.002,bg,DISPLAY,s*.045)
 for side in [-1.,1.]:
  var a := Vector2(x,y+s*.313)
  for q in [Vector2(.083,.283),Vector2(.158,.055),Vector2(.14,.027),Vector2(.079,.152),Vector2(.077,-.461),Vector2(.037,-.461),Vector2(0,-.063)]:
   var b := Vector2(x+q.x*s*side,y+q.y*s)
   _stroke(a,b,.003,s*.011,c)
   a=b

func _ct():
 # Two stepped bezels with strip curtains at both tunnel mouths.
 _p(1.255,.106,-1.45,1.182,.212,2.108,PEARL,SHELL,.052)
 _p(1.255,.479,-1.45,1.21,.61,2.097,IVORY,SHELL,.077)
 _p(1.255,1.658,-1.45,1.21,.384,1.875,IVORY,SHELL,.133)
 for x in [.791,1.802]:
  _p(x,1.141,-1.45,.279 if x<1 else .113,.854,1.878,IVORY,SHELL,.041)
 for s in [1.,-1.]:
  var z:float = -1.45+s*.945
  _p(1.255,1.671,z,1.209,.326,.128,GOLD,METAL,.118)
  _p(1.255,1.809,z+s*.07,.517,.035,.015,RED,DISPLAY,.017)
  _p(1.305,1.554,z+s*.061,1.106,.186,.103,GOLD,METAL,.081)
  for x in [.823,1.795]:
   _p(x,1.17,z+s*.06,.165 if x<1 else .126,.882,.103,GOLD,METAL,.039)
  _p(.823,1.286,z+s*.12,.077,.227,.017,BLACK,SHELL,.037)
  for i in 3:
   _p(.823,1.35-.064*i,z+s*.132,.039,.039,.013,[RED,AMBER,MINT][i],DISPLAY,.02)
  _p(1.316,1.168,z,.848,.606,.058,BLACK)
  for i in 12:
   _p(.928+i*.07,1.18,z+s*.038,.066,.568,.028,RUBBER,SHELL,.009)
  for x in [.941,1.673]:
   _p(x,1.559,z+s*.121,.097,.055,.017,AMBER,SHELL,.006)
   _p(x,1.559,z+s*.132,.049,.012,.006,BLACK)
 _p(.647,1.182,-1.45,1.464,.827,.013,PEARL,SHELL,.047,SIDE)
 _p(.638,1.182,-1.45,1.44,.803,.009,IVORY,SHELL,.04,SIDE)
 for i in 8:
  _p(.631,.91+.026*i,-1.85,.009,.012,.351,ALLOY)
 _p(.706,1.285,-.504,.114,.531,.152,IVORY,SHELL,.022)
 _stop(.708,1.414,-.426)
 # Removable service panels and ventilation on the aisle opposite the gate.
 _p(1.856,1.19,-1.45,1.694,.853,.008,ALLOY,METAL,.051,SIDE)
 for z in [-1.872,-1.028]:
  _p(1.861,1.19,z,.832,.838,.008,IVORY,SHELL,.048,SIDE)
  _p(1.867,1.423,z,.151,.031,.008,ALLOY,METAL,.012,SIDE)
  for i in 6:
   _p(1.866,.918+i*.026,z,.508,.01,.006,ALLOY,METAL,0.,SIDE)
 for z in [-3.166,-.04,.989,2.,3.122]:
  var span := 1.436 if z< -3. else (1.45 if z>3. else .995)
  _p(1.86,.397,z,span,.501,.008,PEARL,SHELL,.018,SIDE)
  _p(1.865,.397,z,span-.014,.488,.006,IVORY,SHELL,.017,SIDE)
  _p(1.87,.581,z,.116,.019,.007,ALLOY,METAL,.008,SIDE)

func _tray(x:float,y:float,z:float):
 # Hollow tapered bin. Follow the section along the entire rounded rim.
 var tint := Color("829dad")
 var batch:Batch = _buffers[SHELL]
 _p(x,y+.012,z,.653,.805,.024,tint,SHELL,.067,FLAT)
 var prev := PackedVector3Array()
 for spec in [[.648,.8,.007],[.707,.865,.126],[.731,.889,.13],[.731,.889,.152],[.678,.836,.152],[.61,.763,.023]]:
  var row := _outline(spec[0],spec[1],.067)
  for i in row.size():
   row[i] = Vector3(x,y+spec[2],z)+FLAT*row[i]
  if not prev.is_empty():
   for i in row.size():
    var j := (i+1)%row.size()
    batch.quad(prev[i],prev[j],row[j],row[i],tint)
  prev=row
 for side in [-1.,1.]:
  _p(x,y+.124,z+side*.44,.23,.045,.019,ALLOY,SHELL,.013)
  _p(x,y+.125,z+side*.452,.142,.022,.006,IVORY)
  _p(x+side*.356,y+.116,z,.024,.051,.228,PEARL)
 for i in 5:
  _p(x-.18+i*.09,y+.025,z,.012,.005,.59,Color("98afbe"))
