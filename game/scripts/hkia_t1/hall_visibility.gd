extends RefCounted
# Reuse the actual opaque faces. A door or glazing never contributes a
# rectangle. Insets keep silhouettes conservative at grazing angles.
static func build(hall):
 if DisplayServer.get_name()=="headless" or hall.publish_surfaces:return
 var vertices=PackedVector3Array()
 var indices=PackedInt32Array()
 for op in hall.groups.get(0,[]):
  var t:Transform3D=op[0]
  var dims=t.basis.get_scale().abs()
  var thin=dims.min_axis_index()
  var a=t.basis[(thin+1)%3]
  var b=t.basis[(thin+2)%3]
  if a.length_squared()<3.24 or b.length_squared()<3.24 or a.length_squared()*b.length_squared()<45.:continue
  a*=.494
  b*=.494
  var i=vertices.size()
  var o=t.origin
  vertices.append_array(PackedVector3Array([o-a-b,o+a-b,o+a+b,o-a+b]))
  indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))
 if not vertices.is_empty():
  var mesh=ArrayOccluder3D.new()
  mesh.set_arrays(vertices,indices)
  var node=OccluderInstance3D.new()
  node.name="OpaqueFaces"
  node.occluder=mesh
  hall.add_child(node)

static func signs(hall):
 # At 1080p the letter height at this bound is under 1.4 pixels.
 for label in hall.find_children("*","Label3D",true,false):
  if label.visibility_range_end>0.:continue
  label.visibility_range_end=clampf(label.pixel_size*label.font_size*820.,82.,1300.)
  label.visibility_range_end_margin=8.
