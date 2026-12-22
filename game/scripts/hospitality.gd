extends "res://scripts/interior.gd"
# Furniture, circulation and staff are authored in metres. Paths close on
# themselves, so resetting a route never makes a pedestrian pop into view.
var attendants=[]
var sentries=[]
var readers=[]
var rails=[]
var printing=[]
var shadow_marks=[]
var ticker=[]
var door_wings=[]

func visitor(model,pt:Vector3,yaw:float,activity="",index=0,sit=false):
 var guest=person(model,pt,yaw,sit,activity if activity in ["chat","news","article","rest","book"] else "")
 if activity in ["host","discuss","meeting","study","dine","type"]:
  guest.work(activity,index,fposmod(pt.x*.693+pt.z*.751,1.))
 elif activity=="" and index!=0:
  guest.work("",index,.227)
 guest.animate(.03,.0,false,false,.0)
 return guest

func circulate(model,legs:Array,initial:float,pace:float,id=0):
 if legs.size()<2:return
 var actor=e.add_passenger(model,legs[0],.0,false,false,self)
 var lengths=[]
 var length=.0
 var sequence=PackedVector3Array(legs)
 for i in legs.size():
  length+=sequence[i].distance_to(sequence[(i+1)%legs.size()])
  lengths.append(length)
 if id>0:actor.work("",id,.23)
 var curve={"actor":actor,"lengths":lengths,"loop":length,"route":sequence,"way":initial*length,"pace":pace,"stopped":.0}
 # The passenger model and the collision capsule share this room's local frame.
 curve.collider=e.person_body(legs[0],.0,false)
 curve.collider.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 curve.offset_side=Vector3.ZERO
 attendants.append(curve)
 move_guest(curve,.0,true)

func interpolate_guest(entry,d):
 var u=fposmod(d,entry.loop)
 var n=mini(entry.lengths.bsearch(u),entry.lengths.size()-1)
 var prev=0. if n==0 else entry.lengths[n-1]
 return entry.route[n].lerp(entry.route[(n+1)%entry.route.size()],(u-prev)/maxf(.001,entry.lengths[n]-prev))

func position_guest(a,pt:Vector3,initial=false):
 var actor=a.actor
 var old=actor.position
 var desired=pt
 if not initial:
  var here=local()
  if absf(pt.y-here.y)<1.51 and pt.distance_squared_to(here)<.461:
   var delta=(pt-here).slide(Vector3.UP)
   var away=(old-here).slide(Vector3.UP)
   if delta.length_squared()<.376:
    var outward=away.normalized() if away.length_squared()>.009 else actor.basis.x.normalized()
    var actual=(pt-old).slide(Vector3.UP)
    var length=actual.length()
    if away.length_squared()>.376:
     var approach=actual.dot(outward)
     if approach<.0:pt-=outward*approach
    elif length>.000001 and delta.length_squared()<=away.length_squared():
     pt=old+outward*minf(.032,length)
    if a.has("label"):a.pace=minf(a.pace,.14)
  # Pause the route clock on contact. A waiting walker may not skip through
  # the player by advancing the path cursor behind a stationary avatar.
  if pt.distance_squared_to(desired)>.000002 and a.has("last_free"):
   a.way=a.last_free
 a.last_free=a.way
 actor.position=pt
 var active=actor.visible and pt.distance_squared_to(local())<196.
 if initial or active or a.collider.collision_layer!=0:
  a.collider.position=pt+Vector3.UP*.884
 if active!=(a.collider.collision_layer!=0):a.collider.collision_layer=16 if active else 0
 if active:a.collider.force_update_transform()

func move_guest(a,dt:float,initial=false,pose=true):
 var person0=a.actor
 var speed=a.pace
 if not initial:
  if a.has("lead"):
   var lead=attendants[a.lead]
   var ahead=fposmod(lead.way-a.way,a.loop)
   speed*=clampf(1.+.058*(ahead-a.loop*.1),.72,1.19)*smoothstep(.761,2.467,ahead)
  var gap=local()-person0.position
  var drift=Vector3.ZERO
  if absf(gap.y)<1.37 and gap.length_squared()<7.84:
   var side=person0.basis.x.normalized()
   var ahead=gap.dot(person0.basis.z.normalized())
   var lateral=side.dot(gap+a.offset_side)
   if ahead>-.93 and absf(lateral)<.86:
    var nudge=clampf(.892-absf(lateral),.0,.892)*(1.-smoothstep(1.18,2.79,gap.length()))
    drift=side*(-nudge if lateral>.0 else nudge)
    if ahead>.0:speed*=smoothstep(.59,1.03,gap.length())
  a.offset_side=a.offset_side.move_toward(drift,dt*1.372)
  a.way+=dt*speed
 var next=interpolate_guest(a,a.way)
 var face=interpolate_guest(a,a.way+.477)-next
 var angle=atan2(face.x,face.z)
 person0.rotation.y=angle if initial else rotate_toward(person0.rotation.y,angle,4.294*dt)
 if not initial and pose:person0.move_torso(person0.basis.inverse()*(next-person0.position).slide(Vector3.UP),dt,.0)
 position_guest(a,next+a.offset_side,initial)
 if not pose:return
 person0.set_deck(person0.position.y,.0)
 person0.animate(maxf(.0016,dt),speed,false,false,.0)

func traffic(dt:float):
 var q=local()
 for a in attendants:
  if trace_layout=="west":
   var draw=(a.actor.position.y<6.11 or q.y>3.3 or q.z> -102.) and (a.actor.position.y>4.5 or (q.y<11.9 and q.z< -29.))
   if a.actor.visible!=draw:a.actor.visible=draw
  var gap=a.actor.position.distance_squared_to(q)
  if gap>4624.:
   a.stopped+=dt
   if a.stopped<.086:continue
  elif gap>864.:
   a.stopped+=dt
   if a.stopped<.032:continue
  else:a.stopped+=dt
  move_guest(a,a.stopped)
  a.stopped=.0
 handle_gates(q,dt)

func handle_gates(q,dt):
 for gate in door_wings:
  var touch=absf(gate.at.z-q.z)<2.453 and absf(gate.at.x-q.x)<gate.w*.781+.397 and absf(gate.at.y-q.y)<2.11
  if not touch:
   for a in gate.get("candidates",attendants):
    var pos=a.actor.position-gate.at
    if absf(pos.y)<1.66 and absf(pos.z)<1.384 and absf(pos.x)<gate.w*.67:
     touch=true
     break
  var progress0=move_toward(gate.u,1. if touch else .0,dt*(3.151 if touch else 1.778))
  if gate.u==progress0:continue
  gate.u=progress0
  for j in 2:
   gate.leaves[j].scale.x=maxf(.02,1.-smoothstep(.0,1.,gate.u))

func turnstile(at:Vector3,n:int,pitch=1.365,casing="304049",tone="c7ab7c",upscale=true):
 for i in n+1:
  var p=at+Vector3((float(i)-n*.5)*pitch,.0,.0)
  var w=.206 if upscale else .289
  block(p+Vector3.UP*.48,Vector3(w,.96,1.247),casing,METAL)
  box(p+Vector3.UP*.102,Vector3(w+.071,.202,1.321),BLACK,METAL)
  box(p+Vector3.UP*.938,Vector3(w+.024,.149,1.382),tone,METAL)
  box(p+Vector3.UP*1.024,Vector3(w+.015,.038,1.371),"102635",MARBLE)
  for s in [-1.,1.]:
   box(p+Vector3(.0,.568,s*.632),Vector3(w-.044,.633,.061),BLACK,METAL)
   strip(p+Vector3(.0,.914,s*.697),Vector3(w,.033,.024),JADE,1.625)
   strip(p+Vector3(.0,1.057,s*.509),Vector3(w-.036,.028,.217),"55a8bf" if upscale else "ffc433",1.13)
   box(p+Vector3(.0,.666,s*.671),Vector3(.157,.167,.021),"07323a")
   beam(p+Vector3(-.052,.651,s*.689),p+Vector3(.0,.693,s*.689),.017,.022,JADE,BASIC,1.455)
   beam(p+Vector3(.052,.651,s*.689),p+Vector3(.0,.693,s*.689),.017,.022,JADE,BASIC,1.455)
  if i>=n:continue
  var door={"w":pitch,"at":p+Vector3(pitch*.5,.0,.0),"leaves":[],"u":.0}
  for sign0 in [-1.,1.]:
   var leaf=Node3D.new()
   leaf.position=door.at+Vector3(sign0*(pitch-w)*.5,.679,.0)
   add_child(leaf)
   var outer=MeshInstance3D.new()
   var side=BoxMesh.new()
   side.size=Vector3((pitch-w)*.474,.793,.044)
   var mat=StandardMaterial3D.new()
   mat.albedo_color=Color(.245,.57,.623,.417)
   mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   mat.metallic=.09
   mat.roughness=.172
   side.material=mat
   outer.mesh=side
   outer.cast_shadow=0
   leaf.add_child(outer)
   outer.position.x=-sign0*side.size.x*.5
   var rim=MeshInstance3D.new()
   var beam0=BoxMesh.new()
   beam0.size=Vector3(side.size.x,.026,.048)
   var edge=StandardMaterial3D.new()
   edge.albedo_color=Color("7cb6aa")
   edge.metallic=.5
   edge.roughness=.28
   beam0.material=edge
   rim.mesh=beam0
   leaf.add_child(rim)
   rim.position=outer.position+Vector3.UP*.392
   door.leaves.append(leaf)
  door_wings.append(door)

func glass_edge(a:Vector3,c:Vector3,rail_color=BRASS,collision=true,illuminate=false):
 var span=a.distance_to(c)
 var n=maxi(1,ceili(span/1.614))
 for i in n:
  var p=a.lerp(c,float(i)/n)
  var q=a.lerp(c,(i+1.)/n)
  beam(p+Vector3.UP*.528,q+Vector3.UP*.528,.042,.986,"739293",GLASS)
  rod(p,p+Vector3.UP*1.028,.0194,rail_color)
 rod(c,c+Vector3.UP*1.028,.0194,rail_color)
 beam(a+Vector3.UP*.046,c+Vector3.UP*.046,.12,.129,rail_color)
 rod(a+Vector3.UP*1.051,c+Vector3.UP*1.051,.04,rail_color)
 if illuminate:beam(a-Vector3.UP*.039,c-Vector3.UP*.039,.146,.031,"ffecbe",BASIC,2.27)
 if collision:hull((a+c)*.5+Vector3.UP*.484,Vector3(.097,1.132+absf(a.y-c.y),span+.035),atan2(c.x-a.x,c.z-a.z))

func monitor(p:Vector3,face:float,w=.568,mode=3,variant=0):
 var axis=Basis(Vector3.UP,face)
 var metal="67777a"
 preload("res://scripts/display_finish.gd").lcd(self,p+axis*Vector3(.0,.339,.027),face,w-.015,.316,mode,variant if mode>=9 else (1 if e.current==2 else 2 if e.current==1 else 3))
 box(p+Vector3.UP*.02,Vector3(.231,.031,.131),metal,METAL,face)
 post(p+Vector3.UP*.129,.026,.249,SILVER)
 box(p+Vector3.UP*.335,Vector3(w,.337,.043),"293034",METAL,face)
 var old_proxy=invisible_proxy
 invisible_proxy=true
 strip(p+axis*Vector3(.0,.339,.024),Vector3(w-.023,.31,.008),"7f9eb6",1.06,face)
 invisible_proxy=old_proxy
 box(p+axis*Vector3(.0,.339,-.027),Vector3(.269,.22,.022),CHARCOAL,METAL,face)
 invisible_proxy=true
 strip(p+axis*Vector3(.0,.452,.033),Vector3(w-.038,.039,.011),"1a414f",.73,face)
 for i in 6:
  var len0=(.39+.17*sin(i*5.643))*w
  strip(p+axis*Vector3((len0-w)*.5+.035,.401-i*.036,.034),Vector3(len0,.009,.005),WHITE,1.,face)
 invisible_proxy=old_proxy
 box(p+axis*Vector3(.0,.017,.295),Vector3(w*.714,.024,.137),"232a2b",BASIC,face)
 for i in 4:box(p+axis*Vector3(.0,.033,.249+i*.029),Vector3(w*.651,.009,.017),"4e565b",BASIC,face)
 part(2,p+axis*Vector3(.296,.017,.294),Vector3(.063,.051,.104),axis,CHARCOAL,BASIC,.0)

func magazines(p:Vector3,dir=.0,n=3):
 var axis=Basis(Vector3.UP,dir)
 for i in n:
  var at=p+Vector3.UP*(.013+i*.023)
  var angle=dir+.067*i
  box(at,Vector3(.207,.021,.279),WHITE,BASIC,angle)
  box(at+Vector3.UP*.009,Vector3(.211,.004,.282),["853729","21646c","c79556","f9efe1"][i%4],BASIC,angle)
 box(p+axis*Vector3(.015,n*.023+.005,-.103),Vector3(.138,.004,.036),PAPER,BASIC,dir+.067*(n-1))

func cups(p:Vector3,dir=.0,takeaway=false):
 var axis=Basis(Vector3.UP,dir)
 if takeaway:
  post(p+Vector3.UP*.076,.043,.151,WHITE,BASIC)
  post(p+Vector3.UP*.077,.045,.061,"9b784a",WOOD)
  post(p+Vector3.UP*.156,.047,.015,BLACK,BASIC)
  return
 post(p+Vector3.UP*.012,.092,.023,WHITE,BASIC)
 post(p+Vector3.UP*.057,.052,.079,PAPER,BASIC)
 post(p+Vector3.UP*.098,.044,.005,"503020",BASIC)
 for y in [.036,.084]:box(p+axis*Vector3(.067,y,.0),Vector3(.052,.011,.016),PAPER,BASIC,dir)
 box(p+axis*Vector3(.09,.058,.0),Vector3(.013,.058,.015),PAPER,BASIC,dir)

func salon(p:Vector3,angle:float,people:int,a,b0,occupant="",role="news"):
 var local_axis=Basis(Vector3.UP,angle)
 var l=people*.711+.236
 hull(p+local_axis*Vector3(.0,.389,-.026),Vector3(l,.784,.861),angle)
 for x in [-1.,1.]:
  for z in [-1.,1.]:
   box(p+local_axis*Vector3(x*(l*.5-.111),.088,z*.286),Vector3(.045,.169,.045),BRASS,METAL,angle)
 box(p+local_axis*Vector3(.0,.178,.0),Vector3(l-.059,.103,.788),b0,WOOD,angle)
 box(p+local_axis*Vector3(.0,.259,.0),Vector3(l,.197,.827),a,FABRIC,angle)
 for s in [-1.,1.]:
  box(p+local_axis*Vector3(s*(l*.5-.059),.477,.0),Vector3(.123,.386,.824),a,FABRIC,angle)
  part(1,p+local_axis*Vector3(s*(l*.5-.059),.668,.0),Vector3(.127,.824,.111),local_axis*Basis(Vector3.RIGHT,PI*.5),a,FABRIC,.0)
 var incline=local_axis*Basis(Vector3.RIGHT,-.142)
 box(p+local_axis*Vector3(.0,.507,-.388),Vector3(l-.056,.693,.176),a,FABRIC,angle)
 for j in people:
  var q=p+local_axis*Vector3((j-(people-1.)*.5)*.711,.0,.0)
  box(q+local_axis*Vector3(.0,.411,.07),Vector3(.696,.167,.646),a,FABRIC,angle)
  part(1,q+local_axis*Vector3(.0,.41,.385),Vector3(.169,.695,.14),local_axis*Basis(Vector3.BACK,PI*.5),a,FABRIC,.0)
  part(0,q+local_axis*Vector3(.0,.69,-.265),Vector3(.694,.431,.162),incline,a,FABRIC,.0)
  part(1,q+local_axis*Vector3(.0,.891,-.295),Vector3(.165,.694,.136),local_axis*Basis(Vector3.BACK,PI*.5),a,FABRIC,.0)
  if trace_layout=="guest12" and not publish_surfaces:
   var fabric=preload("res://scripts/linen.gd")
   fabric.pillow(self,q+local_axis*Vector3(.0,.477,.082),Vector3(.705,.118,.663),local_axis,a,"ab9574")
   fabric.pillow(self,q+local_axis*Vector3(.0,.707,-.194),Vector3(.681,.228,.469),incline*Basis(Vector3.RIGHT,PI*.5),a,"ab9574")
  if j==0 and occupant!="":visitor(occupant,q+local_axis.z*.116,angle,role,j+1,true)
  if j==people-1 and people>1:
   part(0,q+local_axis*Vector3(.121,.677,.014),Vector3(.374,.377,.159),incline*Basis(Vector3.FORWARD,.247)*Basis(Vector3.UP,-.476),b0,FABRIC,.0)

func table_low(p:Vector3,diameter:float,finish_color,reading=true):
 var r=diameter*.5
 hull(p+Vector3.UP*.231,Vector3(diameter*.947,.479,diameter*.94))
 post(p+Vector3.UP*.028,r*.573,.056,CHARCOAL)
 post(p+Vector3.UP*.224,r*.239,.412,BRASS)
 post(p+Vector3.UP*.412,r,.039,BRASS)
 post(p+Vector3.UP*.448,r,.052,finish_color,MARBLE)
 if reading:magazines(p+Vector3(-r*.26,.475,.047),.33)
 cups(p+Vector3(r*.37,.48,r*.19),.123)
 cups(p+Vector3(r*.21,.48,-r*.462),2.014,true)

func lantern_post(at:Vector3,size=1.):
 post(at+Vector3.UP*.036,.212,.061,CHARCOAL)
 post(at+Vector3.UP*.872*size,.026,1.683*size,BRASS)
 post(at+Vector3.UP*1.566*size,.217,.374,"ffdfad",FABRIC,1.641)
 post(at+Vector3.UP*1.566*size,.193,.411,PAPER,BASIC,2.22)
 for y in [1.375,1.764]:
  post(at+Vector3.UP*y*size,.225,.017,BRASS)
  post(at+Vector3.UP*(y+.017)*size,.225,.011,BRASS)
 hull(at+Vector3.UP*.71,Vector3(.281,1.401,.28))

func grove(p:Vector3,h:float,stone="373735",species=0,bench=false):
 var r=clampf(h*.159,.491,1.183)
 hull(p+Vector3.UP*.529,Vector3(r*1.784,1.069,r*1.784))
 post(p+Vector3.UP*.21,r,.41,stone,MARBLE)
 post(p+Vector3.UP*.05,r+.008,.031,BRASS)
 post(p+Vector3.UP*.371,r+.008,.04,BRASS)
 post(p+Vector3.UP*.42,r-.046,.031,"393021",BASIC)
 var key=["plane0","plane1","palm"][species%3]
 var s=h/[7.726,9.182,10.026][species%3]
 b.instance(key,self,p+Vector3.UP*.415,fposmod(p.x*7.94,TAU),Vector3(.663,1.,.661)*s)
 for i in 32:
  var phi=i*2.4
  var reach=r*(.27+.5*fposmod(.17*i,1.))
  var leaf=p+Vector3(sin(phi)*reach,.489+.117*sin(phi*2.33),cos(phi)*reach)
  part(2,leaf,Vector3(.167,.082,.393)*r*1.52,Basis(Vector3.UP,phi)*Basis(Vector3.RIGHT,-.486),["416535","668139","32582a","84914c"][i%4],BASIC,.141)
 if bench:
  for i in 42:
   var phi=TAU*i/42.
   var c=p+Vector3(sin(phi)*(r+.243),.478,cos(phi)*(r+.243))
   box(c,Vector3((r+.243)*.141,.071,.479),"855830",WOOD,phi)
   if i%7==0:
    box(c-Vector3.UP*.25,Vector3(.054,.482,.377),CHARCOAL,METAL,phi)
    hull(c-Vector3.UP*.25,Vector3(r+.335,.663,.53),phi)
