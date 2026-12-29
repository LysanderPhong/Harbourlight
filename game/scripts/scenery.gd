extends Node3D

const WHEEL_POS=Vector3(-834.7,.06,1054.1)
const WHEEL_YAW=-.35
const RADIUS=26.14
const EXTRA=["car","links","ped","flow"]
const KERBSIDE={
 "bollard":Vector3(.229,.876,.229),"granitepost":Vector3(.39,.706,.39),
 "gardenHK":Vector3(2.153,.754,.871),"pottedHK":Vector3(.624,.796,.624),
 "meterHK":Vector3(1.33,1.612,.6),"menuHK0":Vector3(.719,1.293,.542),
 "menuHK1":Vector3(.719,1.293,.542),"menuHK2":Vector3(.719,1.293,.542),
 "cratesHK":Vector3(.66,.798,.471),"fruitHK":Vector3(1.33,.951,.732),
 "hydrant":Vector3(.461,.938,.328),"litter":Vector3(.549,1.037,.537),
 "drainiron":Vector3.ZERO,"tactile":Vector3.ZERO
}
const SHORE=[Vector2(-897,805),Vector2(-165,268),Vector2(505,1170),Vector2(3056,10)]
var city
var bank
var fittings=preload("res://scripts/shop_fittings.gd").new()
var lod:int
var rotor:Node3D
var wheel_angle=0.
var cabins=[]
var vessels=[]
var shipping=preload("res://scripts/shipping.gd").new()
var groups:Dictionary={}
var next_cells:Array=[]
var architecture
var grounding=preload("res://scripts/grounding.gd").new()
const PARTITION=["plane0","plane1","palm","railing","hkhead","hkshelter","aircon0","aircon1","aircon2","aircon3","cratesHK","fruitHK","bollard","gardenHK"]
var places:Dictionary={}
var position_cell=Vector2i(999,999)
var lights:Array=[]
var pool:Array=[]
var light_tick=1.
var key_light_anchors=[]
var hero:Node3D
var time=0.
var active=true
var wakes=PackedVector4Array()
var foliage_group:Node3D
var wheel_node:Node3D
var visited=false
var props=preload("res://scripts/props.gd").new()
signal build_slice(immediate:bool)
var pending=false
var pending_cell=Vector2i(99999,99999)
var deferred_models:Array=[]
const Passage=preload("res://scripts/suburb_partner/lhp_passage.gd")
var has_passage=false
var shell_data={}
var catch_data={}
var shell_cache={}
var unit_shapes={}
var slice_budget=812
var last_coordinate=Vector3(100000.,0.,0.)

static func boat_route(start:int,finish:int):
 var c=Curve3D.new()
 c.bake_interval=1.4
 var p=SHORE[start]
 var q=SHORE[finish]
 var rev=start>finish
 var a=mini(start,finish)
 var b=maxi(start,finish)
 var steps=[]
 match a*10+b:
  1:steps=[Vector2(-797,716),Vector2(-498,500),Vector2(-225,333)]
  2:steps=[Vector2(-739,726),Vector2(-296,726),Vector2(242,757),Vector2(514,935)]
  3:steps=[Vector2(-772,681),Vector2(-117,663),Vector2(846,532),Vector2(1880,194),Vector2(2508,-79),Vector2(2897,-42)]
  12:steps=[Vector2(-75,381),Vector2(211,628),Vector2(504,901)]
  13:steps=[Vector2(-5,379),Vector2(370,465),Vector2(982,387),Vector2(1922,69),Vector2(2613,-115),Vector2(2928,-55)]
  23:steps=[Vector2(567,898),Vector2(845,763),Vector2(1728,340),Vector2(2414,-61),Vector2(2828,-93)]
 if rev:steps.reverse()
 steps.push_front(p)
 steps.append(q)
 for i in steps.size():
  var here:Vector2=steps[i]
  var prev:Vector2=steps[max(0,i-1)]
  var after:Vector2=steps[min(steps.size()-1,i+1)]
  var tan=(after-prev).normalized()*minf(86.,.28*minf(here.distance_to(prev),here.distance_to(after)))
  c.add_point(Vector3(here.x,-1.91,here.y),Vector3(-tan.x,0,-tan.y),Vector3(tan.x,0,tan.y))
 return c

# Index one decompressed pack at a time. Multiple packs can extend a cell.
func index_shell_pack(buf:PackedByteArray,store:Dictionary,pack:String=""):
 var cursor=0
 while cursor+8<=buf.size():
  var cell0=Vector2i(buf.decode_s16(cursor),buf.decode_s16(cursor+2))
  var count=buf.decode_u32(cursor+4)
  cursor+=8
  if count>buf.size()-cursor or count%12!=0:
   push_error("Invalid shell geometry at "+str(cell0))
   return
  var tris=buf.slice(cursor,cursor+count).to_vector3_array()
  if pack=="walls" or pack=="ranges_walls":tris=bank.passages.walls(pack,cell0,tris)
  if pack=="walls" and cell0.x in [9,10] and cell0.y in [-27,-26]:
   tris=preload("res://scripts/street_passages.gd").remove_annex_collider(tris)
  if store.has(cell0):store[cell0].append_array(tris)
  else:store[cell0]=tris
  cursor+=count

var residences=preload("res://scripts/residential.gd").new()
func build(d,b,q:int):
 city=d
 bank=b
 lod=q
 bank.fixtures.apply_zones(city.zones)
 bank.mats.terrain.set_shader_parameter("bank_detail",bank.tex("rocky_terrain_02_diff.jpg"))
 for pack in ["walls","ranges_walls","walk_edges","district_shell","garden_shell","parks_shell","ridge_shell"]:
  if pack=="district_shell":
   var shops={}
   index_shell_pack(city.region.inflate(pack),shops)
   bank.fixtures.align_shell(shops)
   preload("res://scripts/traffic_clearance.gd").arcade_walls(shops)
   for cell in shops:
    if shell_data.has(cell):shell_data[cell].append_array(shops[cell])
    else:shell_data[cell]=shops[cell]
  else:index_shell_pack(city.region.inflate(pack),shell_data,pack)
 if shell_data.has(Passage.CELL):has_passage=Passage.open_wall(shell_data[Passage.CELL])
 index_shell_pack(city.region.inflate("ridge_catch"),catch_data)
 architecture=preload("res://scripts/architecture.gd").new()
 add_child(architecture)
 architecture.build(city,bank,q)
 props.setup(self,bank,city)
 residences.install(city)
 var quay=bank.instance("stars",self,Vector3(261.51,.0,195.96),.081)
 quay.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 quay.visibility_range_end=416.
 quay.visibility_range_end_margin=31.
 preload_street()
 wheel_node=Node3D.new()
 add_child(wheel_node)
 wheel_node.position=WHEEL_POS
 wheel_node.rotation.y=WHEEL_YAW
 bank.instance("wheelbase",wheel_node,Vector3.ZERO,0.,Vector3.ONE,10)
 rotor=bank.instance("wheel",wheel_node,Vector3(0,31,0),0.,Vector3.ONE,10)
 for i in 36:
  var ang=TAU*i/36.
  var cab=bank.instance("cabin",rotor,Vector3(cos(ang)*RADIUS,sin(ang)*RADIUS,0),0.,Vector3.ONE,10)
  cabins.append(cab)
 shipping.setup(self,bank)
 wakes.resize(5)
 for pair in [[0,1,.24],[1,2,.69],[2,3,.23],[1,3,.56],[0,2,.57]]:
  var route=boat_route(pair[0],pair[1])
  var n=bank.instance("boat",self,Vector3.ZERO,0.,Vector3.ONE,10)
  vessels.append({"path":route,"d":route.get_baked_length()*pair[2],"node":n,"speed":6.2+float(vessels.size())*.4})
 foliage_group=Node3D.new()
 add_child(foliage_group)
 for i in 23:
  var lamp=OmniLight3D.new()
  lamp.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  lamp.light_color=Color("ffd093") if i%3!=2 else Color("bde5fc")
  lamp.light_bake_mode=Light3D.BAKE_DISABLED
  lamp.omni_range=13.3
  lamp.omni_attenuation=1.112
  lamp.light_specular=.081
  lamp.shadow_enabled=false
  lamp.visible=false
  foliage_group.add_child(lamp)
  lights.append(lamp)
 for i in 8:
  var glow=SpotLight3D.new()
  glow.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  glow.light_bake_mode=Light3D.BAKE_DISABLED
  glow.spot_angle=66.4
  glow.spot_attenuation=.637
  glow.spot_range=6.8
  glow.spot_attenuation=.661
  glow.light_size=.117
  glow.light_specular=.019
  glow.shadow_normal_bias=.394
  glow.shadow_bias=.011
  glow.shadow_opacity=.689
  glow.shadow_blur=1.33
  glow.visible=false
  foliage_group.add_child(glow)
  pool.append(glow)
 tick(0.,Vector3.ZERO)

func preload_street():
 # Core immediate street models decode at boot; secondary props warm gradually in tick().
 deferred_models.clear()
 var immediate={"bollard":true,"granitepost":true,"hydrant":true,"litter":true,"bench":true,"lamp":true,"lantern":true,"hkhead":true,"hkheadd":true,"hkshelter":true,"hkshelterd":true,"tactile":true,"drainiron":true,"umbrella0":true}
 for f in DirAccess.get_files_at("res://models"):
  var key=f.get_basename()
  if not f.ends_with(".hkm"):continue
  if immediate.has(key):
   bank.model(key)
  elif key.begins_with("blade") or KERBSIDE.has(key) or key.begins_with("way") or key.begins_with("hkshelter") or key.begins_with("hkhead") or key.begins_with("aircon") or key.begins_with("station") or key.begins_with("ferry") or key.begins_with("umbrella") or key in ["cross","paperlamp"]:
   deferred_models.append(key)

func tick(delta:float,eye:Vector3):
 architecture.portico.advance(eye,delta,city.station_evening)
 time+=delta
 props.advance(delta)
 wheel_angle=fposmod(wheel_angle+delta*TAU/121.,TAU)
 rotor.rotation.z=wheel_angle
 for cab in cabins:cab.rotation.z=-wheel_angle
 for vi in vessels.size():
  var obj=vessels[vi]
  var curve:Curve3D=obj.path
  var dist:float=obj.d+delta*obj.speed
  var total=curve.get_baked_length()
  if dist>total or dist<0.:
   dist=clampf(dist,0.,total)
   obj.speed*=-1.
  obj.d=dist
  var p=curve.sample_baked(dist)
  var ahead=curve.sample_baked(clampf(dist+obj.speed*.8,0.,total))
  if p.distance_to(ahead)<.1:ahead=p+(p-curve.sample_baked(clampf(dist-obj.speed*.8,0.,total)))
  var n=obj.node
  n.position=p+Vector3.UP*(.11*sin(.71*time+dist*.013))
  n.rotation=Vector3(.008*cos(time*.81),atan2(p.x-ahead.x,p.z-ahead.z),.017*sin(time*.65))
  wakes[vi]=Vector4(p.x,p.z,sin(n.rotation.y),cos(n.rotation.y))
 bank.mats.sea.set_shader_parameter("boats",wakes)
 shipping.tick(delta,vessels)
 if not deferred_models.is_empty() and delta>.0:
  var warm_begin=Time.get_ticks_usec()
  var warmed=0
  while not deferred_models.is_empty() and warmed<(1 if pending or delta>.021 else 3) and Time.get_ticks_usec()-warm_begin<650:
   var mkey:String=deferred_models.pop_back()
   if not bank.models.has(mkey):bank.model(mkey)
   warmed+=1
 if visited and active:
  architecture.advance(eye)
  if pending:build_slice.emit(false)
  elif not next_cells.is_empty():load_cell(next_cells.pop_front(),true)
  light_tick-=delta
  if light_tick<=0. or eye.distance_to(last_coordinate)>6.:
   light_tick=.104
   arrange_lamps(eye)
   last_coordinate=eye

var lit_last={}
func arrange_lamps(eye:Vector3):
 var near:Array=[]
 if bank.day_mix>.08:
  var at=city.cell(eye.x,eye.z)
  for id in places:
   if abs(id.x-at.x)>1 or abs(id.y-at.y)>1:continue
   for li in places[id]:
    var ds=eye.distance_squared_to(li[0])
    if ds<4900.:near.append([ds*(.52 if li[2]>10. else 1.)*(.90 if lit_last.has(li[0]) else 1.),li])
 near.sort_custom(func(a,b):return a[0]<b[0])
 var strengths=PackedVector4Array()
 var sources=PackedVector4Array()
 strengths.resize(14)
 sources.resize(14)
 var count=0
 var focus=0
 var locs:Array=[]
 for lane in near:
  var distinct=true
  for p in locs:
   if p[0].distance_squared_to(lane[1][0])<12.25:
    distinct=false
    break
  if distinct:locs.append(lane[1])
  if locs.size()>=[6,15,23][lod]:break
 lit_last.clear()
 for entry in locs:lit_last[entry[0]]=true
 var limit=sqrt(near[mini(near.size()-1,locs.size()-1)][0]) if not locs.is_empty() else 70.
 for i in lights.size():
  var l:OmniLight3D=lights[i]
  if i>=locs.size():
   l.visible=false
  else:
   var e=locs[i]
   l.position=e[0]
   l.visible=true
   l.light_color=e[1]
   l.omni_range=e[2]
   var range0=clampf(limit,26.,66.)
   var fade0=1.-smoothstep(range0*.78,range0+6.,eye.distance_to(e[0])*(.721 if e[2]>10. else 1.))
   var base_power=(.837+bank.day_mix*5.83)*e[3]*fade0
   l.light_energy=base_power
   l.omni_attenuation=1.112
   l.light_specular=.044
   if e.size()>=7:
    # The sign is self-lit. Place the canopy wash below the actual fitting.
    # A broad, low-energy source above the pavement supplies the bounce.
    var axis:Vector3=e[4]
    var side=Vector3(axis.z,.0,-axis.x)
    var ceiling:Vector3=e[5]
    var height:float=e[6]
    var retail=height<2.95
    var dir=axis*(.421 if retail else .197)+Vector3.DOWN
    var spread=clampf(float(e[7])*.227,.794,2.521)
    l.light_energy=base_power*(.358 if retail else .426)
    l.position+=axis*(.962 if retail else 1.518)-Vector3.UP*(.44 if retail else .49)
    l.light_specular=.0084
    l.omni_attenuation=.926
    var reach=ceiling.distance_to(eye)
    if lod>0 and reach<32. and focus+1<(4 if lod==1 else 8):
     for s in [-1.,1.]:
      var spot:SpotLight3D=pool[focus]
      var offset=axis*(.871 if retail else 1.133)+side*spread*s
      var at=ceiling+offset
      spot.visible=true
      spot.shadow_enabled=lod==2 and reach<=21.
      spot.shadow_opacity=.689*(1.-smoothstep(11.,20.,reach))
      spot.transform=Transform3D(Basis.looking_at(dir,Vector3.UP),at)
      spot.light_color=e[1]
      spot.light_energy=base_power*(1.013 if retail else 1.629)*(1.-smoothstep(11.,25.,reach))
      focus+=1
   if i<14 and lod>0:
    var p:Vector3=e[0]
    var c:Color=e[1].srgb_to_linear()
    sources[i]=Vector4(p.x,p.y,p.z,e[2])
    strengths[i]=Vector4(c.r,c.g,c.b,e[3]*fade0)
    count+=1
 for j in range(focus,pool.size()):pool[j].visible=false
 for key in ["road","ground","walk","track"]:
  var m=bank.mats[key]
  m.set_shader_parameter("lamp_count",count)
  m.set_shader_parameter("emitters",sources)
  m.set_shader_parameter("hues",strengths)

const StreamBox=preload("res://scripts/stream_box.gd")
func spread(pos:Vector3,force=false):
 if force:architecture.advance(pos,true)
 var cell=city.cell(pos.x,pos.z)
 # Completing these shapes has priority over any new stream request,
 # even on a second call made in the same cell or on a forced warp.
 if pending and pending_cell==cell:build_slice.emit(true)
 if cell==position_cell and not force:return
 position_cell=cell
 visited=true
 var keys=[]
 var radius=1 if lod<2 else 2
 for a in range(-radius,radius+1):
  for b in range(-radius,radius+1):
   if a*a+b*b>radius*radius+1:continue
   var k=cell+Vector2i(a,b)
   keys.append(k)
 for k in groups.keys():
  if not keys.has(k) and (force or StreamBox.gap(k,180.,pos)>radius*180.+28.):
   groups[k].queue_free()
   groups.erase(k)
   places.erase(k)
 if pending and (force or not groups.has(pending_cell)):
  build_slice.emit(true)
 StreamBox.order(keys,180.,pos,get_viewport().get_camera_3d())
 next_cells.clear()
 for k in keys:
  if not groups.has(k):
   if k==cell or (force and StreamBox.gap(k,180.,pos)<=StreamBox.NEAR):load_cell(k)
   else:next_cells.append(k)
 arrange_lamps(pos)

func refresh_lod(q):
 architecture.reset(q)
 lod=q
 for k in groups:groups[k].queue_free()
 groups.clear()
 places.clear()
 next_cells.clear()
 if pending:build_slice.emit(true)
 position_cell=Vector2i(999,999)

func add_batch(batches:Dictionary,key:String,pos:Vector3,yaw:float,sc:Vector3):
 if key in PARTITION:
  var unit=60. if key in ["plane0","plane1","palm","railing"] else 90.
  key+="#"+str(floori(pos.x/unit))+"_"+str(floori(pos.z/unit))
 if not batches.has(key):batches[key]=[]
 batches[key].append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(sc),pos))
 return key

func fracture(shape:CollisionShape3D,velocity:Vector3,impulse:float,point:Vector3):
 return props.fracture(shape,velocity,impulse,point)

func load_trail(k:Vector2i,area:Node3D):
 var tag="%d_%d"%[k.x,k.y]
 if not bank.mats.has("trail_oak"):
  bank.solid("bank_rock",1,.91,.0,"rocky_terrain_02_diff.jpg")
  bank.create("trail_oak",preload("res://shaders/ridge_deck.gdshader"),{"oak":bank.tex("wood_table_diff.jpg")})
 city.static_mesh("res://world/ridge/"+tag+".hkm",area,2,true)
 if catch_data.has(k):
  # Walker mask 21 sees the catch surface. Camera mask 5 passes above the real railing.
  var guard=StaticBody3D.new()
  guard.collision_layer=16
  guard.collision_mask=0
  var polygon=ConcavePolygonShape3D.new()
  polygon.backface_collision=true
  polygon.set_faces(catch_data[k])
  var shape=CollisionShape3D.new()
  shape.shape=polygon
  guard.add_child(shape)
  area.add_child(guard)
 var plants=city.region.bank_plants.get(tag,[])
 if plants.is_empty():return
 var bush=MultiMesh.new()
 bush.transform_format=MultiMesh.TRANSFORM_3D
 bush.mesh=bank.model("shrub")
 bush.instance_count=plants.size()
 for i in plants.size():
  var p=plants[i]
  var rot=Basis(Vector3.UP,p[3]).scaled_local(Vector3(p[4],p[4]*.78,p[4]))
  bush.set_instance_transform(i,Transform3D(rot,Vector3(p[0],p[1],p[2])))
 var border=MultiMeshInstance3D.new()
 border.multimesh=bush
 border.layers=2
 border.visibility_range_end=139.+border.get_aabb().size.length()*.5
 border.visibility_range_end_margin=16.
 area.add_child(border)

func load_cell(k:Vector2i,streamed:bool=false):
 if groups.has(k):return
 # Only one coroutine may listen to build_slice.
 if streamed and pending:
  if k not in next_cells:next_cells.append(k)
  return
 var key=city.key(k)
 var kai=preload("res://scripts/hkia_t1/kai_tak.gd").coords(k.x*180.+90.,k.y*180.+90.)
 var on_field=(kai.x> -730. and kai.x<1040. and kai.y<485. and kai.y> -930.) or (kai.x>=-165. and kai.x<3680. and absf(kai.y)<360.)
 if not city.zones.has(key) and not city.buildings.has(key) and not city.paths.blocks.has(k) and not city.paths.suburban.cells.has(k) and not shell_data.has(k) and not city.region.ridge_tiles.has(k) and not residences.cells.has(k):return
 var begin=Time.get_ticks_usec()
 var area=Node3D.new()
 area.name="Street_"+key.replace(",","_")
 foliage_group.add_child(area)
 groups[k]=area
 if city.region.ridge_tiles.has(k):load_trail(k,area)
 city.paths.piece(k,area,bank.mats.kerb)
 city.crossings.roads(k,area,bank.mats.markings,lod)
 places[k]=[]
 var bb=city.buildings.get(key,{})
 if on_field and bb.has("s"):
  bb=bb.duplicate()
  bb.s=bb.s.filter(func(front):return not city.Kai.reserved(city.Kai.coords(front[0],front[1])))
 var data=city.zones.get(key,{})
 var batches={}
 if lod>0:
  var route="res://world/wires/%s_%s.hkm"%[k.x,k.y]
  if FileAccess.file_exists(route):
   var wires=city.static_mesh(route,area,1,false)
   wires.visibility_range_end=245. if lod==2 else 169.
 # Accumulate the compound body with no active collision layer while its
 # distant block streams. Publish all shapes together before it is reachable.
 var sb=StaticBody3D.new()
 sb.collision_layer=0 if streamed else 1
 sb.collision_mask=0
 area.add_child(sb)
 var destructible=[]
 if k==Vector2i(26,6):rail_arcade(area,sb)
 if residences.cells.has(k):residences.streets(self,k,area,sb)
 if k==Vector2i(-83,-92):preload("res://scripts/yuen_estate.gd").court(self,area,sb)
 if k==Vector2i(-83,-93):preload("res://scripts/yuen_park.gd").install(city,area)
 if k==Passage.CELL and has_passage:
  var passage=Passage.new()
  area.add_child(passage)
  passage.install(self)
 if shell_data.has(k):
  if not shell_cache.has(k):
   var polygon=ConcavePolygonShape3D.new()
   polygon.backface_collision=true
   var faces=shell_data[k]
   if on_field or Vector2(k*180).distance_to(Vector2(1491.,-4410.))<640.:
    var filtered=PackedVector3Array()
    for j in range(0,faces.size(),3):
     var skip=false
     for v in [faces[j],faces[j+1],faces[j+2]]:
      if city.lot_cut(v.x,v.z) or city.Kai.reserved(city.Kai.coords(v.x,v.z)) or city.cleared_for_hill(v.x,v.z):
       skip=true
       break
     if not skip:
      for h in 3:filtered.append(faces[j+h])
    faces=filtered
   if faces.size():polygon.set_faces(faces)
   shell_cache[k]=polygon
  var base=CollisionShape3D.new()
  base.shape=shell_cache[k]
  sb.add_child(base)
 for kind in data:
  if EXTRA.has(kind):continue
  var entries=data[kind]
  for row in entries:
   if streamed and Time.get_ticks_usec()-begin>slice_budget:
    pending=true
    pending_cell=k
    var force:bool=await build_slice
    pending=false
    pending_cell=Vector2i(99999,99999)
    if not is_instance_valid(area) or groups.get(k)!=area:return
    if force:streamed=false
    begin=Time.get_ticks_usec()
   if on_field and kind!='subway' and city.Kai.reserved(city.Kai.coords(row[0],row[1])):continue
   # Former roadside trees and street furniture must not regenerate on
   # the finished T2 apron. Cull before props and their collision diverge.
   if row[0]< -23200. and row[0]> -24500. and city.airport:
    var local0=city.airport.to_local(Vector3(row[0],0.,row[1]))
    if local0.x> -646. and local0.x< -460. and local0.z> -514. and local0.z< -136.:continue
   var pos=city.grounded(row[0],row[1])
   var yaw:float=row[2]
   var ext=Vector3(row[3],row[4],row[5])
   var facing=Vector3(sin(yaw),0.,cos(yaw))
   if kind=="cross":continue
   if kind=="subway":
    var entrance=preload("res://scripts/metro_entrance.gd").new()
    area.add_child(entrance)
    entrance.place(self,city.metro,int(row[6]),pos,yaw,ext,sb)
    places[k].append([pos+facing*1.553*ext.z+Vector3.UP*2.664,Color("e0f1fc"),6.9,1.667])
    continue
   if kind.begins_with("signal"):
    add_box(sb,pos+Vector3.UP*1.31,Vector3(.22,2.68,.22),.0)
    add_batch(batches,"hkhead",pos,yaw,Vector3.ONE)
    continue
   if kind.begins_with("blade"):
    props.fixture(kind,pos,yaw,ext,Vector3(.147,2.384,.147),sb,batches,destructible)
    continue
   if KERBSIDE.has(kind):
    if lod==0 and kind in ["tactile","drainiron"]:continue
    var sz:Vector3=KERBSIDE[kind]
    if kind=="drainiron":pos.y=city.ground(pos.x,pos.z)+.079
    if props.fittings.has(kind):
     props.fixture(kind,pos,yaw,ext,sz,sb,batches,destructible)
     continue
    if sz.y>.0:add_box(sb,pos+Vector3.UP*sz.y*.5,sz,yaw)
    add_batch(batches,kind,pos,yaw,ext)
    continue
   if kind in ["plane0","plane1","palm","railing"]:
    if lod==0 and kind!="railing" and int(row[0]*10)%2==0:continue
    props.include(kind,pos,yaw,ext,sb,batches,destructible)
    continue
   if kind in ["lamp","lantern"]:
    if props.fixture(kind,pos,yaw,ext,Vector3(.22,2.68,.22),sb,batches,destructible):
     var post_id=props.fixture_id(kind,pos)
     if kind=="lamp":places[k].append([pos+facing*2.96+Vector3.UP*7.17,Color("ffe3b9"),15.44,1.31,post_id])
     else:places[k].append([pos+Vector3.UP*4.1,Color("ffdbac"),10.79,1.,post_id])
   if kind=="lamp" and lod>0 and not bank.fixtures.unadorned.has(Vector2(pos.x,pos.z)):
    var variation=posmod(roundi(pos.x*67.+pos.z*131.),13)
    if variation<5:
     var prop_pos=pos+Vector3(facing.z,0,-facing.x)*.841
     prop_pos=city.grounded(prop_pos.x,prop_pos.z)
     if absf(prop_pos.y-pos.y)<.19 and city.is_land(prop_pos.x,prop_pos.z):
      var item="litter" if variation<3 else "hydrant"
      props.fixture(item,prop_pos,yaw,Vector3.ONE,Vector3(.49,.87,.45),sb,batches,destructible)
   if kind in ["lamp","lantern"]:continue
   if kind.begins_with("station"):places[k].append([pos+facing*1.21+Vector3.UP*2.44,Color("d1f3ff"),6.4,1.33])
   if kind=="bench":
    props.fixture(kind,pos,yaw,ext,Vector3(1.88,.71,.49),sb,batches,destructible)
    continue
   elif kind=="stop_flag":
    bank.fixtures.prepare_flag(bank)
    add_box(sb,pos+Vector3.UP*1.307,Vector3(.145,2.66,.145),yaw)
    add_box(sb,pos+facing*.078+Vector3.UP*1.631,Vector3(.559,.89,.094),yaw)
    add_batch(batches,kind,pos,yaw,Vector3.ONE)
    continue
   elif kind=="busstop":
    var axis=Vector3(facing.z,.0,-facing.x)
    places[k].append([pos+facing*.36+Vector3.UP*2.308,Color("fff0d4"),4.48,1.51])
    add_box(sb,pos-facing*.639+Vector3.UP*1.301,Vector3(4.111,2.622,.152),yaw)
    add_box(sb,pos-axis*.52-facing*.253+Vector3.UP*.374,Vector3(2.721,.772,.487),yaw)
    add_box(sb,pos+axis*2.66+facing*.61+Vector3.UP*1.307,Vector3(.145,2.66,.145),yaw)
    add_box(sb,pos+axis*2.66+facing*.688+Vector3.UP*1.631,Vector3(.559,.89,.094),yaw)
    add_box(sb,pos+facing*.044+Vector3.UP*2.61,Vector3(4.571,.211,1.875),yaw)
    add_box(sb,pos+facing*.985+Vector3.UP*2.412,Vector3(4.571,.401,.117),yaw)
    add_batch(batches,"hkshelter",pos,yaw,Vector3.ONE)
    preload("res://scripts/campaigns.gd").shelter(area,pos,yaw,facing)
    if preload("res://scripts/yuen_estate.gd").local_stop(pos):
     preload("res://scripts/yuen_estate.gd").stop_names(area,pos,yaw)
    continue
   elif kind.begins_with("station"):
    add_box(sb,pos-facing*.58+Vector3.UP*1.41,Vector3(4.78,2.82,4.44),yaw)
   elif kind.begins_with("ferry"):
    add_box(sb,pos+Vector3.UP*.9,Vector3(3.48,1.8,.49),yaw)

   if kind=="shrub" and lod==0:continue
   add_batch(batches,kind,pos,yaw,ext)
 var service=[[],[]]
 for x in bb.get("s",[]):
  if streamed and Time.get_ticks_usec()-begin>slice_budget:
   pending=true
   pending_cell=k
   var force:bool=await build_slice
   pending=false
   pending_cell=Vector2i(99999,99999)
   if not is_instance_valid(area) or groups.get(k)!=area:return
   if force:streamed=false
   begin=Time.get_ticks_usec()
  var len_edge:float=x[3]
  if len_edge<3.91:continue
  var yaw:float=x[2]
  var out=Vector3(sin(yaw),0.,cos(yaw))
  var pc=city.grounded(x[0],x[1])
  var tag=int(x[5])
  var kind=int(x[7]) if x.size()>=11 else 0
  var real_width=float(x[8]) if kind>0 else minf(len_edge-.22,7.23)
  if kind>0:
   var depth=.212 if kind!=2 else .419
   add_box(sb,pc+out*depth*.5+Vector3.UP*.978,Vector3(real_width,1.974,depth),yaw)
   if lod>0 and kind in [2,4] and real_width>4.1 and not city.public_front.has(tag) and int(absf(pc.x)*11.)%3!=1:
    var basis0=Basis(Vector3.UP,yaw)
    var pin=pc+basis0*Vector3(-real_width*.5+.21,.0,depth+.026)
    service[mini(1,posmod(tag,3))].append(Transform3D(basis0,pin))
   var hue=[Color("ffbc80"),Color("ffe0bb"),Color("ffd4a3"),Color("ffe8bf"),Color("fff0d7"),Color("ffd8ae"),Color("ffcca4")][int(x[4])]
   if kind==5:hue=Color("c3d9e0")
   var high=kind in [1,3,5]
   if not city.public_front.has(tag) and real_width>4.4 and tag%4==0 and kind in [2,4] and not architecture.has_title(tag):
    var width=minf(11.7,minf(real_width-.185,len_edge-.4))
    var base_height=maxf(6.79 if high else 4.326,float(x[10])+.156)
    if city.heights.get(tag,.0)-pc.y>base_height+width*.329:
     preload("res://scripts/campaigns.gd").facade(area,pc,yaw,out,width,base_height+width*.16)
   var level=3.385 if high else 2.477
   var intensity=.438 if high else (.533 if kind==2 else .294)
   if city.public_front.has(tag):
    hue=Color("f6dfba")
    intensity=.297
   elif kind==2 and not city.main_entrance(x):
    hue=Color("c1d3cc")
    intensity=.124
   var edge=1.471 if high else 1.662
   var overhead=(3.375 if high else 2.386)*minf(1.,float(x[10])/(6.64 if high else 4.14))
   var ceiling=pc+Vector3.UP*overhead
   places[k].append([pc+out*edge+Vector3.UP*level,hue,8.227 if high else 7.632,intensity,out,ceiling,overhead,real_width])
  if x[6] and lod>=1 and kind in [2,4] and not city.public_front.has(tag) and architecture.joinery.catalog.is_empty():
   var h=city.heights.get(tag,.0)-pc.y
   for j in range(2 if lod==2 else 1):
    if h<10.22+j*6.18:break
    add_batch(batches,"aircon"+str(posmod(tag+j,4)),pc+out*.095+Vector3.UP*(5.64+j*6.18),yaw,Vector3(minf(real_width/7.41,1.16),1,1))
 if city.cell(WHEEL_POS.x,WHEEL_POS.z)==k:
  for s in [1,-1]:
   add_box(sb,WHEEL_POS+Basis(Vector3.UP,WHEEL_YAW)*Vector3(s*8,1.8,0),Vector3(6.74,3.71,6.66),WHEEL_YAW)
   for t in [1,-1]:
    add_box(sb,WHEEL_POS+Basis(Vector3.UP,WHEEL_YAW)*Vector3(s*13.7,1.8,t*8.75),Vector3(3.02,3.86,3.),WHEEL_YAW)
  add_box(sb,WHEEL_POS+Vector3.UP*.38,Vector3(49.9,.89,23.95),WHEEL_YAW)
 sb.collision_layer=1
 var rendered={}
 for model in batches:
  if streamed and Time.get_ticks_usec()-begin>slice_budget:
   pending=true
   pending_cell=k
   var force:bool=await build_slice
   pending=false
   pending_cell=Vector2i(99999,99999)
   if not is_instance_valid(area) or groups.get(k)!=area:return
   if force:streamed=false
   begin=Time.get_ticks_usec()
  rendered[model]=render_batch(area,model.get_slice("#",0),batches[model])
 fittings.publish(area,service)
 props.bind(destructible,rendered)
 grounding.create(area,city,batches,bb.get("s",[]),lod)

func render_batch(area:Node3D,model:String,list:Array)->Array:
 var detail=model in ["plane0","plane1","palm","railing","hkhead","hkshelter"]
 var lite=model.begins_with("blade") or KERBSIDE.has(model) or model in ["hydrant","litter","paperlamp","treewell","railfoot","remain_plane0","remain_plane1","remain_palm","shrub","cross"] or model.begins_with("aircon") or model.begins_with("store")
 var buffers=[]
 var limit=[71.,94.,123.][lod]
 var far_distance=[254.,364.,473.][lod]
 var n=2 if detail and lod>0 else 1
 # Both LODs need exactly the same culling centre. Otherwise a simplified
 # crown or railing can vanish before its replacement comes into range.
 var bounds=AABB()
 if n==2 and not list.is_empty():
  var mesh_box=bank.model(model).get_aabb().merge(bank.model(model+"d").get_aabb()).grow(.45)
  bounds=list[0]*mesh_box
  for j in range(1,list.size()):bounds=bounds.merge(list[j]*mesh_box)
 for detail_id in n:
  var low=detail and (lod==0 or detail_id==1)
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=bank.model(model+"d" if low else model)
  if model in ["hkhead","hkshelter","stop_flag"]:mm.use_custom_data=true
  mm.instance_count=list.size()
  for j in list.size():
   mm.set_instance_transform(j,list[j])
   if model=="hkhead":
    var moment=city.crossings.at(list[j].origin)
    mm.set_instance_custom_data(j,Color(moment/34.,.0,.0,1.))
   elif model in ["hkshelter","stop_flag"]:
    var ink=city.crossings.shelter(list[j].origin)
    if model=="hkshelter" and preload("res://scripts/yuen_estate.gd").local_stop(list[j].origin):
     ink.g=1. # Reserve row 60 for individually lettered stop names.
    mm.set_instance_custom_data(j,ink)
  var node=MultiMeshInstance3D.new()
  node.multimesh=mm
  if detail and n==2:
   mm.custom_aabb=bounds
   node.visibility_range_begin=limit if low else .0
   node.visibility_range_end=far_distance if low else limit
  else:node.visibility_range_end=[109.,139.,181.][lod] if lite else far_distance
  if model.begins_with("aircon"):node.visibility_range_end=[.0,84.,119.][lod]
  node.layers=2 if detail else 17
  if model in ["drainiron","tactile","railfoot","treewell","remain_plane0","remain_plane1","remain_palm","litter","pottedHK","cratesHK","fruitHK"] or model.begins_with("aircon"):node.layers=2
  if detail and low:
   # The low-poly form shares its buffer with the main far pass. A broken
   # railing consequently vanishes from every reflected view in the same tick.
   var proxy=MultiMeshInstance3D.new()
   proxy.multimesh=mm
   proxy.layers=8
   proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   proxy.visibility_range_end=far_distance
   area.add_child(proxy)
  if low or model in ["drainiron","tactile","cross","treewell","railfoot","shrub","stump"] or model.begins_with("aircon"):node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  area.add_child(node)
  buffers.append(mm)
 return buffers

func add_box(body:StaticBody3D,pos:Vector3,ext:Vector3,yaw:float=0.):
 var key=ext.snapped(Vector3.ONE*.01)
 if not unit_shapes.has(key):
  var s=BoxShape3D.new()
  s.size=ext
  unit_shapes[key]=s
 var owner=body.create_shape_owner(body)
 body.shape_owner_set_transform(owner,Transform3D(Basis(Vector3.UP,yaw),pos))
 body.shape_owner_add_shape(owner,unit_shapes[key])

# The wings over the two tram tracks are bridges. Restore the soffits
# and the returns on the cut faces, leaving space for the overhead wire.
func arcade_panel(root,pt:Vector3,size:Vector3,tint:String,glow=.0):
 var node=MeshInstance3D.new()
 var mesh=BoxMesh.new()
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(tint)
 mat.roughness=.56
 if glow>0.:
  mat.emission_enabled=true
  mat.emission=Color(tint)
  mat.emission_energy_multiplier=glow
 mesh.size=size
 mesh.material=mat
 node.mesh=mesh
 node.position=pt
 root.add_child(node)

func rail_arcade(root,sb):
 for pair in [[4716.8,10.58],[4784.,11.97]]:
  var x=pair[0]
  var w=pair[1]
  var size=Vector3(w,.39,23.25)
  arcade_panel(root,Vector3(x,7.46,1147.5),size,"8a867e")
  add_box(sb,Vector3(x,7.46,1147.5),size)
  for z in [1136.,1159.]:
   var pt=Vector3(x,3.57,z)
   var wall=Vector3(w,7.52,.24)
   arcade_panel(root,pt,wall,"776953")
   add_box(sb,pt,wall)
   arcade_panel(root,Vector3(x,.43,z),Vector3(w,.88,.34),"393537")
   for i in 10:
    arcade_panel(root,Vector3(x+w*((i+.5)*.1-.5),3.93,z),Vector3(.119,6.27,.32),"c6ab80")
  for i in 7:
   arcade_panel(root,Vector3(x+w*((i+.5)/7.-.5),7.158,1147.5),Vector3(.144,.258,23.),"59544d")
  for side in [-1.,1.]:
   arcade_panel(root,Vector3(x,7.024,1147.5+side*6.45),Vector3(w-.78,.09,.23),"ffe5b7",2.77)
