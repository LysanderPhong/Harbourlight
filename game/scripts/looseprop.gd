extends "res://scripts/windfall.gd"
# Reuse the swept contact and water handling of Windfall. Tall objects
# first rotate about their foot. Loose street furniture tumbles freely.
var tall=false
var half=Vector3.ZERO
var pivot=Vector3.ZERO
var clearance=.0
var origin=Vector3.ZERO
var upright=Vector3.UP

func setup_prop(bank,place,parent:Node3D,entry:Dictionary,dir:Vector3,at:Vector3,speed:float,power:float,rng,profile):
 city=place
 root=parent
 kind=entry.model
 model=kind
 scale=entry.size
 frame=Basis(UP,entry.angle)
 yaw=frame
 radius=profile[1]
 tall=radius>.0
 var offset=Vector3(profile[2][0],profile[2][1],profile[2][2])*scale
 half=Vector3(profile[3][0],profile[3][1],profile[3][2])*scale*.5
 for pt in profile[4]:pins.append(Vector3(pt[0],pt[1],pt[2])*scale)
 var side=UP.cross(dir)
 var rate=clampf(power,.95,2.43)
 var drift=clampf((at-entry.pos).dot(side),-.6,.6)
 rail=not tall
 if tall:
  reach=maxf(.76,2.*half.y-.21)
  var path=(dir-side*drift*.55).normalized()
  axis=UP.cross(path).normalized()
  av=clampf(.72+.31*rate+speed/(3.5+reach*1.67),1.18,4.4)
  center=entry.pos+UP*.028
  v=path*clampf(speed*.168,.53,3.21)+UP*.24
  turn=-drift*.815
  var landing=center+path*reach
  var slope=clampf((surface(landing.x,landing.z)-surface(center.x,center.z))/reach,-.19,.21)
  last_tilt=PI*.5-atan(slope)
  # The luminaire or sign projects past the shaft. Find the first tip
  # that would touch the actual grade and let the shaft rest on it.
  for pt in pins:
   var y=pt.y
   var extent=path.dot(yaw*pt)
   if y<reach*.26 or extent<radius:continue
   last_tilt=minf(last_tilt,PI*.5-atan((extent-radius)/y)-atan(slope))
  finish=clampf(last_tilt,1.02,1.721)
  last_tilt=finish
 else:
  pivot=offset
  center=entry.pos+frame*pivot
  for i in pins.size():pins[i]-=pivot
  v=dir*clampf(speed*.436,1.3,9.14)+UP*clampf(rate*.86,.47,2.12)
  w=(at-center).cross(dir)*2.17+side*(2.71+rate)+UP*rng.randf_range(-1.8,1.8)
  for j in 3:
   var a=half[(j+1)%3]
   var c=half[(j+2)%3]
   inverse_mass[j]=minf(22.,3./maxf(.023,a*a+c*c))
 m=bank.instance(kind,root)
 m.layers=17
 if kind=="lamp" or kind=="lantern":
  for i in m.mesh.get_surface_count():
   if m.mesh.surface_get_material(i)==bank.mats.get("beacon"):
    m.set_surface_override_material(i,bank.mats.alloy)
 previous=center
 transform_mesh()
 m.reset_physics_interpolation()
 return self

func transform_mesh():
 m.transform=Transform3D(frame.scaled_local(scale),center-root.position-frame*pivot)

func turn_tree(dt:float):
 var slide=v.slide(UP)
 center+=slide*dt
 v*=exp(-dt*(6.12 if age<.82 else 8.63))
 var ground=surface(center.x,center.z)
 var foot=lerpf(.007,radius,smoothstep(.0,finish,theta))
 if ground< -6.:
  v.y-=dt*9.81
  center.y+=dt*v.y
 else:
  center.y=ground+foot
  grounded=true
 av+=dt*(14.715/maxf(.98,reach)*sin(theta+.09)-.12*av)
 theta+=dt*av
 if theta>=finish:
  theta=finish
  if av>.224:
   av=-av*.193
   v+=axis.cross(UP)*absf(av)*.211
   bounces+=1
  else:
   av=.0
   still+=dt
 if theta<finish-.01:still=.0
 frame=Basis(axis,theta)*yaw
 if still>.15 or age-last_stop>4.3:rest()

func settle_hull(dt:float,world:World3D):
 if tall:
  super.settle_hull(dt,world)
  return
 if wet or (hull and hull.collision_layer==1):return
 retry-=dt
 if retry>.0:return
 retry=.18
 if not test:
  var box=BoxShape3D.new()
  box.size=half*1.72
  test=PhysicsShapeQueryParameters3D.new()
  test.shape=box
  test.collision_mask=22
  test.margin=.045
 test.transform=Transform3D(frame,center)
 if not world.direct_space_state.intersect_shape(test,1).is_empty():return
 if not hull:
  hull=StaticBody3D.new()
  hull.collision_layer=0
  hull.collision_mask=0
  root.add_child(hull)
  hull.set_meta("fragile",true)
  var piece=CollisionShape3D.new()
  piece.shape=test.shape
  piece.set_meta("piece",{"model":kind,"loose":self})
  hull.add_child(piece)
 hull.transform=Transform3D(frame,center-root.position)
 hull.collision_layer=1

func bump(velocity:Vector3,impulse:float,at:Vector3)->float:
 if impulse<1.98 or not asleep or wet:return .0
 var loss=super.bump(velocity,maxf(4.31,impulse),at)
 if not tall:w=UP.cross(velocity).limit_length(4.18)+UP*turn
 return minf(loss,impulse*.34)
