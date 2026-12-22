extends RefCounted
# Camera-only clearance for interior geometry that is rendered but has no
# collision silhouette on the wall layer. The halls are built from many box
# and cylinder primitives in MultiMeshes; a full physics rebuild would
# duplicate tens of thousands of shapes and change how the player walks, so
# the boom instead sweeps its sphere against the nearby visual boxes.
# Only used while explore.current >= 0. The room is discovered from the
# running SceneTree so dolly.update() keeps its existing signature.
const SOFT_RADIUS=.17
const NEAR_RADIUS=6.5
const HORIZONTAL_MIN=.115
const HEIGHT_MIN=.13
# Solid architectural/visual boxes are never >2 m thick in every axis. Bigger
# volumes are backdrop/void/envelope boxes that merely enclose the hall; the
# camera being "inside" them is normal and they must not collapse the boom.
const THICK_MAX=2.0
const REFRESH=2.2
var enabled=true
var main:Node=null
var room:Node=null
var entries=[]
var near=[]
var center=Vector3(0.,-99999.,0.)
var build_children=-1
var refresh_count=0
var index_ms=0.
var collect_ms=0.
var index_instances=0
var clear_calls=0
var sweeps=0
var soft_hits=0
var blocked_by=""
func _init():
 # The dummy renderer does not retain MultiMesh instance transforms, so the
 # visual index is only meaningful with a real renderer.
 enabled=DisplayServer.get_name()!="headless"
func active()->bool:
 return enabled and not near.is_empty()
func reset():
 room=null
 entries.clear()
 near.clear()
 center=Vector3(0.,-99999.,0.)
 build_children=-1
 index_instances=0
func _discover()->Node:
 if main!=null and is_instance_valid(main):return main
 main=null
 var loop=Engine.get_main_loop()
 if not (loop is SceneTree):return null
 for child in loop.root.get_children():
  if child==null or child is Window:continue
  if child.has_method("update_camera") and child.get("explore")!=null:
   main=child
   break
 return main
func _build(node:Node):
 entries.clear()
 index_instances=0
 var t0=Time.get_ticks_usec()
 for inst in node.find_children("*","MultiMeshInstance3D",true,false):
  if not is_instance_valid(inst):continue
  var m:MultiMesh=inst.multimesh
  if m==null or m.mesh==null:continue
  var mesh=m.mesh
  if not (mesh is BoxMesh or mesh is CylinderMesh):continue
  var mat=mesh.material
  if mat is ShaderMaterial and str(mat.shader.resource_path).contains("glassrail"):continue
  var count=m.instance_count
  if count<=0:continue
  var xf=inst.global_transform
  if not xf.is_finite():continue
  var lo=Vector3(INF,INF,INF)
  var hi=Vector3(-INF,-INF,-INF)
  for i in count:
   var t=xf*m.get_instance_transform(i)
   if not t.is_finite():continue
   var ax=t.basis.x
   var ay=t.basis.y
   var az=t.basis.z
   var ex=(absf(ax.x)+absf(ay.x)+absf(az.x))*.5
   var ey=(absf(ax.y)+absf(ay.y)+absf(az.y))*.5
   var ez=(absf(ax.z)+absf(ay.z)+absf(az.z))*.5
   var c=t.origin
   lo=lo.min(c-Vector3(ex,ey,ez))
   hi=hi.max(c+Vector3(ex,ey,ez))
  var box=AABB(lo,hi-lo)
  if not box.size.is_finite() or box.size.x<.0 or box.size.y<.0 or box.size.z<.0:continue
  entries.append({"inst":inst,"aabb":box,"count":count})
  index_instances+=count
 index_ms=(Time.get_ticks_usec()-t0)*.001
 build_children=node.get_child_count()
func _collect(focus:Vector3):
 near.clear()
 center=focus
 refresh_count+=1
 var t0=Time.get_ticks_usec()
 var area=AABB(focus-Vector3(NEAR_RADIUS,6.5,NEAR_RADIUS),Vector3(NEAR_RADIUS*2.,13.,NEAR_RADIUS*2.))
 for e in entries:
  var bound:AABB=e.aabb
  if not bound.grow(SOFT_RADIUS).intersects(area):continue
  # The selected aircraft and bridge may have changed since the room survey.
  if not is_instance_valid(e.inst):continue
  var inst:MultiMeshInstance3D=e.inst
  var m:MultiMesh=inst.multimesh
  if m==null or m.mesh==null:continue
  var xf=inst.global_transform
  for i in m.instance_count:
   var t=xf*m.get_instance_transform(i)
   var ax=t.basis.x
   var ay=t.basis.y
   var az=t.basis.z
   var sx=ax.length()
   var sy=ay.length()
   var sz=az.length()
   if sx<.0001 or sy<.0001 or sz<.0001:continue
   # Ignore slender posts/fittings and tiny clutter: they would collapse the
   # boom when the player merely stands beside a counter, and a camera
   # brushing past a 4 cm rod never fills the view. Floors, ceilings, boards,
   # counters and walls (thin but wide) all stay.
   var foot=maxf(sx,sz)
   if maxf(foot,sy)<.30:continue
   if foot<.30 and sy>.5:continue
   if sy<.06 and foot<.5:continue
   # Skip enclosing backdrop/void volumes (see THICK_MAX).
   if minf(sx,minf(sy,sz))>THICK_MAX:continue
   var c=t.origin
   var reach=NEAR_RADIUS+maxf(sx,sz)*.7
   if absf(c.x-focus.x)>reach or absf(c.z-focus.z)>reach or absf(c.y-focus.y)>6.5:continue
   var ex=(absf(ax.x)+absf(ay.x)+absf(az.x))*.5
   var ey=(absf(ax.y)+absf(ay.y)+absf(az.y))*.5
   var ez=(absf(ax.z)+absf(ay.z)+absf(az.z))*.5
   var bound_box=AABB(c-Vector3(ex,ey,ez),Vector3(ex*2.,ey*2.,ez*2.)).grow(SOFT_RADIUS)
   near.append({"owner":inst,"center":c,"x":ax/sx,"y":ay/sy,"z":az/sz,"half":Vector3(sx,sy,sz)*.5,"aabb":bound_box})
 collect_ms=(Time.get_ticks_usec()-t0)*.001
# Called once per dolly update. Keeps the visual occluder cache in step with
# the active explore room. Purely read-only towards the game state.
func track(focus:Vector3):
 clear_calls+=1
 if not enabled:return
 var m=_discover()
 if m==null:return
 var ex=m.get("explore")
 if ex==null or not is_instance_valid(ex):return
 if int(ex.get("current"))<0:
  if not near.is_empty() or not entries.is_empty():reset()
  return
 var node=ex.get("room")
 if node==null or not is_instance_valid(node):node=ex.get("interior")
 if node==null or not is_instance_valid(node):
  if not near.is_empty():reset()
  return
 if node!=room:
  reset()
  room=node
  _build(node)
 elif entries.is_empty() and node.get_child_count()!=build_children:
  _build(node)
 if entries.is_empty():return
 if center.distance_squared_to(focus)>REFRESH*REFRESH:_collect(focus)
# Sweep the camera sphere from `from` along `dir` (length metres) against the
# cached visual boxes. Returns the clear distance (0 when already inside).
# Exact swept sphere against an oriented box: in the box's metric frame the
# squared distance outside the slab is piecewise quadratic, split at the six
# slab-entry roots of the three axes. Thin boards therefore inflate by the
# sphere radius only, never by their smallest axis ratio.
func clear(from:Vector3,dir:Vector3,length:float)->float:
 if near.is_empty():return length
 sweeps+=1
 var to=from+dir
 var best=1.
 blocked_by=""
 var r2=SOFT_RADIUS*SOFT_RADIUS
 for b in near:
  var bound:AABB=b.aabb
  if bound.intersects_segment(from,to)==null:continue
  if not is_instance_valid(b.owner) or not b.owner.is_visible_in_tree():continue
  var rel:Vector3=from-b.center
  var ax:Vector3=b.x
  var ay:Vector3=b.y
  var az:Vector3=b.z
  var u0=Vector3(rel.dot(ax),rel.dot(ay),rel.dot(az))
  var dv=Vector3(dir.dot(ax),dir.dot(ay),dir.dot(az))
  var h:Vector3=b.half
  var ts=PackedFloat32Array([0.,1.])
  for axis in 3:
   var d=dv[axis]
   if absf(d)>.0000001:
    var t1=(h[axis]-u0[axis])/d
    var t2=(-h[axis]-u0[axis])/d
    if t1>0. and t1<1.:ts.append(t1)
    if t2>0. and t2<1.:ts.append(t2)
  ts.sort()
  var hit=1.1
  for j in range(ts.size()-1):
   var a=ts[j]
   var bb=ts[j+1]
   if bb-a<.0000001:continue
   var mid=(a+bb)*.5
   var A=.0
   var B=.0
   var C=-r2
   for axis in 3:
    var um=u0[axis]+dv[axis]*mid
    var sgn=0.
    if um>h[axis]:sgn=1.
    elif um<-h[axis]:sgn=-1.
    if sgn==0.:continue
    var aa=sgn*dv[axis]
    var cc=sgn*u0[axis]-h[axis]
    A+=aa*aa
    B+=2.*aa*cc
    C+=cc*cc
   if A<.000000001:
    if C<=0.:
     hit=a
     break
   else:
    var disc=B*B-4.*A*C
    if disc>=0.:
     var sq=sqrt(disc)
     var r1=(-B-sq)/(2.*A)
     var r2b=(-B+sq)/(2.*A)
     if r1<=bb and r2b>=a:
      var tt=maxf(a,r1)
      if tt<=bb and tt<hit:hit=tt
      if hit<1.1:break
  if hit<best:
   best=hit
   blocked_by="half=%s center=%s" % [str(h.snapped(Vector3.ONE*.01)),str(b.center.snapped(Vector3.ONE*.01))]
   if best<=.0001:break
 if best>=.9995:return length
 var out=best*length
 if out<length-.0005:soft_hits+=1
 return maxf(.0,out-.005)