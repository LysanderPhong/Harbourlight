extends "res://scripts/interior.gd"
# Exterior coordinates are airfield metres. Share the apron survey with the
# indoor coach, never the indoor world's vertical offset.
const Ops=preload("res://scripts/hkia_t1/apron_ops.gd")
const Stands=preload("res://scripts/hkia_t1/stands.gd")
const GOLD="ffce41"
const NAVY="0b3052"
const TEAL="006b6a"
const EAST=PI*.5
const WEST=-PI*.5
const DOOR=Vector3(-368.,0.,25.93)
const SOUTH=[[-356,26],[-356,-411],[211,-411],[211,-500],[1718,-500]]
const NORTH=[[210,143],[210,166],[580,166],[580,480],[1190,480],[1190,-500]]
var roster={}
var slots={}
var schedule=[]
var field
var fleet=Stands.new()

func install(f):
 field=f
 f.add_child(self)
 finishes(f.bank)
 surface.set_shader_parameter("deck",f.position.y)
 for points in [SOUTH,NORTH,[[211,-98],[211,-411]]]:
  for i in range(1,points.size()):
   lane(Vector3(points[i-1][0],0,points[i-1][1]),Vector3(points[i][0],0,points[i][1]))
 # Cross from the T2 footway to the east side of the south apron road.
 for i in 8:box(Vector3(205.4+i*1.6,.043,-405.08),Vector3(.71,.012,2.65),WHITE,PANEL)
 terminal_front()
 schedule=JSON.parse_string(FileAccess.get_file_as_string("res://world/hkg_departures.hkd"))
 for row in schedule:
  if row[4] in Ops.GATES and not roster.has(row[4]):roster[row[4]]=row
 signs()
 for code in Ops.GATES:bay(code)
 bake()
 for node in get_children():
  if node is GeometryInstance3D:
   node.layers=2
   if node is Label3D:node.visibility_range_end=165.

func lane(a:Vector3,c:Vector3):
 var axis=(c-a).normalized()
 var yaw=atan2(-axis.z,axis.x)
 var side=axis.cross(Vector3.UP)
 var n=a.distance_to(c)
 var mid=(a+c)*.5
 box(mid+Vector3.UP*(.006 if axis.x==0. else .009),Vector3(n+8.,.016,9.),"414e56",PANEL,yaw)
 for s in [-1.,1.]:
  box(mid+Vector3.UP*.027+side*s*4.,Vector3(n,.012,.145),WHITE,PANEL,yaw)
 for i in range(6,int(n)-4,8):
  box(a+axis*i+Vector3.UP*.029,Vector3(3.8,.014,.163),GOLD,PANEL,yaw)
 # A separate turquoise footway along the service road.
 box(mid+side*5.92+Vector3.UP*(.017 if axis.x==0. else .021),Vector3(n+3.,.015,2.65),TEAL,PANEL,yaw)
 for i in range(30,int(n)-15,54):
  var p=a+axis*i+side*7.7
  box(p+Vector3.UP*3.,Vector3(.14,6.,.14),SILVER,METAL)
  box(p+Vector3.UP*6.-side*.68,Vector3(.26,.16,1.64),NAVY,METAL,yaw)
  strip(p+Vector3.UP*5.9-side*1.1,Vector3(.24,.04,.7),WHITE,1.6,yaw)

func board(x,z,yaw,title,sub):
 var p=Vector3(x,3.05,z)
 var basis0=Basis(Vector3.UP,yaw)
 for s in [-1.,1.]:
  var foot=p+basis0.x*s*2.74
  box(foot-Vector3.UP*1.91,Vector3(.135,2.42,.135),SILVER,METAL)
  field.equipment(field.apron_objects,Transform3D(Basis.IDENTITY,Vector3(foot.x,0,foot.z)),Vector3(.15,2.5,.15))
 panel(p,6.62,title,sub,yaw,GOLD,1.44,NAVY)

func signs():
 board(219,-109,0.,"↑   T2    /    511 – 525","South apron   •   Service road")
 board(219,-400,0.,"←   T2      ↑   511 – 525","Terminal 2      /      Remote stands")
 board(220,-490,0.,"511 – 525   →","Remote stands")
 board(220,-508,EAST,"←   T2   /   T1","South apron")
 board(200,-419,WEST,"←   511 – 525    南機坪   →","Remote stands    /    South apron")
 board(198,-403,PI,"T1   /   T2   →    南機坪   ↑","Terminals    /    South apron")
 board(-346,-419,EAST,"←   T1    /    T2","Terminals")
 board(-348,-402,0.,"511 – 525   →","South apron")
 board(-339,-58,0.,"↑   511 – 525","Service road    /    South apron")
 board(220,-162,PI,"↑   南機坪","South apron")
 board(201,176,PI,"←   511 – 525    /    T2","North apron    •    Perimeter road")
 board(570,157,WEST,"511 – 525    /    T2   →","Perimeter road")
 board(589,469,PI,"←   511 – 525    /    T2","Perimeter road")
 board(1180,489,WEST,"←   511 – 525    /    T2","Perimeter road")
 board(1180,-489,0.,"←   T2   /   511 – 515    516 – 519   →","←  520 – 523   •   524 / 525  →")
 board(1200,-490,EAST,"北機坪   ←     T2   ↑","North apron     /     Terminals")
 board(1180,-510,WEST,"北機坪   →","North apron")
 board(1200,470,PI,"北機坪   →","North apron")
 board(589,470,EAST,"北機坪   →","North apron")
 board(570,176,0.,"←   北機坪","North apron")
 board(218,157,EAST,"北機坪   →","North apron")
 for x in [425,785,950,1380,1640]:
  board(x,-490,EAST,"↑    T2    /    T1","Terminals    •    South apron")
  # Stands are not in numerical order. Name the next stand on the back
  # of each return sign using the actual apron layout, including reserves.
  for code in Ops.GATES:
   var dist=roundi(Ops.portal(code).origin.x-x)
   if dist<=0:continue
   var sub="Next stand    •    South apron" if roster.has(code) else "備用機位    /    Reserve"
   panel(Vector3(x-.13,3.05,-490.),6.62,"↑    R"+code+"    "+str(dist)+" m",sub,WEST,GOLD,1.44,NAVY)
   break

func terminal_front():
 # Leave a clear hammerhead off the crossing for service vehicles to turn.
 box(Vector3(-351.,-.025,24.),Vector3(24.,.052,25.),"414e56",PANEL)
 for x in [-363.,-339.]:
  box(Vector3(x,.027,24.),Vector3(.13,.013,25.),WHITE,PANEL)
 for z in [12.,36.]:
  box(Vector3(-345.,.028,z),Vector3(12.,.014,.13),WHITE,PANEL)
 panel(Vector3(-356.,2.37,37.),6.2,"T2    /    工作車迴旋處","Service vehicles    •    Turn back",PI,GOLD,1.13,NAVY)
 for side in [-1.,1.]:
  box(Vector3(-356.+side*2.75,.96,37.),Vector3(.14,1.93,.14),SILVER,METAL)
 panel(DOOR+Vector3(0,3.24,0),7.6,"二號客運大樓    T2","Departures    /    Check-in",EAST,GOLD,1.17,NAVY)
 for s in [-1.,1.]:
  box(DOOR+Vector3(0,1.36,s*3.52),Vector3(.32,2.72,.23),NAVY,METAL)
  strip(DOOR+Vector3(.2,1.36,s*3.52),Vector3(.06,2.67,.13),JADE,1.3)
 for j in range(32):
  box(DOOR+Vector3(1.+1.56*j,.023,0),Vector3(.78,.016,4.4),WHITE,PANEL)
 panel(Vector3(-322.,2.58,31.),6.1,"↑   T2     511 – 525   →","Terminal 2    /    South apron",EAST,GOLD,1.04,NAVY)
 panel(Vector3(-321.8,2.58,31.),6.1,"←   511 – 525     T1   ↑","South apron    /    Terminal 1",WEST,GOLD,1.04,NAVY)
 for z in [28.4,33.6]:box(Vector3(-322,1.,z),Vector3(.15,2.1,.15),SILVER,METAL)

func bay(code):
 var p=Ops.portal(code).origin
 p.y=0.
 var x=p.x
 box(p+Vector3(0,-.062,-31.),Vector3(85.99,.131,112.),"888b8a",PANEL)
 for s in [-1.,1.]:
  box(p+Vector3(41*s,.03,-33),Vector3(.18,.015,91),WHITE,PANEL)
 box(p+Vector3(-5.16,.03,-38),Vector3(.22,.014,76),GOLD,PANEL)
 # Cross the full service road to the footway at Z=-494.08.
 for j in 20:box(p+Vector3(0,.043,4+j*1.6),Vector3(2.8,.012,.71),WHITE,PANEL)
 var label0="R"+code
 var sub="Reserve" if not roster.has(code) else roster[code][1]
 var start=get_child_count()
 board(x+5.,-518.,0.,label0,sub)
 for s in [-1,1]:panel(Vector3(x-6.,2.4,-509.),4.,label0,sub,s*EAST,GOLD,1.4,NAVY)
 box(Vector3(x-6.,.85,-509.),Vector3(.18,1.7,.18),SILVER,METAL)
 var truck=p+Vector3(12.,0,-12.)
 field.bank.instance("gse_highlift",field,truck,EAST,Vector3.ONE,2)
 field.equipment(field.apron_objects,Transform3D(Basis(Vector3.UP,EAST),truck),field.EQUIPMENT.highlift)
 if not roster.has(code):return
 var labels=[]
 for i in range(start,get_child_count()):
  var child=get_child(i)
  if child is Label3D and child.text==sub:labels.append(child)
 slots[code]={"signs":labels,"airframe":null,"group":null}
 park(roster[code])

# Update only the chosen bay while the exterior is hidden. Keep one aircraft
# in the field LOD list per bay even after repeated changes of airline/type.
func select(row):
 var code=row[4]
 if not slots.has(code) or roster[code][1]==row[1]:return
 park(row)

func park(row):
 var code=row[4]
 roster[code]=row
 var slot=slots[code]
 for sign0 in slot.signs:sign0.text=row[1]
 var model=fleet.model_id(row)
 var key=fleet.KEYS[model]
 if slot.group:
  slot.group.collision_layer=0
  slot.group.visible=false
  slot.group.queue_free()
  slot.airframe[1]=key
  slot.airframe[2]=-1
 else:
  field.plane(key,fleet.carrier(row))
  slot.airframe=field.planes.back()
 var jet=slot.airframe[0]
 jet.set_instance_shader_parameter("carrier",float(fleet.carrier(row)))
 var group=StaticBody3D.new()
 add_child(group)
 slot.group=group
 jet.transform=fleet.stand(Ops.portal(code),model)
 fleet.repaint(jet,row)
 var steps=preload("res://scripts/hkia_t1/mobile_steps.gd").new()
 group.add_child(steps)
 steps.exterior(field,Ops.portal(code),model,row)
 field.equipment(group,steps.transform.translated_local(Vector3(0,0,11.)),Vector3(2.3,3.1,14.))
 var length0=Ops.LENGTHS[model]
 field.equipment(group,jet.transform.translated_local(Vector3(0,1.8,length0*.52)),Vector3(3.6,3.9,length0*.92))
 for side in [-1.,1.]:
  var span=6. if model>=4 else 10.
  field.equipment(group,jet.transform.translated_local(Vector3(span*side,.65,length0*.46)),Vector3(3.3,3.4,4.8))

func near_gate(p,dir):
 var walk=dir.length_squared()>.01
 if absf(p.z-DOOR.z)<2.4 and p.x>=-370. and p.x<(-366.7 if walk else -363.) and (not walk or dir.x<-.3):return 3
 if p.z< -529. or p.z>(-526. if walk else -523.) or (walk and dir.z>-.3):return -1
 var i=roundi((p.x-500.)/86.)
 if i>=0 and i<Ops.GATES.size() and roster.has(Ops.GATES[i]) and absf(p.x-Ops.portal(Ops.GATES[i]).origin.x)<2.:return 4+i
 return -1
