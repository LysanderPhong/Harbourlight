extends "res://scripts/interior.gd"
# East plaza portico, paired door banks and a swept steel/glass visor.
const TAG=623740603
const MAIN=Vector3(-406.06,.079,-996.715)
const YAW=1.745567
const CENTRES=[-5.08,.0,5.08]
const BLUE="0c2841"
const CORAL="e53943"
var pair_nodes=[]
var openings=[.0,.0,.0]
var glow=[]
var last_present=false
var clock=-1

func point(x:float,u:float):
 var bell=1.-pow(x/19.65,2.)
 return Vector3(x,4.91+7.72*bell+u*(.97-.54*bell)+sin(u*PI)*.577,.57+u*(3.68+3.84*bell))

func setup_front(bank):
 position=MAIN
 rotation.y=YAW
 preload("res://scripts/civic.gd").flags(self,Vector3(-14.3,.0,6.8),.0)
 finishes(bank)
 surface.set_shader_parameter("deck",.079)
 surface.set_shader_parameter("lights",Vector4(3.2,3.6,6.,.0))
 var enamel="e0e3de"
 # Inclined curtain wall, sloping canopy and long extruded arch fascia.
 for i in range(-16,17):
  var x=i*1.195
  var a=point(x,.0)
  var p=Vector3(x,.0,.475)
  var top=point(x,1.)
  if abs(i)>6:
   box(Vector3(x,a.y*.5,.481),Vector3(1.199,a.y,.114),"88b1bf",GLASS)
   beam(p,a,.111,.141,SILVER)
   beam(p+Vector3.FORWARD*.023,p+Vector3.UP*.83,.221,.193,"657379")
   for h in [1.131,3.32,4.646,6.39,8.21,10.2]:
    if h<a.y-.32:
     box(Vector3(x,h,.611),Vector3(1.226,.065,.096),CHARCOAL,METAL)
  else:
   var h=maxf(.2,a.y-4.81)
   box(Vector3(x,4.82+h*.5,.552),Vector3(1.194,h,.081),"6d94aa",GLASS)
   beam(Vector3(x,4.65,.568),a,.102,.16,"879298")
   for y in [6.75,8.723,10.72]:
    if y<a.y-.316:box(Vector3(x,y,.638),Vector3(1.206,.069,.105),CHARCOAL,METAL)
  if i==16:break
  var next=x+1.195
  var q=point(next,1.)
  beam(top,q,.901,.379,enamel,METAL)
  beam(top-Vector3.UP*.261,q-Vector3.UP*.261,.923,.139,"52636c")
  beam(top+Vector3(0.,-.342,.386),q+Vector3(0.,-.342,.386),.093,.053,"ffefd1",BASIC,2.31)
  beam(top+Vector3.UP*.233,q+Vector3.UP*.233,.872,.091,WHITE)
  for j in 5:
   var a0=point(x,j/5.)
   var a1=point(x,(j+1.)/5.)
   var b0=point(next,j/5.)
   var b1=point(next,(j+1.)/5.)
   var side=(b0-a0+b1-a1).normalized()
   var forward=(a1-a0+b1-b0).normalized()
   var up=forward.cross(side).normalized()
   var centre=(a0+a1+b0+b1)*.25
   var w=(a0.distance_to(b0)+a1.distance_to(b1))*.5
   var depth2=(a0.distance_to(a1)+b0.distance_to(b1))*.5
   part(0,centre,Vector3(w+.093,.065,depth2+.13),Basis(side,up,forward).orthonormalized(),"8baab7" if j in [1,2,3] else "bbc2be",GLASS if j in [1,2,3] else METAL,.0)
   beam(a0,b0,.093,.113,"657680")
   beam(a0-Vector3.UP*.053,a1-Vector3.UP*.053,.087 if i%2 else .168,.169 if i%2 else .294,enamel)
   if i%2==0:beam(a0-Vector3.UP*.218,a1-Vector3.UP*.218,.056,.045,PAPER,BASIC,1.244)
   if (i+j)%4==0:rod(a0,b1,.018,SILVER)
 # The tree-like supports flank the walking lanes.
 for side in [-1.,1.]:
  for at in [8.86,15.42]:
   var heel=Vector3(side*at,.0,2.236)
   var trunk=heel+Vector3(-side*.44,3.87,.986)
   post(heel+Vector3.UP*.46,.469,.912,"535f62",MARBLE)
   rod(heel+Vector3.UP*.66,trunk,.237,enamel)
   for turn in [-3.54,.0,3.54]:
    var head=point((at+turn)*side,.89)
    rod(trunk,head,.183 if turn==0. else .119,enamel)
    rod(heel+Vector3.UP*.991,point((at+turn*.47)*side,.148),.099,enamel)
   post(heel+Vector3.UP*.925,.478,.045,WHITE,BASIC,1.872)
  box(Vector3(side*11.64,2.042,1.007),Vector3(1.657,4.08,.653),"52636a",METAL)
  panel(Vector3(side*11.64,3.314,1.381),1.62,"車站地圖","Station Map",.0,AMBER,.742)
  strip(Vector3(side*11.64,1.765,1.357),Vector3(1.452,2.111,.046),"e1e7de",.803)
  for j in 6:
   var ht=2.571-j*.303
   strip(Vector3(side*11.64,ht,1.395),Vector3(1.283,.263,.027),BLUE,.93)
   text3(["L1  天橋   Link","G    地面   Plaza","B1  購票   Tickets","B2  抵港   Arrivals","B3  離港   Departures","B4  月台   Platforms"][j],Vector3(side*11.64,ht,1.42),.108,WHITE,.0,1.19)
  for j in 4:
   var x=side*(9.6+2.31*j)
   post(Vector3(x,.421,4.12),.099,.842,SILVER)
   post(Vector3(x,.747,4.12),.102,.041,"ffe7bd",BASIC,1.53)
  lamp(Vector3(side*5.31,3.438,2.493),"ffebc9",1.446,9.85)
 # A compact exit code sits on the glass rather than spanning the doors.
 # East-facing coach entrance. The overhead walkway occupies the next level.
 roundel(Vector3(.0,7.146,1.011),1.976)
 for ix in range(-3,4):
  var x=ix*2.54
  box(Vector3(x,4.401,.967),Vector3(.113,2.368,.239),"bfc6c3",METAL)
 for ix in range(-3,3):
  var x=(ix+.5)*2.54
  box(Vector3(x,4.358,.977),Vector3(2.465,2.157,.068),"82a3a9",GLASS)
  box(Vector3(x,3.264,1.273),Vector3(2.543,.347,.222),"505b5f",METAL)
  box(Vector3(x,3.039,1.084),Vector3(2.549,.116,1.772),"a0a6a4",METAL)
 for y in [3.089,3.474,5.54]:
  box(Vector3(.0,y,1.391),Vector3(15.342,.072,.127),"aeb7b5",METAL)
 exit_tile(Vector3(-1.852,1.686,1.52),"J",.0,.965)
 exit_tile(Vector3(6.813,1.686,1.52),"J",.0,.965)

 for j in 3:
  var x=CENTRES[j]
  var pair=[]
  for side in [-1.,1.]:
   var slide=Node3D.new()
   add_child(slide)
   slide.position=Vector3(x+side*.641,.0,1.672)
   pair.append(slide)
   var trim=StandardMaterial3D.new()
   trim.albedo_color=Color("869399")
   trim.metallic=.731
   trim.roughness=.23
   var glass=StandardMaterial3D.new()
   glass.albedo_color=Color(.334,.475,.502,.427)
   glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   glass.metallic=.28
   glass.roughness=.16
   var band=StandardMaterial3D.new()
   band.albedo_color=Color(BLUE)
   for slot in [[.0,1.553,1.273,3.035,.037,glass],[-.62,1.55,.051,3.088,.101,trim],[.62,1.55,.051,3.088,.101,trim],[.0,.139,1.256,.221,.097,trim],[.0,3.02,1.256,.111,.115,trim],[.0,1.195,.627,.116,.076,trim],[side*.53,1.192,.043,.877,.14,trim]]:
    var leaf=MeshInstance3D.new()
    var leaf_mesh=BoxMesh.new()
    leaf_mesh.size=Vector3(slot[2],slot[3],slot[4])
    leaf_mesh.material=slot[5]
    leaf.mesh=leaf_mesh
    leaf.position=Vector3(slot[0],slot[1],.0)
    slide.add_child(leaf)
   box(Vector3(x+side*1.941,1.51,1.392),Vector3(1.223,2.991,.081),"5d8a9b",GLASS)
   box(Vector3(x+side*2.517,1.54,1.491),Vector3(.092,3.084,.29),SILVER,METAL)
   strip(Vector3(x+side*2.515,2.39,1.651),Vector3(.041,1.013,.042),PAPER,1.811)
  pair_nodes.append(pair)
  box(Vector3(x,3.013,1.149),Vector3(4.94,.059,1.121),"a6a59e",METAL)
  box(Vector3(x,.017,2.32),Vector3(4.521,.044,2.329),"31474d",FABRIC)
  for side in [-1.,1.]:
   for k in 4:
    box(Vector3(x+side*(1.16+.12*k),.054,3.373),Vector3(.063,.02,.193),AMBER,WARNING)
  for s in [-1.,1.]:
   box(Vector3(x+s*1.456,1.513,1.662),Vector3(.31,3.017,.283),"b5b3ad",METAL)
   strip(Vector3(x+s*1.434,1.784,1.809),Vector3(.184,.249,.009),"f8f6ed",.95)
   text3("禁煙",Vector3(x+s*1.435,1.781,1.821),.059,CORAL,.0,.149)
   box(Vector3(x+s*1.482,1.108,1.841),Vector3(.118,.119,.072),CHARCOAL,METAL)
   strip(Vector3(x+s*1.482,1.132,1.881),Vector3(.101,.043,.017),JADE,1.28)
   post(Vector3(x+s*.813,2.982,1.685),.112,.051,"fff2d3",BASIC,2.32)

 for i in 3:
  var x=(i-1)*5.08
  for s in [-1.,1.]:
   box(Vector3(x+s*1.577,1.515,.612),Vector3(.163,3.058,1.568),"b4b7b5",METAL)
   strip(Vector3(x+s*1.476,2.118,.804),Vector3(.028,1.763,.96),"fceace",.887)
 for wing in [[-412.035,-1025.5551,1.841595,"A"],[-399.095,-948.93,1.693551,"J"]]:
  var f=Basis(Vector3.UP,-YAW)*(Vector3(wing[0],.079,wing[1])-MAIN)
  var turn=wing[2]-YAW
  exit_tile(f+Basis(Vector3.UP,turn)*Vector3(-1.701,1.621,.751),wing[3],turn,.88)

 # An arrivals gallery is visible through the entrance instead of a tenant desk.
 for i in 3:
  var x=CENTRES[i]
  var p=Vector3(x,.0,-3.987)
  box(p+Vector3.UP*1.903,Vector3(5.075,3.79,.11),"b9bcb8",PANEL)
  box(p+Vector3.UP*1.969,Vector3(4.921,1.91,.16),BLUE,BASIC,.0,.769)
  panel(p+Vector3(0.,3.361,.111),4.987,["車站指南","高速鐵路   ·   離港列車","車站服務"][i],["Station Directory","High Speed Rail   /   Departures","Station Services"][i],.0,AMBER,.779)
  for line in 6:
   text3([["B1   售票大堂   Ticketing","B2   抵港大堂   Arrivals","B3   離港大堂   Departures","B4   高鐵月台   Platforms","L1   行人天橋   Footbridge","G     入口   Entrance"],["10:21     福田       Futian      01","10:34    深圳北     Shenzhen N.   03","10:51    廣州南     Guangzhou S.   05","11:07    虎門      Humen    02","11:23    深圳北     Shenzhen N.   04","11:48    福田        Futian     11"],["購票      Tickets","餐飲      Dining","免稅店      Duty Free","商店      Shopping","轉乘港鐵     Local Trains","客務中心    Information"]][i][line],p+Vector3(.0,2.691-.291*line,.112),.18,AMBER if line==1 else WHITE,.0,4.61)
 bake()
 for inst in get_children():
  if inst is MultiMeshInstance3D:
   inst.layers=3
   inst.visibility_range_end=568.

func advance(eye:Vector3,dt:float,night:bool):
 var v=to_local(eye)
 var is_near=absf(v.x)<16. and absf(v.z)<18.
 if not last_present and not is_near:return
 last_present=is_near
 for j in 3:
  var x=CENTRES[j]
  var open=absf(v.x-x)<1.8 and v.z<5.46 and v.z>-.5
  openings[j]=move_toward(openings[j],1. if open else .0,dt*(1.81 if open else 1.06))
  var dx=.641+1.21*smoothstep(0.,1.,openings[j])
  pair_nodes[j][0].position.x=x-dx
  pair_nodes[j][1].position.x=x+dx
 for l in lights:l.light_energy=1.277 if night else .538
