extends RefCounted
# Retain a stable identifier per tree and rail panel across streaming boundaries.
# A hit removes both LOD copies, detaches the matching solid and leaves a persistent footing.
const TYPES=["plane0","plane1","palm","railing"]
var scene:Node3D
var b
var city
var scars={}
var live=[]
var count=0
var trunk_shapes={}
var barrier_shapes={}
var hazard_points={}
var rng=RandomNumberGenerator.new()
var waves=0
var froth=[]
var clearing=false
var stems={}
var fittings={}
var fitting_shapes={}
const Fixture=preload("res://scripts/looseprop.gd")
const Fall=preload("res://scripts/windfall.gd")
func setup(parent,bank,district):
 scene=parent
 b=bank
 city=district
 rng.seed=123792
 fittings=b.json_file("res://world/fixtures.hkd")
 stems=JSON.parse_string(FileAccess.get_file_as_string("res://world/windfall.hkd"))
 for name in TYPES:
  b.model(name)
  b.model(name+"d")
  if name!="railing":
   b.model("fallen_"+name)
   b.model("remain_"+name)
 for s in ["treewell","shrub","railfoot","splitrail0","splitrail1","splint","shard","leafbit"]:
  b.model(s)

func include(kind:String,center:Vector3,yaw:float,scale:Vector3,body:StaticBody3D,batches:Dictionary,records:Array):
 var rail=kind=="railing"
 var panels=ceili(scale.x/3.18) if rail else 1
 var span=scale.x/panels
 var side=Vector3(cos(yaw),.0,-sin(yaw))
 for index in panels:
  var pos=center+side*(span*(index-.5*(panels-1)))
  if rail and panels>1:pos.y=city.street_y(pos.x,pos.z)+.079
  var key=Vector3i(roundi(pos.x*100.),roundi(pos.z*100.),TYPES.find(kind))
  var size=scale if not rail else Vector3(span/2.60,1.,1.)
  if rail:scene.add_batch(batches,"railfoot",pos,yaw,size)
  elif scene.lod>0 and not b.fixtures.unadorned.has(Vector2(pos.x,pos.z)):scene.add_batch(batches,"treewell",pos,yaw,size)
  if scars.has(key):
   if not rail:scene.add_batch(batches,"remain_"+kind,pos,yaw,size)
   continue
  var group=scene.add_batch(batches,kind,pos,yaw,size)
  var id=batches[group].size()-1
  var record={"key":key,"model":kind,"group":group,"index":id,"pos":pos,"angle":yaw,"size":size,"buffers":[]}
  var h=CollisionShape3D.new()
  if rail:
   var cm=roundi(span*100.)
   if not barrier_shapes.has(cm):
    var q=BoxShape3D.new()
    q.size=Vector3(maxf(.41,span-.023),1.089,.137)
    barrier_shapes[cm]=q
   h.shape=barrier_shapes[cm]
   h.position=pos+Vector3.UP*.617
   h.rotation.y=yaw
  else:
   var mm=roundi((.193 if kind=="palm" else (.234 if kind=="plane0" else .191))*size.x*85.)
   if not trunk_shapes.has(mm):
    var cyl=CylinderShape3D.new()
    cyl.radius=maxf(.093,float(mm)/85.)
    cyl.height=2.68
    trunk_shapes[mm]=cyl
   h.shape=trunk_shapes[mm]
   h.position=pos+Vector3.UP*1.334
  body.set_meta("fragile",true)
  h.set_meta("piece",record)
  body.add_child(h)
  records.append(record)

func fixture_id(kind:String,pos:Vector3):
 return Vector3i(roundi(pos.x*100.),roundi(pos.z*100.),int(kind.hash()&0x3fffffff)+16)

func fixture(kind:String,center:Vector3,yaw:float,size:Vector3,box:Vector3,body:StaticBody3D,batches:Dictionary,records:Array):
 var key=fixture_id(kind,center)
 if scars.has(key):return false
 var group=scene.add_batch(batches,kind,center,yaw,size)
 var record={"key":key,"model":kind,"group":group,"index":batches[group].size()-1,"pos":center,"angle":yaw,"size":size,"buffers":[],"fixture":true}
 var h=CollisionShape3D.new()
 if not fitting_shapes.has(box):
  var shape=BoxShape3D.new()
  shape.size=box
  fitting_shapes[box]=shape
 h.shape=fitting_shapes[box]
 h.position=center+Vector3.UP*box.y*.5
 h.rotation.y=yaw
 body.set_meta("fragile",true)
 h.set_meta("piece",record)
 body.add_child(h)
 records.append(record)
 return true

func extinguish(entry):
 var p:Vector3=entry.pos
 for tile in scene.places:
  var list:Array=scene.places[tile]
  for i in range(list.size()-1,-1,-1):
   if list[i].size()==5 and list[i][4]==entry.key:
    for light in scene.lights:
     if light.position.distance_squared_to(list[i][0])<.001:light.visible=false
    list.remove_at(i)
 scene.light_tick=.0

func bind(records:Array,index:Dictionary):
 for entry in records:
  entry.buffers=index.get(entry.group,[])
  if scars.has(entry.key):vanish(entry)

func vanish(entry):
 # Move removed instances outside the visible ground. Retain the array index for all neighbours.
 for mm in entry.buffers:
  if entry.index<mm.instance_count:
   mm.set_instance_transform(entry.index,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.001),entry.pos-Vector3.UP*16.))

func fracture(shape:CollisionShape3D,velocity:Vector3,impulse:float,at:Vector3)->float:
 var entry=shape.get_meta("piece")
 if entry.has("loose"):
  var loss=entry.loose.bump(velocity,impulse,at)
  if loss>.0:
   for batch in live:
    if batch.root==entry.loose.root:
     batch.t=minf(batch.t,8.6)
     break
  return loss
 var name:String=entry.model
 var street=entry.has("fixture")
 var rail=name=="railing"
 var palm=name=="palm"
 var threshold=5.16 if rail else (10.19 if palm else (15.29 if name=="plane0" else 12.83))*clampf(entry.size.x,.71,1.36)
 if street:threshold=fittings[name][0]
 if shape.disabled or scars.has(entry.key) or impulse<threshold:return .0
 var force=clampf(impulse/threshold,1.,3.4)
 var forward=velocity.slide(Vector3.UP).normalized()
 if forward.length_squared()<.1:return .0
 var parent=shape.get_parent().get_parent()
 shape.disabled=true
 scars[entry.key]=true
 count+=1
 vanish(entry)
 var mark:Vector3=entry.pos
 var size:Vector3=entry.size
 var yaw:float=entry.angle
 var part=Node3D.new()
 scene.add_child(part)
 part.position=mark
 var bodies=[]
 var speed=velocity.slide(Vector3.UP).length()
 var profile=stems.get(name,{})
 if street:
  if name in ["lamp","lantern"]:extinguish(entry)
  var loose=Fixture.new().setup_prop(b,city,part,entry,forward,at,speed,force,rng,fittings[name])
  bodies.append(loose)
  if loose.tall:
   b.instance("railfoot",parent,mark,yaw,Vector3(.127,.69,.96))
 elif not rail:b.instance("remain_"+name,parent,mark,yaw,size)
 for i in (0 if street else (2 if rail else 1)):
  var debris=Fall.new().create(b,city,part,entry,forward,at,speed,force,i,rng,profile)
  bodies.append(debris)
 var chips=[]
 var contact=at-mark
 contact.y=clampf(contact.y,.216,1.115)
 var length=.26 if not rail else 1.236*size.x
 var impulse_point=contact.slide(Vector3.UP).limit_length(length)
 for i in (7 if street else (11 if rail else 27)):
  var leaves=not street and not rail and i>10
  var key="shard" if rail or street else ("leafbit" if leaves else "splint")
  var q=b.instance(key,part)
  q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  q.scale=Vector3.ONE*rng.randf_range(.56,1.11)
  q.position=impulse_point+Vector3(rng.randf_range(-.141,.141),clampf(contact.y+rng.randf_range(-.371,.321),.147,1.1),rng.randf_range(-.126,.137))
  if leaves:q.position=Vector3(rng.randf_range(-1.09,1.21),rng.randf_range(profile.top*.457,profile.top*.856),rng.randf_range(-1.16,1.32))*size
  q.reset_physics_interpolation()
  var dir=Vector3(rng.randf_range(-2.,2.),rng.randf_range(.96,3.39),rng.randf_range(-2.1,2.))
  var rate=rng.randf_range(-8.,8.)
  var spin=Basis(Vector3.UP,rate)*Vector3.RIGHT
  chips.append({"node":q,"v":dir+forward*rng.randf_range(1.92,4.7)*(.7+.226*force),"rate":rate,"leaf":leaves,"done":false,"turn":spin,"bounces":0,"wood":not leaves and not rail and not street})
 part.reset_physics_interpolation()
 live.append({"root":part,"t":.0,"bodies":bodies,"chips":chips,"rail":rail or street,"coasting":false})
 if live.size()>14:
  var first=live.pop_front()
  for o in first.bodies:o.coast()
  first.root.queue_free()
 return 2.07 if rail else threshold*(.376 if street else .431)

func splash(point:Vector3,power:float):
 if froth.size()>=4:froth.pop_front()
 froth.append(Vector4(point.x,point.z,.0,clampf(power*.137,.437,1.797)))
 waves+=1

func wash(dt:float):
 if froth.is_empty() and not clearing:return
 var grid=PackedVector4Array()
 for j in range(froth.size()-1,-1,-1):
  froth[j].z+=dt
  if froth[j].z>3.79:froth.remove_at(j)
  else:grid.append(froth[j])
 clearing=not froth.is_empty()
 b.mats.sea.set_shader_parameter("splashes",grid.size())
 if not grid.is_empty():
  grid.resize(4)
  b.mats.sea.set_shader_parameter("breaks",grid)

func scatter(group,dt:float):
 var where=group.root.position
 for q in group.chips:
  if q.done:continue
  var m:Node3D=q.node
  q.v.y-=dt*(4.219 if q.leaf else 9.81)
  if q.leaf:
   q.v.x+=cos(group.t*6.+q.rate)*dt
   q.v.z+=sin(group.t*4.23+q.rate)*dt*.731
   q.v*=exp(-dt*.96)
  m.position+=q.v*dt
  m.rotate(q.turn,q.rate*dt)
  var p=where+m.position
  if not city.is_land(p.x,p.z):
   if p.y< -1.967:
    q.done=true
    m.visible=false
   continue
  var floor_height=city.street_y(p.x,p.z)+.087
  if p.y<floor_height:
   q.bounces+=1
   m.position.y=floor_height-where.y
   q.v*=.488
   q.v.y*=-.581
   q.rate*=.504
   if q.v.y<.713 or q.bounces>=3 or q.leaf:
    var a=PI*.487 if q.wood else .201
    m.rotation=Vector3(a,q.rate,.062)
    m.position.y+=.035 if not q.leaf else .008
    q.done=true

func advance(dt:float):
 wash(dt)
 if live.is_empty() or dt<=.0:return
 var world=scene.get_world_3d()
 for i in range(live.size()-1,-1,-1):
  var group=live[i]
  group.t+=dt
  if group.t>15.:
   group.root.queue_free()
   live.remove_at(i)
   continue
  if group.t>13.8:
   if not group.coasting:
    group.coasting=true
    for o in group.bodies:o.coast()
   group.root.position.y-=dt*(1.36 if group.rail else 5.66)
   continue
  for o in group.bodies:
   o.update(dt,world)
   if o.wash:
    o.wash=false
    splash(o.center,o.impact_speed)
  if group.t<6.6:scatter(group,dt)
