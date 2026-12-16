extends "res://scripts/interior.gd"
# One set of passenger-car meshes, shared across all eight-car formations.
const COACH=20.676
const LEAD=-58.524
const TIP=11.231
const FIRST_CON=23.71
const BODY="e7e8df"
const BLUE="1d303c"
const RUBBER="111b22"
const ORANGE="f06930"
const LAMP="fff2d9"
const LIVERY="c33b27"
const X=1.648
const WINDOW=1.932
const FLOORING="666e7a"
var show_nose
var visible_door=[]
var barrier_mat
var coach_group=[]
var windows=[]
var livery
var template_groups=[]
var nearset=[]
var passengers_on=[]
var id_tag=0
var tint_panel
var main_kit
var primary=false
var design=0
var next_gate=0

var coach_skin=[]
var faceplates=[]
var coat
var trim_color="c23926"
var band_color="ed6e34"
func paint(fx:bool,is_shell=false):
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/highspeed_shell.gdshader")
 mat.set_shader_parameter("roof_map",b.tex("concourse_r.png"))
 mat.set_shader_parameter("brushed",b.tex("flow.png"))
 mat.set_shader_parameter("fuxing",fx)
 mat.set_shader_parameter("shell",is_shell)
 mat.set_shader_parameter("train_length",171.366)
 return mat

func nose_mesh(kind:int):
 var loft=b.model("cr400nose" if kind==1 else "vibrantnose")
 loft.surface_set_material(0,paint(kind==1))
 return loft

func axle(at:Vector3):
 for j in [-1.,1.]:
  var x=j*.733
  var p=at+Vector3(x,.0,.0)
  for s in [-1.,1.]:
   var v=p+Vector3(0.,.0,.964*s)
   part(1,v,Vector3(.86,.263,.86),Basis(Vector3.FORWARD,PI*.5),"333938",METAL,.0)
   part(1,v+Vector3(.137*j,.0,.0),Vector3(.486,.173,.486),Basis(Vector3.FORWARD,PI*.5),"1d2325",METAL,.0)
  box(p+Vector3(.211*j,.041,.0),Vector3(.142,.282,2.608),RUBBER,METAL)
 box(at,Vector3(2.168,.21,2.927),"171a1e",METAL)

func backrest(p:Vector3,face:float,upscale=false):
 var dir=Basis(Vector3.UP,face)
 var w=.52 if upscale else .455
 var fill=("832d41" if upscale else ("2e5478" if design==1 else ["878888","c86e36","9e3543"][posmod(int(p.z),3)]))
 box(p+Vector3.UP*.423,Vector3(w,.162,.488),fill,FABRIC,face,.137)
 part(0,p+dir*Vector3(.0,.872,-.195),Vector3(w,.864,.147),dir*Basis(Vector3.RIGHT,-.109),fill,FABRIC,.21)
 part(0,p+dir*Vector3(.0,1.236,-.247),Vector3(w-.049,.251,.169),dir*Basis(Vector3.RIGHT,-.109),BODY,FABRIC,.471)
 box(p+dir*Vector3(.0,.723,-.27),Vector3(w-.046,.613,.131),"8c9395",PANEL,face,.152)

func sash(x:float,z:float,width:float,sign0:float):
 var at=Vector3(x+sign0*.024,1.292,z)
 var yaw=sign0*PI*.5
 var size=Vector3(width+.004,1.299,1.)
 windows.append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),at))
 for s in [-1.,1.]:
  box(at+Vector3(-sign0*.036,.587*s,.0),Vector3(.079,.123,width),RUBBER,PANEL)
  box(at+Vector3(-sign0*.036,.0,s*(width*.5-.046)),Vector3(.079,1.255,.093),RUBBER,PANEL)

func windows_batch():
 var material=ShaderMaterial.new()
 material.shader=preload("res://shaders/ewindow.gdshader")
 material.set_shader_parameter("roof_map",b.tex("concourse_r.png"))
 material.set_shader_parameter("points",b.tex("flow.png"))
 var panel=QuadMesh.new()
 panel.material=material
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=panel
 mm.instance_count=windows.size()
 for i in windows.size():mm.set_instance_transform(i,windows[i])
 var instance=MultiMeshInstance3D.new()
 instance.multimesh=mm
 instance.layers=2
 instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(instance)

func belt_line(x:float,side:float,a:float,c:float):
 var at=Vector3(x,.0,(a+c)*.5)
 var w=c-a
 box(at+Vector3(.0,.272,.0),Vector3(.092,.814,w),BODY,BASIC,.0,.176)
 coach_skin.append(Transform3D(Basis(Vector3.UP,side*PI*.5).scaled_local(Vector3(w+.002,.811,1.)),at+Vector3(side*.048,.265,.0)))
 box(at+Vector3(.0,-.327,.0),Vector3(.091,.386,w),"50585c",METAL)
 box(at+Vector3(-side*.039,-.611,.0),Vector3(.091,.184,w),CHARCOAL,METAL)
 var m=maxi(1,roundi(w/1.327))
 if w>1.08:
  for j in m:sash(x,(j+.5)*w/m+a,w/m,side)
 else:
  box(at+Vector3(.0,1.31,.0),Vector3(.089,1.231,w),RUBBER,PANEL)
  strip(at+Vector3(.0,.651,.0),Vector3(.093,.048,w),RUBBER,.128)

func opening(x:float,side:float,z:float,opened:bool):
 var v=Vector3(x,.0,z)
 var f=side*PI*.5
 var dir=Basis(Vector3.UP,f)
 for s in [-1.,1.]:
  var p=v+dir*Vector3(s*.61,1.071,.0)
  box(p,Vector3(.081,2.176,.123),RUBBER,METAL,f)
  box(p+dir.z*.046,Vector3(.033,2.033,.071),SILVER,METAL,f)
  strip(p+dir*Vector3(.0,.999,.086),Vector3(.112,.084,.034),JADE if opened else "ffb357",1.271,f)
  rod(p-dir.z*.166-Vector3.UP*.466,p-dir.z*.166+Vector3.UP*.654,.019,SILVER)
 box(v+Vector3.UP*2.191,Vector3(1.32,.109,.106),RUBBER,METAL,f)
 box(v+Vector3.UP*.0,Vector3(1.303,.042,.237),SILVER,METAL,f)
 if opened:
  strip(v+Vector3.UP*.02,Vector3(1.18,.024,.237),AMBER,1.313,f)
  strip(v+Vector3.UP*2.133,Vector3(1.203,.029,.151),LAMP,1.819,f)
  for s in [-1.,1.]:
   var pt=v+dir*Vector3(.0,1.143,-1.469)+Vector3(.0,.0,s*1.181)
   box(pt,Vector3(1.314,2.231,.131),"cdcbc4",PANEL,.0,.277)
   box(pt+Vector3(.0,.227,-s*.071),Vector3(1.163,1.374,.041),BLUE,GLASS)
   strip(pt+Vector3(.0,1.116,.0),Vector3(1.477,.047,.146),LAMP,1.721)
 else:
  box(v+Vector3.UP*1.064,Vector3(1.154,2.117,.108),BODY,BASIC,f,.128)
  box(v+dir*Vector3(.0,1.361,.063),Vector3(.684,.897,.019),BLUE,PANEL,f)
  coach_skin.append(Transform3D(dir.scaled_local(Vector3(1.151,.694,1.)),v+dir*Vector3(.0,.334,.066)))
  box(v+dir*Vector3(.425,.877,.06),Vector3(.088,.174,.061),BLACK,METAL,f)

func shell(near_z:float,far_z:float,exits:Array,first_class:bool,entry_side=1.,light_seats=true):
 var length0=near_z-far_z
 var mid=(near_z+far_z)*.5
 var p=Vector3(.0,.0,mid)
 box(p+Vector3.UP*2.518,Vector3(2.91,.29,length0),BODY,PANEL,.0,.107)
 box(p+Vector3.UP*2.372,Vector3(3.021,.167,length0),PAPER,PANEL,.0,.46)
 box(p-Vector3.UP*.268,Vector3(3.195,.528,length0),FLOORING,WOOD)
 box(p-Vector3.UP*.63,Vector3(2.86,.261,length0),CHARCOAL,METAL)
 for sign1 in [-1.,1.]:
  var x=sign1*(X-.043)
  var v=p+Vector3(x,.0,.0)
  part(0,v+Vector3(-sign1*.139,2.435,.0),Vector3(.184,.449,length0),Basis(Vector3.FORWARD,sign1*.631),BODY,BASIC,.147)
  box(v+Vector3(-sign1*.016,2.09,.0),Vector3(.109,.332,length0),BODY,BASIC,.0,.162)
  coach_skin.append(Transform3D(Basis(Vector3.UP,sign1*PI*.5).scaled_local(Vector3(length0,.373,1.)),v+Vector3(sign1*.049,2.116,.0)))
  box(v+Vector3(-sign1*.038,-.43,.0),Vector3(.134,.507,length0),CHARCOAL,METAL)
  strip(v+Vector3(-sign1*.738,2.224,.0),Vector3(.224,.044,length0),LAMP,1.329)
  box(v+Vector3(-sign1*.249,2.054,.0),Vector3(.479,.108,length0),SILVER,METAL,.0,.218)
  var stop=far_z
  for z in exits:
   belt_line(x,sign1,stop,z-.648)
   opening(x,sign1,z,entry_side==sign1 and z==exits[-1])
   stop=z+.648
  belt_line(x,sign1,stop,near_z)
  var lx=1.118 if first_class else 1.227
  if light_seats:
   var w=.997 if first_class else .866
   var limit=far_z
   for j in ceili(length0/w):
    var z=near_z-.641-j*w
    if z<limit+.267:continue
    var skip=false
    for zz in exits:
     if absf(z-zz)<1.282:skip=true
    if not skip:
     backrest(Vector3(lx*sign1,.006,z),PI,first_class)
     if j%2==0:backrest(Vector3((lx-.493)*sign1,.006,z),PI,first_class)
 for k in [-1.,1.]:
  var z=mid+k*(length0*.5-2.413)
  axle(Vector3(.0,-.642,z))

func bellows(z:float):
 box(Vector3(.0,1.072,z),Vector3(3.08,3.,.459),BLACK,PANEL)
 for i in 6:
  box(Vector3(.0,1.047,z+.079*(i-2.5)),Vector3(3.148,3.052,.024),CHARCOAL,METAL)

func produce(scene,access:float,loft:ArrayMesh,series:int):
 design=series
 if series==1:band_color="b11020"
 else:band_color="ea6c25"
 e=scene
 g=e.g
 b=e.b
 finishes(b)
 deck(.0,Vector4(4.7,2.44,4.23,.461),"e4eaf2")
 for i in 8:
  var forward=-(FIRST_CON+COACH*(i-1))
  var end0=-(FIRST_CON+COACH*i)
  var exit= -26.388-COACH*(i-1.)
  var business=i in [0,7]
  var list=[exit-15.319,exit]
  if i==0:
   list=[-21.033]
   forward=-TIP+.378
  if i==7:
   list=[exit]
   end0=exit-10.689
  shell(forward-.19,end0+.191,list,business,access if i>0 else .0)
  if i<7:bellows(end0)
  if business:
   var tip=MeshInstance3D.new()
   tip.mesh=loft
   tip.layers=2
   if i==7:
    tip.position=Vector3(.0,.0,end0-TIP+.387)
    tip.rotation.y=PI
   add_child(tip)
   var seam=forward-.279 if i==0 else end0+.279
   for s in [-1.,1.]:
    var f=s*PI*.5
    var x=s*1.643
    var v=Vector3(x,.0,seam)
    box(v+Vector3.UP*1.299,Vector3(.052,1.296,.41),RUBBER,PANEL)
    box(v+Vector3(.0,2.117,.0),Vector3(.049,.356,.361),BODY,BASIC,.0,.19)
    box(v+Vector3(.0,2.205,.0),Vector3(.057,.077,.331),BODY,BASIC,.0,.113)
    box(v+Vector3(.0,.263,.0),Vector3(.037,.766,.319),BODY,BASIC,.0,.196)
    coach_skin.append(Transform3D(Basis(Vector3.UP,f).scaled_local(Vector3(.388,.754,1.)),v+Vector3(.022*s,.254,.0)))
    var back=-1. if i==0 else 1.
    for jj in 4:
     var vent=v+Vector3(.0,.001,.641*back+back*.132*jj)
     box(vent,Vector3(.082,.112,.071),BLUE,METAL)
    var front=v+Vector3(-s*.072,.0,back*2.881)
    box(front+Vector3.UP*1.057,Vector3(.143,2.071,.913),BODY,PANEL,.0,.182)
    box(front+Vector3.UP*1.446,Vector3(.156,.843,.711),BLUE,METAL)

   box(Vector3(.0,.938,forward-.211 if i==0 else end0+.313),Vector3(3.063,2.933,.212),SILVER,METAL)
 for j in 7:
  var dx=access*1.672
  var z= -26.388-COACH*j
  var angle=access*PI*.5
  var dir=Basis(Vector3.UP,angle)
  var p=Vector3(dx,.0,z)
  var screen=p+dir*Vector3(1.646,2.139,-.026)
  box(screen,Vector3(1.471,.241,.086),BLUE,PANEL,angle)
  var indent=p+dir.x*.984+Vector3.UP*1.478
  box(indent,Vector3(.466,.487,.059),band_color,BASIC,angle,.166)
  box(p+dir*Vector3(1.417,.489,-.011),Vector3(1.327,.136,.04),BODY,BASIC,angle,.231)
  box(p+dir*Vector3(-.892,1.055,-.031),Vector3(.137,.184,.074),BLACK,METAL,angle)
  strip(p+dir*Vector3(-.892,1.098,.014),Vector3(.08,.067,.012),JADE,1.436,angle)
 for sign0 in [-1.,1.]:
  var yaw=sign0*PI*.5
  var p=Vector3(1.631*sign0,1.34,-15.466)
  var h=p+Vector3(.0,.0,-2.693)
  for k in 5:
   box(h+Vector3(.0,.747+k*.032,.0),Vector3(.082,.014,.522),"737b7e",METAL,yaw)

 windows_batch()
 decals()
 bake()

func decals():
 var skin=paint(design==1,true)
 var screen=QuadMesh.new()
 screen.material=skin
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=screen
 mm.instance_count=coach_skin.size()
 for i in coach_skin.size():mm.set_instance_transform(i,coach_skin[i])
 var node=MultiMeshInstance3D.new()
 node.multimesh=mm
 node.layers=2
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(node)

func set_train(parent,source,unit,idx):
 var group=Node3D.new()
 group.position=Vector3(unit[0],.0,LEAD)
 group.name="HighSpeed_"+str(unit[3])
 parent.add_child(group)
 for mi in source.get_children():
  var clone=MultiMeshInstance3D.new() if mi is MultiMeshInstance3D else MeshInstance3D.new()
  if mi is MeshInstance3D:clone.mesh=mi.mesh
  else:clone.multimesh=mi.multimesh
  clone.transform=mi.transform
  clone.layers=2
  clone.cast_shadow=mi.cast_shadow
  group.add_child(clone)
 var lane=unit[2]
 var service=parent.SERVICES[lane]
 var face=-unit[1]*PI*.5
 var a=Basis(Vector3.UP,face)
 var screen=[]
 var card=parent.SERVICE_ZH[service[4]]
 for j in 7:
  var z=-26.388-COACH*j
  var p=Vector3(-unit[1]*1.672,.0,z)
  var v=p+a*Vector3(1.646,2.139,.024)
  var info=parent.text3(service[0]+"    "+card,v,.127,AMBER,face,1.397)
  info.reparent(group,false)
  info.visibility_range_end=38.
  var number=parent.text3(str(j+2),p+a*Vector3(.984,1.478,.036),.372,PAPER,face,.427)
  number.reparent(group,false)
  number.visibility_range_end=59.
  var line=parent.text3("ZE  025"+str(31+lane)+str(j+2) if source.design==0 else "ZE  400AF  "+str(1310+lane)+str(j+2),p+a*Vector3(1.476,.432,.03),.083,CHARCOAL,face,1.331)
  line.reparent(group,false)
  line.visibility_range_end=18.
  var sign0=parent.text3("1" if j==6 else "2",p+a*Vector3(-1.201,1.481,.061),.313,"e9e6da",face,.328)
  sign0.reparent(group,false)
  sign0.visibility_range_end=42.
  screen.append(info)
  var lamp=OmniLight3D.new()
  lamp.omni_range=4.664
  lamp.omni_attenuation=1.3
  lamp.light_specular=.045
  lamp.light_color=Color("ffecd0")
  lamp.light_energy=1.934
  lamp.position=p+a*Vector3(.0,1.966,-.358)
  group.add_child(lamp)
 for side in [-1.,1.]:
  var phi=side*PI*.5
  var type_code="CRH380A-025"+str(1+lane) if source.design==0 else "CR400AF-"+str(2072+lane)
  var leg=Vector3(side*1.661,.397 if source.design==0 else .303,-10.583)
  var code=parent.text3(type_code,leg,.115,"20252a",phi,1.664)
  code.reparent(group,false)
  code.visibility_range_end=28.

 nearset.append([group,unit[4],idx,unit,screen])

func spawn_trains(parent):
 b=parent.b
 var car=load("res://scripts/express_stock.gd")
 var shells={}
 var noses=[nose_mesh(0),nose_mesh(1)]
 for i in parent.rail_fleet.size():
  var unit=parent.rail_fleet[i]
  var kind=int(parent.SERVICES[unit[2]][6])
  var key=kind*2+int(unit[1]<0.)
  if not shells.has(key):
   var ctor=car.new()
   ctor.produce(parent.e,-unit[1],noses[kind],kind)
   shells[key]=ctor
  set_train(parent,shells[key],unit,i)
 for template in shells.values():template.free()

func view_platform(q:Vector3):
 for entry in nearset:
  var visible_now=(q.y<10.35 and q.z< -35.33)
  if visible_now!=entry[0].visible:entry[0].visible=visible_now
