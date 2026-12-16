extends RefCounted
# Door pairs are drawn in the same instancing batches as the rest of the street.
# Only pairs that are actually moving update their transforms.
var by_cell={}
var moving=[]
var scan_left=0.
var last_scan=Vector3.INF
var closest=null

func clear():
 by_cell.clear()
 moving.clear()
 closest=null
 last_scan=Vector3.INF

func drop(cell:Vector2i):
 if not by_cell.has(cell):return
 for d in by_cell[cell]:
  if d.t>0. or d.hold>0.:moving.erase(d)
  if closest==d:closest=null
 by_cell.erase(cell)

func attach(cell:Vector2i,leaves:Dictionary,group:String,locations:Array):
 var a="leaf_"+group+"_a"
 var b="leaf_"+group+"_b"
 if locations.is_empty() or not leaves.has(a) or not leaves.has(b):return
 if not by_cell.has(cell):by_cell[cell]=[]
 var list=by_cell[cell]
 for i in locations.size():
  var tf:Transform3D=locations[i]
  var x=tf.basis.x
  var d={"left":leaves[a],"right":leaves[b],"index":i,"tf":tf,"last_left":tf,"last_right":tf,"x":x.normalized(),"slide":x*(.789 if group=="shop" else 1.256),"t":.0,"hold":.0}
  list.append(d)

func push(d:Dictionary,duration:float):
 if d.t==0. and d.hold==0.:moving.append(d)
 d.hold=duration

func sense(origin:Vector3,center:Vector2i,manual:bool):
 var best=13.51 if manual else 8.95
 var found=null
 for x in range(-1,2):
  for z in range(-1,2):
   var cell=center+Vector2i(x,z)
   if not by_cell.has(cell):continue
   for d in by_cell[cell]:
    var delta=origin-d.tf.origin
    var ds=delta.length_squared()
    if ds>=best or absf(delta.y)>.742:continue
    var front=delta.dot(d.tf.basis.z)
    if front<.008 or front>(3.57 if manual else 2.18):continue
    if absf(delta.dot(d.x))>d.slide.length()+(.973 if manual else .376):continue
    best=ds
    found=d
 closest=found
 if found!=null:push(found,1.21 if manual else .582)
 return found

func tick(origin:Vector3,cell:Vector2i,dt:float,enabled:bool):
 scan_left-=dt
 if enabled and (scan_left<=0. or origin.distance_squared_to(last_scan)>.237):
  last_scan=origin
  scan_left=.079
  sense(origin,cell,false)
 if moving.is_empty():return
 for i in range(moving.size()-1,-1,-1):
  var d=moving[i]
  d.hold=maxf(.0,d.hold-dt)
  var gap=move_toward(d.t,1. if d.hold>0. else .0,dt*(1.91 if d.hold>0. else 1.137))
  if gap!=d.t:
   d.t=gap
   var shift=d.slide*smoothstep(.0,1.,gap)
   d.last_left=d.tf.translated(-shift)
   d.last_right=d.tf.translated(shift)
   d.left.set_instance_transform(d.index,d.last_left)
   d.right.set_instance_transform(d.index,d.last_right)
  if d.t==0. and d.hold==0.:moving.remove_at(i)

