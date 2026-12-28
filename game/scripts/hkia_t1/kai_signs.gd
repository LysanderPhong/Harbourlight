extends "res://scripts/hkia_t1/gate_display.gd"
# Static wayfinding shares a single one-shot atlas. Desks and gate pylons
# are batched by aisle, so 80 numbered positions need no per-frame labels.
const IVORY="f5f7fa"
const INK="102039"
const AMBER="ffcb58"
const SEA="56c2b3"
const MIST="c2d3e5"
const TILES=Vector2i(3072,1664)
var slots={}
var batches={}
var reverse:ShaderMaterial

func setup(parent):
 hall=parent
 view=SubViewport.new()
 view.disable_3d=true
 view.size=TILES
 view.render_target_update_mode=SubViewport.UPDATE_ONCE
 add_child(view)
 canvas=Control.new()
 canvas.size=TILES
 canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
 canvas.draw.connect(paint)
 view.add_child(canvas)
 material=ShaderMaterial.new()
 material.shader=preload("res://shaders/kai_signs.gdshader")
 material.set_shader_parameter("atlas",view.get_texture())
 reverse=ShaderMaterial.new()
 reverse.shader=Shader.new()
 reverse.shader.code="shader_type canvas_item; void fragment(){ COLOR=vec4(0.96,0.976,0.99,texture(TEXTURE,UV).a); }"
 for i in 4:
  var code=hall.operator_at("ABCD"[i],0)
  var path="res://art/checkin/"+code+".png"
  if ResourceLoader.exists(path):logos[code]=load(path)
  slots["row"+str(i)]=Rect2(4+i*761,721,746,230)
  for side in 2:
   var xy=Vector2(4+i*504,4+side*228)
   slots["class%d%d"%[i,side]]=Rect2(xy,Vector2(496,224))
   emblem(code,xy+Vector2(28.,25.),336.,70.)
  for n in 20:slots["ABCD"[i]+"%02d"%(n+1)]=Rect2(4+n*96,965+i*143,92,136)
 for i in 3:
  var code=["CX","CI","CA"][i]
  var xy=Vector2(2026,4+i*151)
  slots[code]=Rect2(xy,Vector2(510,142))
  emblem(code,xy+Vector2(44.,42.),422.,86.)
  slots["queue"+str(i)]=Rect2(4+i*196,1540,188,112)
 for i in 2:
  slots["coach"+str(i)]=Rect2(4+1519*i,463,1456,248)
 for i in 10:slots["K%02d"%(i+1)]=Rect2(1930+(i%5)*228,967+(i/5)*231,220,222)
 slots["symbol"]=Rect2(2560,5,344,391)
 slots["left"]=Rect2(1940,1438,151,213)
 slots["right"]=Rect2(2103,1438,151,213)

# Use the existing operator artwork with a reversed-ink finish on dark glass.
func emblem(code,xy,w,h):
 if not logos.has(code):return
 var image=TextureRect.new()
 image.texture=logos[code]
 image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 var area={"CA":Rect2(24,0,453,160),"CX":Rect2(0,45,500,71),"CI":Rect2(0,40,500,82)}[code]
 var fit=minf(w/area.size.x,h/area.size.y)
 image.size=Vector2(image.texture.get_size())*fit
 image.position=xy+Vector2(w,h)*.5-area.get_center()*fit
 image.material=reverse
 canvas.add_child(image)

func start_tile(key,ink=INK):
 var area=slots[key]
 at=area.position
 rect(0,0,area.size.x,area.size.y,ink)

func centered(msg,x,y,w,sz,c=IVORY,heavy=true):
 var f=STRONG if heavy else REGULAR
 var pts=mini(sz,floori(sz*w/maxf(1.,f.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x)))
 canvas.draw_string(f,at+Vector2(x,y+(f.get_ascent(pts)-f.get_descent(pts))*.5),msg,HORIZONTAL_ALIGNMENT_CENTER,w,pts,Color(c))

func line(a,b,w,tint):
 canvas.draw_line(at+a,at+b,Color(tint),w,true)

func dot(x,y,r,tint):
 canvas.draw_circle(at+Vector2(x,y),r,Color(tint),true,-1.,true)

func luggage(x,y):
 var c=Color(IVORY)
 canvas.draw_rect(Rect2(at+Vector2(x+28,y),Vector2(34,27)),c,false,7.,true)
 canvas.draw_rect(Rect2(at+Vector2(x,y+24),Vector2(90,78)),c,true)
 for s in [17.,73.]:
  rect(x+s-3,y+24,6,78,INK)
  dot(x+s,y+108,6,IVORY)

func bus():
 var xy=at+Vector2(42,43)
 var body=StyleBoxFlat.new()
 body.set_corner_radius_all(18)
 body.bg_color=Color(IVORY)
 canvas.draw_style_box(body,Rect2(xy,Vector2(139,136)))
 rect(53,71,117,58,INK)
 rect(78,53,68,9,INK)
 for x in [68,155]:
  dot(x,153,9,INK)
  rect(x-10,176,20,17,IVORY)

func plane():
 var points=PackedVector2Array()
 for n in [Vector2(0,-97),Vector2(9,-92),Vector2(13,-76),Vector2(13,-33),Vector2(91,15),Vector2(91,33),Vector2(13,11),Vector2(9,66),Vector2(33,86),Vector2(33,97),Vector2(0,88),Vector2(-33,97),Vector2(-33,86),Vector2(-9,66),Vector2(-13,11),Vector2(-91,33),Vector2(-91,15),Vector2(-13,-33),Vector2(-13,-76),Vector2(-9,-92)]:
  points.append(at+Vector2(172,142)+n.rotated(.65))
 canvas.draw_colored_polygon(points,Color(AMBER))

func paint():
 for i in 4:
  var letter="ABCD"[i]
  var op=hall.operator_at(letter,0)
  start_tile("row"+str(i))
  luggage(55,58)
  rect(192,41,3,146,"53708a")
  centered(letter+"01 – "+letter+"20",218,111,492,100,AMBER)
  for side in 2:
   var service=hall.ticket_line(i,-1 if side==0 else 1)
   start_tile("class%d%d"%[i,side])
   var tint=AMBER if i==1 else SEA
   rect(0,115,496,109,"173450")
   rect(0,115,6,109,tint)
   if not logos.has(op):title(["Cathay Pacific","Cathay Pacific","China Airlines","Air China"][i],27,58,351,41,IVORY)
   title(op,402,57,72,40,MIST)
   title(service[0],27,147,439,42,IVORY)
   title(service[1],28,191,442,33,MIST,false)
  for j in 20:
   start_tile(letter+"%02d"%(j+1),"19354c")
   rect(0,0,2,136,"476179")
   centered(letter,2,36,88,48,AMBER)
   centered("%02d"%(j+1),2,94,88,50,IVORY)
 for code in ["CX","CI","CA"]:
  start_tile(code,{"CX":"0b5254","CA":"192f52","CI":"253361"}[code])
  if not logos.has(code):centered(code,0,70,510,75)
 for j in 2:
  start_tile("coach"+str(j))
  bus()
  rect(220,40,3,168,"46647c")
  title("巴士登機廳 "+("A" if j==0 else "B"),272,80,548,85,IVORY)
  title("Bus boarding "+("A" if j==0 else "B"),275,172,548,54,MIST,false)
  rect(858,40,3,168,"46647c")
  centered("R01 – R07" if j==0 else "R08 – R14",900,117,526,101,AMBER)
 for j in 10:
  var code="K%02d"%(j+1)
  start_tile(code)
  centered("登機閘    Gate",0,39,220,24)
  rect(33,69,154,2,"53708a")
  centered(code,11,135,198,102,AMBER)
 for j in 3:
  start_tile("queue"+str(j))
  centered(["頭等及商務","特選經濟","經濟客艙"][j],6,32,176,27)
  centered(["First & Business","Premium Economy","Economy"][j],6,74,176,21,MIST,false)
 start_tile("symbol")
 plane()
 centered("前往登機",8,279,328,46)
 centered("Boarding",8,335,328,37,MIST,false)
 for s in [-1,1]:
  start_tile("left" if s<0 else "right")
  var tip=Vector2(75+44*s,100)
  line(Vector2(75-49*s,100),tip,13,AMBER)
  for k in [-1,1]:line(tip+Vector2(5*s,4*k),tip+Vector2(-38*s,-40*k),13,AMBER)

func mount(owner0,key,pos,yaw,w,h):
 var bin0=[owner0,floori(pos.x/62.)]
 if not batches.has(bin0):batches[bin0]=[owner0,[],[],[],[]]
 var d=batches[bin0]
 var basis=Basis(Vector3.UP,yaw)
 var tile=slots[key].grow(-1.25)
 var first=d[1].size()
 for uv in [Vector2(0.,0.),Vector2(1.,0.),Vector2(1.,1.),Vector2(0.,1.)]:
  d[1].append(pos+basis*Vector3((uv.x-.5)*w,(.5-uv.y)*h,0.))
  d[2].append(basis.z)
  d[3].append((tile.position+tile.size*uv)/Vector2(TILES))
 for n in [0,1,2,0,2,3]:d[4].append(first+n)

func flush():
 for d in batches.values():
  var arrays=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=PackedVector3Array(d[1])
  arrays[Mesh.ARRAY_NORMAL]=PackedVector3Array(d[2])
  arrays[Mesh.ARRAY_TEX_UV]=PackedVector2Array(d[3])
  arrays[Mesh.ARRAY_INDEX]=PackedInt32Array(d[4])
  var face=MeshInstance3D.new()
  face.name="KaiSigns"
  face.mesh=ArrayMesh.new()
  face.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  face.material_override=material
  face.layers=2
  face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  face.visibility_range_end=84.
  face.visibility_range_end_margin=12.
  d[0].add_child(face)
 batches.clear()
