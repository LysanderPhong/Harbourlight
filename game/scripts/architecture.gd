extends Node3D
# Each district block has a coarse enclosure at all times. Near the camera, split
# facades add physically modelled reveals, entrance galleries and ground floor glazing.
const STEP=56.
const FAR=Vector2i(178945,178945)
var raw={}
var rows={}
var active={}
var target=FAR
var queued=[]
var b
var city
var quality=2
var rich=false
var retail=false
var stores={}
var primary={}
var new_rows={}
var portico
var name_cards=[]
var noticed=Vector3.INF
const PLATE_FONT=preload("res://ui/strong.otf")
const Venue=preload("res://scripts/venue.gd")
const SUITES=preload("res://scripts/suites.gd")
const BRAND=["南風冰室","金海茶餐廳","榕記麵家","海岸咖啡","港匯大廈","雲庭中心","景泰商業","明川大廈","山海旅館","璟灣酒店","海風賓館","灣岸酒店","昌盛百貨","友利便利店","合興士多","好日鮮果","銀河唱片","浮光畫廊","半島書屋","拾光藝廊","海景大廈","東昇樓","寧安閣","翠園大廈","海港茶室","海鷗餅家","天際餐廳","海風小築"]

var doors=preload("res://scripts/doors.gd").new()
var joinery=preload("res://scripts/joinery.gd").new()
const POINTS={
 112685826:Vector2(-1300.61,1401.5901),200238336:Vector2(-1297.58,1366.745),
 295407372:Vector2(-1276.99,1395.5349),112685825:Vector2(-1285.91,1423.4399),
 31821670:Vector2(-854.87,982.185),112685823:Vector2(-1326.475,1472.71)
}
func prominence(tag:int,row)->float:
 if POINTS.has(tag):return -Vector2(row[0],row[1]).distance_squared_to(POINTS[tag])
 return minf(float(row[3]),35.)+float(row[8])*.83+float(row[9])*.4
var generation=0
var previous=Vector3.ZERO
func grid(x:float,z:float)->Vector2i:return Vector2i(floori(x/STEP),floori(z/STEP))

func build(d,bank,q:int):
 city=d
 b=bank
 quality=q
 if d.fronts.has(1244294004):
  var pt=d.fronts[1244294004]
  var slab=MeshInstance3D.new()
  slab.name="WaterfrontLanding"
  var mesh=BoxMesh.new()
  mesh.size=Vector3(3.68,.37,4.486)
  var finish=StandardMaterial3D.new()
  finish.albedo_color=Color("87847e")
  finish.roughness=.83
  mesh.material=finish
  slab.mesh=mesh
  slab.position=d.grounded(pt[1],pt[2])+Basis(Vector3.UP,pt[3])*Vector3(.0,-.267,2.17)
  slab.rotation.y=pt[3]
  slab.visibility_range_end=295.
  add_child(slab)
 var file=FileAccess.get_file_as_bytes("res://world/profiles.hkd")
 var data=file.slice(4).decompress(file.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var begin=0
 while begin<data.size():
  var key=Vector2i(data.decode_s16(begin),data.decode_s16(begin+2))
  var kind=data.decode_u32(begin+4)
  var size=data.decode_u32(begin+8)
  begin+=12
  if not raw.has(key):raw[key]=[]
  var packed=city.trim_detail(data.slice(begin,begin+size).to_float32_array(),16,key)
  if not packed.is_empty():raw[key].append([kind,packed])
  begin+=size
 for group in city.buildings.values():
  for line in group.get("s",[]):
   if line.size()<11 or int(line[7])==0:continue
   var k=grid(line[0],line[1])
   if not rows.has(k):rows[k]=[]
   rows[k].append(line)
   var tag=int(line[5])
   if int(line[7])!=2 and (not primary.has(tag) or prominence(tag,line)>prominence(tag,primary[tag])):primary[tag]=line
 for tag in city.fronts:
  if city.units.address.has(tag):continue
  var site=city.fronts[tag]
  var cell=grid(site[1],site[2])
  if int(site[5])!=0:
   for row in rows.get(cell,[]):
    if int(row[5])==tag and absf(row[0]-site[1])<.021 and absf(row[1]-site[2])<.021:
     if int(row[7])!=2:primary[tag]=row
     break
   continue
  if not new_rows.has(cell):new_rows[cell]=[]
  new_rows[cell].append(site)
 portico=preload("res://scripts/terminus_front.gd").new()
 add_child(portico)
 portico.setup_front(b)
 for i in 4:b.model("profile"+str(i))
 joinery.build(b)
 for filename in DirAccess.get_files_at("res://models"):
  if not filename.ends_with(".hkm"):continue
  var key=filename.get_basename()
  if key.begins_with("bay_") or key.begins_with("leaf_") or key.begins_with("atrium_") or key.begins_with("arcade_") or key.begins_with("trade_") or key.begins_with("hall_") or key.begins_with("seal_") or key.begins_with("letters_") or key.begins_with("shop_"):
   stores[key]=b.model(key)
 rich=stores.has("atrium_court")
 retail=stores.has("trade_diner")

func reset(q):
 doors.clear()
 quality=q
 for k in active:active[k].queue_free()
 active.clear()
 queued.clear()
 target=FAR
 generation+=1

const StreamBox=preload("res://scripts/stream_box.gd")
func advance(eye:Vector3,immediate:bool=false):
 if eye.distance_squared_to(noticed)>6.25 or immediate:
  update_signs(eye)
 var center=grid(eye.x,eye.z)
 if target!=center or immediate:
  target=center
  var r=[1,2,3][quality]
  var wanted={}
  queued.clear()
  for x in range(-r,r+1):
   for z in range(-r,r+1):
    if x*x+z*z>r*r+r+1 and StreamBox.gap(center+Vector2i(x,z),STEP,eye)>StreamBox.NEAR:continue
    var idx=center+Vector2i(x,z)
    if not raw.has(idx) and not rows.has(idx) and not new_rows.has(idx) and not joinery.directory.has(idx) and not city.units.visual.has(idx):continue
    wanted[idx]=true
    if not active.has(idx):queued.append(idx)
  for idx in active.keys():
   if not wanted.has(idx):
    # A footstep across the same grid line should not rebuild the shopfronts.
    var delta=(Vector2(idx)+Vector2(.5,.5))*STEP-Vector2(eye.x,eye.z)
    if not immediate and maxf(absf(delta.x),absf(delta.y))<(r+.79)*STEP:continue
    doors.drop(idx)
    active[idx].queue_free()
    active.erase(idx)
  StreamBox.order(queued,STEP,eye,get_viewport().get_camera_3d())
 if queued.is_empty():return
 var tm=Time.get_ticks_usec()
 while not queued.is_empty():
  if immediate and StreamBox.gap(queued[0],STEP,eye)>StreamBox.NEAR:break
  var key=queued.pop_front()
  show_cell(key)
  if not immediate and Time.get_ticks_usec()-tm>613:break
 previous=eye

# profile.gdshader expands a unit strip in +X and +Y using INSTANCE_CUSTOM.
# The profile pack contains yaw-only transforms. Bound both endpoints, with
# room for projecting mullions, the shop eave and the ledge above the roof.
func profile_bounds(buf:PackedFloat32Array)->AABB:
 var box=AABB(Vector3(buf[3],buf[7],buf[11]),Vector3.ZERO)
 for j in range(0,buf.size(),16):
  var base=Vector3(buf[j+3],buf[j+7],buf[j+11])
  var width=maxf(buf[j+12],buf[j+15])
  var top=base+Vector3(buf[j]*width,maxf(buf[j+13],6.64),buf[j+8]*width)
  box=box.expand(base).expand(top)
 return box.grow(2.5)

func show_cell(k:Vector2i):
 var holder=Node3D.new()
 holder.name="Plinth"+str(k.x)+"_"+str(k.y)
 add_child(holder)
 active[k]=holder
 # The prebuilt facade atlas streams independently from the main tower shells.
 if k.x>=26 and k.x<=94 and city.Kai.reserved(city.Kai.coords((k.x+.5)*STEP,(k.y+.5)*STEP)):return
 for pair in raw.get(k,[]):
  var style:int=pair[0]
  var buf:PackedFloat32Array=pair[1]
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_custom_data=true
  mm.mesh=b.model("profile"+str(style))
  mm.instance_count=buf.size()/16
  mm.buffer=buf
  if pair.size()==2:pair.append(profile_bounds(buf))
  mm.custom_aabb=pair[2]
  var mi=MultiMeshInstance3D.new()
  mi.multimesh=mm
  mi.layers=2
  mi.visibility_range_end=[184.,248.,347.][quality]
  mi.visibility_range_end_margin=24.
  mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if quality==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  holder.add_child(mi)
 joinery.fill(holder,k,quality,city)
 city.units.decorate(holder,k,quality,city)
 if not rich and not retail:return
 var batches={}
 var leaves={}
 for row in rows.get(k,[]):gather(row,batches)
 for site in city.units.visual.get(k,[]):
  var tag=site[0]
  var pt=city.grounded(site[1],site[2])
  var tr=Transform3D(Basis(Vector3.UP,site[3]),pt)
  if tag<city.units.BASE:
   var trade=city.shop_id(tag,0)
   var design={0:"diner",3:"market",4:"books",6:"tea"}[trade/4]
   var tf=tr.scaled_local(Vector3((site[4]-.1)/8.54,1.14,1.))
   for model in ["trade_"+design,"shop_"+str(trade),"letters_shop"+str(trade),"seal_shop","leaf_shop_a","leaf_shop_b"]:push(batches,model,tf)
  else:
   var width=site[4]/3.
   var tf=tr.translated_local(Vector3(.0,.0,.16)).scaled_local(Vector3(width,1.,1.))
   push(batches,"arcade_infill"+str(posmod(tag,4)),tf)
   for model in ["leaf_shop_a","leaf_shop_b"]:push(batches,model,tf.translated_local(Vector3(.0,.023,.053)))
 for site in new_rows.get(k,[]):
  var p=city.grounded(site[1],site[2])
  var tf=Transform3D(Basis(Vector3.UP,site[3]),p)
  var scl=clampf(site[4]/3.,.53,1.245)
  push(batches,"arcade_infill"+str(posmod(int(site[0]),4)),tf.scaled_local(Vector3(scl,1.,1.)))
  var inset=tf.translated_local(Vector3(0.,.023,.053)).scaled_local(Vector3(scl,1.,.91))
  push(batches,"leaf_shop_a",inset)
  push(batches,"leaf_shop_b",inset)
 for name in batches:
  if not stores.has(name):continue
  var entries=batches[name]
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=stores[name]
  mm.instance_count=entries.size()
  for i in entries.size():mm.set_instance_transform(i,entries[i])
  var mi=MultiMeshInstance3D.new()
  mi.multimesh=mm
  if name.begins_with("leaf_"):leaves[name]=mm
  var outside=name.begins_with("bay_") or name.begins_with("arcade_") or name.begins_with("shop_") or name.begins_with("letters_")
  mi.layers=17 if outside else (2 if name.begins_with("seal_") or name.begins_with("leaf_") else 18)
  var inside=name.begins_with("atrium_") or name.begins_with("trade_")
  var near=name.begins_with("letters_")
  mi.visibility_range_end=[54.,81.,133.][quality] if inside else ([53.,86.,121.][quality] if near else [73.,127.,180.][quality])
  mi.visibility_range_end_margin=[3.,5.,7.][quality]
  if not outside or near:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  holder.add_child(mi)
 for line in ["hall","shop"]:
  doors.attach(k,leaves,line,batches.get("leaf_"+line+"_a",[]))

func push(batches:Dictionary,key:String,tf:Transform3D):
 if not batches.has(key):batches[key]=[]
 batches[key].append(tf)

# Side bays are deliberately asymmetric. The street entrance to the flats
# sits on one side. The other bay holds a service door or a plant room.
func returns(row,batches,outside:Transform3D,width:float,height:float,tag:int,kind:int):
 var gap=(float(row[3])-width)*.5
 if gap<1.815 or gap>19.5 or kind==4:return
 var store=kind==2 and not city.public_front.has(tag)
 var step=4.153 if store else 4.514
 var count=clampi(ceili(gap/step),1,5)
 var stride=gap/float(count)
 var h=4.14 if store else 6.64
 var first=1. if tag==388818450 or posmod(tag,2)==0 else -1.
 var address=store and city.main_entrance(row)
 for s in [-1.,1.]:
  for j in count:
   var side=s*(width*.5+stride*(float(j)+.5))
   var key="bay_vent"+str(posmod(tag+j+int(s),3))
   var w=3.
   if address and s==first and j==0:
    key="bay_gate"+str(0 if tag==388818450 else posmod(tag/2,4))
   elif store and (s!=first or j>0):
    key="bay_back"+str(posmod(tag+j,4))
    w=8.54
   var tf=outside.translated_local(Vector3(side,0.,.147))
   push(batches,key,tf.scaled_local(Vector3((stride-.094)/w,height/(6.64 if w==3. and key.begins_with("bay_vent") else h),1.)))

func gather(row,batches):
 var tag=int(row[5])
 var kind=int(row[7])
 var width=float(row[8])
 var deep=float(row[9])
 var height=float(row[10])
 var room_code=int(row[4])
 var basis=Basis(Vector3.UP,row[2])
 var p=Vector3(row[0],city.ground(row[0],row[1])+.079,row[1])
 var sill=p+basis.z*.59
 var lift=city.paths.rise(sill.x,sill.z)*.844
 p.y+=lift
 # Preserve the top of the reveal as the pavement meets the apron.
 height-=lift
 var outside=Transform3D(basis,p)
 # The stone arcade was built to the actual width of its street elevation.
 # Keep only the recessed hall and moving leaf assembly below its arches.
 if tag==112685823:
  if rich and row==primary.get(tag,row):
   var arch=outside.scaled_local(Vector3(width/14.8,height/6.64,1.))
   push(batches,"atrium_stone",arch.scaled_local(Vector3(1.,1.,deep/8.81)))
   push(batches,"seal_lobby",arch)
   push(batches,"leaf_hall_a",arch)
   push(batches,"leaf_hall_b",arch)
  return
 if tag==233135907:return
 if tag==623740603:
  var pavilion=outside.scaled_local(Vector3(width/14.8,height/6.64,1.))
  push(batches,"atrium_stone",pavilion)
  if row!=primary.get(tag,row):
   push(batches,"seal_static",pavilion)
   push(batches,"arcade_slats",pavilion)
  return
 returns(row,batches,outside,width,height,tag,kind)
 if kind==2:
  if not retail:return
  var id=city.shop_id(tag,room_code)
  var scale=Vector3(width/8.54,height/4.14,1.)
  var tf=outside.scaled_local(scale)
  if city.public_front.has(tag) or address_kind(tag)!="":
   push(batches,"bay_civic",tf)
   push(batches,"seal_shop",tf)
   push(batches,"leaf_shop_a",tf)
   push(batches,"leaf_shop_b",tf)
   push(batches,"atrium_stone",outside.scaled_local(Vector3(width/14.8,height/6.64,deep/8.81)))
   return
  if not city.main_entrance(row):
   push(batches,"bay_back"+str(posmod(tag,4)),tf)
   return
  var design="diner"
  if room_code==3:design="market"
  if room_code==4:design="books"
  if room_code==6:design="tea"
  push(batches,"trade_"+design,tf.scaled_local(Vector3(1.,1.,deep/8.81)))
  push(batches,"seal_shop",tf)
  push(batches,"leaf_shop_a",tf)
  push(batches,"leaf_shop_b",tf)
  push(batches,"shop_"+str(id),tf)
  if not SUITES.LANDMARKS.has(tag):push(batches,"letters_shop"+str(id),tf)
 elif rich:
  var apt=kind==4
  var scale=Vector3(width/14.8,height/6.64,1.)
  var tf=outside.scaled_local(scale)
  var variant=posmod(tag,4)
  var design="court"
  if variant==1 or variant==3:design="stone"
  if kind==3:design="hotel"
  elif kind==4:design="apart"
  elif kind==5:design="pier"
  if not stores.has("atrium_"+design):design="court"
  push(batches,"atrium_"+design,tf.scaled_local(Vector3(1.,1.,deep/8.81)))
  if row!=primary.get(tag,row):
   push(batches,"seal_static",tf)
   var secondary=posmod(tag+roundi(row[0]*2.33-row[1]*1.53),3)
   push(batches,"arcade_"+["grilles","lounge","slats"][secondary],tf)
   return
  var detail=["main","bronze","marquee","main"][variant]
  if tag==112685826:detail="bronze"
  if tag in [295407372,112685825]:detail="marquee"
  if kind==5:detail="pier"
  if kind==4:detail="apart"
  push(batches,"seal_lobby",tf)
  push(batches,"leaf_hall_a",tf)
  push(batches,"leaf_hall_b",tf)
  push(batches,"arcade_"+detail,tf)
  if tag in [112685826,112685825,200238336,295407372,31821670]:
   push(batches,"letters_"+str(tag),tf)
  elif has_title(tag):pass
  elif kind==3:push(batches,"letters_hotel",tf)
  elif kind==5:push(batches,"letters_pier",tf)
  elif not apt:push(batches,"letters_office"+str(variant),tf)

var mapped_venues={}
func address_kind(tag:int):
 if not city.accessible.has(tag):return ""
 if not mapped_venues.has(tag):mapped_venues[tag]=Venue.category(city.accessible[tag])
 return mapped_venues[tag]
func has_title(tag:int):
 if not city.accessible.has(tag):return false
 if SUITES.LANDMARKS.has(tag):return true
 var row=city.accessible[tag]
 return row[4]!="" and (int(row[3]) in [1,2,5] or address_kind(tag)!="")

func plate(tag:int):
 var item=city.accessible[tag]
 if SUITES.LANDMARKS.has(tag):return str(SUITES.LANDMARKS[tag][1]).get_slice(" · ",0)
 var kind=int(item[3])
 if has_title(tag):
  var a=str(item[4])
  return a.get_slice(" ",0) if a.unicode_at(0)>1000 else a.left(33)
 return "灣岸酒店" if kind==2 else BRAND[city.shop_id(tag,kind)]

func update_signs(eye:Vector3):
 # Pool only the few address plates legible from eye level. Reuse labels
 # across cells instead of rebuilding glyph geometry for each block.
 noticed=eye
 var used=0
 var key=Vector2i(floori(eye.x/city.DOOR_CELL),floori(eye.z/city.DOOR_CELL))
 var items=[]
 for x in range(-2,3):
  for z in range(-2,3):
   for gate in city.main_gates.get(key+Vector2i(x,z),[]):
    var tag=int(gate[0])
    if tag in [623740603,112685826,112685825,200238336,295407372,31821670] or not city.accessible.has(tag):continue
    var offset=Vector2(eye.x,eye.z)-gate[1]
    if offset.dot(gate[2])<-.42:continue
    if offset.length_squared()>34.*34.:continue
    var style=int(gate[4])
    if style==1 and not has_title(tag):continue
    if style==2 and not SUITES.LANDMARKS.has(tag) and not city.public_front.has(tag) and address_kind(tag)=="":continue
    items.append([offset.length_squared(),tag])
 items.sort()
 for pair in items:
  if used>=21:break
  var tag=pair[1]
  var site=city.fronts[tag]
  var face=Basis(Vector3.UP,site[3])
  var pos=city.grounded(site[1],site[2])
  var port=int(site[5])
  var at=Vector3(.0,2.626,.491)
  var w=minf(3.175,site[4]*.842)
  var height=.271
  if port==1:
   var z=.376 if posmod(tag,4)!=2 else .611
   if SUITES.LANDMARKS.has(tag):z=1.24
   at=Vector3(.0,3.489*site[6]/6.64,z)
   w=minf(site[4]*.46,6.59)
   height=.337
  elif port==2:
   at=Vector3(.0,3.327*site[6]/4.14,.856)
   height=.312
   w=minf(5.49,site[4]*.76)
  if used>=name_cards.size():
   var title=Label3D.new()
   title.font=PLATE_FONT
   title.font_size=72
   title.modulate=Color("ffe9bd")
   title.outline_modulate=Color("19242c")
   title.outline_size=6
   title.shaded=false
   title.double_sided=false
   title.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   add_child(title)
   name_cards.append(title)
  var label:Label3D=name_cards[used]
  var title=plate(tag)
  label.text=title
  label.pixel_size=minf(height/72.,w/maxf(1.,PLATE_FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,72).x))
  label.transform=Transform3D(face,pos+face*at)
  label.visible=true
  used+=1
 for i in range(used,name_cards.size()):name_cards[i].visible=false

