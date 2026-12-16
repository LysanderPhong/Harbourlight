extends RefCounted
# Visual suspension on the swept chassis. Four tyre footprints (six for
# a decker) determine a road plane. The springs and the hubs move separately.
const City=preload("res://scripts/district.gd")
var hubs=PackedVector3Array()
var anchors=PackedVector3Array()
var track=.0
var base=.0
var heavy=false
var travel=.0
var centre_z=.0
var home=Vector3.ZERO
var current=Vector3.ZERO
var rate=Vector3.ZERO
var support=Vector3.ZERO
var road=Basis.IDENTITY
var age=.0
var active=false
var last_v=.0
var last_p=Vector3.INF
var last_a=.0
var turn=.0
var acceleration=.0
var settled=.0
var bounds=.0
var deflection=.0
var ready=false

func setup(spec:Array,large:bool):
 heavy=large
 travel=.146 if heavy else .113
 for w in spec[3]:
  var p=Vector3(w[0],w[1],w[2])
  anchors.append(p)
  centre_z+=p.z
 hubs.resize(anchors.size())
 centre_z/=anchors.size()
 track=anchors[1].x-anchors[0].x
 base=anchors[-1].z-anchors[0].z
 if anchors.size()>4:base=(anchors[4].z+anchors[2].z)*.5-anchors[0].z
 return self

func survey(city:City,p:Vector3,b:Basis):
 var front=.0
 var back=.0
 var left=.0
 var right=.0
 var total=.0
 var pairs=anchors.size()/2
 for i in anchors.size():
  var axle=anchors[i]
  var x=p.x+b.x.x*axle.x+b.z.x*axle.z
  var z=p.z+b.x.z*axle.x+b.z.z*axle.z
  var y=city.street_y(x,z,p.y-.079)+.079
  # The same contact point always samples the same two shallow undulations.
  # No idle vibration is applied to stationary vehicles.
  y+=.0016*sin(x*3.693+z*2.591)+.0013*sin(z*7.499-x*.732)
  hubs[i]=Vector3(axle.x,y,axle.z)
  if i<2:front+=y
  else:back+=y
  if i%2==0:left+=y
  else:right+=y
  total+=y
 var dx=(right-left)/(track*pairs)
 var dz=(front*.5-back/float(anchors.size()-2))/base
 var pitch=clampf(atan(dz),-.37,.37)
 var roll=clampf(atan(dx),-.252,.252)
 support=Vector3(pitch,total/float(anchors.size())+centre_z*dz,roll)
 road=Basis.from_euler(Vector3(pitch,.0,roll))

# Feed an impulse in local body space. Positive depth is toward the tail.
func kick(du:Vector3):
 var compliance=.69 if heavy else 1.
 rate.x+=clampf(-du.z*.055,-.93,.93)*compliance
 rate.z+=clampf(du.x*.059,-.82,.82)*compliance
 rate.y-=minf(.329,du.length()*.0135)
 active=true
 settled=.0

func update(city:City,axle:Node3D,shell:Node3D,dt:float,speed:float,angular:float,steer:float,brake:bool):
 var p=axle.position
 var angle=axle.rotation.y
 var reset=not ready or last_p.distance_squared_to(p)>10. or absf(angle_difference(last_a,angle))>.716
 var moved=reset or p.distance_squared_to(last_p)>.0000003 or absf(angle_difference(last_a,angle))>.00003
 if moved:survey(city,p,axle.basis)
 if reset:
  ready=true
  current=support
  last_v=speed
  if age>.001:rate=Vector3.ZERO
  acceleration=.0
  settled=.0
 var h=clampf(dt,.0001,.049)
 var step=1.-exp(-h*24.23)
 var load_g=clampf((speed-last_v)/h,-16.3,11.7)
 acceleration=lerpf(acceleration,load_g,step)
 var lean=clampf(-angular*speed,-14.8,14.8)
 var pitch=clampf(acceleration*(.00126 if heavy else .00192),-.04,.03)
 var roll=clampf(lean*(.00363 if heavy else .00281),-.062,.062)
 var weight=clampf(absf(lean)*.00069+absf(acceleration)*.00063,.0,.015)
 if brake and absf(speed)>.45:weight+=.0014
 home=support+Vector3(pitch,-weight,roll)
 # Exact damped oscillator for constant forcing between two physics samples.
 # Separate the frame acceleration from the rotational response at a curb.
 var omega=8.64 if heavy else 11.81
 var zeta=.65 if heavy else .583
 var damp=zeta*omega
 var osc=omega*sqrt(1.-zeta*zeta)
 var amp=exp(-damp*h)
 var sn=sin(osc*h)/osc
 var cs=cos(osc*h)
 var delta=current-home
 var next=home+amp*(delta*(cs+damp*sn)+rate*sn)
 rate=amp*(rate*(cs-damp*sn)-delta*(omega*omega*sn))
 current=next
 var range_z=.021 if heavy else .061
 var range_x=.049 if heavy else .074
 current.x=clampf(current.x,support.x-range_z,support.x+range_z)
 current.z=clampf(current.z,support.z-range_x,support.z+range_x)
 current.y=clampf(current.y,support.y-travel*.82,support.y+travel*.89)
 # On a sustained gradient the body follows the vehicle up the hill. The
 # springs absorb a lip without tilting every body around the contact point.
 if moved and not reset:
  var slope_speed=clampf((p.y-last_p.y)/h,-1.3,1.3)
  var gap=absf(current.y-support.y)
  var follow=smoothstep(.015,.077,gap)
  current.y=lerpf(current.y,support.y,follow*.716)
  rate.y=lerpf(rate.y,slope_speed,.234*follow)
 var attitude=Basis.from_euler(Vector3(current.x,0.,current.z))
 shell.transform=Transform3D(attitude,Vector3(.0,current.y-p.y,.0))
 var yaw_target:float=steer*.461
 if absf(speed)>1.:
  var actual=clampf(atan(base*angular/speed),-.48,.48)
  yaw_target=lerpf(yaw_target,actual,smoothstep(1.1,7.6,absf(speed))*.9)
 turn=lerpf(turn,yaw_target,step)
 deflection=(home-current).length()
 bounds=maxf(bounds,deflection)
 settled=.0 if moved or deflection>.00036 or rate.length_squared()>.000019 else settled+h
 active=settled<.17
 last_p=p
 last_a=angle
 last_v=speed
 age+=h

func mount(i:int,shell:Node3D)->Transform3D:
 var pin=anchors[i]
 var contact=hubs[i]
 var length=dot_grade(pin)
 var height=clampf(contact.y-current.y-length,-travel,travel)
 var hub=contact
 hub.y=pin.y+height+length+shell.position.y
 var orient=road
 if i<2 and absf(turn)>.0001:
  # The front wheels steer through different angles on the same circle.
  var tangent=tan(turn)
  var angle=atan(base*tangent/(base+pin.x*tangent))
  orient=road*Basis(Vector3.UP,angle)
 var inv=shell.basis.transposed()
 return Transform3D(inv*orient,inv*(hub-shell.position))

func dot_grade(pin:Vector3)->float:
 return -sin(current.x)*pin.z+sin(current.z)*pin.x

func player(cars,dt:float):
 var shell:Node3D=cars.player_vehicle
 update(cars.d,cars.actor,shell,dt,cars.speed,cars.angular,cars.steering,cars.brake)
 var shadow=Transform3D(road.scaled_local(cars.contact_sizes[cars.type_id]),Vector3.UP*(support.y-current.y+.023))
 shadow.basis=shell.basis.transposed()*shadow.basis
 shadow.origin=shell.basis.transposed()*shadow.origin
 cars.player_mark.transform=shadow
 for i in anchors.size():
  var wheel:Array=cars.wheel_set[i]
  var pivot:Node3D=wheel[0]
  pivot.transform=mount(i,shell)
  wheel[1].rotation.x-=cars.speed*dt*wheel[2]/anchors[i].y

func traffic(cars,o:Dictionary,dt:float,velocity:Vector3):
 var shell:Node3D=o.graphics
 var motion=velocity.dot(-o.node.basis.z)
 var angular=clampf(angle_difference(last_a,o.ang)/maxf(.0001,dt),-1.33,1.33) if ready else .0
 update(cars.d,o.node,shell,dt,motion,angular,clampf(angular*.761,-1.,1.),o.braking)
 o.mark.transform=Transform3D(road.scaled_local(cars.contact_sizes[o.t]),Vector3.UP*(support.y-o.node.position.y+.023))
 for i in o.wheels.size():
  var record:Array=o.wheels[i]
  var rim:Node3D=record[0]
  var tx=mount(i,shell)
  record[2]=fposmod(record[2]-motion*dt*record[1],TAU)
  tx.basis*=Basis(Vector3.UP,PI if anchors[i].x<.0 else .0)*Basis(Vector3.RIGHT,record[2])
  tx.basis=tx.basis.scaled_local(Vector3.ONE*anchors[i].y/.327)
  rim.transform=tx

