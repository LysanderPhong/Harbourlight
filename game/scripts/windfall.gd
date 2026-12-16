extends RefCounted
# One broken panel or individual tree. Positions are kept in world metres.
# The island's elevations and curb heights are analytic, outside the rigid
# body solver. Each contact uses the same profile the traffic drives on.
var city
var root:Node3D
var m:MeshInstance3D
var kind:String
var frame=Basis.IDENTITY
var yaw=Basis.IDENTITY
var scale=Vector3.ONE
var center=Vector3.ZERO
var v=Vector3.ZERO
var w=Vector3.ZERO
var theta=.0
var av=.0
var axis=Vector3.RIGHT
var finish=1.
var span=4.
var reach=4.
var radius=.2
var rail=false
var pins=PackedVector3Array()
var inverse_mass=Vector3.ONE
var bounces=0
var age=.0
var still=.0
var grounded=false
var asleep=false
var wet=false
var wash=false
var drown=.0
var hull:StaticBody3D
var test:PhysicsShapeQueryParameters3D
var retry=.0
var last_stop=.0
var turn=.0
var last_tilt=1.3
var travel=.0
var previous=Vector3.ZERO
var model:String
var impact_speed=.0
var redrives=0
const UP=Vector3.UP
const TIDE=-1.92

func create(bank,place,parent:Node3D,entry:Dictionary,dir:Vector3,at:Vector3,speed:float,force:float,index:int,rng,tree):
 city=place
 root=parent
 kind=entry.model
 rail=kind=="railing"
 yaw=Basis(UP,entry.angle)
 frame=yaw
 scale=entry.size
 center=entry.pos
 var offset=at-center
 var sideways=UP.cross(dir)
 var glance=clampf(-offset.dot(sideways),-.81,.81)
 var hand=signf(glance) if absf(glance)>.058 else (-1. if rng.randf()<.5 else 1.)
 if rail:
  var signum=index*2.-1.
  model="splitrail"+str(index)
  var shift=signum*.65*scale.x
  var arm=clampf(offset.dot(yaw.x)-shift,-.64*scale.x,.64*scale.x)
  var speed_ratio=clampf(1.-absf(arm)*.314,.587,1.)
  var lift=clampf(offset.y-.612,-.391,.396)
  center+=yaw.x*shift+UP*.603+yaw.z*.049
  var lateral=signum*clampf(speed*.231,1.67,5.261)
  var k=clampf(absf(yaw.z.dot(dir)),.26,1.)
  v=dir*clampf(speed*.491,.96,12.13)*speed_ratio+yaw.x*lateral*k
  v.y=rng.randf_range(.849,1.134)+force*.37+lift*.86
  var torque=(yaw.x*arm+UP*lift).cross(dir)
  var tip=UP.cross(dir)
  w=torque*clampf(speed*.677,3.1,9.17)*1.036
  w+=tip*(.68+force*1.116)+yaw.z*signum*rng.randf_range(-1.31,1.2)
  w=w.limit_length(8.76)
  var width=1.27*scale.x
  inverse_mass=Vector3(7.112,10.11/(width*width+.036),10.91/(width*width+1.23))
  # Four rounded contact pads follow the twisted rail plus two at midspan.
  for s in [-1.,1.]:
   for t in [-1.,1.]:
    var bent=s!=signum
    var z=(.093 if t>0. else -.017) if bent else -.048
    pins.append(Vector3(s*(.551 if bent else .598)*scale.x,t*(.476 if bent else .51),z+.021*signum))
   pins.append(Vector3(.0,s*.476,-.018))
 else:
  model="fallen_"+kind
  center+=UP*.282*scale.y
  var side=hand*rng.randf_range(.29,.612)+glance*.94
  var line=(dir+sideways*side).normalized()
  axis=UP.cross(line).normalized()
  var local=yaw.transposed()*line
  var angle=fposmod(atan2(local.z,local.x),TAU)
  var pair=tree.profile[roundi(angle*32./TAU)%32]
  finish=atan(tan(pair[0])*scale.y/maxf(scale.x,.21))
  span=pair[1]*scale.y
  radius=tree.radius*scale.x*.958
  reach=minf(4.41,float(tree.top)*.434)*scale.y
  var shove=clampf(.417+.126*force,.43,.731)
  var slip=clampf(speed*.255,3.79,6.67)
  v=dir*clampf(speed*shove,2.,15.61)+sideways*hand*slip
  v.y=.396+.182*force
  av=.367+.653*force+clampf(offset.y-.53,-.3,.57)*.471
  turn=-hand*.237*force
  last_tilt=finish
 m=bank.instance(model,root)
 m.layers=17
 previous=center
 transform_mesh()
 m.reset_physics_interpolation()
 root.reset_physics_interpolation()
 return self

func transform_mesh():
 m.transform=Transform3D(frame.scaled_local(scale),center-root.position)

func surface(x:float,z:float)->float:
 return city.street_y(x,z)+.079 if city.is_land(x,z) else TIDE-7.

func torque(angular:Vector3)->Vector3:
 return frame*((frame.transposed()*angular)*inverse_mass)

func turn_panel(dt:float):
 v.y-=dt*9.81
 v*=exp(-.169*dt)
 center+=v*dt
 var angle=w.length()
 if angle>.0001:frame=(Basis(w/angle,angle*dt)*frame).orthonormalized()
 var raise=.0
 var contacts=0
 var energy=.0
 var start=int(age*151.)%pins.size()
 for j in pins.size():
  var pin=frame*pins[(j+start)%pins.size()]
  var p=center+pin
  var dy=surface(p.x,p.z)+.073-p.y
  if dy<-.006:continue
  contacts+=1
  raise=maxf(raise,dy)
  var relative=v+w.cross(pin)
  var speed=-relative.y
  if speed<=.0:continue
  var normal_turn=torque(pin.cross(UP))
  var bounce=.256 if speed>1.1 else .0
  var impulse=speed*(1.+bounce)/(1.+normal_turn.cross(pin).y)
  v.y+=impulse
  w+=normal_turn*impulse
  energy=maxf(energy,speed)
  # Coulomb friction at the actual corner rather than drag at the centre.
  var slip=(v+w.cross(pin)).slide(UP)
  if slip.length_squared()>.000001:
   var line=slip.normalized()
   var adjust=torque(pin.cross(line))
   var grip=minf(slip.length()/(1.+adjust.cross(pin).dot(line)),impulse*.574)
   v-=line*grip
   w-=adjust*grip
 if energy>1.1 and not grounded:bounces+=1
 grounded=contacts>0
 if grounded:
  center.y+=minf(raise,.183)
  w=w.limit_length(9.13)
  w*=exp(-dt*(2.9 if contacts>1 else .74))
  if contacts>1:
   v=v.move_toward(Vector3.ZERO,dt*.97)
   if absf(frame.z.y)<.748 and age<3.2:
    # A bent edge cannot sit upright indefinitely.
    w+=frame.x*(.674*dt)
 if contacts>=2 and v.length_squared()<.028 and w.length_squared()<.079:still+=dt
 else:still=.0
 if still>.176 or (age-last_stop>4.471 and grounded):rest()

func tree_contact():
 # Compare the root to the surface under this particular crown. A bank
 # below the tree extends the arc. A street rising ahead arrests it sooner.
 var near=surface(center.x,center.z)
 var line=axis.cross(UP)
 var ahead=center+line*span
 var far=surface(ahead.x,ahead.z)
 var change=clampf(atan((far-near)/span),-.19,.39)
 last_tilt=clampf(finish-change,.82,1.576)
 var side=Vector3(line.z,.0,-line.x)
 var across=center+side*1.09
 var cant=clampf((surface(across.x,across.z)-near)/1.09,-.17,.17)
 var normal=UP-line*tan(change)-side*cant
 var floor_point=Vector3(center.x,near+.015,center.z)
 m.set_instance_shader_parameter("fallen",Vector4(normal.x,normal.y,normal.z,-normal.dot(floor_point)))

func turn_tree(dt:float):
 var axis_turn=Basis(UP,turn*dt)
 axis=(axis_turn*axis).normalized()
 yaw=axis_turn*yaw
 turn*=exp(-dt*3.16)
 v.y-=9.81*dt
 center+=v*dt
 var floor_y=surface(center.x,center.z)
 var contact_y=floor_y+radius
 grounded=center.y<=contact_y+.002
 if grounded:
  center.y=contact_y
  v.y=-v.y*.154 if v.y<-.86 else .0
 var speed=v.slide(UP)
 var drag=3.97 if age-last_stop<.23 else 7.416
 speed*=exp(-dt*drag)
 v.x=speed.x
 v.z=speed.z
 if theta>finish*.43 or age<.025:tree_contact()
 av+=dt*(2.216*sin(theta+.053)-.217*av)
 theta+=dt*av
 if theta>=last_tilt:
  theta=last_tilt
  if av>.338:
   bounces+=1
   av=-av*.239
   v+=axis.cross(UP)*absf(av)*.453
   turn+=.167*av
  else:
   av=.0
   if speed.length()<.073 and grounded:still+=dt
 if theta<last_tilt-.012:still=.0
 frame=Basis(axis,theta)*yaw
 if still>.122 or (age-last_stop>3.41 and grounded and theta>last_tilt-.051):rest()

func rest():
 asleep=true
 v=Vector3.ZERO
 w=Vector3.ZERO
 av=.0
 if not rail:theta=last_tilt
 transform_mesh()

func settle_hull(dt:float,world:World3D):
 # Only publish a body when there is room. Never put a newly static
 # obstacle through a person or a vehicle that is leaving the accident.
 if rail or wet or (hull and hull.collision_layer==1):return
 retry-=dt
 if retry>.0:return
 retry=.161
 var length=reach
 var direction=frame.y
 var point=center+direction*(length*.5+.089)
 var orientation=Transform3D(frame,point)
 if test==null:
  var wood=CapsuleShape3D.new()
  wood.radius=maxf(.09,radius*.746)
  wood.height=length
  test=PhysicsShapeQueryParameters3D.new()
  test.shape=wood
  test.margin=.038
  test.collision_mask=22
 test.transform=orientation
 if not world.direct_space_state.intersect_shape(test,1).is_empty():return
 if hull==null:
  hull=StaticBody3D.new()
  hull.collision_layer=0
  hull.collision_mask=0
  root.add_child(hull)
  hull.set_meta("fragile",true)
  var piece=CollisionShape3D.new()
  piece.shape=test.shape
  piece.set_meta("piece",{"model":kind,"loose":self})
  hull.add_child(piece)
 hull.transform=Transform3D(frame,point-root.position)
 hull.collision_layer=1

func coast():
 if hull!=null and is_instance_valid(hull):hull.collision_layer=0

func bump(velocity:Vector3,impulse:float,at:Vector3)->float:
 if impulse<4.3 or not asleep or wet:return .0
 coast()
 var dir=velocity.slide(UP).normalized()
 v=dir*clampf(impulse*.36,1.32,5.66)+UP*.557
 turn=clampf((at-center-frame.y*reach*.5).cross(dir).y*.757,-1.96,1.96)
 av=-minf(.46,.039*impulse)
 still=.0
 last_stop=age
 redrives+=1
 asleep=false
 retry=.0
 return minf(4.46,impulse*.348)

func update(dt:float,world:World3D):
 if asleep:
  settle_hull(dt,world)
  return
 var steps=clampi(ceili(dt*116.),1,7)
 var h=dt/steps
 for j in steps:
  age+=h
  if wet:
   drown+=h
   var damp=exp(-h*2.42)
   v*=damp
   v.y=move_toward(v.y,-1.78,h*4.64)
   center+=v*h
   if rail:frame=Basis(Vector3.RIGHT,h*.413)*frame
   if drown>1.56:
    m.visible=false
    asleep=true
    break
  else:
   if rail:turn_panel(h)
   else:turn_tree(h)
   # Require the object to pass the waterfront edge and the tide height.
   if center.y<TIDE+.061 and not city.is_land(center.x,center.z):
    coast()
    wet=true
    wash=true
    impact_speed=v.length()
    v*=.434
    asleep=false
  travel+=previous.distance_to(center)
  previous=center
  if asleep:break
 transform_mesh()
