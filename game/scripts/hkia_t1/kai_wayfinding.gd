extends RefCounted
# Airport-local coordinates. A passenger entering the terminal faces +w,
# so increasing stand numbers (+s) appear on the traveller's left.
const ATLAS=preload("res://shaders/kai/wayfinding.png")
const PANELS={
 "check":Rect2(0,0,1920,256),"gates":Rect2(0,256,1920,256),"exit":Rect2(0,512,1920,256),
 "split":Rect2(0,768,3584,256),"info":Rect2(1920,0,1376,256),"screen":Rect2(0,1024,1664,736),
 "pier":Rect2(0,1760,1664,256),
 "A":Rect2(1664,1024,928,512),"B":Rect2(2592,1024,928,512),
 "C":Rect2(1664,1536,928,512),"D":Rect2(2592,1536,928,512)
}
var meshes={}

func mount(k,kind,s,y,w,width,reverse=false):
 var id=kind+str(width)
 if not meshes.has(id):
  var tile=PANELS[kind]
  var paint=StandardMaterial3D.new()
  paint.albedo_texture=ATLAS
  paint.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  var dim=ATLAS.get_size()
  paint.uv1_scale=Vector3((tile.size.x-8.)/dim.x,(tile.size.y-8.)/dim.y,1.)
  paint.uv1_offset=Vector3((tile.position.x+4.)/dim.x,(tile.position.y+4.)/dim.y,0.)
  paint.roughness=.43
  paint.metallic_specular=.21
  paint.albedo_color=Color(.19,.19,.19)
  paint.emission_enabled=true
  paint.emission_texture=ATLAS
  paint.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
  paint.emission=Color.WHITE
  paint.emission_energy_multiplier=1.21
  var panel=QuadMesh.new()
  panel.size=Vector2(width,width*tile.size.y/tile.size.x)
  panel.material=paint
  meshes[id]=panel
 var node=MeshInstance3D.new()
 node.mesh=meshes[id]
 node.name="Wayfinding_"+kind
 node.layers=2
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.visibility_range_end=185.
 node.visibility_range_end_margin=15.
 node.transform=Transform3D(k.AXES*Basis(Vector3.UP,.0 if reverse else PI),k.at(s,y,w))
 k.add_child(node)

func pendant(k,s,y,w,kind,width,back="",ceiling=20.):
 var tile=PANELS[kind]
 var h=width*tile.size.y/tile.size.x
 k.bar(s,y,w,width+.12,h+.115,.212,"102039")
 for side in [-1.,1.]:
  k.bar(s,y+side*(h*.5+.036),w,width+.13,.03,.228,"54646d")
  k.bar(s+side*(width*.5+.042),y,w,.038,h+.068,.225,"54646d")
  var x=s+side*width*.394
  var bottom=y+h*.5
  k.bar(x,(ceiling+bottom)*.5,w,.046,ceiling-bottom,.046,"54646d")
  k.bar(x,bottom+.106,w,.095,.134,.095,"102039")
 mount(k,kind,s,y,w-.111,width)
 if back.is_empty():return
 if kind=="split":
  for side in [-1.,1.]:mount(k,back,s+side*width*.25,y,w+.111,width*.49,true)
 else:mount(k,back,s,y,w+.111,width,true)

func fids(k,s,w,base):
 # One glass face per four departures. Timetable text stays live and
 # occupies fixed columns, separate from the directional signs.
 pendant(k,s,5.64,w,"screen",8.32)
 for i in 4:
  var flight=k.departures.rows[base+i]
  var y=5.64+(368.-307.-116.*i)*.005
  for col in [[190.,flight[0]],[518.,flight[1]],[1487.,flight[4]]]:
   var digit=Label3D.new()
   digit.text=col[1]
   digit.font=preload("res://ui/strong.otf")
   digit.font_size=68
   digit.pixel_size=.00462
   digit.outline_size=0
   digit.modulate=Color("0d2036") if col[0]>1000. else Color("f6f9ff")
   digit.layers=2
   digit.visibility_range_end=158.
   digit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   digit.transform=Transform3D(k.AXES*Basis(Vector3.UP,PI),k.at(s+(832.-col[0])*.005,y,w-.124))
   k.add_child(digit)
