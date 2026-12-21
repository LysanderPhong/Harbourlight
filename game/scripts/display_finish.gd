extends RefCounted
static var faceplates={}
static func glass(host,at:Vector3,angle:float,w:float,h:float):
 if host.publish_surfaces:return
 var key=Vector2(w,h)
 if not faceplates.has(key):
  var pane=QuadMesh.new()
  pane.size=key
  var finish=ShaderMaterial.new()
  finish.shader=preload("res://shaders/cover054.gdshader")
  finish.set_shader_parameter("interior",host.b.tex("concourse_r.png"))
  finish.render_priority=3
  pane.material=finish
  faceplates[key]=pane
 var item=MeshInstance3D.new()
 item.mesh=faceplates[key]
 item.position=at
 item.rotation.y=angle
 item.layers=2
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 item.visibility_range_end=clampf(w*15.,14.,80.)
 host.add_child(item)
static func printed(mat,texture,glow=.18):
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
 mat.roughness=.359
 mat.metallic_specular=.319
 mat.clearcoat_enabled=true
 mat.clearcoat=.31
 mat.clearcoat_roughness=.27
 if glow>.0:
  mat.emission_enabled=true
  mat.emission=Color.BLACK
  mat.emission_texture=texture
  mat.emission_energy_multiplier=glow

static func monitor(host,at,yaw,w,h,idx=0):
 lcd(host,at,yaw,w,h,3,idx)

static func lcd(host,at,yaw,w,h,mode,idx,number=0,tilt=.0,return_node=false):
 if host.publish_surfaces:return null
 var key="lcd"+str(mode)+"/"+str(idx)+"/"+str(Vector2(w,h))
 if not faceplates.has(key):
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://shaders/lcd054.gdshader")
  var atlas=mini(mode,8) if mode<9 else 3
  var wh=[Vector2(1024.,608.),Vector2(3072.,1280.),Vector2(1024.,352.),Vector2(1280.,720.),Vector2(1280.,720.),Vector2(960.,768.),Vector2(1536.,512.),Vector2(960.,768.),Vector2(384.,512.)][atlas]
  var columns=[4,1,3,2,1,1,1,1,1][atlas]
  var rows=[6,2,6,2,3,1,4,1,1][atlas]
  mat.set_shader_parameter("data_sheet",host.b.tex(["gates054.png","fids054.png","aisles054.png","consoles054.png","guest054.png","kiosk054.png","reclaim054.png","priority054.png","reader054.png"][atlas]))
  mat.set_shader_parameter("numerals",host.b.tex("numerals054.png"))
  var environment="hotel_lobby_r.png" if mode==4 or mode==3 and idx==1 else "stone_lobby_r.png" if mode==3 and idx==2 else "concourse_r.png"
  mat.set_shader_parameter("reflection",host.b.tex(environment))
  mat.set_shader_parameter("reflectivity",.37 if mode==3 else .53 if mode==4 else .86)
  mat.set_shader_parameter("timetable",1. if mode==1 else .0)
  mat.set_shader_parameter("resolution",wh)
  mat.set_shader_parameter("tile",Vector4(float(idx%columns)/columns,floorf(float(idx)/columns)/rows,1./columns,1./rows))
  mat.set_shader_parameter("intensity",[.956,.97,.908,.841,.535,.798,.892,.912,.837][atlas])
  if mode>=9:
   # Use the authored working areas rather than stretching a complete atlas
   # over each monitor. Keep the display lens, pixel grid and reflections.
   var start=Vector2(4.+760.*(idx%3),4.+431.*floorf(idx/3.))
   var sheet="quoteart.png"
   if mode==9:
    sheet="briefs.png"
    start=[Vector2(1071,4),Vector2(4,463),Vector2(764,463)][idx%3]
   elif mode==10:
    sheet="gazetteart.png"
    start.y+=587.
   var source=host.b.tex(sheet)
   var sz=source.get_size()
   mat.set_shader_parameter("data_sheet",source)
   mat.set_shader_parameter("resolution",Vector2(751.,422.))
   mat.set_shader_parameter("tile",Vector4(start.x/sz.x,start.y/sz.y,751./sz.x,422./sz.y))
   mat.set_shader_parameter("reflection",host.b.tex("kingway_r.png"))
   mat.set_shader_parameter("reflectivity",.264)
   mat.set_shader_parameter("intensity",.764)
  var face=QuadMesh.new()
  face.size=Vector2(w,h)
  face.material=mat
  faceplates[key]=face
 var panel=MeshInstance3D.new()
 panel.name="LCD"
 panel.mesh=faceplates[key]
 panel.position=at
 if number>0:panel.set_instance_shader_parameter("desk_number",float(number))
 panel.basis=Basis(Vector3.FORWARD,tilt)*Basis(Vector3.UP,yaw)
 panel.layers=2
 panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 panel.visibility_range_end=[110.,167.,68.,27.,19.,56.,85.,54.,34.][mini(mode,8)]
 host.add_child(panel)
 return panel if return_node else panel.mesh.material
