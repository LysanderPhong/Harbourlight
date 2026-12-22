extends RefCounted

# Mesh-space measurements on LOD0. Roof Y/Z, belly Y/Z.
const HULL=[
 Vector4(9.176,21.76,2.82,21.82),Vector4(9.074,24.04,2.608,24.2),
 Vector4(8.162,20.76,2.273,21.1),Vector4(8.317,20.47,2.111,20.83),
 Vector4(5.995,13.34,1.685,14.64),Vector4(6.042,15.8,1.8,14.15),
 Vector4(10.2,23.01,2.28,22.91),Vector4(8.187,20.75,2.23,21.05),
 Vector4(11.073,23.68,2.342,24.98)]
const TIP=[
 Vector3(32.397,9.364,44.618),Vector3(32.4,7.728,49.107),Vector3(30.165,7.973,41.603),
 Vector3(30.06,7.977,43.36),Vector3(17.9,6.973,22.428),Vector3(17.9,6.973,26.739),
 Vector3(32.22,8.305,50.77),Vector3(30.15,7.967,42.67),Vector3(39.875,7.625,51.41)]
# Flight deck ceiling stations, matched to flightdeck geometry / hood height.
const DECK=[Vector2(7.39,3.81),Vector2(7.17,3.07),Vector2(6.77,3.07),
 Vector2(6.7,3.53),Vector2(4.84,2.64),Vector2(4.88,2.55),
 Vector2(9.04,6.48),Vector2(6.39,3.46),Vector2(7.66,3.89)]
static func cockpit(jet,m,lib):
 if m>=6:
  # Reuse the crew, seats and displays, never the donor fuselage.
  var donor=lib.model("b789_0")
  var idx=donor.surface_find_by_name("flightdeck")
  if idx>=0:
   var insert=MeshInstance3D.new()
   var geo=ArrayMesh.new()
   geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,donor.surface_get_arrays(idx))
   insert.mesh=geo
   insert.material_override=donor.surface_get_material(idx)
   insert.layers=2
   insert.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   var hood=[8.54,5.87,7.11][m-6]
   var rear=[6.31,3.32,3.79][m-6]
   var scale0=Vector3(.8,.72,.92) if m==6 else Vector3(.93,.92,1.)
   insert.scale=scale0
   insert.position=Vector3(0,hood,rear)-Vector3(0,6.01,3.16)*scale0
   jet.add_child(insert)
   var bulkhead=MeshInstance3D.new()
   var slab=BoxMesh.new()
   slab.size=Vector3(3.47,1.59 if m==6 else 2.06,.072)
   var trim=StandardMaterial3D.new()
   trim.albedo_color=Color("38404a")
   slab.material=trim
   bulkhead.mesh=slab
   bulkhead.layers=2
   bulkhead.position=Vector3(0,hood-.13,rear+1.58)
   jet.add_child(bulkhead)
 var ceiling=DECK[m]
 var light=OmniLight3D.new()
 light.position=Vector3(0,ceiling.x-.14,ceiling.y)
 light.light_color=Color("ffe2b8")
 light.light_energy=1.24
 light.omni_range=1.77 if m in [4,5] else 2.19
 light.omni_attenuation=1.24
 light.light_cull_mask=2
 jet.add_child(light)
 var lamp=MeshInstance3D.new()
 lamp.layers=2
 var panel=BoxMesh.new()
 panel.size=Vector3(.55,.037,.16)
 var glow=StandardMaterial3D.new()
 glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.albedo_color=Color(1.8,1.49,.92)
 panel.material=glow
 lamp.mesh=panel
 lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 lamp.position=Vector3(0,ceiling.x,ceiling.y)
 jet.add_child(lamp)

static var meshes={}
static func attach(jet,m):
 if m<0:return
 var lamp=jet.get_node_or_null("NavLenses")
 if not lamp:
  lamp=MeshInstance3D.new()
  lamp.name="NavLenses"
  lamp.layers=2
  lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  lamp.extra_cull_margin=9.
  lamp.visibility_range_end=2100.
  jet.add_child(lamp)
  lamp.set_instance_shader_parameter("phase",fmod(jet.get_instance_id()*.618,1.))
 if not meshes.has(m):
  var h=HULL[m]
  var tip=TIP[m]
  var lift=2.967*pow(smoothstep(4.6,31.1,tip.x),2.) if m<4 else 1.45 if m<6 else 1.81*pow(smoothstep(6.,40. if m==8 else 33.,tip.x),2.)
  var surface=SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  for p in [Vector3(0,h.x+.065,h.y),Vector3(0,h.z-.065,h.w),tip,tip*Vector3(-1,1,1)]:
   for uv in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
    surface.set_uv(uv)
    surface.set_uv2(Vector2(signf(p.x),lift))
    surface.add_vertex(p)
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://shaders/nav_lenses.gdshader")
  surface.set_material(mat)
  meshes[m]=surface.commit()
 lamp.mesh=meshes[m]
 return lamp
