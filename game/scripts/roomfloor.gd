extends "res://scripts/interior.gd"
# Mirror the live room and its occupants, excluding the face receiving the
# reflection. The original surface stays available to window lighting.
var original
var shell
func install(scene,building:MeshInstance3D,finish:ShaderMaterial,value:float):
 e=scene
 g=e.g
 b=e.b
 surface=finish
 original=finish
 radius=84.
 polish(.0,value)
 if not polished:return
 var other=MeshInstance3D.new()
 other.mesh=building.mesh
 other.transform=building.transform
 other.layers=1<<17
 other.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(other)
 shell=building
 building.layers=1<<18
 for i in building.mesh.get_surface_count():
  if building.mesh.surface_get_material(i)==finish:
   building.set_surface_override_material(i,reflected)
 observer.environment.ambient_light_color=g.air.env.ambient_light_color
 observer.environment.ambient_light_energy=g.air.env.ambient_light_energy
 observer.environment.fog_enabled=false
 observer.environment.sky=g.air.env.sky
 observer.environment.background_energy_multiplier=.39

func _process(delta:float):
 if not polished or not is_instance_valid(g) or not g.air.indoors:return
 for key in ["sunspill","frontlight","skyline","screenwash","grade"]:
  var par=original.get_shader_parameter(key)
  if par!=null and par!=reflected.get_shader_parameter(key):reflected.set_shader_parameter(key,par)
 super._process(delta)
