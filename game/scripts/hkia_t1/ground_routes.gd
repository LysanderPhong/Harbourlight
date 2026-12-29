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
var contact={}
var roster={}
var slots={}
var schedule=[]
var guides=[]
var selected_gate=""
var selected_flight=""
var field
var fleet=Stands.new()

var chunks=[]
var satellite=preload("res://scripts/hkia_t1/t2_satellite.gd").new()

func install(f,incremental=false):
 field=f
 f.add_child(self)
 finishes(f.bank)
 surface.set_shader_parameter("deck",f.position.y)
 for points in [SOUTH,NORTH,[[211,-98],[211,-411]],[[1718,-500],[1965,-500],[2205,-500],[2205,360],[1965,360],[1965,-500]]]:
  for i in range(1,points.size()):
   lane(Vector3(points[i-1][0],0,points[i-1][1]),Vector3(points[i][0],0,points[i][1]))
 # Cross from the T2 footway to the east side of the south apron road.
 for i in 8:box(Vector3(205.4+i*1.6,.043,-405.08),Vector3(.71,.012,2.65),WHITE,PANEL)
 terminal_front()
 west_parking()
 schedule=preload("res://scripts/hkia_t1/t2_concourse.gd").timetable()
 for row in schedule:
  if row[4] in Ops.GATES and not roster.has(row[4]):roster[row[4]]=row
 chunks=[t2_front]
 for x in satellite.WINGS:
  chunks.append(satellite.ramp.bind(self,x))
  for s in [-1.,1.]:chunks.append(satellite.stands.bind(self,x,s))
 chunks.append(satellite.connector.bind(self))
 chunks.append(signs)
 for code in Ops.GATES:chunks.append(bay.bind(code))
 chunks.append(finish_routes)
 if not incremental:
  while not chunks.is_empty():chunks.pop_front().call()

func t2_front():
 preload("res://scripts/hkia_t1/t2_airside.gd").new().install(self)

func finish_routes():
 update_guides()
 bake()
 for node in get_children():
  if node is GeometryInstance3D:
   node.layers=2
   if node is Label3D:node.visibility_range_end=165.

# Nose, wheel trucks and nacelles in each aircraft's local frame.
# Preserve the gap under the wing and the space between engines.
func west_parking():
 var layouts={
  "b744":[7.75,[[5.50,32.0,2],[1.92,33.35,2]],[[11.68,2.84,23.01,1.41],[21.,3.47,32.16,1.41]]],
  "a343":[6.67,[[5.34,32.05,2],[.0,33.04,1]],[[9.37,2.47,22.39,1.22],[19.27,3.61,28.96,1.22]]],
  "a388":[4.97,[[6.23,33.58,2],[2.63,36.85,3]],[[14.8,3.06,22.23,1.96],[25.7,4.13,29.94,1.96]]],
  "b789":[5.41,[[4.9,31.24,2]],[[9.91,2.68,20.8,1.91]]]}
 for entry in field.planes:
  var plane=entry[0]
  if not plane.has_meta("airframe_label"):continue
  var layout=layouts[entry[1]]
  var tf=plane.transform
  field.equipment(field.apron_objects,tf.translated_local(Vector3(0.,0.,layout[0])),Vector3(.88,2.54,1.02))
  for side in [-1.,1.]:
   for wheel in layout[1]:
    if wheel[0]==.0 and side<.0:continue
    var base=tf.translated_local(Vector3(side*wheel[0],.0,wheel[1]))
    field.equipment(field.apron_objects,base,Vector3(1.25,1.25,1.53*wheel[2]-.32))
    field.equipment(field.apron_objects,base,Vector3(.44,3.53,.44))
   for fan in layout[2]:
    var radius=fan[3]
    var base=tf.translated_local(Vector3(side*fan[0],fan[1]-radius,fan[2]+radius))
    field.equipment(field.apron_objects,base,Vector3(1.56*radius,1.72*radius,1.92*radius))

func lane(a:Vector3,c:Vector3):
 var axis=(c-a).normalized()
 var yaw=atan2(-axis.z,axis.x)
 var side=axis.cross(Vector3.UP)
 var n=a.distance_to(c)
 var mid=(a+c)*.5
 box(mid+Vector3.UP*(.006 if axis.x==0. else .009),Vector3(n+8.,.016,9.),"414e56",PANEL,yaw)
 var loop_exit=a.x==-356. and a.z==26.
 for s in [-1.,1.]:
  if loop_exit and s>0.:
   # Break the edge line at the return merge.
   for span in [[12.,-61.],[-98.,-411.]]:
    box(Vector3(-352.,.027,(span[0]+span[1])*.5),Vector3(.145,.012,span[0]-span[1]),WHITE,PANEL)
   continue
  box(mid+Vector3.UP*.027+side*s*4.,Vector3(n,.012,.145),WHITE,PANEL,yaw)
 for i in range(6,int(n)-4,8):
  box(a+axis*i+Vector3.UP*.029,Vector3(3.8,.014,.163),GOLD,PANEL,yaw)
 # A separate turquoise footway along the service road.
 if loop_exit:
  # Follow the outside of the loop, passing between the signposts.
  band(-339.,26.,-339.,-58.,2.65,.017,TEAL)
  band(-339.,-58.,-350.08,-106.,2.65,.020,TEAL)
  band(-350.08,-106.,-350.08,-412.,2.65,.017,TEAL)
 else:box(mid+side*5.92+Vector3.UP*(.017 if axis.x==0. else .021),Vector3(n+3.,.015,2.65),TEAL,PANEL,yaw)
 for i in range(30,int(n)-15,54):
  var p=a+axis*i+side*7.7
  if loop_exit and i==30:p.x=-337.2
  if loop_exit and i==84:p=Vector3(-341.35,0.,-76.)
  box(p+Vector3.UP*3.,Vector3(.14,6.,.14),SILVER,METAL)
  box(p+Vector3.UP*6.-side*.68,Vector3(.26,.16,1.64),NAVY,METAL,yaw)
  strip(p+Vector3.UP*5.9-side*1.1,Vector3(.24,.04,.7),WHITE,1.6,yaw)

func board(x,z,yaw,title,sub,route=[]):
 var p=Vector3(x,3.05,z)
 var basis0=Basis(Vector3.UP,yaw)
 for s in [-1.,1.]:
  var foot=p+basis0.x*s*2.74
  box(foot-Vector3.UP*1.91,Vector3(.135,2.42,.135),SILVER,METAL)
  field.equipment(field.apron_objects,Transform3D(Basis.IDENTITY,Vector3(foot.x,0,foot.z)),Vector3(.15,2.5,.15))
 panel(p,6.62,title,sub,yaw,GOLD,1.44,NAVY)
 get_child(-1).shaded=false
 if not route.is_empty():guide(p+Vector3.UP*1.125,yaw,route)

# Gate order changes halfway along the strip. Store the road station, not
# the numerical gate, to measure the remaining distance along the bends.
# route = [turn, x at the stand road, metres until that road].
func guide(p,yaw,route):
 box(p,Vector3(6.62,.81,.12),"071b29",BASIC,yaw,.35)
 var face=Basis(Vector3.UP,yaw)
 for side in [-1.,1.]:
  strip(p+face*Vector3(3.22*side,0,.065),Vector3(.065,.66,.013),GOLD,1.2,yaw)
 var label0=text3("",p+face.z*.078,.47,GOLD,yaw,6.1)
 label0.shaded=false
 guides.append([label0,route])

func lettering(label0,value,w,h,tint):
 label0.text=value
 label0.modulate=Color(tint)
 var sz=label0.font_size
 label0.pixel_size=minf(h/float(sz),w/maxf(1.,label0.font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x))
 label0.shaded=false

func remaining(m):
 if m>=1000.:return "%.1f km"%(m/1000.)
 return str(roundi(m/5.)*5)+" m"

func update_guides():
 var assigned=not selected_gate.is_empty()
 var target=Ops.portal(selected_gate).origin.x if assigned else .0
 for entry in guides:
  var route=entry[1]
  var arrow=route[0]
  var dx=target-route[1]
  var message="工作車   /   SERVICE ROAD"
  # The north loop arrives almost directly opposite R523.
  if arrow=="fork":
   arrow="↑" if absf(dx)<6. else ("←" if dx<0. else "→")
  if assigned:
   message=arrow+"   "+selected_flight+"    R"+selected_gate+"    "+remaining(route[2]+absf(dx)+28.)
  lettering(entry[0],message,6.12,.47 if assigned else .36,GOLD if assigned else "c9e7ee")
 for code in slots:
  var dx=target-Ops.portal(code).origin.x
  for label0 in slots[code].signs:
   var value=roster[code][1]
   var tint="d9e6ed"
   var span=6.28
   var height=.34
   var sign_side=label0.get_meta("side",0)
   if sign_side!=0:span=3.72
   if code==selected_gate:
    tint=GOLD
    height=.42
    if sign_side!=0:value=("←   " if sign_side<0 else "→   ")+value
   elif assigned and dx*sign_side<0.:
    value="↑   R"+selected_gate+"   "+remaining(absf(dx)+28.)
    tint=GOLD
   lettering(label0,value,span,height,tint)

func signs():
 board(1698,-490,WEST,"↑   西機坪   /   747 · A340","West apron    •    Beyond 525")
 board(1949,-489,WEST,"→   747 · A340       A380   ↑","West apron    •    Viewing loop")
 board(2194,-489,WEST,"→    A380   /   787","East row    •    Aircraft viewing")
 for x in [1965,2205]:
  board(x+10,-471,.0,"←    525   /   T1   /   T2","South apron    •    Terminals")
  for slot in field.planes:
   var plane=slot[0]
   if not plane.has_meta("airframe_label") or absf(plane.position.x-x-55.)>1.:continue
   var at=Vector3(x+11.,2.6,plane.position.z-12.)
   board(at.x,at.z,WEST,plane.get_meta("airframe_label"),"西機坪   •   West apron")

 board(-314.3,-41.15,EAST,"←    T2   /   511 – 525","經中央門    •    Via central crossing")
 board(-314.3,94.86,EAST,"T2   /   511 – 525    →","經中央門    •    Via central crossing")
 board(219,-109,0.,"↑   T2    /    511 – 525","South apron   •   Service road",["↑",211,391])
 board(219,-400,0.,"←   T2      ↑   511 – 525","Terminal 2      /      Remote stands",["↑",211,100])
 board(220,-490,0.,"511 – 525   →","Remote stands",["→",211,10])
 board(220,-508,EAST,"←   T2   /   T1","South apron")
 board(200,-425,WEST,"←   511 – 525    南機坪   →","Remote stands    /    South apron",["←",211,100])
 board(198,-403,PI,"T1   /   T2   →    南機坪   ↑","Terminals    /    South apron")
 board(-346,-419,EAST,"←   T1    /    T2","Terminals")
 board(-348,-402,0.,"511 – 525   →","South apron",["→",211,665])
 board(-339,-58,0.,"↑   511 – 525","Service road    /    South apron",["↑",211,1009])
 board(220,-162,PI,"↑   南機坪","South apron")
 # Reassurance signs on the long stretches. Post the reverse face on the
 # same pair of legs and keep the entire turquoise footway unobstructed.
 for z in [238,-6,-248]:
  board(1180,z,0.,"↑   T2   /   511 – 525","北環路   •   Perimeter road",["↑",1190,500+z])
  reverse_sign(1180,z,PI,"↑   北機坪","North apron")
 board(873,470,WEST,"↑   511 – 525   /   T2","北環路   •   Perimeter road",["↑",1190,1297])
 reverse_sign(873,470,EAST,"↑   北機坪","North apron")
 board(-345,-242,0.,"↑   511 – 525","南機坪   •   South apron",["↑",211,825])
 reverse_sign(-345,-242,PI,"↑   T2   /   T1","Terminals")
 board(-82,-421,WEST,"↑   511 – 525","南機坪   •   South apron",["↑",211,382])
 reverse_sign(-82,-421,EAST,"↑   T2   /   T1","Terminals")
 board(201,176,PI,"←   511 – 525    /    T2","North apron    •    Perimeter road",["←",1190,2274])
 board(570,157,WEST,"511 – 525    /    T2   →","Perimeter road",["→",1190,1914])
 board(589,469,PI,"←   511 – 525    /    T2","Perimeter road",["←",1190,1601])
 board(1180,489,WEST,"←   511 – 525    /    T2","Perimeter road",["←",1190,990])
 board(1180,-489,0.,"←  T2  /  511 – 515  /  520 – 522","↑  523    •    524  /  516 – 519  /  525   →",["fork",1190,11])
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

func reverse_sign(x,z,yaw,title,sub):
 var face=Basis(Vector3.UP,yaw)
 panel(Vector3(x,3.05,z)+face.z*.13,6.62,title,sub,yaw,GOLD,1.44,NAVY)
 get_child(-1).shaded=false

func band(x1,z1,x2,z2,width,y,colour):
 var delta=Vector2(x2-x1,z2-z1)
 box(Vector3((x1+x2)*.5,y,(z1+z2)*.5),Vector3(delta.length()+minf(.32,width*.2),.012,width),colour,PANEL,-delta.angle())

func terminal_front():
 # Leave a clear hammerhead off the crossing for service vehicles to turn.
 box(Vector3(-351.,-.025,24.),Vector3(24.,.052,25.),"414e56",PANEL)
 for x in [-363.,-339.]:
  box(Vector3(x,.027,24.),Vector3(.13,.013,25.),WHITE,PANEL)
 box(Vector3(-345.,.028,36.),Vector3(12.,.014,.13),WHITE,PANEL)
 # A service truck needs the east exit after turning at the T2 crossing.
 # Taper into the southbound lane rather than across the oncoming lane.
 band(-344.7,12.8,-344.7,-44.,7.7,.004,"414e56")
 band(-344.7,-43.,-353.95,-98.,7.7,.0065,"414e56")
 band(-348.1,12.,-348.1,-44.,.14,.027,WHITE)
 band(-341.3,12.,-341.3,-44.,.14,.027,WHITE)
 band(-348.1,-44.,-351.45,-63.,.14,.027,WHITE)
 band(-341.3,-44.,-351.4,-101.,.14,.027,WHITE)
 for z in [5.,-19.,-39.]:
  band(-344.7,z,-344.7,z-4.,.22,.029,WHITE)
  for side in [-1.,1.]:band(-344.7+side,z-2.4,-344.7,z-4.,.24,.030,WHITE)
 for j in 5:
  band(-348.6-j*.65,-66.-j*5.,-348.93-j*.65,-68.5-j*5.,.19,.029,GOLD)
 panel(Vector3(-356.,2.37,37.),6.2,"T2    /    工作車迴旋處","Service vehicles    •    Turn back",PI,GOLD,1.13,NAVY)
 for side in [-1.,1.]:
  box(Vector3(-356.+side*2.75,.96,37.),Vector3(.14,1.93,.14),SILVER,METAL)
 panel(DOOR+Vector3(0,2.57,0),4.03,"離港    ↑    Departures","Check-in    /    P – W",EAST,GOLD,.64,NAVY)
 for s in [-1.,1.]:
  box(DOOR+Vector3(0,1.36,s*3.52),Vector3(.32,2.72,.23),NAVY,METAL)
  strip(DOOR+Vector3(.2,1.36,s*3.52),Vector3(.06,2.67,.13),JADE,1.3)
 for j in range(32):
  box(DOOR+Vector3(1.+1.56*j,.043,0),Vector3(.78,.016,4.4),WHITE,PANEL)
 panel(Vector3(-331.,2.58,31.),6.1,"↑   T2     511 – 525   →","Terminal 2    /    South apron",EAST,GOLD,1.04,NAVY)
 panel(Vector3(-331.13,2.58,31.),6.1,"←   511 – 525     T1   ↑","South apron    /    Terminal 1",WEST,GOLD,1.04,NAVY)
 guide(Vector3(-331.,3.505,31.),EAST,["→",211,1118])
 for z in [28.4,33.6]:box(Vector3(-331,1.,z),Vector3(.15,2.1,.15),SILVER,METAL)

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
 reverse_sign(x+5.,-518.,PI,"T1   /   T2    →","沿青色步道   •   Follow teal path")
 for s in [-1,1]:panel(Vector3(x-6.,2.4,-509.),4.,label0,sub,s*EAST,GOLD,1.4,NAVY)
 box(Vector3(x-6.,.85,-509.),Vector3(.18,1.7,.18),SILVER,METAL)
 var truck=p+Vector3(12.,0,-12.)
 field.bank.instance("gse_highlift",field,truck,EAST,Vector3.ONE,2)
 field.equipment(field.apron_objects,Transform3D(Basis(Vector3.UP,EAST),truck),field.EQUIPMENT.highlift)
 if not roster.has(code):return
 var labels=[]
 for i in range(start,get_child_count()):
  var child=get_child(i)
  if child is Label3D and child.text==sub:
   child.set_meta("side",roundi(child.rotation.y/EAST))
   labels.append(child)
 slots[code]={"signs":labels,"airframe":null,"group":null}
 park(roster[code])

# Update only the chosen bay while the exterior is hidden. Keep one aircraft
# in the field LOD list per bay even after repeated changes of airline/type.
func select(row):
 var code=row[4]
 var next=code if slots.has(code) else ""
 if next==selected_gate and (next.is_empty() or row[1]==selected_flight):return
 selected_gate=next
 selected_flight=row[1] if not next.is_empty() else ""
 if not next.is_empty() and roster[code][1]!=row[1]:park(row)
 update_guides()

func direction_hint():
 if selected_gate.is_empty():return "T1 / T2    ·    沿青色步道往 511 – 525 号机位"
 return selected_flight+"    ·    R"+selected_gate+"    跟随金色航班指示，沿青色步道步行"

func park(row):
 var code=row[4]
 roster[code]=row
 var slot=slots[code]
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
 jet.set_instance_shader_parameter("docking",1.)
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
