extends RefCounted
# Shared by the vault, gate spine, lounge and the four check-in islands.
# Packed linear textures: RG tangent normal, B roughness, A conductor mask
# (brushed alloy) or diffuse modulation (all non-metals).
const MAPS={
 "aggregate_pbr":preload("res://shaders/kai/aggregate.png"),
 "enamel_pbr":preload("res://shaders/kai/enamel.png"),
 "brushed_pbr":preload("res://shaders/kai/brushed.png"),
 "veneer_pbr":preload("res://shaders/kai/veneer.png"),
 "linen_pbr":preload("res://shaders/kai/linen.png")
}
# Material codes 0–10 come from interior.gd. 11–14 are the terminal shell.
const STRUCTURE={"d7d6cd":11,"b8b8aa":12,"54646d":12,"c8c6b8":11,"284050":13,"ae8051":14,"153449":6}
var material:ShaderMaterial

func mount(k):
 var bank=k.bank
 material=ShaderMaterial.new()
 material.shader=preload("res://shaders/kai_finishes.gdshader")
 for key in MAPS:material.set_shader_parameter(key,MAPS[key])
 material.set_shader_parameter("hall",bank.tex("concourse_r.png"))
 material.set_shader_parameter("oak",bank.tex("wood_table_diff.jpg"))
 material.set_shader_parameter("stone",bank.tex("marble_01_diff.jpg"))
 # Split out only the pieces inside the terminal. Keep the outside hangars,
 # district buildings and service vehicles on their original cheaper pass.
 # The whole pier is 676 m long. Keep one batch per pair of gates so a
 # glance through a window does not submit every beam at the opposite end.
 # Long slabs get their own bounds. Retain the original global seed for
 # the finish shader, including when a component crosses a sector edge.
 var sectors={}
 var seed_id=0
 for tint in STRUCTURE:
  if not k.batches.has(tint):continue
  var rest=[]
  var rgb=Color(tint).srgb_to_linear()
  for tx in k.batches[tint]:
   var centre=tx.origin-k.THR
   var s=centre.dot(k.D)
   var w=centre.dot(k.R)
   if s< -284. or s>392. or w< -498. or w> -390.:
    rest.append(tx)
    continue
   var sector=-1 if tx.basis.x.length()>140. else floori((s+284.)/140.)
   if not sectors.has(sector):sectors[sector]=[]
   sectors[sector].append([tx,rgb,STRUCTURE[tint],seed_id])
   seed_id+=1
  if rest.is_empty():k.batches.erase(tint)
  else:k.batches[tint]=rest
 for sector in sectors:batch(k,sectors[sector],sector)

func batch(k,pieces,sector):
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.use_custom_data=true
 mm.mesh=k.base
 mm.instance_count=pieces.size()
 for i in pieces.size():
  var obj=pieces[i]
  mm.set_instance_transform(i,obj[0])
  mm.set_instance_color(i,obj[1])
  mm.set_instance_custom_data(i,Color(obj[2],.5,obj[3],.0))
 var shell=MultiMeshInstance3D.new()
 shell.name="KaiTakStructure" if sector==-1 else "KaiTakBay%d"%sector
 shell.multimesh=mm
 shell.material_override=material
 shell.layers=2
 k.add_child(shell)

func floor_maps(mat):
 mat.set_shader_parameter("aggregate_pbr",MAPS.aggregate_pbr)
 mat.set_shader_parameter("hall",material.get_shader_parameter("hall"))
