extends RefCounted
# Passenger camera, in metres relative to the L1 threshold on the cabin centreline.
const Cabin=preload("res://scripts/hkia_t1/cabin.gd")
const Human=preload("res://scripts/human.gd")
const CLEAR=.074
var cabin
var actor
var rows=[]
var plan=preload("res://scripts/hkia_t1/seat_plan.gd").new()
var row=0
var column=0
var selected=Vector3.ZERO
var label=""
var seated=false
var third=false
var yaw=.0
var pitch=.0
var zoom=.84
var fov=77.
var near_boxes:Array[AABB]=[]
var aperture=Vector2.INF
var observer=Vector3.ZERO
var manual=false
var distance0=100.
var external=Vector2.ZERO
var previous=Vector3.INF
const Pose=preload("res://scripts/hkia_t1/seat_pose.gd")
var cushion
var released
var settled=.0
var rest_time=.0
var cut=true
var last_eye=Vector3.INF

func render_pose():
 # At 3.5x the aircraft travels several metres between two physics ticks.
 # Use the interpolated pose for the cabin shader, so the liner cannot slide.
 if seated and is_instance_valid(cabin):
  var drawn=cabin.get_global_transform_interpolated().translated_local(cabin.origin)
  cabin.surface.set_shader_parameter("to_cabin",drawn.affine_inverse())


func boarding(t):
 var parked=t.stands.cabin
 if is_instance_valid(parked):
  previous=parked.inverse*t.local()-parked.origin
  if previous.z<1.35:previous=Vector3.INF

func build(tr):
 cabin=Cabin.new()
 cabin.airborne=true
 cabin.model=tr.model
 cabin.flight=tr.t.traveller()
 cabin.radius=tr.g.cam.far
 cabin.position=Vector3(-Cabin.AXIS,Cabin.LEVEL[tr.model],Cabin.DOOR[tr.model]-Cabin.DEPTH)
 tr.jet.add_child(cabin)
 cabin.setup(tr.t.e)
 cabin.name="PassengerDeck"
 var wide=cabin.is_widebody()
 var nearest=INF
 for kind in ["suite","club","tour","slim"]:
  var group=cabin.get_node_or_null("Seats_"+kind)
  if not group:continue
  var premium=kind in ["suite","club"]
  var letters=("ADGK" if wide else "ACHK") if premium else ("ABCDEFGHJK" if wide else "ABCHJK")
  var positions=cabin.chairs.locations[kind]
  for i in positions.size():
   var v=positions[i]
   if i%letters.length()==0:rows.append({"p":[],"letters":letters,"premium":premium,"material":group.material_override,"offset":i})
   rows.back().p.append(v)
   var cost=v.distance_squared_to(previous)
   if previous==Vector3.INF:
    # Start beside a real open window forward of the wing.
    cost=INF
    if i%letters.length()==0:
     for w in (cabin.upper_windows if v.y>1. else cabin.sightlines):
      var dz=w.x-v.z
      if dz<-.39 or dz>.055:continue
      cost=minf(cost,absf(v.z-(8. if wide else 5.6))+absf(dz+.15)*4.)
   if cost<nearest:
    nearest=cost
    row=rows.size()-1
    column=i%letters.length()
 # Both sides use the same cut-outs. Cache them per row so the seat
 # selector and the first-person lens agree, including at exit rows.
 var saved_row=rows[row]
 if cabin.twin():
  rows.sort_custom(func(a,b):return a.p[0].y<b.p[0].y if a.p[0].y!=b.p[0].y else a.p[0].z<b.p[0].z)
  row=rows.find(saved_row)
 for info in rows:
  var best=Vector2.INF
  var z=info.p[0].z
  for w in (cabin.upper_windows if info.p[0].y>1. else cabin.sightlines):
   var dz=w.x-z
   if dz>=-.405 and dz<=.075 and absf(dz+.155)<absf(best.x-z+.155):best=w
  info.window=best
 actor=Human.new()
 cabin.add_child(actor)
 actor.build(tr.g.avatar.skin_id,true)
 actor.sitting=true
 actor.rotation.y=PI
 actor.visible=false
 select_seat(row,column)
 if previous==Vector3.INF:yaw=PI*.5

func select_seat(r:int,idx:int):
 cut=true
 row=clampi(r,0,rows.size()-1)
 var info=rows[row]
 column=clampi(idx,0,info.p.size()-1)
 selected=info.p[column]
 label="%02d%s %s"%[row+1,info.letters[column],"公务舱" if info.premium else "经济舱"]
 if cabin.twin():label=("上层 " if selected.y>1. else "主层 ")+label
 var index=info.offset+column
 if cushion!=info.material or index!=cushion.get_shader_parameter("seated_index"):
  if released:
   released.set_shader_parameter("released_index",-1)
   released.set_shader_parameter("recovery",.0)
  released=cushion
  if released:
   released.set_shader_parameter("released_index",released.get_shader_parameter("seated_index"))
   released.set_shader_parameter("seated_index",-1)
   released.set_shader_parameter("recovery",smoothstep(.0,.59,settled))
  cushion=info.material
  cushion.set_shader_parameter("seated_index",index)
  settled=.0
  motion(.0)
  actor.set_deck(cabin.origin.y+selected.y,cabin.origin.y+selected.y+.504)
 aperture=info.window if column==0 or column==info.p.size()-1 else Vector2.INF
 # Build only on changing seat. A swept, padded lens tests the nearby backrests,
 # suite shells, dividers, exit plugs, bins and sidewalls before placing the eye.
 near_boxes.clear()
 var area=AABB(selected-Vector3(1.72,0,1.72),Vector3(3.44,2.1,3.44))
 for box in cabin.camera_solids:
  if area.intersects(box):near_boxes.append(box.grow(CLEAR))
 for j in range(maxi(0,row-2),mini(rows.size(),row+3)):
  var suite=rows[j].premium and cabin.is_widebody()
  for p in rows[j].p:
   if absf(p.x-selected.x)>1.85:continue
   var half=.35 if suite else (.271 if rows[j].premium else .217)
   near_boxes.append(AABB(p+Vector3(-half,.31,.107),Vector3(half*2.,.953,.348)).grow(CLEAR))
   var top=1.406 if suite else 1.26
   near_boxes.append(AABB(p+Vector3(-half,1.15,.063),Vector3(half*2.,top-1.15,.397)).grow(CLEAR))
   if suite:
    near_boxes.append(AABB(p+Vector3(-half,.42,.305),Vector3(.7,1.0,.17)).grow(CLEAR))
    for s in [-1.,1.]:
     near_boxes.append(AABB(p+Vector3(s*.322-.047,.48,-.124),Vector3(.094,.90,.622)).grow(CLEAR))

func motion(dt):
 if not seated and dt>0.:return
 rest_time+=dt
 settled+=dt
 var weight=smoothstep(.0,.59,settled)
 if settled<1.1 or dt==.0:
  cushion.set_shader_parameter("load_factor",weight)
  if released:
   var fraction=1.-smoothstep(.0,.46,settled)
   released.set_shader_parameter("recovery",minf(fraction,float(released.get_shader_parameter("recovery"))))
   if fraction<=.0:
    released.set_shader_parameter("released_index",-1)
    released=null
 if actor.visible and dt>.0:actor.animate(dt,.0,false,false,.0)
 Pose.rest(actor,cabin.origin+selected,weight,rest_time)

func next_column(from_row,from_col,to_row,dc):
 var dest=rows[to_row]
 var source=rows[from_row]
 if dest.letters==source.letters:return clampi(from_col+dc,0,dest.p.size()-1)
 # Preserve the letter across a cabin change where possible, especially
 # C/H (aisle) on narrow bodies. For missing letters use physical proximity.
 var idx=dest.letters.find(source.letters[from_col])
 if idx>=0:return idx
 var best=INF
 for i in dest.p.size():
  var d=absf(dest.p[i].x-source.p[from_col].x)
  if d<best:
   best=d
   idx=i
 return idx

func shift(dr,dc):
 var r=clampi(row+dr,0,rows.size()-1)
 select_seat(r,next_column(row,column,r,dc))

func toggle(tr,on):
 plan.active=false
 cut=true
 if on and not is_instance_valid(cabin):build(tr)
 seated=on
 tr.jet.set_instance_shader_parameter("docking",2. if seated else .0)
 cabin.visible=seated
 tr.g.cam.near=.026 if seated else .08
 tr.view=0
 tr.window.visible=false
 if not seated:tr.g.notice("机外跟拍    ·    E 回到 "+label)

func input_key(tr,k):
 if plan.key(self,tr,k):return true
 if k==KEY_R:
  yaw=0.
  pitch=0.
  zoom=.84
  fov=77.
  manual=false
  return true
 if k==KEY_E:
  toggle(tr,not seated)
 elif k==KEY_C or (k==KEY_V and seated):
  if not seated:toggle(tr,true)
  third=not third
  cut=true
 elif k in [KEY_A,KEY_D,KEY_S,KEY_W,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_PAGEUP,KEY_PAGEDOWN]:
  if not seated:toggle(tr,true)
  var step=5 if k in [KEY_PAGEUP,KEY_PAGEDOWN] else 1
  var dr=int(k in [KEY_DOWN,KEY_S,KEY_PAGEDOWN])-int(k in [KEY_UP,KEY_W,KEY_PAGEUP])
  var dc=int(k in [KEY_RIGHT,KEY_D])-int(k in [KEY_LEFT,KEY_A])
  shift(dr*step,dc)
 else:return false
 if seated:tr.g.notice(label+"   ·   "+("第三人称" if third else "第一人称")+"   ·   WASD 换座    V 切换    E 机外",1.85)
 return true

func move(tr,dx,dy,scroll=.0):
 if seated:
  yaw=wrapf(yaw-dx,-PI,PI)
  pitch=clampf(pitch-dy,-1.48,1.48)
  if third:zoom=clampf(zoom+scroll*.081,.37,1.39)
  else:fov=clampf(fov+scroll*3.,48.,91.)
 else:
  if not manual:
   if tr.view!=0:
    var right=tr.view==1
    toggle(tr,true)
    third=false
    select_seat(row,rows[row].p.size()-1 if right else 0)
    yaw=-PI*.5 if right else PI*.5
    move(tr,dx,dy,scroll)
    return
   var offset=tr.jet.basis.inverse()*(tr.g.cam.global_position-tr.jet.position)-Vector3(0,0,30.)
   external=Vector2(atan2(offset.x,offset.z),asin(clampf(offset.normalized().y,-1.,1.)))
   distance0=clampf(offset.length(),61.,190.)
   manual=true
  external.x=wrapf(external.x-dx,-PI,PI)
  external.y=clampf(external.y+dy,-1.47,1.47)
  distance0=clampf(distance0+scroll*5.,61.,190.)

func orbit(tr,center):
 var away=Basis(Vector3.UP,external.x)*Basis(Vector3.RIGHT,-external.y)*Vector3.BACK
 var eye=center+tr.jet.basis*away*distance0
 eye.y=maxf(eye.y,tr.field.origin.y+2.6)
 var cam=tr.g.cam
 cam.global_position=eye
 cam.look_at(center,tr.jet.basis.y)
 cam.fov=53.

func limit_arm(start:Vector3,end:Vector3)->Vector3:
 var finish=end
 for box in near_boxes:
  var hit=box.intersects_segment(start,finish)
  if hit!=null:
   finish=start.move_toward(hit,maxf(.0,start.distance_to(hit)-.009))
 return finish

func camera(tr):
 if tr.g.hide_hud:plan.active=false
 var tf=cabin.global_transform.translated_local(cabin.origin)
 cabin.surface.set_shader_parameter("to_cabin",tf.affine_inverse())
 var cam=tr.g.cam
 var rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
 var eye=selected+Vector3(0,1.257,-.061)
 actor.visible=false
 if third:
  # Pivot above the crown. Raise the boom over the seat, then shorten it
  # continuously against the nearest padded solid (including the seat itself).
  var high=rows[row].premium and cabin.is_widebody()
  var pivot=selected+Vector3(0,1.50,-.044)
  # At A/K the swept shoulder sits inboard of the curved side of the bin.
  var focus0=pivot
  pivot.x=clampf(pivot.x,-2.195 if cabin.is_widebody() else -1.35,2.195 if cabin.is_widebody() else 1.35)
  # Swing the default rear view towards the nearest aisle. A short straight
  # boom looks through the top of the seat shell. Fade this bias towards
  # the front, retaining at least half-speed at every orbit angle.
  var shoulder=-signf(selected.x)
  if cabin.is_widebody() and absf(selected.x)<1.:shoulder=-shoulder
  var bias=.95 if high else .86
  var angle=yaw+shoulder*bias*.5*(1.+cos(yaw))
  var arm=Basis(Vector3.UP,angle)*Vector3.BACK
  var target=pivot+arm*zoom
  # Sweep over the raised cushion first. Tilting changes the look direction
  # without driving the lens down into the headrest or up through the bins.
  # Keep the near plane below the vent trim (1.58 m), even when
  # rotating from the aisle under a curved locker between physics ticks.
  target.y=selected.y+clampf(1.50-pitch*.035,1.486,1.504)
  target.x=clampf(target.x,-2.519 if cabin.is_widebody() else -1.63,2.519 if cabin.is_widebody() else 1.63)
  if selected.y>1.:target.x=clampf(target.x,-cabin.upper_width()+.17,cabin.upper_width()-.17)
  eye=limit_arm(pivot,target)
  actor.visible=eye.distance_to(pivot)>.275 and eye.distance_to(selected+Vector3(0,1.335,.085))>.32
  if actor.visible:
   var focus=focus0-Vector3.UP*(.207 if high else .246)
   rot=Basis.looking_at((focus-eye).normalized(),Vector3.UP)*Basis(Vector3.RIGHT,pitch*.68)
  else:eye=selected+Vector3(0,1.257,-.061)
 elif aperture.is_finite():
  var side=signf(selected.x)
  var lean=smoothstep(.37,.97,-rot.z.x*side)
  var x=side*(2.593 if cabin.is_widebody() else 1.624)
  if selected.y>1.:x=side*(cabin.upper_width()-.176)
  var aligned=Vector3(x,selected.y+aperture.y+.042,aperture.x)
  if cabin.is_widebody() and rows[row].premium:
   # Lean forward around the privacy shell before looking past it.
   var around=selected+Vector3(.0,1.147,-.21)
   eye=limit_arm(eye,eye.lerp(around,smoothstep(.0,.35,lean)))
   var beyond=Vector3(x,aligned.y,around.z)
   eye=limit_arm(eye,eye.lerp(beyond,smoothstep(.35,.84,lean)))
   eye=limit_arm(eye,eye.lerp(aligned,smoothstep(.84,1.,lean)))
  else:eye=limit_arm(eye,eye.lerp(aligned,lean))
 observer=eye
 cam.fov=73. if third else fov
 # Small inertial head response inside the seated clearance envelope.
 var pulse=tr.actuators.impulse
 if not third:eye.y+=pulse.x
 rot=rot*Basis(Vector3.RIGHT,pulse.y)
 cam.global_transform=tf*Transform3D(rot,eye)
 # Two clear endpoints do not ensure an interpolated camera misses a
 # divider or overhead trim. Only sweep the local neighbourhood on motion.
 var jump=cut or last_eye.distance_squared_to(eye)>.018
 if not jump and last_eye!=eye:
  for box in near_boxes:
   if box.intersects_segment(last_eye,eye)!=null:
    jump=true
    break
 if jump:
  # Never interpolate through the cabin when changing rows or retracting the lens.
  tr.jet.reset_physics_interpolation()
  cam.reset_physics_interpolation()
  cut=false
 last_eye=eye
