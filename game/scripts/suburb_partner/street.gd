extends Node3D
var city
var bank
var origin
var body
var batches={}
var materials={}
var shapes={}
var spots={}
var decks=[]
var frame=Transform3D.IDENTITY
var font
var paving={}
const UP=Vector3.UP
const INK="203541"
const BRASS="d9a868"
const BONE="eee4ca"

func init(g,v):
 city=g.city
 bank=g.bank
 origin=v
 position=Vector3(v.x,0,v.y)
 font=load("res://ui/strong.otf")
 body=StaticBody3D.new()
 body.collision_layer=1
 body.collision_mask=0
 add_child(body)

func ground(p):
 return city.street_y(origin.x+p.x,origin.y+p.z)+.079

func at(x,z,yaw=0.):
 var p=Vector3(x,0,z)
 p.y=ground(p)
 frame=Transform3D(Basis(UP,yaw),p)

func mark(id,x,z):
 var p=frame*Vector3(x,0,z)
 p.y=ground(p)
 spots[id]=p+position

func add(kind,tr,tint="ffffff",dist=210):
 var id=kind+str(dist)
 if not batches.has(id):batches[id]=[kind,dist,[]]
 batches[id][2].append([tr,Color(tint)])

func block(tr,size):
 var c=CollisionShape3D.new()
 if not shapes.has(size):
  var shape=BoxShape3D.new()
  shape.size=size
  shapes[size]=shape
 c.shape=shapes[size]
 c.transform=tr
 body.add_child(c)

func box(x,y,z,w,h,d,color,solid=false,kind="coat",rot=0.,dist=215):
 var size=Vector3(w,h,d)
 var tr=frame*Transform3D(Basis(UP,rot),Vector3(x,y,z))
 add(kind,Transform3D(tr.basis.scaled_local(size),tr.origin),color,dist)
 if solid:block(tr,size)

func post(x,z,top,r=.09,color=INK):
 var p=frame*Vector3(x,top,z)
 var h=p.y-ground(p)+.28
 var tr=Transform3D(frame.basis,p-UP*h*.5)
 add("pipe",Transform3D(tr.basis.scaled_local(Vector3(r,h,r)),tr.origin),color)
 block(tr,Vector3(r*1.65,h,r*1.65))

func bar(a,b,r,color,kind="pipe",dist=145):
 var axis=(b-a).normalized()
 var tangent=axis.cross(Vector3.FORWARD if absf(axis.z)<.95 else UP).normalized()
 var rot=Basis(tangent,axis,tangent.cross(axis))
 add(kind,frame*Transform3D(rot.scaled_local(Vector3(r,a.distance_to(b),r)),(a+b)*.5),color,dist)

func prop(key,x,y,z,scale0=1.,yaw=0.,snap=true):
 var tr=frame*Transform3D(Basis(UP,yaw).scaled(Vector3.ONE*scale0),Vector3(x,y,z))
 if snap:tr.origin.y=ground(tr.origin)+y
 add("@"+key,tr,"ffffff",245 if key in ["plane0","plane1","palm"] else 115)
 return tr

func words(x,y,z,txt,size,tint="fff2d2",rot=0.,limit=85):
 var l=Label3D.new()
 l.font=preload("res://scripts/shop_letters.gd").street(txt,size,font)
 var size_gain=1. if l.font==font else (1.11 if size>=.19 else 1.045)
 l.font_size=80
 l.pixel_size=size*size_gain/80.
 l.outline_size=0
 l.text=txt.replace(" ","") if l.font!=font and not txt.contains("/") and not txt.contains("•") else txt
 l.modulate=Color(tint)
 l.double_sided=false
 l.layers=2
 l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 l.visibility_range_end=limit
 l.visibility_range_end_margin=6.
 l.transform=frame*Transform3D(Basis(UP,rot),Vector3(x,y,z))
 add_child(l)

func light(x,y,z,range0=6.,power=2.,tint="ffe2b6"):
 var l=OmniLight3D.new()
 l.position=frame*Vector3(x,y,z)
 l.light_color=Color(tint)
 l.light_energy=power
 l.omni_range=range0
 l.distance_fade_enabled=true
 l.distance_fade_begin=28.
 l.distance_fade_length=14.
 l.shadow_enabled=false
 add_child(l)

func material(kind):
 if materials.has(kind):return materials[kind]
 var m=StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=true
 m.roughness=.62
 if kind=="newsprint":
  m.roughness=.98
  m.metallic_specular=.08
  m.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT
 if kind=="contact":
  m.roughness=1.
  m.metallic_specular=0.
 if kind in ["pipe","metal","glass"]:
  m.roughness=.2
  m.metallic=.52
 if kind=="glass":
  m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  m.albedo_color=Color(1,1,1,.36)
  m.cull_mode=BaseMaterial3D.CULL_BACK
 if kind=="lit":
  m.emission_enabled=true
  m.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
  m.emission=Color.WHITE
  m.emission_energy_multiplier=1.3
 if kind in ["wood","stone","tile"]:
  m.albedo_texture=load("res://art/"+{"wood":"wood_table_diff","stone":"plaster_grey_04_diff","tile":"granite_tile_03_diff"}[kind]+".jpg")
  m.uv1_triplanar=true
  m.uv1_world_triplanar=true
  m.uv1_scale=Vector3.ONE*(.5 if kind=="wood" else .35)
 materials[kind]=m
 return m

func finish():
 for row in batches.values():
  var kind=row[0]
  var model=kind.begins_with("@")
  var mesh
  if model:mesh=bank.model(kind.substr(1))
  elif kind in ["pipe","disc"]:
   mesh=CylinderMesh.new()
   mesh.top_radius=1.
   mesh.bottom_radius=1.
   mesh.height=1.
   mesh.radial_segments=12 if kind=="pipe" else 24
  elif kind=="fruit":
   mesh=SphereMesh.new()
   mesh.radial_segments=10
   mesh.rings=5
  else:mesh=BoxMesh.new()
  if not model:
   if mesh is BoxMesh:mesh.size=Vector3.ONE
   mesh.material=material(kind)
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=not model
  mm.mesh=mesh
  mm.instance_count=row[2].size()
  for i in mm.instance_count:
   mm.set_instance_transform(i,row[2][i][0])
   if not model:mm.set_instance_color(i,row[2][i][1])
  var inst=MultiMeshInstance3D.new()
  inst.layers=2
  inst.multimesh=mm
  inst.visibility_range_end=row[1]+inst.get_aabb().size.length()*.5
  inst.visibility_range_end_margin=12.
  add_child(inst)
 batches.clear()
 for k in paving:
  var node=MeshInstance3D.new()
  node.mesh=paving[k].commit()
  if k=="crossing":
   node.name="Crossings"
   node.material_override=bank.mats.markings
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  else:node.material_override=material(k)
  node.layers=2
  node.visibility_range_end=204.+node.get_aabb().size.length()*.5 if k=="crossing" else 420.
  add_child(node)
 paving.clear()

# A strip conforming to the actual ground, including slope changes.
func strip(x,z,w,d,color,level=.007,kind="coat"):
 if not paving.has(kind):
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  paving[kind]=st
 var tool=paving[kind]
 var count=maxi(1,ceili(d/1.2))
 var across=maxi(1,ceili(w/1.2))
 for j in count:
  for i in across:
   for a in [0,1,2,2,1,3]:
    var p=frame*Vector3(x+w*((i+(a%2))/float(across)-.5),0,z+d*((j+(a>>1))/float(count)-.5))
    p.y=ground(p)+level
    tool.set_normal(UP)
    tool.set_color(Color(color).srgb_to_linear())
    tool.set_uv(Vector2(p.x,p.z))
    tool.add_vertex(p)

func path(a,c,w=3.8,color="c4bda9",accent="b58849"):
 var mid=(a+c)*.5
 at(mid.x,mid.y,(c-a).angle_to(Vector2.DOWN))
 var length=a.distance_to(c)
 strip(0,0,w,length,color,.004,"tile")
 for sign0 in [-1,1]:
  strip(sign0*(w*.5-.15),0,.085,length,accent,.015)
 for j in int(length/2.4):
  strip(0,-length*.5+j*2.4+.1,w-.4,.022,"685b50",.013)

# Each profile row samples the road mesh at left/centre/right, in metres
# above datum. The pedestrian ground includes a foot offset, and can follow
# a different surface on banked roads. Keep lane dividers between the bars.
func crosswalk(x,z,yaw,length,count,profile:Array):
 at(x,z,yaw)
 if not paving.has("crossing"):
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  paving.crossing=st
 var tool=paving.crossing
 # Solid yellow inside stencilHK. Reuse RoadLegends' wear and rain shader.
 var yellow=Vector2(32.5/2048.,986.5/1536.)
 for j in count:
  var centre=((j+.5)/count-.5)*length
  var rows=[]
  for side in [-.18,.18]:
   var u=clampf((centre+side)/(length-.34)+.5,0.,1.)*(profile.size()-1)
   var i=mini(floori(u),profile.size()-2)
   rows.append(profile[i].lerp(profile[i+1],u-i))
  for col in 2:
   for a in [0,1,2,2,1,3]:
    var row=a>>1
    var ix=col+(a%2)
    var p=frame*Vector3((ix-1)*1.7,0.,centre+(row-.5)*.36)
    p.y=rows[row][ix]+.008
    tool.set_uv(yellow)
    tool.add_vertex(p)

func signboard(x,z,yaw,cn,en,accent,reverse=""):
 at(x,z,yaw)
 for s in [-1,1]:post(s*1.18,0,3.2,.055)
 box(0,2.69,0,2.58,1.02,.145,INK)
 box(0,3.16,0,2.6,.076,.17,accent,false,"lit")
 words(0,2.83,.082,cn,.245)
 words(0,2.46,.082,en,.137,"ffddac")
 if reverse!="":words(0,2.69,-.084,reverse,.218,"fff3de",PI)

func seat(x,z,yaw):
 at(x,z,yaw)
 var tr=prop("bench",0,0,0)
 for foot_x in [-.794,.794]:box(foot_x,-.083,0,.15,.238,.38,"393a37")
 block(Transform3D(tr.basis,tr.origin+UP*.33),Vector3(1.92,.82,.61))
 strip(0,0,1.93,.58,"493f35",.012,"contact")

func garden(x,z,yaw,type="plane0",size=.86):
 at(x,z,yaw)
 box(0,.05,0,3.2,.69,1.73,"c5bbb1",true,"stone")
 box(0,.394,0,3.29,.1,1.81,BONE)
 box(0,.45,0,3.04,.03,1.57,"493323")
 if type!="":
  prop(type,0,.35,0,size,x)
  block(Transform3D(frame.basis,frame.origin+UP*1.85),Vector3(.32,3.2,.32))
 for j in 5:
  prop("shrub",j*.57-1.14,.52,.27*cos(j*3.),.4+.08*sin(j+x),j*2.)
 for j in 15:
  var p=Vector3(sin(j*2.45)*1.38,.84+.11*sin(j),.51*cos(j*2.45))
  add("fruit",frame*Transform3D(Basis.IDENTITY.scaled(Vector3(.14,.11,.14)),p),["ff9247","f1cbe7","e85881"][j%3],60)
 strip(0,0,3.35,1.87,"53453e",.01,"contact")

func canopy(x,z,yaw,n,accent,h=3.45):
 at(x,z,yaw)
 var w=n*4.
 box(0,h,0,w,.14,3.6,"dde1da",false,"metal")
 for side in [-1,1]:
  box(0,h,side*1.78,w,.26,.12,accent)
  box(0,h-.15,side*1.58,w,.055,.07,"ffe0ad",false,"lit")
 for i in n+1:
  var a=i*4.-w*.5
  post(a,-1.46,h,.094)
  box(a,h-.13,0,.145,.22,3.48,INK,false,"metal")
  bar(Vector3(a,h-1.,-1.45),Vector3(a,h-.16,.91),.052,INK)
  for j in 3:box(a+(j+.5)*.24 if i<n else a-.3-j*.24,h-.09,0,.045,.068,3.44,BRASS,false,"wood")




# The deck and its scalar height query share one longitudinal profile.
# Test the previous foot against the span, so the lower walk remains usable.
var riding=false
var previous=Vector3.INF

func surface(x,z):
 var deck=decks[0]
 var local=deck[0]*Vector3(x-position.x,0,z-position.z)
 if absf(local.x)>1.89 or local.z<0. or local.z>deck[1]:return -INF
 var idx=mini(int(local.z/deck[2]),deck[3].size()-2)
 return lerpf(deck[3][idx],deck[3][idx+1],local.z/deck[2]-idx)

func height_at(x,z,ref,original):
 var y=surface(x,z)
 if ref<y-.24 or y<original-.05:return original
 return y if ref<y+2.6 else original

func follow(g):
 var p=g.player.position
 var level=surface(p.x,p.z)
 if previous.distance_squared_to(p)>1.5:riding=false
 if not is_finite(level) or g.fall>.01 or g.avatar.balance.active:
  riding=false
 else:
  var top=level+.082
  if absf(p.y-top)<.105 or (riding and absf(previous.y-top)<.125):
   riding=true
   g.player.position.y=top
   g.shadow.position.y=.0021
   g.grounded=true
   g.fall=0.
   g.last_land=g.player.position
  else:riding=false
 previous=g.player.position
