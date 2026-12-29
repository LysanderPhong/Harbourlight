extends RefCounted
# Runtime library of packaged geometry and materials. Mesh data stays in local, versioned files.
const Streams=preload("res://scripts/meshbank.gd")
var streams=Streams.new()
var passages=preload("res://scripts/street_passages.gd").new()
var fixtures=preload("res://scripts/street_fixtures.gd").new()
var rainfall=.0
var mats: Dictionary = {}
var models: Dictionary = {}
var texture_cache: Dictionary = {}
var facade_shader = preload("res://shaders/tower.gdshader")
var road_shader = preload("res://shaders/road.gdshader")
var solid_shader = preload("res://shaders/solid.gdshader")
var tree_shader = preload("res://shaders/foliage.gdshader")
var sea_shader = preload("res://shaders/harbour.gdshader")
var day_mix = 0.0
var warmth = 0.0
var wet = .42

func tex(file: String) -> Texture2D:
 if not texture_cache.has(file):
  texture_cache[file] = load("res://art/" + file)
 return texture_cache[file]

func create(key: String, shader: Shader, values: Dictionary) -> ShaderMaterial:
 var m = ShaderMaterial.new()
 m.shader = shader
 for k in values:
  m.set_shader_parameter(k, values[k])
 mats[key] = m
 return m

func solid(key:String, style:int, rough:float, metal:float, texture_file:String=""):
 var q = {"style":style, "rough":rough, "metal":metal}
 if not texture_file.is_empty():
  q.detail = tex(texture_file)
 if key in ["alloy","cabmap","chrome","enamel","leather","number","panel","rubber","steel","trim"]:
  create("coach_"+key,preload("res://shaders/coach_trim.gdshader"),q)
 return create(key, solid_shader, q)

func ground(key: String, kind:int, grain:String, detail:String="", normalmap:String=""):
 var q={"kind":kind,"grain":tex(grain+"_diff.jpg"),"variation":tex("flow.png")}
 if detail!="":q.scratch=tex(detail+"_diff.jpg")
 if normalmap!="":
  q.bump=tex(normalmap+"_nor_gl.jpg")
  q.arm=tex(normalmap+"_arm.jpg")
 if kind==0:
  q.casting=tex("cast.png")
  q.flecks=tex("fleck.png")
 return create(key,road_shader,q)

func _init():
 create("platformsky",preload("res://shaders/platformsky.gdshader"),{"flow":tex("flow.png")})
 var raw=FileAccess.get_file_as_bytes("res://world/relief.hkd")
 var data=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var heights=ImageTexture.create_from_image(Image.create_from_data(4096,2304,false,Image.FORMAT_RGBA8,data))
 var glazing={"weather":tex("flow.png"),"sky_tex":tex("evening.jpg"),"relief":heights}
 create("canopy",preload("res://shaders/canopy.gdshader"),{"sunset":tex("evening.jpg")})
 create("upholstery",preload("res://shaders/upholstery.gdshader"),{})
 create("flightdeck",preload("res://shaders/flightdeck.gdshader"),{})
 create("aero",preload("res://shaders/airframe.gdshader"),{"ca_titles":tex("ca_titles.png"),"airchina":load("res://art/air_china_wordmark.svg"),"emblems":tex("pac_detail054.png"),"pacific":tex("pacific.png"),"marques":tex("airmarks.png"),"tails":tex("air_fins.png"),"wordmarks":tex("air_titles.png"),"noise_map":tex("flow.png"),"sunset":tex("evening.jpg")})
 create("aero_nb",preload("res://shaders/airframe_nb.gdshader"),{"emblems":tex("pac_detail054.png"),"wordmarks":tex("air_titles.png"),"noise_map":tex("flow.png"),"sunset":tex("evening.jpg")})
 create("west_airframe",preload("res://shaders/west_fleet.gdshader"),{"sky_tex":tex("amber.jpg")})
 create("coach",preload("res://shaders/coach.gdshader"),glazing)
 create("windscreen",preload("res://shaders/windscreen.gdshader"),glazing)
 for skin in ["coach","windscreen"]:mats[skin].set_shader_parameter("caps",tex("wetcap.png"))
 mats.coach.set_shader_parameter("flecks",tex("fleck.png"))
 create("carbadge",preload("res://shaders/coach_badge.gdshader"),{"sheet":tex("coach_badges.png")})
 create("fleet",preload("res://shaders/fleet.gdshader"),{"plates":tex("hkplates.png"),"ink":tex("cabdoor.png")})
 var coat=glazing.duplicate()
 coat.cement=tex("plaster_grey_04_diff.jpg")
 if FileAccess.file_exists("res://world/quays.hkd") and not OS.get_cmdline_user_args().has("--coarse-reflections"):
  var chart=FileAccess.get_file_as_bytes("res://world/quays.hkd")
  var pixels=chart.slice(4).decompress(chart.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
  if pixels.size()>2359296 and pixels.size()%16384==0:
   coat.quays=ImageTexture.create_from_image(Image.create_from_data(4096,pixels.size()/16384,false,Image.FORMAT_RGBA8,pixels))
   coat.use_quays=true
 create("facade",facade_shader,coat)
 create("city_detail",preload("res://shaders/city_detail.gdshader"),{})
 create("casting",preload("res://shaders/casting.gdshader"),{"limestone":tex("marble_tiles_diff.jpg") if ResourceLoader.exists("res://art/marble_tiles_diff.jpg") else tex("marble_01_diff.jpg"),"weather":tex("flow.png"),"rock":tex("concrete_wall_003_diff.jpg"),"timber":tex("wood_table_diff.jpg"),"bumptex":tex("granite_tile_03_nor_gl.jpg")})
 create("foyer",preload("res://shaders/foyer.gdshader"),{})
 create("streetglass",preload("res://shaders/streetglass.gdshader"),glazing)
 create("kerb",preload("res://shaders/kerb.gdshader"),{"flecks":tex("fleck.png"),"blocks":tex("granite_tile_03_diff.jpg"),"cast_stone":tex("concrete_wall_003_diff.jpg"),"top_normal":tex("granite_tile_03_nor_gl.jpg"),"noise_tex":tex("flow.png")})
 create("profile",preload("res://shaders/profile.gdshader"),{"weather":tex("flow.png"),"grain":tex("marble_01_diff.jpg")})
 create("return_wall",preload("res://shaders/proxy.gdshader"),{})
 create("rear",preload("res://shaders/rear.gdshader"),{})
 create("driverhide",preload("res://shaders/driverhide.gdshader"),{"hide":tex("fleck.png"),"grain":tex("flow.png")})
 create("cluster",preload("res://shaders/cluster.gdshader"),{"sheet":tex("dashface.png")})
 create("navigator",preload("res://shaders/navigator.gdshader"),{})
 create("wetshield",preload("res://shaders/wetshield.gdshader"),{"caps":tex("wetcap.png"),"flow":tex("flow.png")})
 create("leaf",tree_shader,{"leaves":tex("laurel.png")})
 create("frond",preload("res://shaders/pinna.gdshader"),{})
 create("bark",preload("res://shaders/trunk.gdshader"),{"grain":tex("bark_brown_02_diff.jpg"),"relief":tex("bark_brown_02_nor_gl.jpg")})
 create("palmwood",preload("res://shaders/trunk.gdshader"),{"grain":tex("palm_bark_diff.jpg"),"relief":tex("palm_bark_nor_gl.jpg")})
 create("sea",sea_shader,{"waves":tex("flow.png"),"chop":tex("chop.png"),"coast":tex("sounding.png"),"sky_tex":tex("amber.jpg")})
 var foundation=ground("ground",1,"granite_tile_03","concrete_wall_003","granite_tile_03")
 var atlas=FileAccess.get_file_as_bytes("res://world/boulevards.hkd")
 if atlas.size()>12:
  var bytes=atlas.slice(12).decompress(atlas.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
  var surface=Image.create_from_data(atlas.decode_u32(4),atlas.decode_u32(8),false,Image.FORMAT_RG8,bytes)
  surface.generate_mipmaps()
  foundation.set_shader_parameter("far_plot",ImageTexture.create_from_image(surface))
  foundation.set_shader_parameter("districts",true)
 ground("road",0,"asphalt_02","asphalt_04","asphalt_02")
 ground("walk",2,"brick_pavement_02","granite_tile_03","brick_pavement_02")
 ground("grass",3,"rocky_terrain_02")
 ground("track",4,"asphalt_02","asphalt_04","asphalt_02")
 create("markings",preload("res://shaders/markings.gdshader"),{"symbols":tex("stencilHK.png"),"pavement":tex("asphalt_02_nor_gl.jpg"),"wear":tex("asphalt_02_arm.jpg"),"grit":tex("flow.png")})
 create("lanterns",preload("res://shaders/lanterns.gdshader"),{})
 glass_skin("busglass",.871)
 create("stopprints",preload("res://shaders/stopprints.gdshader"),{"lettering":tex("stoptext.png"),"sheet":tex("servicelist.png"),"poster":tex("bayside.png")})
 ground("hill",5,"aerial_grass_rock")
 ground("runway",8,"asphalt_02","asphalt_04","asphalt_02")
 var highland=ground("terrain",7,"aerial_grass_rock","granite_tile_03","granite_tile_03")
 mats["_highland_ref"]=highland
 create("crown",preload("res://shaders/upland.gdshader"),{"variation":tex("flow.png")})
 ground("wall",6,"concrete_wall_003")
 for panel in ["quay","tst"]:
  create(panel,preload("res://shaders/embankment.gdshader"),{"granite":tex("granite_tile_diff.jpg"),"brushed":tex("concrete_wall_003_diff.jpg"),"structure":tex("granite_tile_nor_gl.jpg"),"flow":tex("flow.png"),"relief":tex("tst.png"),"inscribed":panel=="tst"})
 solid("solid",0,.68,.02)
 solid("rubber",0,.85,0.)
 solid("alloy",0,.29,.72)
 create("optical",preload("res://shaders/optical.gdshader"),{})
 create("broadleaf",preload("res://shaders/broadleaf.gdshader"),{"wind":tex("flow.png")})
 create("terrace_metal",preload("res://shaders/terrace_metal.gdshader"),glazing)
 create("quaypost",preload("res://shaders/quaypost.gdshader"),{"weather":tex("flow.png"),"sky_tex":tex("evening.jpg"),"relief":heights})
 solid("steel",0,.295,.604)
 solid("enamel",10,.249,.14)
 solid("chrome",0,.16,.94)
 for edge in ["chrome","alloy"]:
  create("marine_"+edge,preload("res://shaders/harboursteel.gdshader"),{"wash":tex("flow.png"),"finish":1. if edge=="chrome" else .0})
 solid("stone",1,.68,.02,"plaster_grey_04_diff.jpg")
 solid("roof",1,.72,.1,"concrete_wall_003_diff.jpg")
 solid("timber",1,.61,0.,"wood_table_diff.jpg")
 solid("glass",2,.105,.67)
 solid("boatyard",16,.53,.08,"flow.png")
 solid("silverskin",17,.44,.22)
 solid("beacon",3,.31,.22)
 solid("sign",4,.41,.16,"signs.png")
 solid("vert",5,.41,.16,"upright.png")
 solid("floor",6,.27,.07,"granite_tile_diff.jpg")
 solid("floor2",6,.31,.045,"wood_floor_diff.jpg")
 solid("tiles",6,.32,.075,"floor_tiles_09_diff.jpg")
 solid("deck",6,.55,.02,"wood_floor_deck_diff.jpg")
 solid("plaster",1,.68,.01,"painted_plaster_wall_diff.jpg")
 solid("lit",7,.35,.02)
 solid("arcade_lights",18,.167,.438)
 solid("trainview",13,.45,.12)
 solid("metrotiles",14,.47,.05)
 solid("screen",15,.34,.06)
 solid("diagram",9,.66,.02,"diagram.png")
 solid("warning",9,.52,.01,"warning.png")
 solid("porcelain",10,.24,.009)
 solid("bread",1,.71,.007,"painted_plaster_wall_diff.jpg")
 solid("crema",10,.195,.017)
 create("steam",preload("res://shaders/steam.gdshader"),{"noise":tex("flow.png")})
 solid("lamp",8,.38,.15)
 solid("ferryglass",11,.258,.37)
 solid("shop",9,.4,.08,"rooms.jpg")
 solid("paint",10,.24,.48)
 solid("paint2",10,.2,.38)
 solid("panel",0,.4,.21)
 solid("decals",0,.73,.04)
 solid("tire",0,.8,0.)
 solid("number",9,.35,.11,"plates.png")
 solid("leather",12,.59,.045,"flow.png")
 create("waxed",preload("res://shaders/waxed.gdshader"),{"fibre":tex("flow.png"),"stain":tex("plaster_grey_04_diff.jpg")})
 solid("cabmap",9,.4,.045,"plan.png")
 solid("canvas",1,.744,.0,"painted_plaster_wall_diff.jpg")
 create("fan",preload("res://shaders/fan.gdshader"),{})
 create("transit",preload("res://shaders/transit.gdshader"),{})
 var weathered=preload("res://shaders/weathered.gdshader")
 for id in 7:
  var key=["acrylic","patina","stripe","shoptiles","lacquer","oxidised","tilework"][id]
  create(key,weathered,{"detail":tex("flow.png"),"mineral":tex("granite_tile_03_diff.jpg"),"style":id})
 solid("limestone",1,.441,.05,"marble_01_diff.jpg")
 solid("trim",0,.352,.568)
 solid("inlay",0,.313,.361)
 solid("shadows",0,.873,.0)
 solid("reveal",7,.327,.17)
 for slug in ["court","stone_lobby","hotel_lobby","apart","pier","dinerfront","marketfront","bookfront","teafront"]:
  if not ResourceLoader.exists("res://art/"+slug+"_l.jpg"):continue
  var large=slug in ["court","stone_lobby","hotel_lobby","apart","pier"]
  var edge=Vector3(7.4,6.64,.0) if large else Vector3(4.27,4.14,.0)
  var inside=interior(slug,Vector3(.0,1.83,-3.59),Vector3(-edge.x,.0,-8.81),edge,.964,.633)
  inside.set_shader_parameter("local_room",true)
 for slug in ["laneway","notice","directory","citytype","dispatch","shopline","dailies","sundries","dinerart","marketart"]:
  if ResourceLoader.exists("res://art/"+slug+".png"):
   print_sheet(slug,"",.64,1.04)
 _start_district_lines_async()

func print_sheet(key:String,file:String="",ambient=.51,gain=1.):
 if not mats.has(key):
  create(key,preload("res://shaders/print.gdshader"),{"sheet":tex(key+".png" if file.is_empty() else file),"ambient":ambient,"visible_gain":gain,"night":day_mix})
 return mats[key]

func glass_skin(key:String,density=1.):
 if not mats.has(key):
  create(key,preload("res://shaders/pane.gdshader"),{"noise_tex":tex("flow.png"),"density":density,"night":day_mix})
 return mats[key]

func interior(key:String,eye:Vector3,minimum:Vector3,maximum:Vector3,gain:float,lamp:float):
 if not mats.has(key):
  create(key,preload("res://shaders/chamber.gdshader"),{"probe":eye,"lower":minimum,"upper":maximum,"key_gain":gain,"lamp_gain":lamp,"material_set":tex("finish.png"),"stone":tex("granite_tile_diff.jpg"),"pastry":tex("crust.jpg"),"grain_dir":tex("crust_n.jpg"),"travertine":tex("marble_01_diff.jpg"),"incident":tex(key+"_l.jpg"),"panorama":tex(key+"_r.png")})
 return mats[key]

const PLACES=["southwind","stacks","mantle","provision","bookseller","residence","wharfcafe"]
const EYES=[Vector3(1.09,1.594,.436),Vector3(.121,1.618,1.123),Vector3(1.104,1.673,.0),Vector3(.122,1.638,1.431),Vector3(.921,1.562,-.411),Vector3(.211,1.452,1.367),Vector3(1.09,1.594,.436)]
const SHELLS=[Vector3(6.927,3.969,7.91),Vector3(8.49,6.366,8.97),Vector3(8.49,5.631,8.97),Vector3(6.511,3.768,7.91),Vector3(6.711,4.157,7.91),Vector3(7.721,3.582,7.974),Vector3(6.927,3.969,7.91)]
func room_materials(idx:int):
 if idx>=0 and idx<=6 and ResourceLoader.exists("res://art/"+PLACES[idx]+"_l.jpg"):
  var size=SHELLS[idx]
  var slug=PLACES[idx]
  var minimum=Vector3(-size.x,.0,-size.z)
  var anchor=EYES[idx]
  interior(slug,anchor,minimum,size,[.858,.829,.917,.876,.894,.953,.883][idx],.888)
  glass_skin("coverglass",.846)
  if not mats.has("citypane"):create("citypane",preload("res://shaders/threshold.gdshader"),{"patina":tex("flow.png")})
  var door=mats.citypane
  door.set_shader_parameter("upper",size)
  door.set_shader_parameter("lower",minimum)
  door.set_shader_parameter("eye",anchor)
  door.set_shader_parameter("night",day_mix)
  door.set_shader_parameter("live",false)
  door.set_shader_parameter("panorama",tex(slug+"_r.png"))
  return true
 if idx in [7,8]:
  print_sheet("railart","",.471,.91)
  print_sheet("railprops","",.527,.988)
  glass_skin("subglass",.93)
  interior("concourse",Vector3(.0,1.54,1.164),Vector3(-17.,.0,-4.27),Vector3(17.,3.51,6.296),.908,.91)
  if idx in [7,8]:
   interior("carriage",Vector3(.0,1.469,.0),Vector3(-1.55,.0,-8.6),Vector3(1.55,2.391,8.6),.837,.803)
   if not mats.has("glide"):
    create("glide",preload("res://shaders/tunnel.gdshader"),{"saloon":tex("carriage_r.png"),"mottling":tex("flow.png")})
    create("stockmetal",preload("res://shaders/stockmetal.gdshader"),{"panorama":tex("concourse_r.png"),"noise_tex":tex("flow.png"),"finish":tex("finish.png")})
    create("through",preload("res://shaders/tunnel.gdshader"),{"saloon":tex("concourse_r.png"),"mottling":tex("flow.png"),"outward":true})
    create("railfinish",preload("res://shaders/trainfinish.gdshader"),{"carriage_view":tex("carriage_r.png"),"finish":tex("finish.png"),"marks":tex("flow.png")})
    create("liners",preload("res://shaders/liners.gdshader"),{"cement":tex("concrete_wall_003_diff.jpg")})
    print_sheet("rackmark","",.15,.67)
    for i in 3:
     var name=["railpulse","diagramlive","trainflash"][i]
     create(name,preload("res://shaders/waylight.gdshader"),{"sheet":tex("metrostrip.png" if i==1 else "metropulse.png"),"state":i})

 return false

var district_lines_loaded=false
var district_lines_tex:Texture2D
var _dl_image:Image
var _dl_task:int=-1
var district_lines:Texture2D:
 get:
  if not district_lines_loaded:warm_district_lines()
  return district_lines_tex

func _start_district_lines_async():
 if district_lines_loaded or _dl_task>=0 or DisplayServer.get_name()=="headless":return
 _dl_task=WorkerThreadPool.add_task(_decode_district_lines,false,"Harbourlight: district lines")

func _decode_district_lines():
 if not FileAccess.file_exists("res://world/district_lines.hkd"):return
 var grid=FileAccess.get_file_as_bytes("res://world/district_lines.hkd")
 if grid.size()>4 and grid.decode_u32(0)==12097*8353:
  var raw_bytes=grid.slice(4).decompress(grid.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
  if raw_bytes.size()==12097*8353:
   var chart=Image.create_from_data(12097,8353,false,Image.FORMAT_R8,raw_bytes)
   chart.resize(6049,4177,Image.INTERPOLATE_BILINEAR)
   chart.generate_mipmaps()
   _dl_image=chart

func poll_district_lines()->bool:
 if district_lines_loaded:return true
 if _dl_task>=0:
  if not WorkerThreadPool.is_task_completed(_dl_task):return false
  WorkerThreadPool.wait_for_task_completion(_dl_task)
  _dl_task=-1
 elif _dl_image==null and DisplayServer.get_name()!="headless":
  _start_district_lines_async()
  return false
 if _dl_image!=null and mats.has("terrain") and DisplayServer.get_name()!="headless":
  district_lines_tex=ImageTexture.create_from_image(_dl_image)
  _dl_image=null
  mats.terrain.set_shader_parameter("far_plot",district_lines_tex)
  mats.terrain.set_shader_parameter("districts",true)
 elif district_lines_tex==null:
  district_lines_tex=ImageTexture.create_from_image(Image.create_empty(4,4,false,Image.FORMAT_R8))
 district_lines_loaded=true
 return true

func warm_district_lines():
 if district_lines_loaded:return
 if _dl_task>=0:
  WorkerThreadPool.wait_for_task_completion(_dl_task)
  _dl_task=-1
 elif _dl_image==null:
  _decode_district_lines()
 if _dl_image!=null and mats.has("terrain") and DisplayServer.get_name()!="headless":
  district_lines_tex=ImageTexture.create_from_image(_dl_image)
  _dl_image=null
  mats.terrain.set_shader_parameter("far_plot",district_lines_tex)
  mats.terrain.set_shader_parameter("districts",true)
 elif district_lines_tex==null:
  district_lines_tex=ImageTexture.create_from_image(Image.create_empty(4,4,false,Image.FORMAT_R8))
  _dl_image=null
 district_lines_loaded=true

func finish_async():
 if _dl_task>=0:
  WorkerThreadPool.wait_for_task_completion(_dl_task)
  _dl_task=-1
 _dl_image=null

var sunlight_range=315.
var aircraft_print:ShaderMaterial
func roll_material():
 if not aircraft_print:
  aircraft_print=ShaderMaterial.new()
  aircraft_print.shader=preload("res://shaders/roll.gdshader")
  if DisplayServer.get_name()!="headless":
   var buf=FileAccess.get_file_as_bytes("res://world/rolling.hkd")
   var w=buf.decode_u32(0)
   var h=buf.decode_u32(4)
   var raw=buf.slice(8).decompress(w*h,FileAccess.COMPRESSION_DEFLATE)
   var atlas=Image.create_from_data(w,h,false,Image.FORMAT_R8,raw)
   atlas.generate_mipmaps()
   aircraft_print.set_shader_parameter("mask",ImageTexture.create_from_image(atlas))
 return aircraft_print

const RAMP=["ramp","rampPaint","apskin","portglass","aplight"]
static func decode_airside()->Array:
 var data=FileAccess.get_file_as_bytes("res://world/groundfield.hkd")
 var width=data.decode_u32(0)
 var height=data.decode_u32(4)
 var lighting_field
 if DisplayServer.get_name()!="headless":
  var buf=data.slice(8).decompress(width*height*4,FileAccess.COMPRESSION_DEFLATE)
  var pixels=Image.create_from_data(width,height,false,Image.FORMAT_RGBA8,buf)
  pixels.generate_mipmaps()
  lighting_field=pixels
 var indirect
 var vistas=[null,null]
 if DisplayServer.get_name()!="headless":
  var hall=FileAccess.get_file_as_bytes("res://world/curblight.hkd")
  var w=hall.decode_u32(0)
  var h=hall.decode_u32(4)
  var pixels=Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,hall.slice(8).decompress(w*h*4,FileAccess.COMPRESSION_DEFLATE))
  pixels.generate_mipmaps()
  indirect=pixels
  for i in 2:
   var view=Image.new()
   var code=view.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://world/landview"+str(i)+".hkd"))
   if code==OK:
    view.generate_mipmaps()
    vistas[i]=view
 return [lighting_field,indirect,vistas[0],vistas[1]]

func airside(decoded=[]):
 if mats.has("ramp"):return
 var images=decoded if not decoded.is_empty() else decode_airside()
 var textures=[]
 for img in images:textures.append(ImageTexture.create_from_image(img) if img else null)
 var lighting_field=textures[0]
 var indirect=textures[1]
 var vistas=[textures[2],textures[3]]
 create("curbside",preload("res://shaders/curbside.gdshader"),{"patina":tex("pierwear.png"),"terrazzo":tex("granite_tile_03_diff.jpg"),"indirect":indirect,"terminal":vistas[0],"express":vistas[1]})
 for i in RAMP.size():
  if RAMP[i]=="portglass":
   create("portglass",preload("res://shaders/clearspan.gdshader"),{"wash":tex("flow.png")})
   continue
  var mat=create(RAMP[i],preload("res://shaders/airside.gdshader"),{"style":i,"night":day_mix,"warmth":warmth,"wet":wet,"flow":tex("flow.png"),"aggregate":tex("asphalt_02_diff.jpg"),"concrete":tex("concrete_wall_003_diff.jpg"),"relief":tex("asphalt_02_nor_gl.jpg"),"groundfield":lighting_field,"weathering":tex("seaair.png"),"satin":tex("pierwear.png")})
  for name0 in ["solar","amber","bank_light","mountain_sky","marine_sky","showers"]:
   var param=mats.runway.get_shader_parameter(name0)
   if param!=null:mat.set_shader_parameter(name0,param)
func lighting(n:float, golden:float, rain:float):
 day_mix=n
 warmth=golden
 wet=rain
 for k in mats:
  if k.begins_with("_"):continue
  var m: ShaderMaterial = mats[k]
  m.set_shader_parameter("night",day_mix)
  if k in RAMP:m.set_shader_parameter("wet",rain)
  if m.shader==road_shader:
   m.set_shader_parameter("wet",rain)
   m.set_shader_parameter("warmth",warmth)
  elif m.shader==mats.patina.shader:m.set_shader_parameter("wet",rain)
  else:m.set_shader_parameter("warmth",warmth)
 mats.casting.set_shader_parameter("wet",rain)
 mats.markings.set_shader_parameter("wet",rain)

static func json_file(path:String):
 var raw=FileAccess.get_file_as_bytes(path)
 if raw.size()<4:return {}
 var body=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 return JSON.parse_string(body.get_string_from_utf8())

static func unpack_hkm(path:String)->PackedByteArray:
 var raw=FileAccess.get_file_as_bytes(path)
 if raw.size()<8 or raw.slice(0,4).get_string_from_ascii()!="HK02":
  push_error("Invalid geometry "+path)
  return PackedByteArray()
 return raw.slice(8).decompress(raw.decode_u32(4),FileAccess.COMPRESSION_DEFLATE)

# CPU-only parsing shared with the airport preload worker. Terrain colour
# correction and per-scene LOD lookups still happen on their owning thread.
static func unpack_surface(buf:PackedByteArray,offset:int)->Array:
 var ln=buf.decode_u32(offset)
 offset+=4
 var key=buf.slice(offset,offset+ln).get_string_from_utf8()
 offset+=ln
 var v=buf.decode_u32(offset)
 var ni=buf.decode_u32(offset+4)
 offset+=8
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=buf.slice(offset,offset+v*12).to_vector3_array()
 offset+=v*12
 arr[Mesh.ARRAY_NORMAL]=buf.slice(offset,offset+v*12).to_vector3_array()
 offset+=v*12
 arr[Mesh.ARRAY_TEX_UV]=buf.slice(offset,offset+v*8).to_vector2_array()
 offset+=v*8
 arr[Mesh.ARRAY_TEX_UV2]=buf.slice(offset,offset+v*8).to_vector2_array()
 offset+=v*8
 var colors=buf.slice(offset,offset+v*4)
 offset+=v*4
 arr[Mesh.ARRAY_INDEX]=buf.slice(offset,offset+ni*4).to_int32_array()
 offset+=ni*4
 return [offset,key,v,ni,arr,colors]

# Decode one immutable sector file per worker. Survey lookups, topology
# changes, materials and ArrayMesh publication remain on the main thread.
static func decode_surfaces(path:String)->Array:
 var surfaces=[]
 var buf=unpack_hkm(path)
 if buf.size()<4:return surfaces
 var offset=4
 for idx in buf.decode_u32(0):
  var row=unpack_surface(buf,offset)
  offset=row[0]
  # The ground and road masks still need the source RGBA8 bytes.
  if row[1] not in ["terrain","road"]:
   row[4][Mesh.ARRAY_COLOR]=Streams.normalized_colors(row[5],row[2])
   row[5]=null
  surfaces.append(row)
 return surfaces

func mesh_from(path:String,region=null,prepared=null,deadline:int=0) -> ArrayMesh:
 var mesh:ArrayMesh
 var stem=path.get_file().get_basename() if path.begins_with("res://models/") else ""
 var buf:PackedByteArray
 var count:int
 if prepared==null:
  mesh=ArrayMesh.new()
  buf=unpack_hkm(path)
  if buf.size()<4:return mesh
  count=buf.decode_u32(0)
 else:
  if not prepared.mesh:prepared.mesh=ArrayMesh.new()
  mesh=prepared.mesh
  count=prepared.surfaces.size()
 var offset=4
 var coach_type=int(stem.right(1)) if not stem.is_empty() and stem.right(1).is_valid_int() else -1
 var car=coach_type>=0 and coach_type<7 and stem.trim_suffix(str(coach_type)) in ["auto","compact","body"]
 for idx in range(mesh.get_surface_count(),count):
  var fields=unpack_surface(buf,offset) if prepared==null else prepared.surfaces[idx]
  offset=fields[0]
  var key=fields[1]
  var v=fields[2]
  var ni=fields[3]
  var arr=fields[4]
  var colors=fields[5]
  if colors!=null:
   if key=="terrain" and v==9409 and path.begins_with("res://world/territory/t"):
    colors=fixtures.dry_ground(path,colors)
   if key=="road" and path.begins_with("res://world/territory/d"):
    colors=preload("res://scripts/street_kerbs.gd").road_colors(path,v,colors)
   arr[Mesh.ARRAY_COLOR]=Streams.normalized_colors(colors,v)
  var levels=streams.lookup(stem,idx,v,ni)
  if path in ["res://world/territory/b838.hkm","res://world/territory/u838.hkm"]:
   if preload("res://scripts/yul_clearance.gd").strip_mesh(key,arr):levels={}
  if path=="res://world/territory/b839.hkm" and key=="facade":
   if preload("res://scripts/yul_clearance.gd").station_front(arr):levels={}
  if key in ["facade","foyer"] and passages.split(path.trim_prefix("res://world/"),arr,key):levels={}
  if path=="res://world/blocks/3_-9.hkm" and key in ["facade","roof"]:
   preload("res://scripts/street_passages.gd").remove_annex(arr)
   levels={}
  if path in ["res://world/territory/b1231.hkm","res://world/territory/u1231.hkm"]:
   if preload("res://scripts/street_passages.gd").clear_podium(path.trim_prefix("res://world/"),key,arr):levels={}
  if stem.begins_with("a333_") and key=="flightdeck":
   # Keep the lower console and upper rear bulkhead inside the curved shell.
   var deck=arr[Mesh.ARRAY_VERTEX]
   for i in deck.size():
    var p=deck[i]
    var limit=lerpf(1.06,1.51,smoothstep(1.86,3.21,p.z))-.31*smoothstep(6.35,6.85,p.y)
    p.x=clampf(p.x,-limit,limit)
    deck[i]=p
   arr[Mesh.ARRAY_VERTEX]=deck
  if path=="res://world/territory/b1108.hkm" and key in ["facade","roof"]:
   # A single 330 m hillside footprint was extruded down 183 m.
   var ids=arr[Mesh.ARRAY_INDEX]
   var kept=PackedInt32Array()
   for i in range(0,ids.size(),3):
    var bad=false
    for j in 3:
     var p=arr[Mesh.ARRAY_VERTEX][ids[i+j]]
     if absf(p.y-296.565)<.01 and absf(p.x-5487.)<195. and absf(p.z+11490.)<195.:bad=true
    if not bad:
     for j in 3:kept.append(ids[i+j])
   arr[Mesh.ARRAY_INDEX]=kept
   levels={}
  if key=="aero_nb" and stem in ["a20n_0","a20n_1","a20n_2","a21n_0","a21n_1","a21n_2"]:
   var gear=preload("res://scripts/hkia_t1/narrow_gear.gd").new()
   gear.rebuild(arr,4 if stem.begins_with("a20n") else 5,int(stem.right(1)))
   levels={}
  if path=="res://world/territory/b1586.hkm" and key in ["facade","roof"]:
   preload("res://scripts/hkia_t1/t2_airside.gd").clear_lots(arr)
   levels={}
  preload("res://scripts/tree_canopy.gd").refine(stem,key,arr,levels)
  if region!=null and path.begins_with("res://world/territory/d") and key in ["road","walk"]:
   preload("res://scripts/pavement_grade.gd").conform(path,key,arr,region,levels)
  if key in ["road","track"] and path.begins_with("res://world/territory/d"):
   preload("res://scripts/street_links.gd").connect_ends(path,key,arr,v,ni,levels)
  if path.begins_with("res://world/territory/v") and fixtures.align_visual(path,key,arr):levels={}
  if path in ["res://world/territory/v1478.hkm","res://world/territory/v1479.hkm"]:
   preload("res://scripts/traffic_clearance.gd").shopfront(arr)
  if path==preload("res://scripts/suburb_partner/lhp_passage.gd").TILE:
   if preload("res://scripts/suburb_partner/lhp_passage.gd").open_bay(arr):levels={}
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],levels)
  mesh.surface_set_name(idx,key)
  if stem=="railcar" and key=="diagram":key="diagramlive"
  if stem=="satchel" and key=="leather":key="waxed"
  if stem=="drive_rim" and key=="leather":key="driverhide"
  if car and mats.has("coach_"+key):key="coach_"+key
  if stem in ["railing","railingd","splitrail0","splitrail1","railfoot"] and key in ["chrome","alloy"]:key="marine_"+key
  if not mats.has(key):push_error("Missing material "+key+" in "+path)
  mesh.surface_set_material(idx,mats.get(key,mats.solid))
  # A partially assembled tile remains private until every surface and
  # passage liner is present. Resuming never repeats a geometry patch.
  if prepared!=null and deadline>0 and idx+1<count and Time.get_ticks_usec()>=deadline:return null
 passages.line_tunnel(path.trim_prefix("res://world/"),mesh)
 return mesh

func model(key:String) -> ArrayMesh:
 if not models.has(key):
  var path="res://models/"+key+".hkm"
  if not FileAccess.file_exists(path):
   if key.ends_with("d") and FileAccess.file_exists("res://models/"+key.left(key.length()-1)+".hkm"):
    models[key]=model(key.left(key.length()-1))
   else:
    models[key]=ArrayMesh.new()
  else:
   models[key]=mesh_from(path)
 return models[key]

func instance(key:String, parent:Node, pos:Vector3=Vector3.ZERO, yaw:float=0.0, size:Vector3=Vector3.ONE, layer:int=1) -> MeshInstance3D:
 var mi=MeshInstance3D.new()
 mi.mesh=model(key)
 mi.layers=layer
 mi.transform=Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),pos)
 parent.add_child(mi)
 return mi
